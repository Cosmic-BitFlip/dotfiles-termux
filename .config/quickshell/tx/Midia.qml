// Aba de mídia (arquivo separado: se o módulo Mpris faltar, só esta aba falha)
import Quickshell.Services.Mpris
import QtQuick

Item {
  property string fonte: ""
  property color cTexto: Tema.text
  property color cDestaque: Tema.rose
  property color cMudo: Tema.muted
  property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null

  Column {
    anchors.centerIn: parent; spacing: 14
    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "\uf001"
      font.family: fonte; font.pixelSize: 48; color: cDestaque }
    Text { anchors.horizontalCenter: parent.horizontalCenter; font.family: fonte
      font.pixelSize: 24; font.bold: true; color: cTexto
      text: player ? player.trackTitle : "nada tocando" }
    Text { anchors.horizontalCenter: parent.horizontalCenter; font.family: fonte
      font.pixelSize: 18; color: cMudo; text: player ? player.trackArtist : "" }
    Row {
      anchors.horizontalCenter: parent.horizontalCenter; spacing: 24; visible: player !== null
      Repeater {
        model: [ { g: "\uf048", a: 0 }, { g: player && player.isPlaying ? "\uf04c" : "\uf04b", a: 1 }, { g: "\uf051", a: 2 } ]
        Text { required property var modelData
          text: modelData.g; font.family: fonte; font.pixelSize: 36; color: cTexto
          MouseArea { anchors.fill: parent; anchors.margins: -14
            onClicked: modelData.a === 0 ? player.previous() : modelData.a === 1 ? player.togglePlaying() : player.next() } }
      }
    }
  }
}
