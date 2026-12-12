pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
  id: t
  property string nome: ""
  property color base: "#191724"
  property color mantle: "#1f1d2e"
  property color overlay: "#26233a"
  property color muted: "#6e6a86"
  property color subtle: "#908caa"
  property color text: "#e0def4"
  property color rose: "#ebbcba"
  property color pine: "#31748f"
  property color foam: "#9ccfd8"
  property color love: "#eb6f92"
  property color iris: "#c4a7e7"
  property color gold: "#f6c177"
  property color fundo: "#e0" + String(base).slice(1)

  // cor de destaque escolhida em Aparência (nome -> cor)
  function destaque(n) { return n === "pine" ? pine : n === "iris" ? iris : n === "foam" ? foam : n === "gold" ? gold : n === "love" ? love : rose }

  Process {
    id: leitor
    running: true
    command: ["cat", Quickshell.env("HOME") + "/.cache/tx/tema.json"]
    stdout: StdioCollector { onStreamFinished: t.carregar(text) }
  }
  function recarregar() { leitor.running = true }
  function carregar(txt) {
    try {
      var j = JSON.parse(txt)
      nome = j.nome; base = j.base; mantle = j.mantle; overlay = j.overlay; muted = j.muted
      subtle = j.subtle; text = j.text; rose = j.rose; pine = j.pine; foam = j.foam
      love = j.love; iris = j.iris; gold = j.gold
    } catch (e) { }
  }
}
