use cxx_qt_build::{CxxQtBuilder, QmlModule};

fn main() {
    // Emblem.qml, emblems.js, Splash*.qml and splash.js are symlinks into theme/: the previews run the real code
    CxxQtBuilder::new_qml_module(QmlModule::new("local.custompanel.config").qml_files([
        "src/qml/Main.qml",
        "src/qml/Emblem.qml",
        "src/qml/emblems.js",
        "src/qml/Player.qml",
        "src/qml/SplashPage.qml",
        "src/qml/SplashView.qml",
        "src/qml/SplashClock.qml",
        "src/qml/splash.js",
    ]))
    .files(["src/backend.rs", "src/player.rs"])
    .build();
}
