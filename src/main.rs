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
    match args.as_slice() {
        // for `custom-panel words`
        [flag] if flag == "--words" => return println!("{}", serde_json::to_string(&settings::Words::now()).expect("plain data")),
        [flag, rest @ ..] if flag == "--wallpaper" && matches!(rest.len(), 2 | 4) && ["network", "target", "boot"].contains(&rest[0].as_str()) => std::process::exit(export(rest)),
        _ => {}
    }
    if !args.is_empty() {
        eprintln!("custom-panel-config [--splash | --try-splash sequence|network|target|daylight|boot|reactor [full] | --words | --wallpaper network|target|boot <file> | --save-login <image> <plasmalogin.conf]");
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

/// Draws a wallpaper with the words of the settings, without a window. <kind> <file> [<picture without words> <folder with the layers>]
fn export(args: &[String]) -> i32 {
    // SAFETY: nothing else runs yet
    unsafe {
        std::env::set_var("QT_QPA_PLATFORM", "offscreen");
        std::env::set_var("QT_QUICK_BACKEND", "software");
        for scaled in ["QT_SCALE_FACTOR", "QT_SCREEN_SCALE_FACTORS", "QT_FONT_DPI"] {
            std::env::remove_var(scaled);
        }
    }
    let url = |p: Option<&String>, end: &str| p.map(|p| format!("file://{p}{end}")).unwrap_or_default();
    backend::set_job(serde_json::json!({ "kind": args[0], "file": args[1], "base": url(args.get(2), ""), "art": url(args.get(3), "/") }).to_string());
    let mut app = QGuiApplication::new();
    let mut engine = QQmlApplicationEngine::new();
    if let Some(engine) = engine.as_mut() {
        engine.on_object_creation_failed(|_, _| std::process::exit(1)).release();
    }
    if let Some(engine) = engine.as_mut() {
        engine.load(&QUrl::from(&format!("{QML}Export.qml")));
    }
    app.as_mut().map_or(1, |app| app.exec())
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
