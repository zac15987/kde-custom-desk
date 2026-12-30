//! The sound of a splash screen. It must never delay the animation: everything happens on its own thread, and any failure means silence.
//! At login the sound server comes up about a second after the splash screen. `pw-cat` takes nothing from its pipe until something can play it, so
//! the thread writes small pieces, each cut out at the moment the animation has reached: a late start joins in the middle instead of lagging behind.
use std::{
    io::Write,
    os::unix::process::CommandExt,
    process::{Child, Command, Stdio},
    sync::{
        Arc, Mutex,
        atomic::{AtomicBool, Ordering},
    },
    time::{Duration, Instant},
};

const RATE: usize = 48_000;
/// frames per piece, 10 ms
const PIECE: usize = RATE / 100;
/// what waits in the pipe and in PipeWire before it is heard
const AHEAD: f64 = 0.045;
/// a jump is less bad than sound that is this far off the picture
const DRIFT: f64 = 0.06;

macro_rules! sounds { ($($name:literal),*) => { &[$(($name, include_bytes!(concat!("../theme/sounds/", $name, ".ogg")), include_bytes!(concat!("../theme/sounds/", $name, "-end.ogg")))),*] } }
type Pair = (&'static str, &'static [u8], &'static [u8]);
const SOUNDS: &[Pair] = sounds!["sequence", "network", "target", "daylight", "boot", "reactor"];

/// Where the animation is. Between two frames the time goes on by itself.
#[derive(Clone, Copy)]
struct Moment {
    /// below zero until the first frame is drawn
    time: f64,
    seen: Instant,
    /// when the desktop began to be uncovered
    leaving: Option<f64>,
    /// ... before the animation was over
    early: bool,
}

impl Moment {
    fn now(&self) -> f64 {
        if self.time < 0.0 {
            return self.time;
        }
        self.time + self.seen.elapsed().as_secs_f64().min(0.1)
    }
}

pub struct Sound {
    moment: Arc<Mutex<Moment>>,
    done: Arc<AtomicBool>,
}

impl Sound {
    pub fn start(style: &str, volume: f64) -> Option<Self> {
        let &(_, main, end) = SOUNDS.iter().find(|s| s.0 == style)?;
        let moment = Arc::new(Mutex::new(Moment { time: -1.0, seen: Instant::now(), leaving: None, early: false }));
        let done = Arc::new(AtomicBool::new(false));
        let (shared, over) = (moment.clone(), done.clone());
        std::thread::spawn(move || {
            if let Err(e) = play(main, end, volume, &shared) {
                eprintln!("splash sound: {e}");
            }
            over.store(true, Ordering::Release);
        });
        Some(Self { moment, done })
    }

    /// Called for every frame. `leaving` is negative until the desktop is being uncovered.
    pub fn follow(&self, time: f64, leaving: f64, length: f64) {
        let leaving = (leaving >= 0.0).then_some(leaving);
        *self.moment.lock().unwrap_or_else(|e| e.into_inner()) = Moment { time, seen: Instant::now(), leaving, early: leaving.is_some_and(|l| l < length - 0.05) };
    }

    /// Lets the last notes ring after the windows are gone.
    pub fn finish(&self) {
        let start = Instant::now();
        while !self.done.load(Ordering::Acquire) && start.elapsed() < Duration::from_millis(1500) {
            {
                let mut m = self.moment.lock().unwrap_or_else(|e| e.into_inner());
                m.time = m.now();
                m.seen = Instant::now();
            }
            std::thread::sleep(Duration::from_millis(20));
        }
    }
}

type Error = Box<dyn std::error::Error>;

/// left, right, left, right ...
fn decode(ogg: &[u8]) -> Result<Vec<f32>, Error> {
    let mut reader = lewton::inside_ogg::OggStreamReader::new(std::io::Cursor::new(ogg))?;
    if (reader.ident_hdr.audio_channels, reader.ident_hdr.audio_sample_rate) != (2, RATE as u32) {
        return Err("expected 48 kHz stereo".into());
    }
    let mut out = vec![];
    while let Some(packet) = reader.read_dec_packet_generic::<lewton::samples::InterleavedSamples<f32>>()? {
        out.extend(packet.samples);
    }
    Ok(out)
}

struct Mixer {
    main: Vec<f32>,
    end: Vec<f32>,
    volume: f32,
    /// frame of the animation the next piece starts with
    at: i64,
    /// both 0..1, moving a little with every frame so that nothing clicks
    fresh: f32,
    main_gain: f32,
}

impl Mixer {
    /// The piece to be heard at `time`, or nothing once everything has been played.
    fn piece(&mut self, time: f64, m: &Moment) -> Option<Vec<u8>> {
        let want = (time * RATE as f64) as i64;
        if (want - self.at).abs() as f64 > DRIFT * RATE as f64 {
            self.at = want;
            self.fresh = 0.0;
        }
        let ending = m.leaving.map(|l| (l * RATE as f64) as i64);
        if ending.is_some_and(|e| self.at - e > (self.end.len() / 2) as i64 && (m.early || self.at > (self.main.len() / 2) as i64)) {
            return None;
        }
        let sample = |sound: &[f32], frame: i64, side: usize| usize::try_from(frame).ok().and_then(|f| sound.get(f * 2 + side)).copied().unwrap_or(0.0);
        let mut out = Vec::with_capacity(PIECE * 4);
        for frame in self.at..self.at + PIECE as i64 {
            self.fresh = (self.fresh + 1.0 / 480.0).min(1.0);
            if m.early {
                self.main_gain = (self.main_gain - 1.0 / 7200.0).max(0.0);
            }
            for side in 0..2 {
                let end = ending.map_or(0.0, |e| sample(&self.end, frame - e, side));
                let v = (sample(&self.main, frame, side) * self.main_gain + end) * self.fresh * self.volume;
                out.extend(((v.clamp(-1.0, 1.0) * 32767.0) as i16).to_le_bytes());
            }
        }
        self.at += PIECE as i64;
        Some(out)
    }
}

fn play(main: &[u8], end: &[u8], volume: f64, moment: &Mutex<Moment>) -> Result<(), Error> {
    // the ear does not hear loudness in a straight line
    let volume = volume.clamp(0.0, 1.0).powi(2) as f32;
    let mut mixer = Mixer { main: decode(main)?, end: decode(end)?, volume, at: 0, fresh: 1.0, main_gain: 1.0 };
    let look = || *moment.lock().unwrap_or_else(|e| e.into_inner());
    // the sound server may still refuse: try again for as long as there is something to hear
    let mut tries = 0;
    loop {
        let mut player = pw_cat()?;
        let started = Instant::now();
        let mut pipe = player.stdin.take().ok_or("no pipe")?;
        rustix::pipe::fcntl_setpipe_size(&pipe, 4096)?;
        let ended = loop {
            let m = look();
            let Some(piece) = mixer.piece(m.now() + AHEAD, &m) else { break true };
            if pipe.write_all(&piece).is_err() {
                break false;
            }
        };
        drop(pipe);
        if ended {
            return wait(player);
        }
        let _ = player.wait();
        tries += 1;
        if tries > 20 || started.elapsed() > Duration::from_secs(2) {
            return Err("pw-cat stopped".into());
        }
        std::thread::sleep(Duration::from_millis(200));
    }
}

fn pw_cat() -> Result<Child, Error> {
    let args = ["--playback", "--raw", "--rate", "48000", "--channels", "2", "--format", "s16", "--latency", "20ms", "--media-role", "Notification"];
    let names = r#"{ application.name = "KDE Custom Desk", node.name = "custom-panel-splash", media.name = "splash" }"#;
    let mut c = Command::new("pw-cat");
    c.args(args).args(["--properties", names, "-"]).stdin(Stdio::piped()).stdout(Stdio::null()).stderr(Stdio::null());
    // without a sound device it would wait for one forever, also when we are long gone
    unsafe { c.pre_exec(|| Ok(rustix::process::set_parent_process_death_signal(Some(rustix::process::Signal::TERM))?)) };
    c.spawn().map_err(|e| format!("pw-cat: {e}").into())
}

/// The last piece is still on its way to the speakers.
fn wait(mut player: Child) -> Result<(), Error> {
    for _ in 0..30 {
        if player.try_wait()?.is_some() {
            return Ok(());
        }
        std::thread::sleep(Duration::from_millis(10));
    }
    player.kill()?;
    player.wait()?;
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    fn mixer(main: usize, end: usize) -> Mixer {
        Mixer { main: vec![0.5; main * 2], end: vec![0.25; end * 2], volume: 1.0, at: 0, fresh: 1.0, main_gain: 1.0 }
    }
    fn moment(leaving: Option<f64>, early: bool) -> Moment {
        Moment { time: 0.0, seen: Instant::now(), leaving, early }
    }
    fn last(piece: &[u8]) -> f32 {
        i16::from_le_bytes([piece[piece.len() - 2], piece[piece.len() - 1]]) as f32 / 32767.0
    }

    #[test]
    fn every_sound_can_be_decoded() {
        for (name, main, end) in SOUNDS {
            let (main, end) = (decode(main).unwrap(), decode(end).unwrap());
            assert!(main.len() / 2 > RATE * 5 && end.len() / 2 > RATE, "{name}");
            assert!(main.iter().chain(&end).any(|v| v.abs() > 0.3), "{name} is silent");
        }
    }

    #[test]
    fn a_late_start_joins_the_animation() {
        let mut m = mixer(RATE * 5, RATE);
        m.piece(1.0, &moment(None, false)).unwrap();
        assert_eq!(m.at, (RATE + PIECE) as i64);
        // small differences are left alone, or it would crackle
        m.piece(1.03, &moment(None, false)).unwrap();
        assert_eq!(m.at, (RATE + 2 * PIECE) as i64);
    }

    #[test]
    fn silent_until_the_first_frame() {
        let (mut m, before) = (mixer(RATE, RATE), Moment { time: -1.0, ..moment(None, false) });
        assert_eq!(last(&m.piece(before.now() + AHEAD, &before).unwrap()), 0.0);
        m.piece(AHEAD, &moment(None, false)).unwrap();
        assert_eq!(m.at, (AHEAD * RATE as f64) as i64 + PIECE as i64);
    }

    #[test]
    fn the_ending_waits_for_the_desktop() {
        let mut m = mixer(RATE, RATE);
        assert_eq!(last(&m.piece(3.0, &moment(None, false)).unwrap()), 0.0);
        assert!((last(&m.piece(3.01, &moment(Some(3.0), false)).unwrap()) - 0.25).abs() < 0.01);
        assert!(m.piece(4.2, &moment(Some(3.0), false)).is_none());
    }

    #[test]
    fn leaving_early_fades_the_rest() {
        let mut m = mixer(RATE * 5, RATE);
        let soon = moment(Some(1.0), true);
        for i in 0..30 {
            m.piece(1.0 + i as f64 * 0.01, &soon).unwrap();
        }
        assert_eq!(m.main_gain, 0.0);
        assert!(m.piece(2.2, &soon).is_none());
    }
}
