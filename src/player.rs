//! Plays a splash screen itself, so that it can finish before the desktop is uncovered.
//! At login it takes the place of `ksplashqml`: same D-Bus name, same `setStage` calls from Plasma.
use crate::sound::Sound;
use cxx_qt::Threading;
use cxx_qt_lib::QString;
use std::{os::unix::process::CommandExt, pin::Pin, process::Command, sync::OnceLock, time::Duration};

/// ids of the look-and-feel packages, without the style at the end
pub const PACKAGE: &str = "local.custompanel.splash.";
const STYLES: [&str; 6] = ["sequence", "network", "target", "daylight", "boot", "reactor"];

pub struct Options {
    style: String,
    full: bool,
    trying: bool,
}
static OPTIONS: OnceLock<Options> = OnceLock::new();
static SOUND: OnceLock<Option<Sound>> = OnceLock::new();

/// `--splash` at login, `--try-splash <style> [full]` from the settings app. None: not asked to play anything.
pub fn options(args: &[String]) -> Option<Options> {
    let known = |s: &str| STYLES.contains(&s).then(|| s.to_owned());
    match args {
        [a] if a == "--splash" => {
            let text = std::fs::read_to_string(crate::settings::config_dir().join("ksplashrc")).unwrap_or_default();
            // another splash screen was picked in System Settings: leave it to Plasma
            let style = chosen(&text).and_then(|s| known(&s)).unwrap_or_else(|| plasma());
            Some(Options { style, full: true, trying: false })
        }
        [a, style, rest @ ..] if a == "--try-splash" => Some(Options { style: known(style)?, full: rest.first().is_some_and(|r| r == "full"), trying: true }),
        _ => None,
    }
}

/// The style in ksplashrc, if it is one of ours
fn chosen(ksplashrc: &str) -> Option<String> {
    let mut inside = false;
    for line in ksplashrc.lines().map(str::trim) {
        if line.starts_with('[') {
            inside = line == "[KSplash]";
        } else if let (true, Some(theme)) = (inside, line.strip_prefix("Theme=")) {
            return theme.strip_prefix(PACKAGE).map(str::to_owned);
        }
    }
    None
}

/// Becomes Plasma's own splash program
pub fn plasma() -> ! {
    let e = Command::new("ksplashqml").exec();
    eprintln!("ksplashqml: {e}");
    std::process::exit(1)
}

pub fn start(o: Options) {
    // whatever goes wrong, never keep the desktop covered
    std::thread::spawn(|| {
        std::thread::sleep(Duration::from_secs(25));
        std::process::exit(0);
    });
    let s = crate::settings::Settings::load(&crate::settings::path()).unwrap_or_default().splash;
    if o.full && s.sound && s.volume > 0.0 {
        let _ = SOUND.set(Sound::start(&o.style, s.volume));
    }
    let _ = OPTIONS.set(o);
}

pub fn finish() {
    if let Some(Some(sound)) = SOUND.get() {
        sound.finish();
    }
}

#[cxx_qt::bridge]
pub mod ffi {
    unsafe extern "C++" {
        include!("cxx-qt-lib/qstring.h");
        type QString = cxx_qt_lib::QString;
    }
    #[auto_cxx_name]
    extern "RustQt" {
        #[qobject]
        #[qml_element]
        #[qproperty(QString, style)]
        #[qproperty(bool, full)]
        /// started from the settings app: nothing is loading, so make the login up
        #[qproperty(bool, trying)]
        #[qproperty(i32, stage)]
        #[qproperty(bool, ready)]
        type Player = super::PlayerRust;
        #[qinvokable]
        fn listen(self: Pin<&mut Player>);
        /// for every frame: keeps the sound with the picture
        #[qinvokable]
        fn follow(self: &Player, time: f64, leaving: f64, length: f64);
    }
    impl cxx_qt::Threading for Player {}
}

pub struct PlayerRust {
    style: QString,
    full: bool,
    trying: bool,
    stage: i32,
    ready: bool,
}

impl Default for PlayerRust {
    fn default() -> Self {
        let o = OPTIONS.get();
        Self { style: QString::from(o.map_or(STYLES[0], |o| &o.style)), full: o.is_none_or(|o| o.full), trying: o.is_some_and(|o| o.trying), stage: 3, ready: false }
    }
}

/// Plasma calls setStage("startPlasma"), ("ksmserver") and, once the wallpaper is up, ("desktop").
struct Stages {
    seen: Vec<String>,
    tell: Box<dyn Fn(i32, bool) + Send + Sync>,
}

#[zbus::interface(name = "org.kde.KSplash")]
impl Stages {
    #[zbus(name = "setStage")]
    fn set_stage(&mut self, stage: String) {
        if !self.seen.contains(&stage) {
            self.seen.push(stage);
        }
        // ksplashqml counts three steps of its own before the first call
        (self.tell)(3 + self.seen.len() as i32, self.seen.iter().any(|s| s == "desktop"));
    }
}

impl ffi::Player {
    fn follow(&self, time: f64, leaving: f64, length: f64) {
        if let Some(Some(sound)) = SOUND.get() {
            sound.follow(time, leaving, length);
        }
    }

    fn listen(self: Pin<&mut Self>) {
        if self.trying {
            return;
        }
        let qt = self.qt_thread();
        let tell = Box::new(move |stage: i32, ready: bool| {
            let _ = qt.queue(move |mut me| {
                me.as_mut().set_stage(stage.min(6));
                me.set_ready(ready);
            });
        });
        std::thread::spawn(move || {
            let served = zbus::blocking::connection::Builder::session().and_then(|b| b.serve_at("/KSplash", Stages { seen: vec![], tell })).and_then(|b| b.name("org.kde.KSplash")).and_then(|b| b.build());
            match served {
                Ok(_connection) => loop {
                    std::thread::park();
                },
                // without the calls we cannot know when the desktop is ready, so do not cover it
                Err(e) => {
                    eprintln!("org.kde.KSplash: {e}");
                    std::process::exit(1);
                }
            }
        });
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn reads_only_our_own_splash() {
        assert_eq!(chosen("[Other]\nTheme=x\n[KSplash]\nEngine=KSplashQML\nTheme=local.custompanel.splash.reactor\n").as_deref(), Some("reactor"));
        assert_eq!(chosen("[KSplash]\nTheme=org.kde.breeze.desktop\n"), None);
        assert_eq!(chosen(""), None);
    }

    #[test]
    fn styles_match_the_drawings() {
        let js = include_str!("../theme/splash/splash.js");
        for s in STYLES {
            assert!(js.contains(&format!("{{ id: '{s}'")), "{s}");
        }
    }

    #[test]
    fn trying_takes_a_known_style() {
        let ask = |a: &[&str]| options(&a.iter().map(|s| s.to_string()).collect::<Vec<_>>()).map(|o| (o.style, o.full));
        assert_eq!(ask(&["--try-splash", "boot"]), Some(("boot".into(), false)));
        assert_eq!(ask(&["--try-splash", "boot", "full"]), Some(("boot".into(), true)));
        assert_eq!(ask(&["--try-splash", "x"]), None);
        assert_eq!(ask(&[]), None);
    }
}
