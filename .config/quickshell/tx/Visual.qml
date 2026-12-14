pragma Singleton
// Ajustes visuais. Os valores abaixo são só o padrão: o que vale é ~/.config/tx/visual (chave=valor),
// escrito pelo "tx-visual set". O nome de cada propriedade é a própria chave do arquivo.
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
  id: v
  // barra
  property string pos: "topo"        // topo | base
  property int alt: 56
  property int ico: 22
  property int cutout: 120           // espaço reservado no meio para o recorte da câmera
  property int margem: 8
  property string forma: "pilula"    // pilula | medio | reto
  property int borda: 0
  property string menu: "\uf1b0"     // glifo do botão de apps
  property string ws: "pilula"       // pilula | pontos | linhas | numeros | glifos
  property int wsn: 4
  property string wscor: "pine"
  property string relogio: "24h"     // 24h | 12h | seg
  property int clima: 1
  property int bat: 1                // 1 = ícone + %, 0 = só o ícone
  // aparência geral
  property string accent: "rose"     // rose | pine | iris | foam | gold | love
  property int opac: 88              // opacidade da barra e dos painéis (%)
  property int term_opac: 88         // opacidade do fundo do foot (terminal)
  property int praio: 24             // cantos dos painéis
  property int anim: 160             // duração da animação dos painéis (ms), 0 = sem
  property string trans: "expandir"  // transição de tema: expandir | nenhuma
  // compositor (picom) e janelas do i3 (o tx-visual gera os arquivos)
  property int c_anim: 1
  property string c_open: "slide-in"
  property string c_odir: "up"
  property string c_close: "slide-out"
  property string c_cdir: "down"
  property int c_dopen: 120
  property int c_dclose: 100
  property int c_move: 0
  property int c_raio: 0
  property int c_sombra: 0
  property int c_fade: 0
  property int c_inativa: 100
  property int c_dim: 0
  property int i3_borda: 3
  property int i3_gaps: 4
  property int i3_ext: 0

  Process {
    id: leitor
    running: true
    command: ["cat", Quickshell.env("HOME") + "/.config/tx/visual"]
    stdout: StdioCollector { onStreamFinished: v.carregar(text) }
  }
  function recarregar() { leitor.running = true }
  function carregar(t) {
    t.split("\n").forEach(function (l) {
      var i = l.indexOf("="); if (i < 1) return
      var k = l.slice(0, i), x = l.slice(i + 1)
      if (typeof v[k] === "number") v[k] = Number(x)
      else if (typeof v[k] === "string") v[k] = x
    })
  }
  // muda na hora e grava (chaves c_* também reiniciam o picom)
  function definir(k, x) {
    v[k] = typeof v[k] === "number" ? Number(x) : String(x)
    Quickshell.execDetached(["tx-visual", "set", k, String(x)])
  }
}
