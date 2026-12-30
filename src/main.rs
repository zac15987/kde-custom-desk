mod backend;
mod player;
mod settings;
mod sound;

unsafe extern "C" {
    /// login.cpp
    fn custom_panel_save_login(config: *const std::ffi::c_char, image: *const std::ffi::c_char) -> std::ffi::c_int;
}

use cxx_qt_lib::{QGuiApplication, QQmlApplicationEngine, QQuickStyle, QString, QUrl};
use cxx_qt_lib_extras::QApplication;

const QML: &str = "qrc:/qt/qml/local/custompanel/config/src/qml/";

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    if let Some(options) = player::options(&args) {
        return play(options);
    }
    if let [flag, image] = args.as_slice()
        && flag == "--save-login"
    {
        // used by `custom-panel wallpaper`: the new plasmalogin.conf comes in on stdin
        let config = std::io::read_to_string(std::io::stdin()).unwrap_or_default();
        let (Ok(config), Ok(image)) = (std::ffi::CString::new(config), std::ffi::CString::new(image.as_str())) else { std::process::exit(2) };
        std::process::exit(unsafe { custom_panel_save_login(config.as_ptr(), image.as_ptr()) });
    }
    if !args.is_empty() {
        eprintln!("custom-panel-config [--splash | --try-splash sequence|network|target|daylight|boot|reactor [full] | --save-login <image> <plasmalogin.conf]");
        std::process::exit(2);
    }
    let mut app = QApplication::new();
    QGuiApplication::set_desktop_file_name(&QString::from("local.custompanel.config"));
    if std::env::var_os("QT_QUICK_CONTROLS_STYLE").is_none() {
        QQuickStyle::set_style(&QString::from("org.kde.desktop"));
    }
    let mut engine = QQmlApplicationEngine::new();
    if let Some(engine) = engine.as_mut() {
        engine.load(&QUrl::from(&format!("{QML}Main.qml")));
    }
    if let Some(app) = app.as_mut() {
        app.exec();
    }
}

fn play(options: player::Options) {
    player::start(options);
    let mut app = QGuiApplication::new();
    QGuiApplication::set_desktop_file_name(&QString::from("local.custompanel.config"));
    let mut engine = QQmlApplicationEngine::new();
    if let Some(engine) = engine.as_mut() {
        // nothing to show means nothing would ever quit either
        engine.on_object_creation_failed(|_, _| std::process::exit(1)).release();
    }
    if let Some(engine) = engine.as_mut() {
        engine.load(&QUrl::from(&format!("{QML}Player.qml")));
    }
    if let Some(app) = app.as_mut() {
        app.exec();
    }
    // the desktop is free from here on, only the last notes are left
    drop(engine);
    drop(app);
    player::finish();
}
