//! The object the QML side talks to. Slow work (the `custom-panel` script) runs on a thread.
use crate::settings::{self, Settings};
use cxx_qt::{CxxQtType, Threading};
use cxx_qt_lib::{QString, QUrl};
use std::{path::PathBuf, pin::Pin, process::Command, sync::{Mutex, OnceLock}};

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
        /// "network", "target", "boot", "off", or empty while unknown
        #[qproperty(QString, current)]
        #[qproperty(bool, busy)]
        #[qproperty(QString, message)]
        #[qproperty(bool, failed)]
        /// "sequence", "network", "target", "daylight", "boot", "reactor", "off", or empty while unknown
        #[qproperty(QString, splash)]
        /// the splash screen plays to its end before the desktop shows
        #[qproperty(bool, splash_full)]
        /// a full-screen try is playing; the previews rest meanwhile, or both would stutter
        #[qproperty(bool, trying)]
        /// where our wallpapers are in use, as the JSON of `custom-panel wallpaper current`
        #[qproperty(QString, walls)]
        /// the live wallpaper, as the JSON of `custom-panel live current`: { on, settings }
        #[qproperty(QString, live)]
        type Backend = super::BackendRust;

        #[qinvokable]
        fn load(self: Pin<&mut Backend>) -> QString;
        #[qinvokable]
        fn defaults(self: &Backend) -> QString;
        /// file:// address of the folder the panel is installed in
        #[qinvokable]
        fn data_dir(self: &Backend) -> QString;
        #[qinvokable]
        fn save(self: Pin<&mut Backend>, json: &QString);
        #[qinvokable]
        fn apply(self: Pin<&mut Backend>, theme: &QString);
        #[qinvokable]
        fn use_splash(self: Pin<&mut Backend>, style: &QString, full: bool);
        /// style: "network", "target", "boot" or "off"; place: "desktop", "lock" or "login"
        #[qinvokable]
        fn use_wallpaper(self: Pin<&mut Backend>, style: &QString, place: &QString);
        /// style: "network", "boot", "video", "web" or "off"; `json`: settings to write first
        #[qinvokable]
        fn use_live(self: Pin<&mut Backend>, style: &QString, json: &QString);
        /// writes some settings of the live wallpaper; one in use follows at once
        #[qinvokable]
        fn write_live(self: Pin<&mut Backend>, json: &QString);
        /// `args`: a JSON list for `custom-panel live`, such as ["site", "name"], or an empty one; `json`: settings to write first
        #[qinvokable]
        fn ask_live(self: Pin<&mut Backend>, args: &QString, json: &QString);
        /// asks again: the desktop has its own page for the same settings
        #[qinvokable]
        fn read_live(self: Pin<&mut Backend>);
        /// full screen, right now, with these words
        #[qinvokable]
        fn try_splash(self: Pin<&mut Backend>, style: &QString, full: bool, words: &QString);
        /// the words to draw as JSON, the name of the system filled in
        #[qinvokable]
        fn words(self: &Backend) -> QString;
        #[qinvokable]
        fn system_name(self: &Backend) -> QString;
        /// puts the saved words into the splash screens and the wallpapers in use
        #[qinvokable]
        fn use_words(self: Pin<&mut Backend>);
        /// what Export.qml has to do
        #[qinvokable]
        fn job(self: &Backend) -> QString;
    }

    impl cxx_qt::Threading for Backend {}
}

#[derive(Default)]
pub struct BackendRust {
    current: QString,
    busy: bool,
    message: QString,
    failed: bool,
    splash: QString,
    splash_full: bool,
    trying: bool,
    walls: QString,
    live: QString,
    /// the config file could not be read: keep a copy before the first save replaces it
    unreadable: bool,
}

static JOB: OnceLock<String> = OnceLock::new();

pub fn set_job(json: String) {
    let _ = JOB.set(json);
}

/// One script at a time, so a slow switch and a quick settings change cannot cross.
static TURN: Mutex<()> = Mutex::new(());

fn custom_panel(args: &[&str]) -> Result<String, String> {
    let _turn = TURN.lock().unwrap_or_else(|e| e.into_inner());
    let local = settings::home().join(".local/bin/custom-panel");
    let program = if local.exists() { local } else { PathBuf::from("custom-panel") };
    let out = Command::new(&program).args(args).output().map_err(|e| format!("無法執行 {}：{e}", program.display()))?;
    if out.status.success() {
        Ok(String::from_utf8_lossy(&out.stdout).trim().to_owned())
    } else {
        Err(String::from_utf8_lossy(&out.stderr).trim().to_owned())
    }
}

impl ffi::Backend {
    fn say(mut self: Pin<&mut Self>, text: &str, failed: bool) {
        self.as_mut().set_failed(failed);
        self.set_message(QString::from(text));
    }

