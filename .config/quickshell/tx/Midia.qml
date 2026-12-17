// Aba de mídia + visualizador (cava) no fundo. Arquivo separado: se o Mpris faltar, só esta aba falha.
// O cava lê o áudio do pulseaudio do Termux (apps do X); o áudio do Android não passa por ele.
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import QtQuick

Item {
  id: m
  property string fonte: ""
  property bool ativo: false              // o shell liga só com esta página à vista (o cava gasta CPU)
  property color cTexto: Tema.text
  property color cDestaque: Tema.destaque(Visual.accent)
  property color cMudo: Tema.muted
  property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null
  property var barras: []                 // 0-100 por barra
  property int nBarras: 24                // tem que ser igual a "bars" no ~/.config/cava/tx.conf
  property real opacidade: 0.28           // baixe se atrapalhar a leitura

  Process {
    running: m.ativo
    command: ["cava", "-p", Quickshell.env("HOME") + "/.config/cava/tx.conf"]
    stdout: SplitParser { onRead: function (l) { var p = l.split(";"); p.pop(); m.barras = p.map(Number) } }
  }
  Item {                                  // visualizador: atrás do texto, colado embaixo
    anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter
    width: m.nBarras * 26 - 6; height: m.height * 0.5
    Repeater {
      model: m.nBarras
      Rectangle { required property int index
        x: index * 26; width: 20; radius: 5; color: Qt.alpha(m.cDestaque, m.opacidade)
        height: Math.max(4, (m.barras[index] || 0) / 100 * parent.height); y: parent.height - height }
    }
  }
  Column {
    anchors.centerIn: parent; spacing: 14
    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "\uf001"
      font.family: fonte; font.pixelSize: Visual.fs(48); color: cDestaque }
    Text { anchors.horizontalCenter: parent.horizontalCenter; font.family: fonte
      font.pixelSize: Visual.fs(24); font.bold: true; color: cTexto
      text: player ? player.trackTitle : "nada tocando" }
    Text { anchors.horizontalCenter: parent.horizontalCenter; font.family: fonte
      font.pixelSize: Visual.fs(18); color: cMudo; text: player ? player.trackArtist : "" }
    Row {
      anchors.horizontalCenter: parent.horizontalCenter; spacing: 24; visible: player !== null
      Repeater {
        model: [ { g: "\uf048", a: 0 }, { g: player && player.isPlaying ? "\uf04c" : "\uf04b", a: 1 }, { g: "\uf051", a: 2 } ]
        Text { required property var modelData
          text: modelData.g; font.family: fonte; font.pixelSize: Visual.fs(36); color: cTexto
          MouseArea { anchors.fill: parent; anchors.margins: -14
            onClicked: modelData.a === 0 ? player.previous() : modelData.a === 1 ? player.togglePlaying() : player.next() } }
      }
    }
  }
}
