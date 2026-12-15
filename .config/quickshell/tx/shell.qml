// tx-home: barra + painel (Quickshell no mango/Wayland). Dados e ações vêm do tx-ctl.
// Os painéis são layer-shell (PanelWindow); workspaces e janelas falam com o mango via mmsg.
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import QtQuick.Controls
import Qt.labs.folderlistmodel

ShellRoot {
PanelWindow {
  id: bar

  // ---------- ajustes (edite aqui) ----------
  property int    altura: Visual.alt
  property int    ico: Visual.ico
  property real   esc: ico / 22
  property string fonte: "JetBrainsMono Nerd Font"
  property color  cFundo: Qt.rgba(Tema.base.r, Tema.base.g, Tema.base.b, Visual.opac / 100)
  property color  cCartao: Tema.overlay
  property color  cTexto: Tema.text
  property color  cSub: Tema.subtle
  property color  cMudo: Tema.muted
  property color  cRose: Tema.destaque(Visual.accent)   // destaque principal (Aparência > cor de destaque)
  property color  cPine: Tema.pine      // destaque secundário
  property color  cWs: Tema.destaque(Visual.wscor)      // workspaces
  property color  cFoam: Tema.foam
  property color  cLove: Tema.love
  property string mmsg: (Quickshell.env("PREFIX") || "/data/data/com.termux/files/usr") + "/bin/mmsg"
  property string ctl: (Quickshell.env("HOME") || "/data/data/com.termux/files/home") + "/.local/bin/tx-ctl"
  // ------------------------------------------

  property bool   aberto: false
  // fechar o painel tambem fecha a busca (e esconde o teclado virtual)
  // modo seguro (tx-supervise, TX_SAFE=1): so a barra; paineis, menu de apps e cards ficam desligados
  readonly property bool seguro: Quickshell.env("TX_SAFE") === "1"
  onAbertoChanged: { if (seguro && aberto) aberto = false; if (!aberto && cfg.busca) cfg.busca = false }
  onAppsAbertoChanged: if (seguro && appsAberto) appsAberto = false
  onVisaoAbertaChanged: if (seguro && visaoAberta) visaoAberta = false
  property bool   appsAberto: false
  property bool   visaoAberta: false    // troca de apps em cards (gesto de 3 dedos para cima)
  property var    janelas: []           // [{id, title, app, icon, tag}] de "tx-ctl clients"
  property int    pgFerr: 0     // ordem das páginas do painel: mude aqui e a ordem dos blocos no SwipeView
  property int    pgClima: 1
  property int    pgMidia: 2
  property int    pgRec: 3
  property var    dirs: [{ t: "\uf062", v: "up" }, { t: "\uf063", v: "down" }, { t: "\uf060", v: "left" }, { t: "\uf061", v: "right" }]
  property string vista: "paginas"      // paginas | calendario | config | janela | notif
  property int    painelAltura: vista === "config" ? 520 : vista === "notif" ? 480 : (cfg.busca || cfg.sub === "wall") ? 560 : 340
  property var    agora: new Date()
  property var    wth: dado(dClima.texto)
  property var    bt: dado(dBat.texto)
  property var    sy: dado(dSis.texto)
  property var    tg: dado(dTog.texto)
  property var    wf: dado(dWifi.texto)
  property bool   pausado: false        // não perturbar (só em memória)
  property int    volPop: 0             // volume mostrado no popup
  property bool   volVisivel: false
  property var    tagsAtivos: []        // índices de tags visíveis (mango)
  property var    tagsOcupados: []      // índices de tags com janelas

  WlrLayershell.namespace: "tx-bar"
  WlrLayershell.layer: WlrLayer.Top
  anchors { top: Visual.pos !== "base"; bottom: Visual.pos === "base"; left: true; right: true }
  implicitHeight: altura
  exclusiveZone: altura                 // reserva o espaço da barra
  color: "transparent"
  focusable: false
  onWidthChanged: orient.restart()      // a tela girou: troca o wallpaper na hora

  // deslizar na barra, a partir do centro: workspace anterior/proximo (esquerda = proximo)
  DragHandler {
    target: null
    yAxis.enabled: false
    property real x0: 0
    onActiveChanged: {
      if (active) { x0 = centroid.scenePressPosition.x; return }
      var dx = centroid.scenePosition.x - x0
      if (x0 < bar.width * 0.25 || x0 > bar.width * 0.75 || Math.abs(dx) < 80) return
      Quickshell.execDetached([bar.ctl, "wsrel", dx < 0 ? "1" : "-1"])
    }
  }
  Process { id: pJan; command: [bar.ctl, "clients"]
    stdout: StdioCollector { onStreamFinished: { bar.janelas = bar.lerNotifs(text); bar.aberto = false; bar.appsAberto = false; bar.visaoAberta = true } } }

  function dado(t) { try { return JSON.parse(t) } catch (e) { return ({}) } }
  function lerNotifs(t) { try { return JSON.parse(t) } catch (e) { return [] } }
  function iconeBateria(p, s) {
    if (s === "CHARGING") return "\uf0e7"
    return p > 87 ? "\uf240" : p > 62 ? "\uf241" : p > 37 ? "\uf242" : p > 12 ? "\uf243" : "\uf244"
  }
  // lê "tx-ctl tags" (mmsg) e guarda as tags ativas/ocupadas
  function lerTags(t) {
    try {
      var j = JSON.parse(t)
      var lista = j.all_tags || j.tags || []
      var tags = []
      if (lista.length && lista[0].tags) tags = lista[0].tags
      else if (lista.length && lista[0].index !== undefined) tags = lista
      var a = [], o = []
      for (var i = 0; i < tags.length; i++) {
        if (tags[i].is_active || tags[i].active) a.push(tags[i].index)
        if ((tags[i].client_count || tags[i].clients || 0) > 0) o.push(tags[i].index)
      }
      bar.tagsAtivos = a; bar.tagsOcupados = o
    } catch (e) { }
  }
  // abre/fecha o painel numa vista (e numa aba, se pag for dado)
  function mostrar(v, pag) {
    if (aberto && vista === v && (v !== "paginas" || pag === undefined || paginas.currentIndex === pag)) { aberto = false; return }
    vista = v
    if (pag !== undefined) paginas.currentIndex = pag
    aberto = true
  }
  // muda um ajuste visual na hora; posição e altura mexem no espaço reservado, então reiniciam a barra
  function visual(k, v) {
    Visual.definir(k, v)
    if (k === "pos" || k === "alt") Quickshell.execDetached(["sh", "-c", "sleep 0.4; pkill -x quickshell"])
  }
  function hora() { return Qt.formatTime(agora, Visual.relogio === "12h" ? "h:mm AP" : Visual.relogio === "seg" ? "HH:mm:ss" : "HH:mm") }
  function irTag(n) {
    bar.tagsAtivos = [n]
    Quickshell.execDetached([bar.ctl, "view", String(n)])
    atualizaTag.restart()
  }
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
    signal recebeu(string t)
    function atualizar() { proc.running = true }
    onAtivoChanged: if (ativo) atualizar()
    Process {
      id: proc
      command: d.comando
      running: true
      stdout: StdioCollector { onStreamFinished: { d.texto = text; d.recebeu(text) } }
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

  component Escolha: Column {          // título + botões de opção; o botão da opção atual fica destacado
    id: esc
    property string titulo: ""
    property string chave: ""          // chave em ~/.config/tx/visual
    property var atual: ""
    property var opcoes: []            // [{ t: "texto", v: valor, c: cor opcional }]
    width: parent ? parent.width : 0; spacing: 6
    Txt { text: esc.titulo; color: bar.cSub; font.pixelSize: 16; width: parent.width; wrapMode: Text.Wrap }
    Flow { width: parent.width; spacing: 8
      Repeater { model: esc.opcoes
        Rectangle { required property var modelData
          width: modelData.t === "" ? 64 : Math.max(88, rot.implicitWidth + 28 + (modelData.c ? 26 : 0)); height: 48; radius: 16
          color: String(esc.atual) === String(modelData.v) ? bar.cPine : bar.cCartao
          Row { anchors.centerIn: parent; spacing: 8
            Rectangle { visible: !!modelData.c; width: modelData.t === "" ? 28 : 18; height: width; radius: width / 2; color: modelData.c ? modelData.c : "transparent"
              border.width: modelData.t === "" && String(esc.atual) === String(modelData.v) ? 3 : 0; border.color: bar.cTexto }
            Txt { id: rot; visible: modelData.t !== ""; text: modelData.t; font.pixelSize: 17 } }
          MouseArea { anchors.fill: parent; onClicked: bar.visual(esc.chave, modelData.v) } } } }
  }

  component Pagina: Flickable {        // página rolável das configurações; os filhos entram numa coluna
    default property alias itens: col.data
    anchors.top: cabCfg.bottom; anchors.topMargin: 10; anchors.bottom: parent.bottom
    width: parent.width; clip: true; contentHeight: col.height; boundsBehavior: Flickable.StopAtBounds
    Column { id: col; width: parent.width; spacing: 14 }
  }

  // ---------- dados (só consulta o que está visível) ----------
  Timer { interval: Visual.relogio === "seg" ? 1000 : 10000; running: true; repeat: true; onTriggered: bar.agora = new Date() }
  Dados { id: dTags;  comando: [bar.ctl, "tags"]; cada: 800; function onRecebeu(t) { bar.lerTags(t) } }
  Timer { id: atualizaTag; interval: 250; repeat: false; onTriggered: dTags.atualizar() }
  Dados { id: dBat;   comando: ["tx-ctl", "bat"];     cada: 60000 }
  Dados { id: dClima; comando: ["tx-ctl", "weather"]; cada: 1200000 }
  Dados { id: dSis;   comando: ["tx-ctl", "sys"];     cada: 5000; ativo: bar.aberto }
  Dados { id: dVol;   comando: ["tx-ctl", "vol"];     cada: 4000; ativo: bar.aberto }
  Dados { id: dBri;   comando: ["tx-ctl", "bri"];     cada: 4000; ativo: bar.aberto }
  Dados { id: dTog;   comando: ["tx-ctl", "toggles"]; cada: 4000; ativo: bar.aberto }
  Dados { id: dGpu;   comando: ["tx-gpu", "show"];    cada: 600000; ativo: bar.aberto && cfg.sub === "sessao" }
  Dados { id: dWifi;  comando: ["tx-ctl", "wifi"];    cada: 15000; ativo: bar.aberto }

  Timer { id: orient; interval: 150; onTriggered: Quickshell.execDetached(["tx-ctl", "orient"]) }
  Timer { id: recVis; interval: 1500; onTriggered: Visual.recarregar() }

  // ---------- barra ----------
  MouseArea { width: parent.width; height: bar.altura; onClicked: bar.mostrar("paginas") }

  // ---------- barra: uma pílula só; o miolo fica livre para o recorte da câmera ----------
  Rectangle {
    id: pilula
    x: Visual.margem; width: parent.width - 2 * Visual.margem
    y: (bar.altura - height) / 2; height: bar.altura - 12
    radius: Visual.forma === "pilula" ? height / 2 : Visual.forma === "medio" ? 16 : 4
    color: bar.cFundo; border.width: Visual.borda; border.color: bar.cCartao
    Behavior on color { ColorAnimation { duration: 250 } }

    Row { id: esq; anchors.left: parent.left; anchors.leftMargin: 8; anchors.verticalCenter: parent.verticalCenter; spacing: 2
      Icone { alto: bar.altura - 12; glifo: Visual.menu; cor: bar.cRose; tamanho: bar.ico + 4; largura: Math.round(52 * bar.esc)
        onToque: { bar.aberto = false; bar.appsAberto = !bar.appsAberto } }
      Repeater {                       // workspaces (tags do mango)
        model: Visual.wsn
        Item { required property int index
          property bool ativo: bar.tagsAtivos.indexOf(index + 1) >= 0
          property bool ocupado: bar.tagsOcupados.indexOf(index + 1) >= 0
          property bool texto: Visual.ws === "numeros" || Visual.ws === "glifos"
          width: texto ? 40 : 38; height: bar.altura - 12
          Rectangle { visible: !parent.texto; anchors.centerIn: parent
            width: Visual.ws === "pilula" ? (parent.ativo ? 30 : 14) : Visual.ws === "pontos" ? (parent.ativo ? 16 : 11) : 24
            height: Visual.ws === "linhas" ? 4 : Visual.ws === "pilula" ? 14 : width
            radius: height / 2; color: parent.ativo ? bar.cWs : parent.ocupado ? bar.cTexto : bar.cMudo
            Behavior on width { NumberAnimation { duration: 120 } } }
          Txt { visible: parent.texto; anchors.centerIn: parent; font.bold: parent.ativo
            font.pixelSize: parent.ativo ? bar.ico + 2 : bar.ico - 2; color: parent.ativo ? bar.cWs : parent.ocupado ? bar.cTexto : bar.cMudo
            text: Visual.ws === "numeros" ? String(parent.index + 1) : (["\uf015", "\uf120", "\uf0ac", "\uf001", "\uf1fc", "\uf03e"][parent.index] || String(parent.index + 1)) }
          MouseArea { anchors.fill: parent; onClicked: bar.irTag(parent.index + 1) } }
      }
      Item { width: 10; height: bar.altura - 12 }   // folga: o teclado fica longe dos workspaces
      Icone { alto: bar.altura - 12; tamanho: bar.ico; glifo: "\uf11c"; largura: Math.round(60 * bar.esc); fundo: bar.cCartao
        onToque: Quickshell.execDetached(["tx-ctl", "kbd"]) }
    }

    Rectangle {                        // contorno do recorte da câmera: só aparece em Configurações > Barra
      visible: bar.aberto && bar.vista === "config" && cfg.sub === "barra"
      anchors.centerIn: parent; width: Visual.cutout; height: parent.height - 10; radius: 8
      color: "transparent"; border.width: 2; border.color: bar.cLove }

    Row { id: dir; anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter
      Icone { alto: bar.altura - 12; tamanho: bar.ico; glifo: "\uf24d"; largura: Math.round(42 * bar.esc); onToque: bar.mostrar("janela") }
      Icone { alto: bar.altura - 12; tamanho: bar.ico; glifo: bar.pausado ? "\uf1f6" : "\uf0f3"; largura: Math.round(42 * bar.esc); cor: bar.pausado ? bar.cLove : bar.cTexto; onToque: bar.mostrar("notif") }
      Chip { visible: Visual.clima === 1; glifo: "\uf0c2"; valor: (bar.wth.t || "?").replace("+", "").replace("C", ""); cor: bar.cFoam; onToque: bar.mostrar("paginas", bar.pgClima) }
      Chip { glifo: bar.iconeBateria(bar.bt.p, bar.bt.s); valor: Visual.bat === 1 ? (bar.bt.p || 0) + "%" : ""
        cor: bar.bt.s === "CHARGING" ? bar.cFoam : (bar.bt.p <= 20 ? bar.cLove : bar.cTexto)
        onToque: bar.mostrar("paginas", bar.pgRec) }
      Chip { glifo: ""; valor: bar.hora(); onToque: bar.mostrar("calendario") }
    }
  }
}

  // ---------- papel de parede (fundo animado; o tx-ctl grava ~/.cache/tx/wallpaper) ----------
  PanelWindow {
    id: fundo
    WlrLayershell.namespace: "tx-fundo"
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: 0
    focusable: false
    color: "transparent"
    mask: Region { item: vazioFundo }   // fundo não intercepta toque
    Item { id: vazioFundo }
    property string fonte: ""

    Rectangle { anchors.fill: parent; color: Tema.base }

    Image {                               // imagem antiga: sai em fade
      id: wpA
      anchors.fill: parent; fillMode: Image.PreserveAspectCrop
      asynchronous: true; cache: true; opacity: 0
    }
    Image {                               // imagem nova: entra em fade + leve zoom
      id: wpB
      anchors.fill: parent; fillMode: Image.PreserveAspectCrop
      asynchronous: true; cache: true; opacity: 0
      transformOrigin: Item.Center
    }

    ParallelAnimation {
      id: fade
      NumberAnimation { target: wpA; property: "opacity"; to: 0; duration: 650; easing.type: Easing.InOutQuad }
      NumberAnimation { target: wpB; property: "opacity"; to: 1; duration: 650; easing.type: Easing.OutCubic }
      NumberAnimation { target: wpB; property: "scale"; from: 1.045; to: 1; duration: 950; easing.type: Easing.OutCubic }
      onFinished: { wpA.source = wpB.source; wpA.opacity = 1; wpB.opacity = 0; wpB.scale = 1 }
    }

    function trocar(p) {
      var u = String(p || "").trim()
      if (u !== "" && u.indexOf("://") < 0) u = "file://" + u
      if (u === fonte) return
      fonte = u
      if (u === "") {                     // sem wallpaper: fica só a cor do tema
        fade.stop(); wpA.source = ""; wpB.source = ""; wpA.opacity = 0; wpB.opacity = 0
        return
      }
      if (wpA.source === "") {            // primeira imagem: sem animação
        wpA.source = u; wpA.opacity = 1; wpB.opacity = 0
        return
      }
      wpB.source = u; wpB.opacity = 0; wpB.scale = 1.045
      fade.restart()
    }

    FileView {                          // vigia o marcador que o tx-ctl wallset grava
      id: pWall
      path: Quickshell.env("HOME") + "/.cache/tx/wallpaper"
      watchChanges: true
      printErrors: false
      onLoaded: fundo.trocar(text())
      onTextChanged: fundo.trocar(text())
    }
    // o inotify do Quickshell nao dispara em todo Android/Termux; reler o
    // marcador (71 bytes) de vez em quando garante que o wallpaper troque
    Timer { interval: 400; running: true; repeat: true; onTriggered: pWall.reload() }
  }

  IpcHandler {                         // chamado pelo tx-ctl volstep (teclas de volume)
    target: "vol"
    function mostrar(p: int): void { bar.volPop = p; dVol.texto = String(p); bar.volVisivel = true; volTimer.restart() }
  }
  IpcHandler {                         // atalhos do compositor / terminal
    target: "panel"
    function visao(): void { if (bar.visaoAberta) bar.visaoAberta = false; else pJan.running = true }
    function visaoFechar(): void { bar.visaoAberta = false }
    function apps(): void { bar.aberto = false; bar.appsAberto = true }
    function fechar(): void { bar.aberto = false; bar.appsAberto = false }
    function config(): void { bar.mostrar("config") }
    function tema(): void { Tema.recarregar() }
    // alterna o modo de toque (modo screenpad vs modo fullscreen)
    function toggleTouchMode(): void { Quickshell.execDetached(["tx-ctl", "touchmode"]); }
    // abre o seletor de wallpapers (uso: quickshell ipc call panel walltab)
    function walltab(): void { bar.vista = "config"; bar.aberto = true; cfg.sub = "wall"; cfg.busca = false }
    // abre o seletor já na busca do wallhaven (uso: quickshell ipc call panel wall "cidade")
    function wall(q: string): void {
      bar.vista = "config"; bar.aberto = true; cfg.sub = "wall"; cfg.busca = true
      campoBusca.text = q
      cfg.pesquisar()
    }
  }
  Timer { id: volTimer; interval: 1600; onTriggered: bar.volVisivel = false }

  PanelWindow {                        // painel: layer-shell sobre as janelas
    id: janelaPainel
    WlrLayershell.namespace: "tx-painel"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: (bar.aberto && (cfg.sub === "barra" || cfg.busca)) ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    anchors { top: Visual.pos !== "base"; bottom: Visual.pos === "base"; left: true; right: true }
    // a camada overlay ja e deslocada pela zona exclusiva da barra: margem 0 encosta nela
    margins { top: 0; bottom: 0; left: Visual.margem; right: Visual.margem }
    implicitHeight: 560
    exclusiveZone: 0
    focusable: bar.aberto && (cfg.sub === "barra" || cfg.busca)
    visible: bar.aberto || cx.opacity > 0 || bar.volVisivel || nt.mostrando
    color: "transparent"
    // só a área visível recebe toque (painel aberto, popup de volume ou cartões)
    Item { id: vazio }               // região vazia: nada clicável quando só a casca existe
    mask: Region { item: bar.aberto ? cx : bar.volVisivel ? pv : nt.mostrando ? nt : vazio }

    Rectangle {                        // popup de volume: sob a barra, só com o painel fechado
      id: pv
      property bool ligado: bar.volVisivel && !bar.aberto
      visible: ligado; width: ligado ? 380 : 0; height: ligado ? 64 : 0
      anchors.horizontalCenter: parent.horizontalCenter
      y: Visual.pos === "base" ? parent.height - height : 0
      radius: Visual.praio; color: bar.cFundo; border.width: 2; border.color: bar.cCartao
      Row { anchors.centerIn: parent; spacing: 14
        Txt { text: bar.volPop === 0 ? "\uf026" : bar.volPop < 50 ? "\uf027" : "\uf028"; color: bar.cRose; font.pixelSize: 26; width: 34 }
        Rectangle { width: 220; height: 12; radius: 6; color: bar.cCartao; anchors.verticalCenter: parent.verticalCenter
          Rectangle { width: parent.width * bar.volPop / 100; height: parent.height; radius: 6; color: bar.cRose } }
        Txt { text: bar.volPop + "%"; width: 56 } } }

    Loader {                           // cartões de notificação (Notificacoes.qml)
      id: nt
      source: "Notificacoes.qml"
      property bool mostrando: item ? item.temCartao : false
      width: 460; height: item ? item.altura : 0
      anchors.right: parent.right
      y: Visual.pos === "base" ? parent.height - height : 0
      onLoaded: item.fonte = bar.fonte }
    Binding { target: nt.item; property: "silencio"; value: bar.pausado; when: nt.item !== null }
    Binding { target: nt.item; property: "mostrar"; value: !bar.aberto; when: nt.item !== null }

  // ---------- painel ----------
  Rectangle {
    id: cx
    width: parent.width; height: bar.painelAltura - 6; y: Visual.pos === "base" ? parent.height - height + (bar.aberto ? 0 : 24) : (bar.aberto ? 0 : -24); opacity: bar.aberto ? 1 : 0
    Behavior on y { NumberAnimation { duration: Visual.anim; easing.type: Easing.OutCubic } }
    Behavior on opacity { NumberAnimation { duration: Visual.anim } }
    radius: Visual.praio; color: bar.cFundo; border.width: 2; border.color: bar.cCartao; clip: true

    Rectangle {                        // transição de tema: um cartão da cor do novo tema cresce a partir do toque
      id: veu
      z: 100; visible: false; radius: cx.radius
      property bool cheio: false
      property bool gravado: false
      function iniciar(px, py, cor) { color = cor; cheio = false; gravado = false; opacity = 1
        x = px - 24; y = py - 24; width = 48; height = 48; visible = true; cresce.restart(); seguro.restart() }
      function temaGravado() { if (Visual.trans === "nenhuma") { Tema.recarregar(); return } gravado = true; tentar() }
      function tentar() { if (cheio && gravado) { seguro.stop(); Tema.recarregar(); some.restart() } }
      ParallelAnimation { id: cresce
        NumberAnimation { target: veu; property: "x"; to: 0; duration: 260; easing.type: Easing.OutCubic }
        NumberAnimation { target: veu; property: "y"; to: 0; duration: 260; easing.type: Easing.OutCubic }
        NumberAnimation { target: veu; property: "width"; to: cx.width; duration: 260; easing.type: Easing.OutCubic }
        NumberAnimation { target: veu; property: "height"; to: cx.height; duration: 260; easing.type: Easing.OutCubic }
        onFinished: { veu.cheio = true; veu.tentar() } }
      NumberAnimation { id: some; target: veu; property: "opacity"; to: 0; duration: 240; onFinished: veu.visible = false }
      Timer { id: seguro; interval: 3000; onTriggered: { veu.cheio = true; veu.gravado = true; veu.tentar() } }
    }

    // --- abas deslizáveis ---
    SwipeView {
      id: paginas
      visible: bar.vista === "paginas"
      anchors.fill: parent; anchors.bottomMargin: 28

      // ferramentas (página 0)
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
              onToque: { Quickshell.execDetached(["setsid", "-f", "sh", "-c", "exec tx-ctl torch </dev/null >/dev/null 2>&1"]); dTog.atualizar() } }
            Item { id: botaoToque; width: 128; height: 84
              readonly property var m: ({ direct: ["\udb81\udf41", "toque", Tema.foam], trackpad: ["\udb81\udff8", "trackpad", Tema.iris],
                                          simulated: ["\udb80\udf7d", "mouse", Tema.gold] })[bar.tg.modo] || ["\uf25a", "modo", bar.cTexto]
              Rectangle { anchors.fill: parent; anchors.margins: 3; radius: 16; color: bar.cCartao; border.width: 2; border.color: botaoToque.m[2] }
              Column { anchors.centerIn: parent
                Txt { anchors.horizontalCenter: parent.horizontalCenter; text: botaoToque.m[0]; color: botaoToque.m[2]; font.pixelSize: 32 }
                Txt { anchors.horizontalCenter: parent.horizontalCenter; text: botaoToque.m[1]; color: botaoToque.m[2]; font.pixelSize: 14 } }
              Timer { id: releTog; interval: 700; onTriggered: dTog.atualizar() }
              MouseArea { anchors.fill: parent; onClicked: { Quickshell.execDetached(["tx-ctl", "touchmode"]); releTog.restart() } } }
            Icone { glifo: bar.pausado ? "\uf1f6" : "\uf0f3"; largura: 128; alto: 84; tamanho: 32; fundo: bar.pausado ? bar.cPine : bar.cCartao
              onToque: bar.pausado = !bar.pausado }
            Icone { glifo: "\uf120"; largura: 128; alto: 84; tamanho: 32; fundo: bar.cCartao
              onToque: { Quickshell.execDetached(["foot"]); bar.aberto = false } }
            Icone { glifo: "\uf013"; largura: 128; alto: 84; tamanho: 32; fundo: bar.cCartao
              onToque: bar.vista = "config" }
          }
        }
      }
      // clima, hora e data (página 1)
      Item {
        Column { anchors.centerIn: parent; spacing: 6
          Txt { anchors.horizontalCenter: parent.horizontalCenter; text: bar.hora()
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

      // mídia + cava (página 2)
      Item {
        Loader { id: midia; anchors.fill: parent; source: "Midia.qml"
          onLoaded: item.fonte = bar.fonte }
        Binding { target: midia.item; property: "ativo"; when: midia.item !== null
          value: bar.aberto && bar.vista === "paginas" && paginas.currentIndex === bar.pgMidia }
        Txt { anchors.centerIn: parent; visible: midia.status !== Loader.Ready; color: bar.cMudo
          text: "\uf001  mídia indisponível" }
      }

      // recursos (página 3)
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

    }

    PageIndicator {
      visible: bar.vista === "paginas"
      count: paginas.count; currentIndex: paginas.currentIndex
      anchors.bottom: parent.bottom; anchors.bottomMargin: 6; anchors.horizontalCenter: parent.horizontalCenter
      delegate: Rectangle { required property int index
        implicitWidth: 10; implicitHeight: 10; radius: 5
        color: index === paginas.currentIndex ? bar.cRose : bar.cMudo }
    }

    // --- janela em foco (opera no cliente focado do mango) ---
    Item {
      visible: bar.vista === "janela"
      anchors.fill: parent; anchors.margins: 14
      Column { anchors.centerIn: parent; spacing: 10
        Row { spacing: 8
          Repeater {
            model: [ { g: "\uf0db", c: "tile" }, { g: "\uf0c9", c: "scroller" },
                     { g: "\uf00a", c: "grid" }, { g: "\uf2d0", c: "monocle" } ]
            Icone { required property var modelData; glifo: modelData.g; largura: 82; alto: 64; tamanho: 26; fundo: bar.cCartao
              onToque: Quickshell.execDetached([bar.ctl, "dispatch", "setlayout," + modelData.c]) }
          }
          Icone { glifo: "\uf2d2"; largura: 82; alto: 64; tamanho: 26; fundo: bar.cCartao
            onToque: Quickshell.execDetached([bar.ctl, "dispatch", "togglefloating"]) }
          Icone { glifo: "\uf065"; largura: 82; alto: 64; tamanho: 26; fundo: bar.cCartao
            onToque: Quickshell.execDetached([bar.ctl, "dispatch", "togglefullscreen"]) }
        }
        Row { spacing: 8
          Txt { text: "\uf061  enviar para"; color: bar.cSub; width: 190; anchors.verticalCenter: parent.verticalCenter }
          Repeater {
            model: 4
            Icone { required property int index; glifo: String(index + 1); largura: 110; alto: 64; tamanho: 26; fundo: bar.cCartao
              onToque: Quickshell.execDetached([bar.ctl, "dispatch", "tagsilent," + (index + 1) + ",0"]) }
          }
        }
        Icone { glifo: "\uf00d  fechar janela"; largura: 676; alto: 64; tamanho: 22; cor: bar.cLove; fundo: Qt.alpha(bar.cLove, 0.2)
          onToque: { Quickshell.execDetached([bar.ctl, "dispatch", "killclient"]); bar.aberto = false } }
      }
    }

    // --- notificações (sino) ---
    Item {
      visible: bar.vista === "notif"
      anchors.fill: parent; anchors.margins: 14
      property var itens: nt.item ? nt.item.lista.values.slice().reverse() : []
      Row { id: nTopo; spacing: 8
        Txt { text: "\uf0f3  notificações"; color: bar.cRose; width: 340; anchors.verticalCenter: parent.verticalCenter }
        Icone { glifo: bar.pausado ? "\uf1f6" : "\uf0f3"; largura: 150; alto: 52; tamanho: 24; cor: bar.pausado ? bar.cLove : bar.cTexto; fundo: bar.cCartao
          onToque: bar.pausado = !bar.pausado }
        Icone { glifo: "\uf1f8"; largura: 150; alto: 52; tamanho: 24; fundo: bar.cCartao
          onToque: if (nt.item) nt.item.limpar() }
      }
      ListView {
        anchors.top: nTopo.bottom; anchors.topMargin: 10; anchors.bottom: parent.bottom
        width: parent.width; clip: true; spacing: 8
        model: parent.itens
        delegate: Rectangle { required property var modelData
          width: ListView.view.width; height: col.height + 20; radius: 16; color: bar.cCartao
          Column { id: col; x: 12; y: 10; width: parent.width - 24; spacing: 2
            Txt { text: modelData.appName; font.pixelSize: 13; color: bar.cSub }
            Txt { text: modelData.summary; font.bold: true; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight }
            Txt { text: modelData.body; font.pixelSize: 16; color: bar.cSub; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight }
          }
          MouseArea { anchors.fill: parent; onClicked: modelData.dismiss() }
        }
      }
      Txt { anchors.centerIn: parent; visible: parent.itens.length === 0; color: bar.cMudo; text: "\uf0f3  nenhuma notificação" }
    }

    // --- calendário (abre ao tocar na hora) ---
    Item {
      id: cal
      visible: bar.vista === "calendario"
      anchors.fill: parent; anchors.margins: 14
      property int mes: 0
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
      property string sub: ""      // "" = menu | tiling | wall | sessao | tema | barra | aparencia | comp
      property string armado: ""   // botão perigoso esperando o segundo toque
      property bool   busca: false // painel de busca do wallhaven
      // a busca precisa de teclado: abre ao entrar, esconde ao sair
      onBuscaChanged: Quickshell.execDetached(["tx-ctl", busca ? "kbdshow" : "kbdhide"])
      property var    achados: []
      property string status: ""
      property string buscaDica: ""
      Timer { id: rearma; interval: 3000; onTriggered: cfg.armado = "" }

      function pesquisar() {
        var q = campoBusca.text.trim()
        if (q === "") return
        achados = []; status = "procurando “" + q + "”..."; buscaDica = ""
        pBusca.command = ["tx-ctl", "wallsearch", q]
        pBusca.running = true
      }
      function baixar(m) {
        status = "baixando " + m.res + "... (o wallpaper entra na pasta certa)"
        pDl.command = ["tx-ctl", "walldl", m.file, m.id, String(m.w), String(m.h)]
        pDl.running = true
      }
      Process {
        id: pBusca
        command: ["tx-ctl", "wallsearch", ""]
        stdout: StdioCollector {
          onStreamFinished: {
            try { cfg.achados = JSON.parse(text) } catch (e) { cfg.achados = [] }
            cfg.status = cfg.achados.length ? cfg.achados.length + " wallpapers (toque para baixar)" : "nada encontrado"
            cfg.buscaDica = cfg.achados.length ? "" : "Tente outras palavras. Só resultados SFW, com pelo menos 1080 px no menor lado."
          }
        }
      }
      Process {
        id: pDl
        command: ["tx-ctl", "walldl", "", "", "0", "0"]
        stdout: StdioCollector {
          onStreamFinished: {
            var p = text.trim()
            cfg.status = p.indexOf("/") === 0 ? "salvo em " + p.substring(p.lastIndexOf("/") + 1) : "não foi possível baixar"
          }
        }
      }
      Pagina { visible: cfg.sub === "barra"
        Escolha { titulo: "posição (a barra reinicia ao tocar)"; chave: "pos"; atual: Visual.pos
          opcoes: [{ t: "\uf077  topo", v: "topo" }, { t: "\uf078  base", v: "base" }] }
        Escolha { titulo: "altura (a barra reinicia ao tocar)"; chave: "alt"; atual: Visual.alt
          opcoes: [{ t: "48", v: 48 }, { t: "56", v: 56 }, { t: "64", v: 64 }] }
        Escolha { titulo: "tamanho dos ícones"; chave: "ico"; atual: Visual.ico
          opcoes: [{ t: "pequeno", v: 18 }, { t: "médio", v: 22 }, { t: "grande", v: 26 }] }
        Escolha { titulo: "espaço do recorte da câmera (o contorno vermelho na barra mostra a reserva)"; chave: "cutout"; atual: Visual.cutout
          opcoes: [{ t: "0", v: 0 }, { t: "90", v: 90 }, { t: "130", v: 130 }, { t: "170", v: 170 }, { t: "210", v: 210 }] }
        Escolha { titulo: "formato"; chave: "forma"; atual: Visual.forma
          opcoes: [{ t: "pílula", v: "pilula" }, { t: "arredondada", v: "medio" }, { t: "reta", v: "reto" }] }
        Escolha { titulo: "margem lateral"; chave: "margem"; atual: Visual.margem
          opcoes: [{ t: "0", v: 0 }, { t: "8", v: 8 }, { t: "14", v: 14 }] }
        Escolha { titulo: "borda"; chave: "borda"; atual: Visual.borda
          opcoes: [{ t: "sem", v: 0 }, { t: "fina", v: 2 }, { t: "grossa", v: 4 }] }
        Column { width: parent.width; spacing: 6
          Txt { text: "ícone do menu de apps"; color: bar.cSub; font.pixelSize: 16 }
          Flow { width: parent.width; spacing: 6
            Repeater { model: ["\uf1b0", "\uf0c9", "\uf015", "\uf120", "\uf00a", "\uf135", "\uf005", "\uf0e7", "\uf004", "\uf17c", "\uf1d8", "\uf0ac"]
              Icone { required property string modelData; glifo: modelData; largura: 52; alto: 48; tamanho: 24
                fundo: Visual.menu === modelData ? bar.cPine : bar.cCartao; onToque: bar.visual("menu", modelData) } } }
          Row { spacing: 8
            Rectangle { width: 380; height: 52; radius: 16; color: bar.cCartao
              TextInput { id: campoGlifo; anchors.fill: parent; anchors.margins: 12; color: bar.cTexto; clip: true
                font.family: bar.fonte; font.pixelSize: 22; selectByMouse: true
                onAccepted: { var g = Array.from(text.trim())[0]; if (g) bar.visual("menu", g) } }
              Txt { visible: campoGlifo.text === ""; x: 12; anchors.verticalCenter: parent.verticalCenter; text: "digite ou cole um glifo"; color: bar.cMudo; font.pixelSize: 16 } }
            Icone { glifo: "\uf00c"; largura: 76; alto: 52; tamanho: 22; fundo: bar.cCartao
              onToque: { var g = Array.from(campoGlifo.text.trim())[0]; if (g) bar.visual("menu", g) } }
            Icone { glifo: "\uf0ea  colar"; largura: 150; alto: 52; tamanho: 20; fundo: bar.cCartao; onToque: pCola.running = true } }
          Process { id: pCola; command: ["sh", "-c", "timeout -s KILL 5 termux-clipboard-get </dev/null"]
            stdout: StdioCollector { onStreamFinished: { var g = Array.from(text.trim())[0]; if (g) bar.visual("menu", g) } } }
        }
        Escolha { titulo: "workspaces: estilo"; chave: "ws"; atual: Visual.ws
          opcoes: [{ t: "pílula", v: "pilula" }, { t: "pontos", v: "pontos" }, { t: "linhas", v: "linhas" }, { t: "números", v: "numeros" }, { t: "glifos", v: "glifos" }] }
        Escolha { titulo: "workspaces: quantidade"; chave: "wsn"; atual: Visual.wsn
          opcoes: [{ t: "3", v: 3 }, { t: "4", v: 4 }, { t: "5", v: 5 }, { t: "6", v: 6 }] }
        Escolha { titulo: "workspaces: cor"; chave: "wscor"; atual: Visual.wscor
          opcoes: [{ t: "", v: "rose", c: Tema.rose }, { t: "", v: "pine", c: Tema.pine }, { t: "", v: "iris", c: Tema.iris }, { t: "", v: "foam", c: Tema.foam }, { t: "", v: "gold", c: Tema.gold }, { t: "", v: "love", c: Tema.love }] }
        Escolha { titulo: "relógio"; chave: "relogio"; atual: Visual.relogio
          opcoes: [{ t: "24h", v: "24h" }, { t: "12h", v: "12h" }, { t: "com segundos", v: "seg" }] }
        Escolha { titulo: "clima na barra"; chave: "clima"; atual: Visual.clima
          opcoes: [{ t: "mostrar", v: 1 }, { t: "esconder", v: 0 }] }
        Escolha { titulo: "bateria"; chave: "bat"; atual: Visual.bat
          opcoes: [{ t: "ícone + %", v: 1 }, { t: "só ícone", v: 0 }] }
      }

      Pagina { visible: cfg.sub === "aparencia"
        Escolha { titulo: "cor de destaque"; chave: "accent"; atual: Visual.accent
          opcoes: [{ t: "", v: "rose", c: Tema.rose }, { t: "", v: "pine", c: Tema.pine }, { t: "", v: "iris", c: Tema.iris }, { t: "", v: "foam", c: Tema.foam }, { t: "", v: "gold", c: Tema.gold }, { t: "", v: "love", c: Tema.love }] }
        Escolha { titulo: "opacidade da barra e dos painéis"; chave: "opac"; atual: Visual.opac
          opcoes: [{ t: "100%", v: 100 }, { t: "88%", v: 88 }, { t: "75%", v: 75 }, { t: "60%", v: 60 }] }
        Escolha { titulo: "opacidade do terminal (foot)"; chave: "term_opac"; atual: Visual.term_opac
          opcoes: [{ t: "100%", v: 100 }, { t: "92%", v: 92 }, { t: "85%", v: 85 }, { t: "75%", v: 75 }, { t: "60%", v: 60 }] }
        Escolha { titulo: "cantos dos painéis"; chave: "praio"; atual: Visual.praio
          opcoes: [{ t: "retos", v: 4 }, { t: "médios", v: 16 }, { t: "redondos", v: 24 }, { t: "bem redondos", v: 34 }] }
        Escolha { titulo: "animação dos painéis"; chave: "anim"; atual: Visual.anim
          opcoes: [{ t: "sem", v: 0 }, { t: "rápida", v: 100 }, { t: "normal", v: 160 }, { t: "lenta", v: 260 }] }
        Escolha { titulo: "transição ao trocar de tema"; chave: "trans"; atual: Visual.trans
          opcoes: [{ t: "expandir do toque", v: "expandir" }, { t: "nenhuma", v: "nenhuma" }] }
      }

      Pagina { visible: cfg.sub === "comp"
        Txt { text: "Efeitos do compositor (mango, GPU). Mudanças aplicam na hora; se travar, a tela continua e você pode reabrir." 
          color: bar.cMudo; font.pixelSize: 14; width: parent.width; wrapMode: Text.Wrap }
        Escolha { titulo: "animações de janela"; chave: "c_anim"; atual: Visual.c_anim
          opcoes: [{ t: "ligadas", v: 1 }, { t: "desligadas", v: 0 }] }
        Escolha { titulo: "ao abrir"; chave: "c_open"; atual: Visual.c_open
          opcoes: [{ t: "deslizar", v: "slide-in" }, { t: "crescer", v: "appear" }, { t: "nenhuma", v: "none" }] }
        Escolha { titulo: "duração ao abrir"; chave: "c_dopen"; atual: Visual.c_dopen
          opcoes: [{ t: "120 ms", v: 120 }, { t: "200 ms", v: 200 }, { t: "300 ms", v: 300 }, { t: "400 ms", v: 400 }] }
        Escolha { titulo: "ao fechar"; chave: "c_close"; atual: Visual.c_close
          opcoes: [{ t: "deslizar", v: "slide-out" }, { t: "encolher", v: "disappear" }, { t: "nenhuma", v: "none" }] }
        Escolha { titulo: "duração ao fechar"; chave: "c_dclose"; atual: Visual.c_dclose
          opcoes: [{ t: "100 ms", v: 100 }, { t: "200 ms", v: 200 }, { t: "300 ms", v: 300 }, { t: "400 ms", v: 400 }] }
        Escolha { titulo: "animar ao reorganizar janelas (pesado)"; chave: "c_move"; atual: Visual.c_move
          opcoes: [{ t: "não", v: 0 }, { t: "sim", v: 1 }] }
        Escolha { titulo: "fade ao abrir e fechar"; chave: "c_fade"; atual: Visual.c_fade
          opcoes: [{ t: "não", v: 0 }, { t: "sim", v: 1 }] }
        Escolha { titulo: "cantos arredondados das janelas"; chave: "c_raio"; atual: Visual.c_raio
          opcoes: [{ t: "0", v: 0 }, { t: "8", v: 8 }, { t: "14", v: 14 }, { t: "20", v: 20 }] }
        Escolha { titulo: "sombras"; chave: "c_sombra"; atual: Visual.c_sombra
          opcoes: [{ t: "sem", v: 0 }, { t: "suaves", v: 1 }, { t: "fortes", v: 2 }] }
        Escolha { titulo: "opacidade das janelas sem foco"; chave: "c_inativa"; atual: Visual.c_inativa
          opcoes: [{ t: "100%", v: 100 }, { t: "92%", v: 92 }, { t: "85%", v: 85 }, { t: "75%", v: 75 }] }
        Escolha { titulo: "escurecer janelas sem foco"; chave: "c_dim"; atual: Visual.c_dim
          opcoes: [{ t: "0", v: 0 }, { t: "10%", v: 10 }, { t: "20%", v: 20 }, { t: "30%", v: 30 }] }
        Escolha { titulo: "borda das janelas"; chave: "i3_borda"; atual: Visual.i3_borda
          opcoes: [{ t: "0", v: 0 }, { t: "2", v: 2 }, { t: "3", v: 3 }, { t: "5", v: 5 }] }
        Escolha { titulo: "espaço externo"; chave: "i3_ext"; atual: Visual.i3_ext
          opcoes: [{ t: "0", v: 0 }, { t: "4", v: 4 }, { t: "8", v: 8 }, { t: "14", v: 14 }] }
        Icone { glifo: "\uf0e2  restaurar padrões"; largura: 676; alto: 56; tamanho: 20; fundo: bar.cCartao
          onToque: { Quickshell.execDetached(["tx-visual", "reset", "c_", "i3_"]); recVis.restart() } }
      }

      property string fam: ""
      property var tm: { try { return JSON.parse(dTemas.texto) } catch (e) { return ({ atual: "", familias: [] }) } }
      property var variantes: { var r = tm.familias.filter(function (x) { return x.f === fam }); return r.length ? r[0].v : [] }
      Dados { id: dTemas; comando: ["tx-tema", "list"]; cada: 60000; ativo: bar.aberto && bar.vista === "config" && cfg.sub === "tema" }
      Process { id: pTema; property string nome: ""; command: ["tx-tema", "set", nome]
        onExited: { dTemas.atualizar(); veu.temaGravado() } }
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
          MouseArea { anchors.fill: parent
            onClicked: function (m) {
              var p = mapToItem(cx, m.x, m.y)
              pTema.nome = parent.modelData.n; pTema.running = true
              if (Visual.trans !== "nenhuma") veu.iniciar(p.x, p.y, parent.modelData.c[0])
            } } } }

      Row { id: cabCfg; spacing: 14; height: 44
        Icone { glifo: "\uf053"; cor: bar.cRose; onToque: { if (cfg.sub === "tema" && cfg.fam !== "") cfg.fam = ""; else if (cfg.sub !== "") cfg.sub = ""; else bar.vista = "paginas" } }
        Txt { text: "\uf013  " + (cfg.sub === "tiling" ? "Tiling" : cfg.sub === "wall" ? "Wallpaper" : cfg.sub === "sessao" ? "Sessão" : cfg.sub === "tema" ? (cfg.fam !== "" ? cfg.fam : "Tema") : cfg.sub === "barra" ? "Barra" : cfg.sub === "aparencia" ? "Aparência" : cfg.sub === "comp" ? "Compositor" : "Configurações")
              color: bar.cRose; font.bold: true; anchors.verticalCenter: parent.verticalCenter } }
      Grid { visible: cfg.sub === ""; anchors.top: cabCfg.bottom; anchors.topMargin: 16; columns: 2; spacing: 12
        Icone { glifo: "\uf009  Tiling"; largura: 332; alto: 90; tamanho: 24; fundo: bar.cCartao; onToque: cfg.sub = "tiling" }
        Icone { glifo: "\uf03e  Wallpaper"; largura: 332; alto: 90; tamanho: 24; fundo: bar.cCartao; onToque: { cfg.sub = "wall"; Quickshell.execDetached(["tx-ctl", "wallcache"]) } }
        Icone { glifo: "\uf011  Sessão"; largura: 332; alto: 90; tamanho: 24; fundo: bar.cCartao; onToque: cfg.sub = "sessao" }
        Icone { glifo: "\uf1fc  Tema"; largura: 332; alto: 90; tamanho: 24; fundo: bar.cCartao; onToque: cfg.sub = "tema" }
        Icone { glifo: "\uf0c9  Barra"; largura: 332; alto: 90; tamanho: 24; fundo: bar.cCartao; onToque: cfg.sub = "barra" }
        Icone { glifo: "\uf1fc  Aparência"; largura: 332; alto: 90; tamanho: 24; fundo: bar.cCartao; onToque: cfg.sub = "aparencia" }
        Icone { glifo: "\uf2d2  Compositor"; largura: 332; alto: 90; tamanho: 24; fundo: bar.cCartao; onToque: cfg.sub = "comp" }
      }
      Column { visible: cfg.sub === "tiling"; anchors.top: cabCfg.bottom; anchors.topMargin: 12; width: parent.width; spacing: 10
        Txt { text: "layout das janelas deste workspace"; color: bar.cSub; font.pixelSize: 16 }
        Grid { columns: 2; spacing: 10
          Repeater {
            model: [ { t: "\uf0db  lado a lado", c: "tile" }, { t: "\uf0c9  rolagem", c: "scroller" },
                     { t: "\uf00a  grade", c: "grid" }, { t: "\uf2d0  uma janela", c: "monocle" } ]
            Icone { required property var modelData; glifo: modelData.t; largura: 333; alto: 64; tamanho: 22; fundo: bar.cCartao
              onToque: Quickshell.execDetached([bar.ctl, "dispatch", "setlayout," + modelData.c]) }
          }
        }
        Txt { text: "espaço entre janelas"; color: bar.cSub; font.pixelSize: 16 }
        Row { spacing: 10
          Repeater {
            model: [0, 4, 8, 14]
            Icone { required property int modelData; glifo: String(modelData); largura: 159; alto: 56; tamanho: 22; fundo: bar.cCartao
              onToque: bar.visual("i3_gaps", modelData) }
          }
        }
      }
      Pagina { visible: cfg.sub === "wall"
        Item { width: parent.width; height: 42
          Txt { text: "\uf10b  retrato"; color: bar.cSub; font.pixelSize: 16
            anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter }
          Row { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: 8
            Txt { text: "buscar no wallhaven"; color: bar.cMudo; font.pixelSize: 13
              anchors.verticalCenter: parent.verticalCenter }
            Icone { glifo: "\uf002"; largura: 54; alto: 42; tamanho: 18; fundo: bar.cCartao
              anchors.verticalCenter: parent.verticalCenter
              onToque: { cfg.busca = true; Qt.callLater(function () { campoBusca.forceActiveFocus() }) } } }
        }
        Tira { width: parent.width; pasta: "wallpapers-v"; destino: "v" }
        Txt { text: "\uf108  paisagem"; color: bar.cSub; font.pixelSize: 16 }
        Tira { width: parent.width; pasta: "wallpapers-h"; destino: "h"; larg: 190; alt: 110 }
      }

      // busca no wallhaven.cc: o tx-ctl baixa, detecta o ratio e guarda na pasta certa
      Rectangle {
        id: busca
        visible: cfg.busca
        z: 60
        anchors.fill: parent; anchors.margins: 4
        radius: 18; color: bar.cFundo; border.width: 2; border.color: bar.cCartao
        Column {
          anchors.fill: parent; anchors.margins: 12; spacing: 10
          Row {
            spacing: 8; width: parent.width
            Rectangle {
              width: parent.width - 124; height: 50; radius: 14; color: bar.cCartao
              TextInput {
                id: campoBusca
                anchors.fill: parent; anchors.margins: 12
                color: bar.cTexto; font.family: bar.fonte; font.pixelSize: 18
                selectByMouse: true; focus: cfg.busca; clip: true
                onAccepted: cfg.pesquisar()
                Keys.onEscapePressed: cfg.busca = false
              }
              Txt { visible: campoBusca.text === ""; x: 12; anchors.verticalCenter: parent.verticalCenter
                text: "o que você procura? (floresta, cidade, anime...)"; color: bar.cMudo; font.pixelSize: 15 }
            }
            Icone { glifo: "\uf002"; largura: 56; alto: 50; tamanho: 20; fundo: bar.cCartao; onToque: cfg.pesquisar() }
            Icone { glifo: "\uf00c"; largura: 56; alto: 50; tamanho: 20; fundo: bar.cCartao; onToque: cfg.busca = false }
          }
          Txt { width: parent.width; height: 20; color: cfg.achados.length ? bar.cSub : bar.cMudo
            font.pixelSize: 14; elide: Text.ElideRight; text: cfg.status }
          Item {
            width: parent.width; height: parent.height - 90
            GridView {
              id: grade
              anchors.fill: parent
              cellWidth: Math.floor(width / 3); cellHeight: 196
              clip: true; model: cfg.achados
              delegate: Rectangle {
                required property var modelData
                width: grade.cellWidth - 8; height: 188; radius: 14; color: bar.cCartao
                Image { anchors.fill: parent; anchors.margins: 3; source: "file://" + modelData.thumb
                  fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 300; sourceSize.height: 360 }
                Rectangle { anchors.bottom: parent.bottom; anchors.left: parent.left; anchors.right: parent.right
                  height: 26; radius: 12; color: Qt.rgba(0, 0, 0, 0.55)
                  Txt { anchors.centerIn: parent; text: modelData.res; font.pixelSize: 13 } }
                MouseArea { anchors.fill: parent; onClicked: cfg.baixar(modelData) }
              }
            }
            Txt { visible: cfg.achados.length === 0; anchors.centerIn: parent; width: parent.width - 40
              horizontalAlignment: Text.AlignHCenter; color: bar.cMudo; font.pixelSize: 14
              wrapMode: Text.Wrap; text: cfg.buscaDica }
          }
        }
      }
      Grid { visible: cfg.sub === "sessao"; anchors.top: cabCfg.bottom; anchors.topMargin: 12; columns: 2; spacing: 10
        Icone { glifo: "\uf120  abrir Termux"; largura: 333; alto: 72; tamanho: 22; fundo: bar.cCartao
          onToque: { bar.aberto = false
            Quickshell.execDetached(["sh", "-c", 'f=$(grep -lx "Name=Termux" "$PREFIX"/share/applications/*.desktop "$HOME"/.local/share/applications/*.desktop 2>/dev/null | head -1); e=$(grep -m1 "^Exec=" "$f" 2>/dev/null | cut -c6- | sed "s/ *%[a-zA-Z]//g"); if [ -n "$e" ]; then timeout --foreground -s KILL 20 sh -c "$e" </dev/null >/dev/null 2>&1; else timeout -s KILL 10 am start -n com.termux/.app.TermuxActivity </dev/null >/dev/null 2>&1; fi']) } }
        Icone { glifo: "\uf021  reiniciar barras"; largura: 333; alto: 72; tamanho: 22; fundo: bar.cCartao
          onToque: { bar.aberto = false; Quickshell.execDetached(["pkill", "-x", "quickshell"]) } }
        Icone { glifo: "\uf2db  GPU: AHB (Mali)"; largura: 333; alto: 72; tamanho: 22; fundo: bar.cCartao
          onToque: { Quickshell.execDetached([bar.ctl, "dispatch", "reload_config"]) } }
        Icone { glifo: "\uf021  recarregar compositor"; largura: 333; alto: 72; tamanho: 22; fundo: bar.cCartao
          onToque: { bar.aberto = false; Quickshell.execDetached([bar.ctl, "dispatch", "reload_config"]) } }
        Icone { glifo: cfg.armado === "tudo" ? "\uf071  toque de novo" : "\uf01e  reiniciar tudo"; largura: 333; alto: 72; tamanho: 22
          cor: bar.cLove; fundo: cfg.armado === "tudo" ? Qt.alpha(bar.cLove, 0.4) : Qt.alpha(bar.cLove, 0.2)
          onToque: { if (cfg.armado === "tudo") { cfg.armado = ""; bar.aberto = false
              Quickshell.execDetached(["sh", "-c", 'pkill -x quickshell; sleep 1; exec tx-ctl boot </dev/null >/dev/null 2>&1'])
            } else { cfg.armado = "tudo"; rearma.restart() } } }
        Icone { glifo: cfg.armado === "fechar" ? "\uf071  toque de novo" : "\uf00d  fechar todas as janelas"; largura: 333; alto: 72; tamanho: 20
          cor: bar.cLove; fundo: cfg.armado === "fechar" ? Qt.alpha(bar.cLove, 0.4) : Qt.alpha(bar.cLove, 0.2)
          onToque: { if (cfg.armado === "fechar") { cfg.armado = ""; bar.aberto = false
              Quickshell.execDetached(["tx-ctl", "closeall"])
            } else { cfg.armado = "fechar"; rearma.restart() } } }
      }
    }
  }
  }

  PanelWindow {                        // menu de apps: layer-shell com foco de teclado
    id: janelaApps
    WlrLayershell.namespace: "tx-apps"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: janelaApps.visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    anchors { top: true; left: true; right: true }
    margins { top: 0; left: Visual.margem; right: Visual.margem }
    implicitHeight: 700
    exclusiveZone: 0
    focusable: true
    visible: bar.appsAberto
    color: "transparent"
    Rectangle {
      anchors.fill: parent; radius: 24; color: bar.cFundo; border.width: 2; border.color: bar.cCartao
      Loader {
        id: apps
        anchors.fill: parent; anchors.margins: 12
        source: "Apps.qml"
        onLoaded: { item.fonte = bar.fonte
          item.cTexto = Qt.binding(function () { return bar.cTexto }); item.cCartao = Qt.binding(function () { return bar.cCartao })
          item.cRose = Qt.binding(function () { return bar.cRose }); item.cPine = Qt.binding(function () { return bar.cPine })
          item.cSub = Qt.binding(function () { return bar.cSub }) }
        Binding { target: apps.item; property: "ativo"; value: janelaApps.visible; when: apps.item !== null }
        Connections { target: apps.item; function onLancou() { bar.appsAberto = false } }
      }
    }
  }

  PanelWindow {                        // troca de apps: cards das janelas abertas
    id: janelaVisao
    WlrLayershell.namespace: "tx-visao"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: -1
    visible: bar.visaoAberta
    color: Qt.rgba(Tema.base.r, Tema.base.g, Tema.base.b, 0.88)
    MouseArea { anchors.fill: parent; onClicked: bar.visaoAberta = false }   // tocar fora fecha
    Txt { visible: bar.janelas.length === 0; anchors.centerIn: parent; text: "nenhuma janela aberta"; color: bar.cSub; font.pixelSize: 22 }
    ListView {
      id: cards
      anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
      height: Math.min(parent.height * 0.62, 520)
      leftMargin: 24; rightMargin: 24; spacing: 18; clip: false
      orientation: ListView.Horizontal
      model: bar.janelas
      delegate: Item {
        id: slot
        required property var modelData
        width: 240; height: cards.height
        Rectangle {
          id: card
          width: parent.width; height: parent.height; radius: 24
          color: bar.cCartao; border.width: 2; border.color: bar.cRose
          opacity: 1 - Math.min(0.6, Math.max(0, -y) / height)
          Behavior on y { enabled: !dr.drag.active; NumberAnimation { duration: 140 } }
          Column {
            anchors.centerIn: parent; spacing: 16; width: parent.width - 32
            Item { width: 96; height: 96; anchors.horizontalCenter: parent.horizontalCenter
              Image { anchors.fill: parent; source: slot.modelData.icon ? "file://" + slot.modelData.icon : ""; visible: !!slot.modelData.icon; sourceSize: Qt.size(96, 96) }
              Rectangle { anchors.fill: parent; radius: 28; color: bar.cPine; visible: !slot.modelData.icon
                Txt { anchors.centerIn: parent; text: String(slot.modelData.app || slot.modelData.title || "?").charAt(0).toUpperCase(); font.pixelSize: 44; font.bold: true } } }
            Txt { text: slot.modelData.title; width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; maximumLineCount: 3; wrapMode: Text.Wrap; font.pixelSize: 18 }
          }
          MouseArea {                  // tocar = focar; arrastar para cima = fechar
            id: dr
            anchors.fill: parent
            drag.target: card; drag.axis: Drag.YAxis; drag.minimumY: -card.height; drag.maximumY: 0
            onClicked: { Quickshell.execDetached([bar.ctl, "focus", String(slot.modelData.id), String(slot.modelData.tag)]); bar.visaoAberta = false }
            onReleased: {
              if (card.y < -card.height * 0.3) {
                Quickshell.execDetached([bar.ctl, "close", String(slot.modelData.id)])
                bar.janelas = bar.janelas.filter(function (w) { return w.id !== slot.modelData.id })
              } else card.y = 0
            }
          }
          Rectangle {                  // X
            width: 44; height: 44; radius: 22; color: bar.cFundo; anchors { top: parent.top; right: parent.right; margins: 10 }
            Txt { anchors.centerIn: parent; text: "\uf00d"; color: bar.cLove; font.pixelSize: 20 }
            MouseArea { anchors.fill: parent; anchors.margins: -8
              onClicked: { Quickshell.execDetached([bar.ctl, "close", String(slot.modelData.id)])
                bar.janelas = bar.janelas.filter(function (w) { return w.id !== slot.modelData.id }) } }
          }
        }
      }
    }
  }
}