    fn load(mut self: Pin<&mut Self>) -> QString {
        self.as_mut().refresh();
        let s = Settings::load(&settings::path()).unwrap_or_else(|e| {
            self.as_mut().rust_mut().unreadable = true;
            self.as_mut().say(&format!("設定檔讀不懂，先顯示預設值：{e}"), true);
            Settings::default()
        });
        QString::from(&s.to_json())
    }

    fn defaults(&self) -> QString {
        QString::from(&Settings::default().to_json())
    }

    fn data_dir(&self) -> QString {
        QUrl::from_local_file(&QString::from(settings::data_dir().to_string_lossy().as_ref())).to_qstring()
    }

    /// Asks the script which theme is on, without blocking the window.
    fn refresh(self: Pin<&mut Self>) {
        let qt = self.qt_thread();
        std::thread::spawn(move || {
            let (now, splash, walls) = (custom_panel(&["current"]), custom_panel(&["splash", "current"]), custom_panel(&["wallpaper", "current"]));
            let _ = qt.queue(move |mut me| {
                match walls {
                    Ok(v) => me.as_mut().set_walls(QString::from(&v)),
                    Err(e) => me.as_mut().say(&e, true),
                }
                match splash {
                    Ok(v) => me.as_mut().show_splash(&v),
                    Err(e) => me.as_mut().say(&e, true),
                }
                match now {
                    Ok(v) => me.set_current(QString::from(&v)),
                    Err(e) => me.say(&e, true),
                }
            });
        });
    }

    fn save(mut self: Pin<&mut Self>, json: &QString) {
        let path = settings::path();
        if self.unreadable {
            let _ = std::fs::rename(&path, path.with_extension("json.bad"));
            self.as_mut().rust_mut().unreadable = false;
        }
        let saved = Settings::parse(&json.to_string()).map_err(|e| e.to_string()).and_then(|s| s.save(&path).map_err(|e| e.to_string()));
        if let Err(e) = saved {
            return self.say(&format!("存檔失敗：{e}"), true);
        }
        let qt = self.qt_thread();
        std::thread::spawn(move || {
            let done = custom_panel(&["sync"]);
            let _ = qt.queue(move |me| match done {
                Ok(_) => me.say("已儲存", false),
                Err(e) => me.say(&e, true),
            });
        });
    }

    fn apply(mut self: Pin<&mut Self>, theme: &QString) {
        self.as_mut().set_busy(true);
        self.as_mut().say("正在切換，面板會消失幾秒…", false);
        let (qt, theme) = (self.qt_thread(), theme.to_string());
        std::thread::spawn(move || {
            let done = custom_panel(&[&theme]);
            let now = custom_panel(&["current"]);
            let _ = qt.queue(move |mut me| {
                if let Ok(v) = now {
                    me.as_mut().set_current(QString::from(&v));
                }
                me.as_mut().set_busy(false);
                match done {
                    Ok(_) => me.say(if theme == "off" { "已還原成原本的面板" } else { "已切換" }, false),
                    Err(e) => me.say(&e, true),
                }
            });
        });
    }

    /// `text` is what `custom-panel splash current` prints: a style, then "full" if it plays to its end
    fn show_splash(mut self: Pin<&mut Self>, text: &str) {
        let mut words = text.split_whitespace();
        self.as_mut().set_splash(QString::from(words.next().unwrap_or("off")));
        self.set_splash_full(words.next() == Some("full"));
    }

    fn use_splash(mut self: Pin<&mut Self>, style: &QString, full: bool) {
        self.as_mut().set_busy(true);
        let (qt, style) = (self.qt_thread(), style.to_string());
        std::thread::spawn(move || {
            let mut args = vec!["splash", style.as_str()];
            if full && style != "off" {
                args.push("full");
            }
            let done = custom_panel(&args);
            let now = custom_panel(&["splash", "current"]);
            let _ = qt.queue(move |mut me| {
                if let Ok(v) = now {
                    me.as_mut().show_splash(&v);
                }
                me.as_mut().set_busy(false);
                match done {
                    Ok(text) => me.say(&text, false),
                    Err(e) => me.say(&e, true),
                }
            });
        });
    }

    fn use_wallpaper(mut self: Pin<&mut Self>, style: &QString, place: &QString) {
        self.as_mut().set_busy(true);
        let (qt, style, place) = (self.qt_thread(), style.to_string(), place.to_string());
        self.say(if place == "login" { "等待輸入密碼…" } else { "正在更換桌布…" }, false);
        std::thread::spawn(move || {
            let done = custom_panel(&["wallpaper", &style, &place]);
            let (now, live) = (custom_panel(&["wallpaper", "current"]), custom_panel(&["live", "current"]));
            let _ = qt.queue(move |mut me| {
                if let Ok(v) = live {
                    me.as_mut().set_live(QString::from(&v));
                }
                if let Ok(v) = now {
                    me.as_mut().set_walls(QString::from(&v));
                }
                me.as_mut().set_busy(false);
                match done {
                    Ok(text) => me.say(&text, false),
                    Err(e) => me.say(&e, true),
                }
            });
        });
    }

