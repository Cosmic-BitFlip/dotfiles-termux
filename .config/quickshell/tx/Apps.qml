// Menu de apps em grade. Lê o cache do tx-ctl (~/.cache/tx/apps.all) e abre via "tx-ctl launch".
import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Controls

Item {
  id: raiz
  property string fonte: ""
  property color cTexto: Tema.text
  property color cCartao: Tema.overlay
  property color cRose: Tema.rose
  property color cPine: Tema.pine
  property color cSub: Tema.subtle
  property bool ativo: false          // o shell.qml liga quando o menu abre
  property var todos: []              // [{nome, cmd, icone}]
  property var recentes: []
  property string busca: ""
  property var lista: filtrar(todos, recentes, busca)
  signal lancou()

  function carregar(t) {
    var partes = t.split("\n===\n")
    todos = partes[0].split("\n").filter(function (l) { return l.length > 0 }).map(function (l) {
      var c = l.split("\t")
      return { nome: c[0], cmd: c[1], icone: c[2] || "" }
    })
    recentes = (partes[1] || "").split("\n").filter(function (l) { return l.length > 0 })
  }
  // recentes primeiro, depois ordem alfabética
  function filtrar(apps, rec, q) {
    q = q.toLowerCase()
    var r = apps.filter(function (a) { return a.nome.toLowerCase().indexOf(q) >= 0 })
    r.sort(function (a, b) {
      var ia = rec.indexOf(a.nome); var ib = rec.indexOf(b.nome)
      if (ia < 0) ia = 9999
      if (ib < 0) ib = 9999
      return ia - ib || a.nome.localeCompare(b.nome)
    })
    return r
  }

  onAtivoChanged: if (ativo) { campo.text = ""; ler.running = true; campo.forceActiveFocus() }
  Component.onCompleted: atualiza.running = true   // refaz o cache se instalou app novo

  Process { id: atualiza; command: ["sh", "-c", "tx-ctl apps >/dev/null 2>&1"]; onExited: ler.running = true }
  Process {
    id: ler
    command: ["sh", "-c", 'cat "$HOME/.cache/tx/apps.all" 2>/dev/null; echo; echo "==="; cat "$HOME/.cache/tx/recent" 2>/dev/null']
    stdout: StdioCollector { onStreamFinished: raiz.carregar(text) }
  }

  Rectangle {                          // busca
    id: caixa
    anchors.top: parent.top; width: parent.width; height: 52; radius: 16; color: raiz.cCartao
    Text { id: lupa; x: 16; anchors.verticalCenter: parent.verticalCenter; text: "\uf002"
      font.family: raiz.fonte; font.pixelSize: Visual.fs(20); color: raiz.cRose }
    TextField {
      id: campo
      anchors { left: lupa.right; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 10; rightMargin: 12 }
      placeholderText: "buscar app"; placeholderTextColor: raiz.cSub
      font.family: raiz.fonte; font.pixelSize: Visual.fs(18); color: raiz.cTexto
      background: Item {}
      onTextChanged: raiz.busca = text
    }
  }

  GridView {                           // grade de apps
    id: grade
    anchors { top: caixa.bottom; topMargin: 10; bottom: parent.bottom; left: parent.left; right: parent.right }
    cellWidth: width / 4; cellHeight: 116; clip: true
    model: raiz.lista
    delegate: Item {
      required property var modelData
      width: grade.cellWidth; height: grade.cellHeight
      Column { anchors.centerIn: parent; spacing: 6
        Item { width: 56; height: 56; anchors.horizontalCenter: parent.horizontalCenter
          Image { anchors.fill: parent; visible: modelData.icone !== ""; asynchronous: true
            source: modelData.icone !== "" ? "file://" + modelData.icone : ""
            sourceSize.width: 112; sourceSize.height: 112 }
          Rectangle { anchors.fill: parent; radius: 16; color: raiz.cCartao; visible: modelData.icone === ""
            Text { anchors.centerIn: parent; text: modelData.nome.charAt(0).toUpperCase()
              font.family: raiz.fonte; font.pixelSize: Visual.fs(26); color: raiz.cRose } }
        }
        Text { width: grade.cellWidth - 8; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
          text: modelData.nome; font.family: raiz.fonte; font.pixelSize: Visual.fs(13); color: raiz.cTexto }
      }
      MouseArea { anchors.fill: parent
        onClicked: { Quickshell.execDetached(["tx-ctl", "launch", modelData.nome, modelData.cmd]); raiz.lancou() } }
    }
  }
}
