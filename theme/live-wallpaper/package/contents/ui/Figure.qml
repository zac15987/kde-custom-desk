import QtQuick
// A number or a word that is read again when its panel is hit: digits run for a moment, the length stays
Text {
    property var panel
    property string say
    property real px: 20
    text: panel && panel.scramble > 0 ? [...say].map((h, i) => /[0-9]/.test(h) && i >= say.length * (1 - panel.scramble) ? "0123456789"[Math.floor(Math.random() * 10)] : h).join("") : say
    color: "white"; font { family: "Adwaita Mono"; bold: true; pixelSize: px }
}