    fn use_live(mut self: Pin<&mut Self>, style: &QString, json: &QString) {
        self.as_mut().set_busy(true);
        self.as_mut().say("正在更換桌布…", false);
        let (qt, style, json) = (self.qt_thread(), style.to_string(), json.to_string());
        std::thread::spawn(move || {
            let done = if json == "{}" { Ok(String::new()) } else { custom_panel(&["live", "set-json", &json]) }.and_then(|_| custom_panel(&["live", &style]));
            let (now, walls) = (custom_panel(&["live", "current"]), custom_panel(&["wallpaper", "current"]));
            let _ = qt.queue(move |mut me| {
                if let Ok(v) = now {
                    me.as_mut().set_live(QString::from(&v));
                }
                if let Ok(v) = walls {
                    me.as_mut().set_walls(QString::from(&v));
                }
                me.as_mut().set_busy(false);
                match done {
                    Ok(text) => me.say(&text, false),
                    Err(e) => me.say(&e, true),
                }
            });
        });
    }

    fn ask_live(self: Pin<&mut Self>, args: &QString, json: &QString) {
        let args: Vec<String> = serde_json::from_str(&args.to_string()).unwrap_or_default();
        let (qt, json) = (self.qt_thread(), json.to_string());
        std::thread::spawn(move || {
            let mut done = if json == "{}" { Ok(String::new()) } else { custom_panel(&["live", "set-json", &json]) };
            if done.is_ok() && !args.is_empty() {
                done = custom_panel(&std::iter::once("live").chain(args.iter().map(String::as_str)).collect::<Vec<_>>());
            }
            let now = custom_panel(&["live", "current"]);
            let _ = qt.queue(move |mut me| {
                if let Ok(v) = now {
                    me.as_mut().set_live(QString::from(&v));
                }
                match done {
                    Ok(text) => me.say(&text, false),
                    Err(e) => me.say(&e, true),
                }
            });
        });
    }

    fn write_live(self: Pin<&mut Self>, json: &QString) {
        let (qt, json) = (self.qt_thread(), json.to_string());
        std::thread::spawn(move || {
            let done = custom_panel(&["live", "set-json", &json]);
            let _ = qt.queue(move |me| match done {
                Ok(text) => me.say(&text, false),
                Err(e) => me.say(&e, true),
            });
        });
    }

    fn read_live(self: Pin<&mut Self>) {
        let qt = self.qt_thread();
        std::thread::spawn(move || {
            let now = custom_panel(&["live", "current"]);
            let _ = qt.queue(move |mut me| match now {
                Ok(v) => me.as_mut().set_live(QString::from(&v)),
                Err(e) => me.say(&e, true),
            });
        });
    }

    fn words(&self) -> QString {
        QString::from(&serde_json::to_string(&settings::Words::now()).expect("plain data"))
    }

    fn system_name(&self) -> QString {
        QString::from(&settings::system_name(&std::fs::read_to_string("/etc/os-release").unwrap_or_default()))
    }

    fn job(&self) -> QString {
        QString::from(JOB.get().map_or("{}", String::as_str))
    }

    fn use_words(mut self: Pin<&mut Self>) {
        self.as_mut().set_busy(true);
        self.as_mut().say("正在把文字畫進桌布…", false);
        let qt = self.qt_thread();
        std::thread::spawn(move || {
            let done = custom_panel(&["words", "sync"]);
            let now = custom_panel(&["wallpaper", "current"]);
            let _ = qt.queue(move |mut me| {
                if let Ok(v) = now {
                    me.as_mut().set_walls(QString::from(&v));
                }
                me.as_mut().set_busy(false);
                match done {
                    Ok(text) => me.say(&text, false),
                    Err(e) => me.say(&e, true),
                }
            });
        });
    }

    fn try_splash(mut self: Pin<&mut Self>, style: &QString, full: bool, words: &QString) {
        if self.trying {
            return;
        }
        let started = std::env::current_exe().and_then(|me| {
            let mut c = Command::new(me);
            c.arg("--try-splash").arg(style.to_string()).env("CUSTOM_PANEL_WORDS", words.to_string());
            if full {
                c.arg("full");
            }
            c.spawn()
        });
        match started {
            Ok(mut child) => {
                self.as_mut().set_trying(true);
                let qt = self.qt_thread();
                std::thread::spawn(move || {
                    let _ = child.wait();
                    let _ = qt.queue(|me| me.set_trying(false));
                });
            }
            Err(e) => self.say(&format!("無法播放：{e}"), true),
        }
    }
}
