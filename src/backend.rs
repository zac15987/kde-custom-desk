//! The object the QML side talks to. Slow work (the `wd-panel` script) runs on a thread.
use crate::settings::{self, Settings};
use cxx_qt::{CxxQtType, Threading};
use cxx_qt_lib::QString;
use std::{path::PathBuf, pin::Pin, process::Command, sync::Mutex};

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
        /// "a", "b", "c", "off", or empty while unknown
        #[qproperty(QString, current)]
        #[qproperty(bool, busy)]
        #[qproperty(QString, message)]
        #[qproperty(bool, failed)]
        type Backend = super::BackendRust;

        #[qinvokable]
        fn load(self: Pin<&mut Backend>) -> QString;
        #[qinvokable]
        fn defaults(self: &Backend) -> QString;
        #[qinvokable]
        fn save(self: Pin<&mut Backend>, json: &QString);
        #[qinvokable]
        fn apply(self: Pin<&mut Backend>, theme: &QString);
    }

    impl cxx_qt::Threading for Backend {}
}

#[derive(Default)]
pub struct BackendRust {
    current: QString,
    busy: bool,
    message: QString,
    failed: bool,
    /// the config file could not be read: keep a copy before the first save replaces it
    unreadable: bool,
}

/// One script at a time, so a slow switch and a quick settings change cannot cross.
static TURN: Mutex<()> = Mutex::new(());

fn wd_panel(arg: &str) -> Result<String, String> {
    let _turn = TURN.lock().unwrap_or_else(|e| e.into_inner());
    let local = settings::home().join(".local/bin/wd-panel");
    let program = if local.exists() { local } else { PathBuf::from("wd-panel") };
    let out = Command::new(&program).arg(arg).output().map_err(|e| format!("無法執行 {}：{e}", program.display()))?;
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

    /// Asks the script which theme is on, without blocking the window.
    fn refresh(self: Pin<&mut Self>) {
        let qt = self.qt_thread();
        std::thread::spawn(move || {
            let now = wd_panel("current");
            let _ = qt.queue(move |mut me| match now {
                Ok(v) => me.set_current(QString::from(&v)),
                Err(e) => me.as_mut().say(&e, true),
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
            let done = wd_panel("sync");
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
            let done = wd_panel(&theme);
            let now = wd_panel("current");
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
}
