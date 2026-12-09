// tx-home: barra + painel (Quickshell no i3/X11). Dados e ações vêm do tx-ctl.
import Quickshell
import Quickshell.I3
import Quickshell.Io
import QtQuick
import QtQuick.Controls
import Qt.labs.folderlistmodel

ShellRoot {
PanelWindow {
  id: bar

  // ---------- ajustes (edite aqui) ----------
  property int    altura: BarraCfg.alt
  property int    ico: BarraCfg.ico
  property real   esc: ico / 22
  property string fonte: "JetBrainsMono Nerd Font"
  property color  cFundo: Tema.fundo   // base com transparência
  property color  cCartao: Tema.overlay
  property color  cTexto: Tema.text
  property color  cSub: Tema.subtle
  property color  cMudo: Tema.muted
  property color  cRose: Tema.rose      // destaque principal
  property color  cPine: Tema.pine      // destaque secundário
  property color  cFoam: Tema.foam
  property color  cLove: Tema.love
  // ordem das abas: mude a ordem dos blocos dentro do SwipeView
  // ------------------------------------------

  property bool   aberto: false
  property bool   appsAberto: false
  property string vista: "paginas"      // paginas | calendario | config
  property int    painelAltura: vista === "config" ? 520 : vista === "notif" ? 480 : 340
  property var    agora: new Date()
  property var    wth: dado(dClima.texto)
  property var    bt: dado(dBat.texto)
  property var    sy: dado(dSis.texto)
  property var    tg: dado(dTog.texto)
  property var    wf: dado(dWifi.texto)
  property bool   pausado: dPausa.texto.trim() === "true"
  property var    notifs: lerNotifs(dNot.texto)

  anchors { top: BarraCfg.pos !== "base"; bottom: BarraCfg.pos === "base"; left: true; right: true }
  implicitHeight: altura
  exclusiveZone: altura                 // o painel cobre as janelas, não empurra
  color: "transparent"

  function dado(t) { try { return JSON.parse(t) } catch (e) { return ({}) } }
  function lerNotifs(t) { try { return JSON.parse(t) } catch (e) { return [] } }
  function iconeBateria(p, s) {
    if (s === "CHARGING") return "\uf0e7"
    return p > 87 ? "\uf240" : p > 62 ? "\uf241" : p > 37 ? "\uf242" : p > 12 ? "\uf243" : "\uf244"
  }
  // abre/fecha o painel numa vista (e numa aba, se pag for dado)
  function mostrar(v, pag) {
    if (aberto && vista === v && (v !== "paginas" || pag === undefined || paginas.currentIndex === pag)) { aberto = false; return }
    vista = v
    if (pag !== undefined) paginas.currentIndex = pag
    aberto = true
  }
  function aplicarBarra(k, v) {
    Quickshell.execDetached(["sh", "-c", 'tx-barra set "$1" "$2"; sleep 0.3; pkill -x quickshell', "sh", k, v])
  }
  function posJanela(titulo, alturaJ) {
    var h = bar.screen ? bar.screen.height : 1640
    var y = BarraCfg.pos === "base" ? h - bar.altura - 8 - alturaJ : bar.altura + 8
    I3.dispatch('[title="^' + titulo + '$"] move position 8 px ' + y + ' px')
    Quickshell.execDetached(["tx-kbdfix", titulo, String(alturaJ)])
  }
  Timer { id: posP; interval: 150; onTriggered: bar.posJanela("tx-painel", 560) }
  Timer { id: posA; interval: 150; onTriggered: bar.posJanela("tx-apps", 700) }
  function aplicarWallpaper(arquivo, destino) {
    Quickshell.execDetached(["sh", "-c", 'mkdir -p "$HOME/.config/tx" && echo "$1" > "$HOME/.config/tx/wall-$2" && tx-ctl wallset', "sh", arquivo, destino])
  }

  // ---------- componentes reutilizáveis ----------
  component Txt: Text { color: bar.cTexto; font.family: bar.fonte; font.pixelSize: 18 }

  component Icone: Item {              // botão só com ícone
    property string glifo: ""
    property color cor: bar.cTexto
    property color fundo: "transparent"
    property int largura: 48
    property int alto: 44
    property int tamanho: 22
    signal toque()
    width: largura; height: alto
    Rectangle { anchors.fill: parent; anchors.margins: 3; radius: 16; color: parent.fundo }
    Txt { anchors.centerIn: parent; text: parent.glifo; color: parent.cor; font.pixelSize: parent.tamanho }
    MouseArea { anchors.fill: parent; onClicked: parent.toque() }
  }

  component Chip: Item {               // ícone + valor, na pílula da direita
    property string glifo: ""
    property string valor: ""
    property color cor: bar.cTexto
    signal toque()
    width: linha.width + 10; height: bar.altura - 12
    Row { id: linha; anchors.centerIn: parent; spacing: parent.glifo.length === 0 ? 0 : 5
      Txt { text: parent.parent.glifo; color: parent.parent.cor; font.pixelSize: bar.ico - 3 }
      Txt { text: parent.parent.valor; color: parent.parent.cor; font.pixelSize: bar.ico - 5 } }
    MouseArea { anchors.fill: parent; onClicked: parent.toque() }
  }

  component Barra: Slider {            // slider no estilo rose
    id: s
    implicitHeight: 40
    background: Rectangle {
      x: s.leftPadding; y: s.topPadding + s.availableHeight / 2 - height / 2
      width: s.availableWidth; height: 12; radius: 6; color: bar.cCartao
      Rectangle { width: s.visualPosition * parent.width; height: parent.height; radius: 6; color: bar.cRose }
    }
    handle: Rectangle {
      x: s.leftPadding + s.visualPosition * (s.availableWidth - width)
      y: s.topPadding + s.availableHeight / 2 - height / 2
      width: 30; height: 30; radius: 15; color: bar.cTexto
    }
  }

  component Dados: Item {              // roda um comando e guarda a saída em "texto"
    id: d
    property var comando: []
    property int cada: 10000
    property bool ativo: true
    property string texto: ""
    function atualizar() { proc.running = true }
    onAtivoChanged: if (ativo) atualizar()
    Process {
      id: proc
      command: d.comando
      running: true
      stdout: StdioCollector { onStreamFinished: d.texto = text }
    }
    Timer { interval: d.cada; running: d.ativo; repeat: true; onTriggered: d.atualizar() }
  }

  component Tira: ListView {           // tira de wallpapers de uma pasta
    id: tira
    property string pasta: ""          // pasta dentro de ~/.config
    property string destino: ""        // v ou h: ~/.config/tx/wall-<destino> guarda a escolha
    property int larg: 110
    property int alt: 190
    property string sel: ""
    Process { running: true; command: ["sh", "-c", 'cat "$HOME/.config/tx/wall-' + tira.destino + '" 2>/dev/null']
      stdout: StdioCollector { onStreamFinished: tira.sel = text.trim() } }
    height: alt; orientation: ListView.Horizontal; spacing: 10; clip: true
    model: FolderListModel {
      folder: "file://" + Quickshell.env("HOME") + "/.config/" + tira.pasta
      nameFilters: ["*.jpg", "*.jpeg", "*.png"]; showDirs: false
    }
    delegate: Rectangle {
      required property url fileUrl
      required property string filePath
      width: tira.larg; height: tira.alt; radius: 14; color: bar.cCartao
      border.width: 3; border.color: tira.sel === filePath ? bar.cRose : bar.cCartao
      Image { anchors.fill: parent; anchors.margins: 2; source: parent.fileUrl; asynchronous: true
        fillMode: Image.PreserveAspectCrop; sourceSize.width: tira.larg * 2; sourceSize.height: tira.alt * 2 }
      MouseArea { anchors.fill: parent; onClicked: { tira.sel = parent.filePath; bar.aplicarWallpaper(parent.filePath, tira.destino) } }
    }
  }

  // ---------- dados (só consulta o que está visível) ----------
  Timer { interval: 10000; running: true; repeat: true; onTriggered: bar.agora = new Date() }
  Dados { id: dBat;   comando: ["tx-ctl", "bat"];     cada: 60000 }
  Dados { id: dClima; comando: ["tx-ctl", "weather"]; cada: 1200000 }
  Dados { id: dSis;   comando: ["tx-ctl", "sys"];     cada: 5000; ativo: bar.aberto }
  Dados { id: dVol;   comando: ["tx-ctl", "vol"];     cada: 4000; ativo: bar.aberto }
  Dados { id: dBri;   comando: ["tx-ctl", "bri"];     cada: 4000; ativo: bar.aberto }
  Dados { id: dTog;   comando: ["tx-ctl", "toggles"]; cada: 4000; ativo: bar.aberto }
  Dados { id: dGpu;   comando: ["tx-gpu", "show"];    cada: 600000; ativo: bar.aberto && cfg.sub === "sessao" }
  Timer { id: rGpu; interval: 500; onTriggered: dGpu.atualizar() }
  Timer { id: refresca; interval: 1000; onTriggered: dTog.atualizar() }
  Dados { id: dWifi;  comando: ["tx-ctl", "wifi"];    cada: 15000; ativo: bar.aberto }
  Dados { id: dPausa; comando: ["dunstctl", "is-paused"]; cada: 10000 }
  Dados { id: dNot;   comando: ["tx-notifs"];   cada: 3000; ativo: bar.aberto && bar.vista === "notif" }
  Timer { id: refresca2; interval: 800; onTriggered: { dPausa.atualizar(); dNot.atualizar() } }

  // ---------- barra ----------
  MouseArea { width: parent.width; height: bar.altura; onClicked: bar.mostrar("paginas") }

  Rectangle {                          // pílula da esquerda
    x: 8; y: (bar.altura - height) / 2; height: bar.altura - 12; radius: height / 2; color: bar.cFundo; width: esq.width + 16
    Row { id: esq; anchors.centerIn: parent; spacing: 2
      Icone { alto: bar.altura - 12; glifo: "\uf1b0"; cor: bar.cRose; tamanho: bar.ico + 4; largura: Math.round(52 * bar.esc)
        onToque: { bar.aberto = false; bar.appsAberto = !bar.appsAberto } }
      Repeater {
        model: 4
        Item { required property int index
          property bool ativo: I3.focusedWorkspace && I3.focusedWorkspace.number === index + 1
          width: 38; height: bar.altura - 12
          Rectangle { anchors.centerIn: parent; height: 14; radius: 7
            width: parent.ativo ? 30 : 14; color: parent.ativo ? bar.cPine : bar.cMudo }
          MouseArea { anchors.fill: parent; onClicked: I3.dispatch("workspace number " + (parent.index + 1)) } }
      }
      Item { width: 10; height: bar.altura - 12 }   // folga: o teclado fica longe dos pontos
      Icone { alto: bar.altura - 12; tamanho: bar.ico; glifo: "\uf11c"; largura: Math.round(60 * bar.esc); fundo: bar.cCartao
        onToque: Quickshell.execDetached(["tx-ctl", "kbd"]) }
    }
  }

  Rectangle {                          // pílula da direita
    anchors.right: parent.right; anchors.rightMargin: 8
    y: (bar.altura - height) / 2; height: bar.altura - 12; radius: height / 2; color: bar.cFundo; width: dir.width + 12
    Row { id: dir; anchors.centerIn: parent
      Icone { alto: bar.altura - 12; tamanho: bar.ico; glifo: "\uf24d"; largura: Math.round(42 * bar.esc); onToque: { if (!janelaPainel.visible) Quickshell.execDetached(["i3-msg", "-q", "mark tx_alvo"]); bar.mostrar("janela") } }
      Icone { alto: bar.altura - 12; tamanho: bar.ico; glifo: bar.pausado ? "\uf1f6" : "\uf0f3"; largura: Math.round(42 * bar.esc); cor: bar.pausado ? bar.cLove : bar.cTexto; onToque: bar.mostrar("notif") }
      Chip { glifo: "\uf0c2"; valor: (bar.wth.t || "?").replace("+", "").replace("C", ""); cor: bar.cFoam; onToque: bar.mostrar("paginas", 0) }
      Chip { glifo: bar.iconeBateria(bar.bt.p, bar.bt.s); valor: (bar.bt.p || 0) + "%"
        cor: bar.bt.s === "CHARGING" ? bar.cFoam : (bar.bt.p <= 20 ? bar.cLove : bar.cTexto)
        onToque: bar.mostrar("paginas", 2) }
      Chip { glifo: ""; valor: Qt.formatTime(bar.agora, "HH:mm"); onToque: bar.mostrar("calendario") }
    }
  }

}

  FloatingWindow {                     // painel: janela própria, o dock da barra não cresce
    id: janelaPainel
    title: "tx-painel"
    onVisibleChanged: if (visible) posP.restart()
    visible: bar.aberto || cx.opacity > 0
    implicitWidth: 704; implicitHeight: 560
    color: "transparent"
    mask: Region { item: cx }
  // ---------- painel ----------
  Rectangle {
    id: cx
    width: parent.width; height: bar.painelAltura - 6; y: BarraCfg.pos === "base" ? parent.height - height + (bar.aberto ? 0 : 24) : (bar.aberto ? 0 : -24); opacity: bar.aberto ? 1 : 0
    Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    Behavior on opacity { NumberAnimation { duration: 160 } }
    radius: 24; color: bar.cFundo; border.width: 2; border.color: bar.cCartao; clip: true

    // --- abas deslizáveis ---
    SwipeView {
      id: paginas
      visible: bar.vista === "paginas"
      anchors.fill: parent; anchors.bottomMargin: 28

      // 0: clima, hora e data
      Item {
        Column { anchors.centerIn: parent; spacing: 6
          Txt { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatTime(bar.agora, "HH:mm")
            font.pixelSize: 64; font.bold: true; color: bar.cRose }
          Txt { anchors.horizontalCenter: parent.horizontalCenter; color: bar.cSub
            text: Qt.locale("pt_BR").toString(bar.agora, "dddd, d 'de' MMMM") }
          Item { width: 1; height: 14 }
          Txt { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 30; color: bar.cFoam
            text: "\uf0c2  " + (bar.wth.t || "?") + "  " + (bar.wth.c || "") }
          Txt { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 15; color: bar.cSub
            text: "\uf2c9 " + (bar.wth.f || "?") + "   \uf72e " + (bar.wth.w || "?") + "   \uf043 " + (bar.wth.h || "?") }
        }
      }

      // 1: mídia
      Item {
        Loader { id: midia; anchors.fill: parent; source: "Midia.qml"
          onLoaded: { item.fonte = bar.fonte; item.cTexto = bar.cTexto; item.cDestaque = bar.cRose; item.cMudo = bar.cMudo } }
        Txt { anchors.centerIn: parent; visible: midia.status !== Loader.Ready; color: bar.cMudo
          text: "\uf001  mídia indisponível" }
      }

      // 2: recursos
      Item {
        Row { anchors.centerIn: parent; spacing: 36
          Repeater {
            model: [ { g: bar.iconeBateria(bar.bt.p, bar.bt.s), n: (bar.bt.p || 0) + "%", t: "bateria", c: bar.cFoam },
                     { g: "\uf2db", n: (bar.sy.ramp || 0) + "%", t: bar.sy.ram || "", c: bar.cRose },
                     { g: "\uf0a0", n: (bar.sy.diskp || 0) + "%", t: bar.sy.disk || "", c: bar.cPine } ]
            Column { required property var modelData; spacing: 4
              Txt { anchors.horizontalCenter: parent.horizontalCenter; text: parent.modelData.g
                font.pixelSize: 28; color: parent.modelData.c }
              Txt { anchors.horizontalCenter: parent.horizontalCenter; text: parent.modelData.n
                font.pixelSize: 44; font.bold: true; color: parent.modelData.c }
              Txt { anchors.horizontalCenter: parent.horizontalCenter; text: parent.modelData.t
                font.pixelSize: 13; color: bar.cSub }
            }
          }
        }
      }

      // 3: ferramentas
      Item {
        Column { anchors.centerIn: parent; spacing: 14
          Row { spacing: 14
            Txt { text: "\uf028"; color: bar.cRose; font.pixelSize: 26; width: 36; anchors.verticalCenter: parent.verticalCenter }
            Barra { width: 560; from: 0; to: 100; value: Number(dVol.texto) || 50
              onPressedChanged: if (!pressed) Quickshell.execDetached(["tx-ctl", "vol", String(Math.round(value))]) } }
          Row { spacing: 14
            Txt { text: "\uf185"; color: bar.cRose; font.pixelSize: 26; width: 36; anchors.verticalCenter: parent.verticalCenter }
            Barra { width: 560; from: 20; to: 100; value: Number(dBri.texto) || 60
              onPressedChanged: if (!pressed) Quickshell.execDetached(["tx-ctl", "bri", String(Math.round(value))]) } }
          Rectangle { width: 610; height: 56; radius: 18; color: bar.cCartao
            Txt { x: 18; width: parent.width - 36; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; font.pixelSize: 17
              color: bar.wf.on === 1 ? bar.cFoam : bar.cMudo
              text: bar.wf.on === 1 ? "\uf1eb  " + bar.wf.s + "   " + bar.wf.r + " dBm   " + bar.wf.v + " Mb/s   " + (bar.wf.f > 5000 ? "5G" : "2.4G") : "\uf1eb  sem Wi-Fi" }
            MouseArea { anchors.fill: parent
              onClicked: { Quickshell.execDetached(["sh", "-c", "timeout -s KILL 10 am start -a android.settings.panel.action.INTERNET_CONNECTIVITY </dev/null >/dev/null 2>&1"]); bar.aberto = false } } }
          Row { spacing: 6
            Icone { glifo: "\uf0eb"; largura: 128; alto: 84; tamanho: 32; fundo: bar.tg.torch === 1 ? bar.cPine : bar.cCartao
              onToque: { Quickshell.execDetached(["setsid", "-f", "sh", "-c", "exec tx-ctl torch </dev/null >/dev/null 2>&1"]); refresca.restart() } }
            Icone { glifo: "\uf25a"; largura: 128; alto: 84; tamanho: 32; fundo: bar.tg.pad === 1 ? bar.cPine : bar.cCartao
              onToque: { Quickshell.execDetached(["setsid", "-f", "sh", "-c", "exec tx-ctl touchmode </dev/null >/dev/null 2>&1"]); refresca.restart() } }
            Icone { glifo: "\uf0f3"; largura: 128; alto: 84; tamanho: 32; fundo: bar.tg.dnd === 1 ? bar.cPine : bar.cCartao
              onToque: { Quickshell.execDetached(["setsid", "-f", "sh", "-c", "exec tx-ctl dnd </dev/null >/dev/null 2>&1"]); refresca.restart() } }
            Icone { glifo: "\uf120"; largura: 128; alto: 84; tamanho: 32; fundo: bar.cCartao
              onToque: { Quickshell.execDetached(["setsid", "-f", "st", "-f", "JetBrainsMono Nerd Font:pixelsize=10:antialias=true:autohint=true"]); bar.aberto = false } }
            Icone { glifo: "\uf013"; largura: 128; alto: 84; tamanho: 32; fundo: bar.cCartao
              onToque: bar.vista = "config" }
          }
        }
      }
    }

    PageIndicator {
      visible: bar.vista === "paginas"
      count: paginas.count; currentIndex: paginas.currentIndex
      anchors.bottom: parent.bottom; anchors.bottomMargin: 6; anchors.horizontalCenter: parent.horizontalCenter
      delegate: Rectangle { required property int index
        implicitWidth: 10; implicitHeight: 10; radius: 5
        color: index === paginas.currentIndex ? bar.cRose : bar.cMudo }
    }

    // --- janela em foco ---
    Item {
      visible: bar.vista === "janela"
      anchors.fill: parent; anchors.margins: 14
      Column { anchors.centerIn: parent; spacing: 10
        Row { spacing: 8
          Repeater {
            model: [ { g: "\uf009", c: "layout default" }, { g: "\uf24d", c: "layout tabbed" }, { g: "\uf0c9", c: "layout stacking" },
                     { g: "\uf2d2", c: "floating toggle" }, { g: "\uf065", c: "fullscreen toggle" } ]
            Icone { required property var modelData; glifo: modelData.g; largura: 128; alto: 64; tamanho: 26; fundo: bar.cCartao
              onToque: Quickshell.execDetached(["i3-msg", "-q", "[con_mark=tx_alvo] " + modelData.c]) }
          }
        }
        Row { spacing: 8
          Txt { text: "\uf061  enviar para"; color: bar.cSub; width: 190; anchors.verticalCenter: parent.verticalCenter }
          Repeater {
            model: 4
            Icone { required property int index; glifo: String(index + 1); largura: 110; alto: 64; tamanho: 26; fundo: bar.cCartao
              onToque: Quickshell.execDetached(["i3-msg", "-q", "[con_mark=tx_alvo] move container to workspace number " + (index + 1)]) }
          }
        }
        Icone { glifo: "\uf00d  fechar janela"; largura: 676; alto: 64; tamanho: 22; cor: bar.cLove; fundo: Qt.alpha(bar.cLove, 0.2)
          onToque: { Quickshell.execDetached(["i3-msg", "-q", "[con_mark=tx_alvo] kill"]); bar.aberto = false } }
      }
    }

    // --- notificações (sino) ---
    Item {
      visible: bar.vista === "notif"
      anchors.fill: parent; anchors.margins: 14
      Row { id: nTopo; spacing: 8
        Txt { text: "\uf0f3  notificações"; color: bar.cRose; width: 340; anchors.verticalCenter: parent.verticalCenter }
        Icone { glifo: bar.pausado ? "\uf1f6" : "\uf0f3"; largura: 150; alto: 52; tamanho: 24; cor: bar.pausado ? bar.cLove : bar.cTexto; fundo: bar.cCartao
          onToque: { Quickshell.execDetached(["dunstctl", "set-paused", "toggle"]); refresca2.restart() } }
        Icone { glifo: "\uf1f8"; largura: 150; alto: 52; tamanho: 24; fundo: bar.cCartao
          onToque: { Quickshell.execDetached(["sh", "-c", "date +%T >>$HOME/.cache/tx/limpar.log; echo dbus=$DBUS_SESSION_BUS_ADDRESS >>$HOME/.cache/tx/limpar.log; dbus-send --session --print-reply --dest=org.freedesktop.Notifications /org/freedesktop/Notifications org.dunstproject.cmd0.NotificationClearHistory >>$HOME/.cache/tx/limpar.log 2>&1; echo rc=$? >>$HOME/.cache/tx/limpar.log; echo bytes0=$(tx-notifs | wc -c) >>$HOME/.cache/tx/limpar.log; sleep 4; echo bytes4=$(tx-notifs | wc -c) >>$HOME/.cache/tx/limpar.log"]); dNot.texto = "[]"; refresca2.restart() } }
      }
      ListView {
        anchors.top: nTopo.bottom; anchors.topMargin: 10; anchors.bottom: parent.bottom
        width: parent.width; clip: true; spacing: 8
        model: bar.notifs.slice(0, 20)
        delegate: Rectangle { required property var modelData
          width: ListView.view.width; height: col.height + 20; radius: 16; color: bar.cCartao
          Column { id: col; x: 12; y: 10; width: parent.width - 24; spacing: 2
            Txt { text: modelData.a; font.pixelSize: 13; color: bar.cSub }
            Txt { text: modelData.s; font.bold: true; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight }
            Txt { text: modelData.b; font.pixelSize: 16; color: bar.cSub; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight }
          }
        }
      }
      Txt { anchors.centerIn: parent; visible: bar.notifs.length === 0; color: bar.cMudo; text: "\uf0f3  nenhuma notificação" }
    }

    // --- calendário (abre ao tocar na hora) ---
    Item {
      id: cal
      visible: bar.vista === "calendario"
      anchors.fill: parent; anchors.margins: 14
      property int mes: 0              // 0 = mês atual
      property var ref: new Date(bar.agora.getFullYear(), bar.agora.getMonth() + mes, 1)
      property int primeiro: ref.getDay()
      property int dias: new Date(ref.getFullYear(), ref.getMonth() + 1, 0).getDate()

      Row { id: cab; anchors.horizontalCenter: parent.horizontalCenter; spacing: 20; height: 44
        Icone { glifo: "\uf053"; cor: bar.cRose; onToque: cal.mes -= 1 }
        Txt { width: 300; horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter
          color: bar.cRose; font.bold: true; text: Qt.locale("pt_BR").toString(cal.ref, "MMMM yyyy") }
        Icone { glifo: "\uf054"; cor: bar.cRose; onToque: cal.mes += 1 }
      }
      Grid { anchors.top: cab.bottom; anchors.topMargin: 6; columns: 7
        Repeater { model: ["D", "S", "T", "Q", "Q", "S", "S"]
          Txt { required property string modelData; width: cal.width / 7; height: 28
            horizontalAlignment: Text.AlignHCenter; text: modelData; color: bar.cSub; font.pixelSize: 15 } }
        Repeater { model: 42
          Item { required property int index
            property int dia: index - cal.primeiro + 1
            width: cal.width / 7; height: 36
            Rectangle { anchors.centerIn: parent; width: 36; height: 32; radius: 10; color: bar.cPine
              visible: cal.mes === 0 && parent.dia === bar.agora.getDate() }
            Txt { anchors.centerIn: parent; font.pixelSize: 16
              visible: parent.dia >= 1 && parent.dia <= cal.dias; text: parent.dia } }
        }
      }
    }

    // --- configurações ---
    Item {
      id: cfg
      visible: bar.vista === "config"
      anchors.fill: parent; anchors.margins: 14
      property string sub: ""      // "" = menu | tiling | wall | sessao
      property string armado: ""   // botão perigoso esperando o segundo toque
      Timer { id: rearma; interval: 3000; onTriggered: cfg.armado = "" }
      Column { visible: cfg.sub === "barra"; anchors.top: cabCfg.bottom; anchors.topMargin: 12; width: parent.width; spacing: 10
        Txt { text: "posição (a barra reinicia ao tocar)"; color: bar.cSub; font.pixelSize: 16 }
        Row { spacing: 10
          Icone { glifo: "\uf077  topo"; largura: 333; alto: 64; tamanho: 22; fundo: BarraCfg.pos !== "base" ? bar.cPine : bar.cCartao; onToque: bar.aplicarBarra("pos", "topo") }
          Icone { glifo: "\uf078  base"; largura: 333; alto: 64; tamanho: 22; fundo: BarraCfg.pos === "base" ? bar.cPine : bar.cCartao; onToque: bar.aplicarBarra("pos", "base") } }
        Txt { text: "altura"; color: bar.cSub; font.pixelSize: 16 }
        Row { spacing: 10
          Repeater { model: [48, 56, 64]
            Icone { required property int modelData; glifo: String(modelData); largura: 218; alto: 56; tamanho: 22
              fundo: BarraCfg.alt === modelData ? bar.cPine : bar.cCartao; onToque: bar.aplicarBarra("alt", String(modelData)) } } }
        Txt { text: "ícones"; color: bar.cSub; font.pixelSize: 16 }
        Row { spacing: 10
          Repeater { model: [{ t: "pequeno", v: 18 }, { t: "médio", v: 22 }, { t: "grande", v: 26 }]
            Icone { required property var modelData; glifo: modelData.t; largura: 218; alto: 56; tamanho: 20
              fundo: BarraCfg.ico === modelData.v ? bar.cPine : bar.cCartao; onToque: bar.aplicarBarra("ico", String(modelData.v)) } } }
      }

      property string fam: ""
      property var tm: { try { return JSON.parse(dTemas.texto) } catch (e) { return ({ atual: "", familias: [] }) } }
      property var variantes: { var r = tm.familias.filter(function (x) { return x.f === fam }); return r.length ? r[0].v : [] }
      Dados { id: dTemas; comando: ["tx-tema", "list"]; cada: 60000; ativo: bar.aberto && bar.vista === "config" && cfg.sub === "tema" }
      Process { id: pTema; property string nome: ""; command: ["tx-tema", "set", nome]
        onExited: { Tema.recarregar(); dTemas.atualizar() } }
      ListView { visible: cfg.sub === "tema" && cfg.fam === ""
        anchors.top: cabCfg.bottom; anchors.topMargin: 10; anchors.bottom: parent.bottom
        width: parent.width; clip: true; spacing: 8
        model: cfg.tm.familias
        delegate: Rectangle { required property var modelData
          width: ListView.view.width; height: 56; radius: 16; color: bar.cCartao
          border.width: 3; border.color: cfg.tm.atual.indexOf(modelData.f + "/") === 0 ? bar.cRose : bar.cCartao
          Txt { x: 16; anchors.verticalCenter: parent.verticalCenter; text: modelData.f + "  \uf054  " + modelData.v.length }
          Row { anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; spacing: 6
            Repeater { model: modelData.v[0].c
              Rectangle { required property string modelData; width: 26; height: 26; radius: 13; color: modelData; border.width: 1; border.color: bar.cMudo } } }
          MouseArea { anchors.fill: parent; onClicked: cfg.fam = parent.modelData.f } } }
      ListView { visible: cfg.sub === "tema" && cfg.fam !== ""
        anchors.top: cabCfg.bottom; anchors.topMargin: 10; anchors.bottom: parent.bottom
        width: parent.width; clip: true; spacing: 8
        model: cfg.variantes
        delegate: Rectangle { required property var modelData
          width: ListView.view.width; height: 56; radius: 16; color: bar.cCartao
          border.width: 3; border.color: modelData.n === cfg.tm.atual ? bar.cRose : bar.cCartao
          Txt { x: 16; anchors.verticalCenter: parent.verticalCenter; text: modelData.l }
          Row { anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; spacing: 6
            Repeater { model: modelData.c
              Rectangle { required property string modelData; width: 26; height: 26; radius: 13; color: modelData; border.width: 1; border.color: bar.cMudo } } }
          MouseArea { anchors.fill: parent; onClicked: { pTema.nome = parent.modelData.n; pTema.running = true } } } }

      Row { id: cabCfg; spacing: 14; height: 44
        Icone { glifo: "\uf053"; cor: bar.cRose; onToque: { if (cfg.sub === "tema" && cfg.fam !== "") cfg.fam = ""; else if (cfg.sub !== "") cfg.sub = ""; else bar.vista = "paginas" } }
        Txt { text: "\uf013  " + (cfg.sub === "tiling" ? "Tiling" : cfg.sub === "wall" ? "Wallpaper" : cfg.sub === "sessao" ? "Sessão" : cfg.sub === "tema" ? (cfg.fam !== "" ? cfg.fam : "Tema") : cfg.sub === "barra" ? "Barra" : "Configurações")
              color: bar.cRose; font.bold: true; anchors.verticalCenter: parent.verticalCenter } }
      Grid { visible: cfg.sub === ""; anchors.top: cabCfg.bottom; anchors.topMargin: 16; columns: 2; spacing: 12
        Icone { glifo: "\uf009  Tiling"; largura: 332; alto: 90; tamanho: 24; fundo: bar.cCartao; onToque: cfg.sub = "tiling" }
        Icone { glifo: "\uf03e  Wallpaper"; largura: 332; alto: 90; tamanho: 24; fundo: bar.cCartao; onToque: { cfg.sub = "wall"; Quickshell.execDetached(["tx-ctl", "wallcache"]) } }
        Icone { glifo: "\uf011  Sessão"; largura: 332; alto: 90; tamanho: 24; fundo: bar.cCartao; onToque: cfg.sub = "sessao" }
        Icone { glifo: "\uf1fc  Tema"; largura: 332; alto: 90; tamanho: 24; fundo: bar.cCartao; onToque: cfg.sub = "tema" }
        Icone { glifo: "\uf0c9  Barra"; largura: 332; alto: 90; tamanho: 24; fundo: bar.cCartao; onToque: cfg.sub = "barra" }
      }
      Column { visible: cfg.sub === "tiling"; anchors.top: cabCfg.bottom; anchors.topMargin: 12; width: parent.width; spacing: 10
        Txt { text: "layout das janelas deste workspace"; color: bar.cSub; font.pixelSize: 16 }
        Grid { columns: 2; spacing: 10
          Repeater {
            model: [ { t: "\uf0db  lado a lado", c: "splith" }, { t: "\uf0c9  empilhado", c: "splitv" },
                     { t: "\uf24d  abas", c: "tabbed" }, { t: "\uf0e8  pilha", c: "stacking" } ]
            Icone { required property var modelData; glifo: modelData.t; largura: 333; alto: 64; tamanho: 22; fundo: bar.cCartao
              onToque: Quickshell.execDetached(["i3-msg", "-q", '[workspace="__focused__"] layout ' + modelData.c]) }
          }
        }
        Txt { text: "espaço entre janelas"; color: bar.cSub; font.pixelSize: 16 }
        Row { spacing: 10
          Repeater {
            model: [0, 4, 8, 14]
            Icone { required property int modelData; glifo: String(modelData); largura: 159; alto: 56; tamanho: 22; fundo: bar.cCartao
              onToque: Quickshell.execDetached(["i3-msg", "-q", "gaps inner all set " + modelData]) }
          }
        }
      }
      Column { visible: cfg.sub === "wall"; anchors.top: cabCfg.bottom; anchors.topMargin: 8; width: parent.width; spacing: 8
        Txt { text: "\uf10b  retrato"; color: bar.cSub; font.pixelSize: 16 }
        Tira { width: parent.width; pasta: "wallpapers-v"; destino: "v" }
        Txt { text: "\uf108  paisagem"; color: bar.cSub; font.pixelSize: 16 }
        Tira { width: parent.width; pasta: "wallpapers-h"; destino: "h"; larg: 190; alt: 110 }
      }
      Grid { visible: cfg.sub === "sessao"; anchors.top: cabCfg.bottom; anchors.topMargin: 12; columns: 2; spacing: 10
        Icone { glifo: "\uf120  abrir Termux"; largura: 333; alto: 72; tamanho: 22; fundo: bar.cCartao
          onToque: { bar.aberto = false
            Quickshell.execDetached(["sh", "-c", 'f=$(grep -lx "Name=Termux" "$PREFIX"/share/applications/*.desktop "$HOME"/.local/share/applications/*.desktop 2>/dev/null | head -1); e=$(grep -m1 "^Exec=" "$f" 2>/dev/null | cut -c6- | sed "s/ *%[a-zA-Z]//g"); if [ -n "$e" ]; then timeout --foreground -s KILL 20 sh -c "$e" </dev/null >/dev/null 2>&1; else timeout -s KILL 10 am start -n com.termux/.app.TermuxActivity </dev/null >/dev/null 2>&1; fi']) } }
        Icone { glifo: "\uf021  reiniciar barras"; largura: 333; alto: 72; tamanho: 22; fundo: bar.cCartao
          onToque: { bar.aberto = false; Quickshell.execDetached(["pkill", "-x", "quickshell"]) } }
        Icone { glifo: dGpu.texto.trim() === "off" ? "\uf2db  GPU: desligada" : "\uf2db  GPU: ligada"; largura: 333; alto: 72; tamanho: 22; fundo: bar.cCartao
          onToque: { Quickshell.execDetached(["tx-gpu", "toggle"]); rGpu.restart() } }
        Icone { glifo: "\uf021  recarregar i3"; largura: 333; alto: 72; tamanho: 22; fundo: bar.cCartao
          onToque: { bar.aberto = false; Quickshell.execDetached(["i3-msg", "-q", "reload"]) } }
        Icone { glifo: cfg.armado === "tudo" ? "\uf071  toque de novo" : "\uf01e  reiniciar tudo"; largura: 333; alto: 72; tamanho: 22
          cor: bar.cLove; fundo: cfg.armado === "tudo" ? Qt.alpha(bar.cLove, 0.4) : Qt.alpha(bar.cLove, 0.2)
          onToque: { if (cfg.armado === "tudo") { cfg.armado = ""; bar.aberto = false
              Quickshell.execDetached(["setsid", "-f", "sh", "-c", 'pkill -x quickshell; pkill -x dunst; pkill -x xcompmgr; i3-msg -q restart; sleep 1; exec tx-ctl boot </dev/null >/dev/null 2>&1'])
            } else { cfg.armado = "tudo"; rearma.restart() } } }
        Icone { glifo: cfg.armado === "fechar" ? "\uf071  toque de novo" : "\uf00d  fechar todas as janelas"; largura: 333; alto: 72; tamanho: 20
          cor: bar.cLove; fundo: cfg.armado === "fechar" ? Qt.alpha(bar.cLove, 0.4) : Qt.alpha(bar.cLove, 0.2)
          onToque: { if (cfg.armado === "fechar") { cfg.armado = ""; bar.aberto = false
              Quickshell.execDetached(["i3-msg", "-q", '[class="^(?!quickshell$|svkbd$).*$"] kill'])
            } else { cfg.armado = "fechar"; rearma.restart() } } }
      }
    }
  }
  }

  FloatingWindow {                     // menu de apps: janela própria, o i3 dá foco (busca com teclado)
    id: janelaApps
    title: "tx-apps"
    onVisibleChanged: if (visible) posA.restart()
    visible: bar.appsAberto
    implicitWidth: 704; implicitHeight: 700
    color: "transparent"
    Rectangle {
      anchors.fill: parent; radius: 24; color: bar.cFundo; border.width: 2; border.color: bar.cCartao
      Loader {
        id: apps
        anchors.fill: parent; anchors.margins: 12
        source: "Apps.qml"
        onLoaded: { item.fonte = bar.fonte; item.cTexto = bar.cTexto; item.cCartao = bar.cCartao
          item.cRose = bar.cRose; item.cPine = bar.cPine; item.cSub = bar.cSub }
        Binding { target: apps.item; property: "ativo"; value: janelaApps.visible; when: apps.item !== null }
        Connections { target: apps.item; function onLancou() { bar.appsAberto = false } }
      }
    }
  }
}
