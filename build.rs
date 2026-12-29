use cxx_qt_build::{CxxQtBuilder, QmlModule};

fn main() {
    // Emblem.qml and emblems.js are symlinks into theme/plasmoid: the preview runs the panel's own code
    CxxQtBuilder::new_qml_module(QmlModule::new("local.custompanel.config").qml_files([
        "src/qml/Main.qml",
        "src/qml/Emblem.qml",
        "src/qml/emblems.js",
    ]))
    .file("src/backend.rs")
    .build();
}
