import QtQuick
// Plasma's own splash screen: ksplashqml sets stage, and closes us when the desktop is ready
Rectangle {
    id: root
    property int stage
    color: "black"
    SplashClock { id: timeline; stage: root.stage }
    SplashView { anchors.fill: parent; clock: timeline; kind: "@KIND@" }
}
