pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
  id: b
  property string pos: "topo"
  property int alt: 56
  property int ico: 22
  Process {
    running: true
    command: ["cat", Quickshell.env("HOME") + "/.config/tx/barra.json"]
    stdout: StdioCollector { onStreamFinished: b.carregar(text) }
  }
  function carregar(t) { try { var j = JSON.parse(t); pos = j.pos; alt = j.alt; ico = j.ico } catch (e) { } }
}
