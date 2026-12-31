use cxx_qt_build::{CxxQtBuilder, QmlModule};

fn main() {
    // Emblem.qml, emblems.js, Splash*.qml and splash.js, scenes.js are symlinks into theme/: the previews run the real code
    let builder = CxxQtBuilder::new_qml_module(QmlModule::new("local.custompanel.config").qml_files([
        "src/qml/Main.qml",
        "src/qml/Emblem.qml",
        "src/qml/emblems.js",
        "src/qml/Player.qml",
        "src/qml/SplashPage.qml",
        "src/qml/SplashView.qml",
        "src/qml/SplashClock.qml",
        "src/qml/Lettering.qml",
        "src/qml/lettering.js",
        "src/qml/Poster.qml",
        "src/qml/Export.qml",
        "src/qml/WordsRow.qml",
        "src/qml/splash.js",
        "src/qml/scenes.js",
        "src/qml/WallpaperPage.qml",
        "src/qml/LivePage.qml",
    ]))
    .files(["src/backend.rs", "src/player.rs"])
    .qt_module("DBus")
    .cpp_file("src/login.cpp");
    // KAuth: how System Settings changes the login screen
    unsafe {
        builder.cc_builder(|cc| {
            for name in ["KAuth", "KAuthCore", "KCoreAddons"] {
                cc.include(format!("/usr/include/KF6/{name}"));
            }
        })
    }
    .build();
    println!("cargo::rustc-link-lib=KF6AuthCore");
    println!("cargo::rustc-link-lib=KF6CoreAddons");
}
