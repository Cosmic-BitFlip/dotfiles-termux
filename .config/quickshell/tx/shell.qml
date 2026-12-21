// tx-home: barra + painel (Quickshell no mango/Wayland). Dados e ações vêm do tx-ctl.
// Os painéis são layer-shell (PanelWindow); workspaces e janelas falam com o mango via mmsg.
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import QtQuick.Controls
import QtQml.Models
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
  property color  cFundoPainel: Qt.rgba(Tema.base.r, Tema.base.g, Tema.base.b, Visual.opac_painel / 100)
  property color  cFundoApps: Qt.rgba(Tema.base.r, Tema.base.g, Tema.base.b, Visual.opac_apps / 100)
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
  onAbertoChanged: if (!aberto && cfg.busca) cfg.busca = false
  property bool   appsAberto: false
  property bool   visaoAberta: false
  property var    janelas: []
  property int    pgFerr: 0     // ordem das páginas do painel: mude aqui e a ordem dos blocos no SwipeView
  property int    pgClima: 1
  property int    pgMidia: 2
  property int    pgRec: 3
  property var    dirs: [{ t: "\uf062", v: "up" }, { t: "\uf063", v: "down" }, { t: "\uf060", v: "left" }, { t: "\uf061", v: "right" }]
  property string vista: "paginas"      // paginas | calendario | todo | config | janela | notif
  property int    painelAltura: cartoes ? Math.max(Visual.p_altura, vista === "config" ? ((cfg.busca || cfg.sub === "wall") ? 560 : 520) : 0) : vista === "config" ? 520 : vista === "notif" || vista === "todo" ? 480 : (cfg.busca || cfg.sub === "wall") ? 560 : 340
  // ---- modo cards (Configurações > Painel) ----
  readonly property bool cartoes: Visual.painel === "cards"
  property string aba: "inicio"          // aba do modo cards: inicio | rede | midia | sistema | clima (notif, agenda, janela e ajustes usam as vistas de sempre)
  readonly property int larguraLateral: !cartoes ? 0 : (Visual.p_rotulos === "texto" ? 168 : 76)
  readonly property int mEsq: 14 + ((cartoes && Visual.p_lado !== "dir") ? larguraLateral : 0)
  readonly property int mDir: 14 + ((cartoes && Visual.p_lado === "dir") ? larguraLateral : 0)
  readonly property real larguraUtil: Math.max(260, cx.width - mEsq - mDir)
  readonly property var todosAbas: ["rede", "midia", "sistema", "clima", "notif", "agenda", "janela"]
  readonly property var todosTog: ["wifi", "bt", "lanterna", "toque", "dnd", "terminal", "config", "aviao", "dados", "teclado", "print", "rec"]
  readonly property var nomesAbas: ({ rede: "rede", midia: "mídia", sistema: "sistema", clima: "clima", notif: "notificações", agenda: "agenda", janela: "janelas" })
  readonly property var nomesTog: ({ wifi: "Wi-Fi", bt: "Bluetooth", lanterna: "lanterna", toque: "modo de toque", dnd: "não perturbar", terminal: "terminal", config: "ajustes", aviao: "modo avião", dados: "dados móveis", teclado: "teclado", print: "print", rec: "gravar tela" })
  readonly property var ocultosPadrao: ["redes", "aviao", "dados", "teclado", "vol", "bri", "ram", "dnd", "ajustes"]   // itens novos que entram desligados em listas já salvas
  readonly property var abasAtivas: lerOrdem(Visual.p_abas, todosAbas).filter(function (x) { return x.on }).map(function (x) { return x.k })
  readonly property var togAtivos: lerOrdem(Visual.p_toggles, todosTog).filter(function (x) { return x.on }).map(function (x) { return x.k })
  readonly property int nNotif: nt.item ? nt.item.lista.values.length : 0
  property bool redeNaBarra: false
  property string cidadeSalva: ""        // ~/.config/tx/cidade: nome da cidade, "gps" ou vazio (pelo IP)
  property var    rd: dado(dRad.texto)   // rádios: { wifi, bt, aviao, dados, root }
  property var    agora: new Date()
  property var    wth: dado(dClima.texto)
  property var    bt: dado(dBat.texto)
  property var    sy: dado(dSis.texto)
  property var    tg: dado(dTog.texto)
  property var    wf: dado(dWifi.texto)
  property bool   pausado: Visual.dnd === 1   // não perturbar (Configurações > Notificações)
  property int    volPop: 0             // volume mostrado no popup
  property bool   volVisivel: false
  property var    tagsAtivos: []        // índices de tags visíveis (mango)
  property var    tagsOcupados: []      // índices de tags com janelas
  property int    ordemVista: ({ paginas: 0, janela: 1, notif: 2, calendario: 3, todo: 4, config: 5 })[vista]
  readonly property var todosEsq: ["menu", "ws", "kbd"]
  readonly property var todosDir: ["janela", "sino", "clima", "bat", "hora", "redes", "vol", "bri", "ram", "dnd", "ajustes"]
  readonly property var todosItens: todosEsq.concat(todosDir)
  property var noBarra: []
  readonly property var nomesItens: ({ menu: "menu de apps", ws: "workspaces", kbd: "teclado", janela: "janela / layout", sino: "notificações", clima: "clima", bat: "bateria", hora: "relógio", redes: "Wi-Fi e Bluetooth", vol: "volume", bri: "brilho", ram: "memória", dnd: "não perturbar", ajustes: "ajustes" })
  property var    tarefas: []           // lista de tarefas [{ ok, t }], salva em ~/.config/tx/todo (uma por linha: 0|texto ou 1|texto)
  readonly property int pendentes: tarefas.filter(function (x) { return !x.ok }).length
  Process { running: true; command: ["sh", "-c", 'cat "$HOME/.config/tx/todo" 2>/dev/null']
    stdout: StdioCollector { onStreamFinished: bar.lerTarefas(text) } }
  ListModel { id: modEsq }
  ListModel { id: modDir }

  WlrLayershell.namespace: "tx-bar"
  WlrLayershell.layer: WlrLayer.Top
  anchors { top: Visual.pos !== "base"; bottom: Visual.pos === "base"; left: true; right: true }
  implicitHeight: altura
  exclusiveZone: altura                 // reserva o espaço da barra
  color: "transparent"
  focusable: false
  onWidthChanged: orient.restart()      // a tela girou: troca o wallpaper na hora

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
    if (cartoes && v === "paginas") {
      var alvo = pag === pgClima ? "clima" : pag === pgMidia ? "midia" : pag === pgRec ? "sistema"
        : pag === undefined ? (((aberto && vista === "paginas") || Visual.p_aba_ini === "ultima") ? aba : "inicio") : "inicio"
      mostrarAba(alvo); return
    }
    if (aberto && vista === v && (v !== "paginas" || pag === undefined || paginas.currentIndex === pag)) { aberto = false; return }
    vista = v
    if (pag !== undefined) paginas.currentIndex = pag
    aberto = true
  }
  function mostrarAba(k) {
    if (aberto && vista === "paginas" && aba === k) { aberto = false; return }
    aba = k; vista = "paginas"; aberto = true
  }
  function irAba(k) {
    if (k === "notif") vista = "notif"
    else if (k === "agenda") vista = vista === "todo" ? "todo" : "calendario"
    else if (k === "janela") vista = "janela"
    else if (k === "ajustes") { if (vista === "config") { cfg.sub = ""; cfg.fam = "" } vista = "config" }
    else { aba = k; vista = "paginas" }
  }
  function abaAtiva(k) {
    if (k === "notif") return vista === "notif"
    if (k === "agenda") return vista === "calendario" || vista === "todo"
    if (k === "janela") return vista === "janela"
    if (k === "ajustes") return vista === "config"
    return vista === "paginas" && aba === k
  }
  function abaGlifo(k) { return ({ rede: "\uf1eb", midia: "\uf001", sistema: "\uf2db", clima: "\uf0c2", notif: pausado ? "\uf1f6" : "\uf0f3", agenda: "\uf073", janela: "\uf2d0" })[k] || "\uf111" }
  function abaNome(k) { return nomesAbas[k] || k }
  function abaSelo(k) { return k === "notif" ? nNotif : k === "agenda" ? pendentes : 0 }
  function abrirRede() { if (cartoes) mostrarAba("rede"); else mostrar("paginas", pgFerr) }
  // largura de um card que ocupa "span" colunas do Início
  function larg(span) {
    var n = Visual.p_colunas, g = Visual.p_gap, k = Math.max(1, Math.min(span, n))
    var c = (larguraUtil - (n - 1) * g) / n
    return Math.floor(c * k + (k - 1) * g)
  }
  function definirCidade(c) {
    c = String(c).replace(/[\r\n]+/g, " ").trim()
    if (c === "") c = "ip"
    Quickshell.execDetached([ctl, "cidade", c])
    cidadeSalva = c === "ip" ? "" : c
    atrasoClima.restart()
  }
  function meia() { return Math.max(1, Math.floor(Visual.p_colunas / 2)) }
  function tocar() { if (Visual.vibra === 1) Quickshell.execDetached([ctl, "vibrar", String(Visual.vibra_ms)]) }
  function dataBarra() {
    return Visual.relogio_data === "curta" ? "  " + Qt.locale("pt_BR").toString(agora, "ddd d")
         : Visual.relogio_data === "longa" ? "  " + Qt.locale("pt_BR").toString(agora, "ddd, d MMM") : ""
  }
  // rádios (Wi-Fi, Bluetooth, dados, avião): com root ligam/desligam direto; sem root abrem o painel do Android
  function radioOn(k) { var v = rd[k]; if (v === 1) return true; if (v === 0) return false; return k === "wifi" && wf.on === 1 }
  function estadoRadio(k) { var v = rd[k]; return v === 1 ? "ligado" : v === 0 ? "desligado" : "abrir ajustes" }
  function radio(k) {
    Quickshell.execDetached([ctl, "radio", k, "toggle"])
    if (rd.root === 1) atrasoRad.restart(); else aberto = false
  }
  function android(acao) {
    aberto = false
    Quickshell.execDetached(["sh", "-c", 'timeout -s KILL 10 am start -a "$1" </dev/null >/dev/null 2>&1', "sh", acao])
  }
  function estadoBat() { var st = bt.s; return st === "CHARGING" ? "carregando" : st === "FULL" ? "completa" : "descarregando" }
  function detalheBat() {
    var r = estadoBat()
    if (bt.t && bt.t !== "?") r += "  ·  " + bt.t + " °C"
    if (bt.i !== undefined) r += "  ·  " + bt.i + " mA"
    if (bt.v) r += "  ·  " + bt.v + " mV"
    return r
  }
  function corBat() { return bt.s === "CHARGING" ? cFoam : ((bt.p || 0) <= 20 ? cLove : cRose) }
  // botões do Início
  function togToque() {
    var m = ({ direct: ["\udb81\udf41", "toque"], trackpad: ["\udb81\udff8", "trackpad"], simulated: ["\udb80\udf7d", "mouse"] })[tg.modo]
    return m || ["\uf25a", "modo"]
  }
  property bool semBarra: false       // print sem a barra
  function togGlifo(k) {
    if (k === "print") return "\uf030"
    if (k === "rec") return tg.rec === 1 ? "\uf04d" : "\uf03d"
    return k === "wifi" ? "\uf1eb" : k === "bt" ? "\uf294" : k === "lanterna" ? "\uf0eb" : k === "toque" ? togToque()[0]
         : k === "dnd" ? (pausado ? "\uf1f6" : "\uf0f3") : k === "terminal" ? "\uf120" : k === "config" ? "\uf013"
         : k === "aviao" ? "\uf072" : k === "dados" ? "\uf012" : "\uf11c"
  }
  function togNome(k) { return k === "toque" ? togToque()[1] : (nomesTog[k] || k) }
  function togLigado(k) {
    if (k === "rec") return tg.rec === 1
    return (k === "wifi" || k === "bt" || k === "aviao" || k === "dados") ? radioOn(k) : k === "lanterna" ? tg.torch === 1 : k === "dnd" ? pausado : false
  }
  function togEstado(k) {
    if (k === "wifi") return wf.on === 1 ? String(wf.s) : ""
    if (k === "bt" || k === "aviao" || k === "dados") return rd[k] === 1 ? "ligado" : rd[k] === 0 ? "desligado" : ""
    return ""
  }
  function togAcao(k) {
    if (k === "print" || k === "rec") { aberto = false; Quickshell.execDetached(["tx-captura", k]); return }
    if (k === "wifi" || k === "bt" || k === "aviao" || k === "dados") { radio(k); return }
    if (k === "lanterna") { Quickshell.execDetached(["setsid", "-f", "sh", "-c", "exec tx-ctl torch </dev/null >/dev/null 2>&1"]); atrasoTog.restart() }
    else if (k === "toque") { Quickshell.execDetached(["tx-ctl", "touchmode"]); atrasoTog.restart() }
    else if (k === "dnd") alternarDnd()
    else if (k === "terminal") { Quickshell.execDetached(["foot"]); aberto = false }
    else if (k === "config") vista = "config"
    else if (k === "teclado") Quickshell.execDetached(["tx-ctl", "kbd"])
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
  function lerTarefas(txt) {
    var r = []
    String(txt).split("\n").forEach(function (l) { if (l.length > 2 && l.charAt(1) === "|") r.push({ ok: l.charAt(0) === "1", t: l.slice(2) }) })
    tarefas = r
  }
  function gravarTarefas() {
    var txt = tarefas.map(function (x) { return (x.ok ? "1|" : "0|") + x.t }).join("\n") + "\n"
    Quickshell.execDetached(["sh", "-c", 'mkdir -p "$HOME/.config/tx" && printf "%s" "$1" > "$HOME/.config/tx/todo"', "sh", txt])
  }
  function addTarefa(t) {
    t = String(t).replace(/[\r\n]+/g, " ").trim()
    if (t === "") return
    var a = tarefas.slice(); a.push({ ok: false, t: t }); tarefas = a; gravarTarefas()
  }
  function alternarTarefa(i) { var a = tarefas.slice(); a[i] = { ok: !a[i].ok, t: a[i].t }; tarefas = a; gravarTarefas() }
  function limparTarefas(tudo) { tarefas = tudo ? [] : tarefas.filter(function (x) { return !x.ok }); gravarTarefas() }
  function alternarDnd() { bar.visual("dnd", pausado ? 0 : 1) }
  // itens da barra: "a,b,!c" -> [{k, on}] (só chaves válidas; o que faltar entra no fim, ligado)
  function lerOrdem(s, todos) {
    var r = [], vistos = {}
    String(s).split(",").forEach(function (x) {
      x = x.trim(); var on = x.charAt(0) !== "!"; if (!on) x = x.slice(1)
      if (todos.indexOf(x) >= 0 && !vistos[x]) { vistos[x] = 1; r.push({ k: x, on: on }) }
    })
    todos.forEach(function (k) { if (!vistos[k]) r.push({ k: k, on: ocultosPadrao.indexOf(k) < 0 }) })
    return r
  }
  function lerLado(chave, e, d) {      // lista de um lado; item que está no outro lado não volta pro padrão daqui
    var meu = chave === "esq_itens", s = meu ? e : d, o = meu ? d : e
    var padrao = meu ? todosEsq : todosDir, r = [], vistos = {}, outros = {}
    String(o).split(",").forEach(function (x) { x = x.trim().replace(/^!/, ""); if (x) outros[x] = 1 })
    String(s).split(",").forEach(function (x) {
      x = x.trim(); var on = x.charAt(0) !== "!"; if (!on) x = x.slice(1)
      if (todosItens.indexOf(x) >= 0 && !vistos[x]) { vistos[x] = 1; r.push({ k: x, on: on }) }
    })
    padrao.forEach(function (k) { if (!vistos[k] && !outros[k]) r.push({ k: k, on: ocultosPadrao.indexOf(k) < 0 }) })
    return r
  }
  function lado(chave) { return lerLado(chave, Visual.esq_itens, Visual.dir_itens) }
  function strLado(a) { return a.length ? a.map(function (x) { return (x.on ? "" : "!") + x.k }).join(",") : "-" }
  function gravarOrdem(chave, a) { visual(chave, strLado(a)) }
  function gravarLados(e, d) {
    var se = strLado(e), sd = strLado(d)
    Visual.esq_itens = se; Visual.dir_itens = sd
    Quickshell.execDetached(["sh", "-c", 'tx-visual set esq_itens "$1"; tx-visual set dir_itens "$2"', "sh", se, sd])
  }
  function moverItem(chave, todos, i, d) {
    var a = lado(chave), j = i + d
    if (j < 0 || j >= a.length) return
    var t = a[i]; a[i] = a[j]; a[j] = t; gravarOrdem(chave, a)
  }
  function alternarItem(chave, todos, i) { var a = lado(chave); a[i].on = !a[i].on; gravarOrdem(chave, a) }
  function trocarLado(chave, i) {      // manda o item pro fim do outro lado
    var e = lado("esq_itens"), d = lado("dir_itens")
    var de = chave === "esq_itens" ? e : d, para = chave === "esq_itens" ? d : e
    para.push(de.splice(i, 1)[0]); gravarLados(e, d)
  }
  function refazerBarra() {
    var nb = []
    modEsq.clear(); lado("esq_itens").forEach(function (x) { if (x.on) { modEsq.append({ k: x.k }); nb.push(x.k) } })
    modDir.clear(); lado("dir_itens").forEach(function (x) { if (x.on) { modDir.append({ k: x.k }); nb.push(x.k) } })
    noBarra = nb; redeNaBarra = nb.indexOf("redes") >= 0
  }
  Component.onCompleted: refazerBarra()
  Connections { target: Visual
    function onEsq_itensChanged() { bar.refazerBarra() }
    function onDir_itensChanged() { bar.refazerBarra() } }
  function aplicarWallpaper(arquivo, destino) {
    Quickshell.execDetached(["sh", "-c", 'mkdir -p "$HOME/.config/tx" && echo "$1" > "$HOME/.config/tx/wall-$2" && tx-ctl wallset', "sh", arquivo, destino])
  }

  // ---------- componentes reutilizáveis ----------
  component Txt: Text { color: bar.cTexto; font.family: bar.fonte; font.pixelSize: Visual.fs(18); font.bold: Visual.negrito === 1 }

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
    MouseArea { anchors.fill: parent; onClicked: { bar.tocar(); parent.toque() } }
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
    MouseArea { anchors.fill: parent; onClicked: { bar.tocar(); parent.toque() } }
  }

  // ---------- modo cards (Configurações > Painel) ----------
  component Cartao: Rectangle {        // card base: cor, opacidade, cantos e borda vêm de Configurações > Painel
    id: ct
    property color cor: bar.cCartao
    property bool tocavel: false
    signal toque()
    radius: Visual.p_cartao_raio
    color: Qt.rgba(cor.r, cor.g, cor.b, Visual.p_cartao_opac / 100)
    border.width: Visual.p_cartao_borda; border.color: bar.cMudo
    Behavior on color { ColorAnimation { duration: 160 } }
    MouseArea { anchors.fill: parent; enabled: ct.tocavel; onClicked: { bar.tocar(); ct.toque() } }
  }

  component Ladrilho: Cartao {         // botão de alternar: ícone, nome e estado; ligado = cor de destaque
    id: ld
    property string glifo: ""
    property string nome: ""
    property string estado: ""
    property bool ligado: false
    tocavel: true
    cor: ligado ? bar.cPine : bar.cCartao
    Column { anchors.centerIn: parent; width: parent.width - 12; spacing: 3
      Txt { anchors.horizontalCenter: parent.horizontalCenter; text: ld.glifo; font.pixelSize: Visual.fs(26); color: ld.ligado ? Tema.base : bar.cRose }
      Txt { width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: ld.nome; font.pixelSize: Visual.fs(14); color: ld.ligado ? Tema.base : bar.cTexto }
      Txt { visible: ld.estado !== ""; width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: ld.estado; font.pixelSize: Visual.fs(12); color: ld.ligado ? Tema.base : bar.cMudo }
    }
  }

  component CartaoSlider: Cartao {     // volume e brilho: ícone + slider + valor
    id: cs
    property string glifo: ""
    property real valor: 50
    property real de: 0
    property real ate: 100
    signal solto(int v)
    Row { anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 10
      Txt { anchors.verticalCenter: parent.verticalCenter; width: 30; text: cs.glifo; color: bar.cRose; font.pixelSize: Visual.fs(24) }
      Barra { id: bs; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 30 - 56 - 20; from: cs.de; to: cs.ate; value: cs.valor
        onPressedChanged: if (!pressed) cs.solto(Math.round(value)) }
      Txt { anchors.verticalCenter: parent.verticalCenter; width: 56; horizontalAlignment: Text.AlignRight; font.pixelSize: Visual.fs(16)
        text: Math.round(bs.pressed ? bs.value : cs.valor) + "%" }
    }
  }

  component Medidor: Cartao {          // bateria, memória, disco: número grande, legenda e barrinha
    id: md
    property string glifo: ""
    property string titulo: ""
    property string numero: ""
    property string legenda: ""
    property real fracao: -1
    property color realce: bar.cRose
    Column { anchors.fill: parent; anchors.margins: 12; spacing: 2
      Row { spacing: 6
        Txt { text: md.glifo; color: md.realce; font.pixelSize: Visual.fs(18) }
        Txt { anchors.verticalCenter: parent.verticalCenter; text: md.titulo; color: bar.cSub; font.pixelSize: Visual.fs(13) } }
      Txt { text: md.numero; font.bold: true; font.pixelSize: Visual.fs(26); color: md.realce }
      Txt { width: parent.width; elide: Text.ElideRight; text: md.legenda; font.pixelSize: Visual.fs(12); color: bar.cMudo }
      Rectangle { visible: md.fracao >= 0; width: parent.width; height: 6; radius: 3; color: Qt.alpha(bar.cMudo, 0.35)
        Rectangle { width: parent.width * Math.max(0, Math.min(1, md.fracao)); height: parent.height; radius: 3; color: md.realce } }
    }
  }

  component Aba: Item {                // conteúdo de uma aba do modo cards: some e entra com fade
    id: ab
    property string nome: ""
    readonly property bool ativa: bar.vista === "paginas" && bar.aba === nome
    enabled: ativa
    opacity: ativa ? 1 : 0
    visible: opacity > 0.01
    Behavior on opacity { NumberAnimation { duration: Visual.durT(); easing.type: Easing.OutCubic } }
  }

  component AbaBotao: Item {           // botão da barra lateral do modo cards
    id: bb
    property string glifo: ""
    property string nome: ""
    property bool ativa: false
    property int selo: 0
    signal toque()
    height: 50
    Rectangle { anchors.fill: parent; anchors.margins: 3; radius: Visual.p_cartao_raio; color: bb.ativa ? Qt.alpha(bar.cRose, 0.22) : "transparent"
      Behavior on color { ColorAnimation { duration: 140 } } }
    Row { anchors.verticalCenter: parent.verticalCenter; x: Visual.p_rotulos === "texto" ? 14 : (bb.width - 24) / 2; spacing: 12
      Txt { width: 24; horizontalAlignment: Text.AlignHCenter; text: bb.glifo; color: bb.ativa ? bar.cRose : bar.cSub; font.pixelSize: Visual.fs(22) }
      Txt { visible: Visual.p_rotulos === "texto"; anchors.verticalCenter: parent.verticalCenter; text: bb.nome; color: bb.ativa ? bar.cTexto : bar.cSub; font.pixelSize: Visual.fs(16) } }
    Rectangle { visible: bb.selo > 0; width: 18; height: 18; radius: 9; color: bar.cLove; anchors.top: parent.top; anchors.topMargin: 4; anchors.right: parent.right; anchors.rightMargin: 6
      Txt { anchors.centerIn: parent; text: bb.selo > 9 ? "9+" : String(bb.selo); font.pixelSize: 11; font.bold: true; color: Tema.base } }
    MouseArea { anchors.fill: parent; onClicked: { bar.tocar(); bb.toque() } }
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

  // vista do painel (calendário, janela, notificações, configurações...): some e entra com a transição escolhida
  component Vista: Item {
    id: vs
    property string nome: ""
    property int ordem: 0
    readonly property bool ativa: bar.vista === nome
    enabled: ativa
    opacity: ativa ? 1 : 0
    visible: opacity > 0.01
    scale: Visual.escT(ativa)
    transform: Translate { x: (vs.ordem < bar.ordemVista ? -1 : 1) * Visual.offX(vs.ativa)
      Behavior on x { NumberAnimation { duration: Visual.durT(); easing.type: Visual.ease() } } }
    Behavior on opacity { NumberAnimation { duration: Visual.durT(); easing.type: Easing.OutCubic } }
    Behavior on scale { NumberAnimation { duration: Visual.durT(); easing.type: Visual.ease() } }
  }

  component Tira: ListView {           // tira de wallpapers de uma pasta (estáticos e animados, com selo)
    id: tira
    property string pasta: ""          // pasta dentro de ~/.config
    property string destino: ""        // v ou h: ~/.config/tx/wall-<destino> guarda a escolha
    property int larg: 110
    property int alt: 190
    property string sel: ""
    property var anim: ({})            // arquivo -> miniatura, só dos animados ("-" = sem miniatura)
    property bool ativa: bar.aberto && cfg.sub === "wall"
    onAtivaChanged: if (ativa) pAnim.running = true
    Process { running: true; command: ["sh", "-c", 'cat "$HOME/.config/tx/wall-' + tira.destino + '" 2>/dev/null']
      stdout: StdioCollector { onStreamFinished: tira.sel = text.trim() } }
    Process { id: pAnim; running: true; command: [bar.ctl, "wallanim", tira.pasta]
      stdout: StdioCollector { onStreamFinished: {
        var m = ({}); text.split("\n").forEach(function (l) { var p = l.split("\t"); if (p[0]) m[p[0]] = p[1] || "-" })
        tira.anim = m } } }
    height: alt; orientation: ListView.Horizontal; spacing: 10; clip: true
    model: FolderListModel {
      folder: "file://" + Quickshell.env("HOME") + "/.config/" + tira.pasta
      nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.gif", "*.webp", "*.apng", "*.mp4", "*.webm", "*.mkv", "*.mov"]; showDirs: false
    }
    delegate: Rectangle {
      id: cel
      required property url fileUrl
      required property string filePath
      required property string fileName
      readonly property bool animado: tira.anim[filePath] !== undefined
      readonly property string miniatura: animado ? (tira.anim[filePath] === "-" ? "" : "file://" + tira.anim[filePath]) : String(fileUrl)
      width: tira.larg; height: tira.alt; radius: 14; color: bar.cCartao
      border.width: 3; border.color: tira.sel === filePath ? bar.cRose : bar.cCartao
      Image { visible: cel.miniatura !== ""; anchors.fill: parent; anchors.margins: 2; source: cel.miniatura; asynchronous: true
        fillMode: Image.PreserveAspectCrop; sourceSize.width: tira.larg * 2; sourceSize.height: tira.alt * 2 }
      Txt { visible: cel.miniatura === ""; anchors.centerIn: parent; text: "\uf03d"; color: bar.cMudo; font.pixelSize: 30 }
      Rectangle {                      // selo: animado (cor de destaque + formato) ou estático (imagem)
        anchors.left: parent.left; anchors.top: parent.top; anchors.margins: 6
        height: 24; width: selo.implicitWidth + 14; radius: 12
        color: cel.animado ? bar.cRose : Qt.rgba(0, 0, 0, 0.55)
        Txt { id: selo; anchors.centerIn: parent; font.pixelSize: Visual.fs(12); font.bold: true
          color: cel.animado ? Tema.base : bar.cTexto
          text: cel.animado ? "\uf04b " + cel.fileName.split(".").pop().toUpperCase() : "\uf03e" } }
      MouseArea { anchors.fill: parent; onClicked: { tira.sel = parent.filePath; bar.aplicarWallpaper(parent.filePath, tira.destino) } }
    }
  }

  component Escolha: Column {          // título + botões de opção; o botão da opção atual fica destacado
    id: esc
    property string titulo: ""
    property string chave: ""          // chave em ~/.config/tx/visual
    property var atual: ""
    property var padrao: undefined     // se dado, aparece o botão de restaurar quando atual != padrao
    property var opcoes: []            // [{ t: "texto", v: valor, c: cor opcional }]
    width: parent ? parent.width : 0; spacing: 6
    Item { width: parent.width; height: tit.implicitHeight
      Txt { id: tit; width: parent.width - 34; text: esc.titulo; color: bar.cSub; font.pixelSize: Visual.fs(16); wrapMode: Text.Wrap }
      Txt { visible: esc.padrao !== undefined && String(esc.atual) !== String(esc.padrao); text: "\uf0e2"; color: bar.cMudo
        anchors.right: parent.right; anchors.top: parent.top; font.pixelSize: Visual.fs(18)
        MouseArea { anchors.fill: parent; anchors.margins: -12; onClicked: bar.visual(esc.chave, esc.padrao) } } }
    Flow { width: parent.width; spacing: 8
      Repeater { model: esc.opcoes
        Rectangle { required property var modelData
          width: modelData.t === "" ? 64 : Math.max(88, rot.implicitWidth + 28 + (modelData.c ? 26 : 0)); height: 48; radius: 16
          color: String(esc.atual) === String(modelData.v) ? bar.cPine : bar.cCartao
          Row { anchors.centerIn: parent; spacing: 8
            Rectangle { visible: !!modelData.c; width: modelData.t === "" ? 28 : 18; height: width; radius: width / 2; color: modelData.c ? modelData.c : "transparent"
              border.width: modelData.t === "" && String(esc.atual) === String(modelData.v) ? 3 : 0; border.color: bar.cTexto }
            Txt { id: rot; visible: modelData.t !== ""; text: modelData.t; font.pixelSize: Visual.fs(17) } }
          MouseArea { anchors.fill: parent; onClicked: bar.visual(esc.chave, modelData.v) } } } }
  }

  component Ajuste: Column {           // slider numérico: grava ao soltar; ↺ volta ao padrão
    id: aj
    property string titulo: ""
    property string chave: ""
    property real de: 0
    property real ate: 100
    property real passo: 1
    property string suf: ""
    property real atual: 0
    property real padrao: 0
    width: parent ? parent.width : 0; spacing: 2
    Item { width: parent.width; height: Math.max(ajt.implicitHeight, 26)
      Txt { id: ajt; width: parent.width - 150; text: aj.titulo; color: bar.cSub; font.pixelSize: Visual.fs(16); wrapMode: Text.Wrap }
      Row { anchors.right: parent.right; spacing: 10
        Txt { text: Math.round(sl.pressed ? sl.value : aj.atual) + aj.suf; color: bar.cRose; font.bold: true; font.pixelSize: Visual.fs(16) }
        Txt { visible: aj.atual !== aj.padrao; text: "\uf0e2"; color: bar.cMudo; font.pixelSize: Visual.fs(18)
          MouseArea { anchors.fill: parent; anchors.margins: -12; onClicked: bar.visual(aj.chave, aj.padrao) } } } }
    Barra { id: sl; width: parent.width; from: aj.de; to: aj.ate; stepSize: aj.passo; snapMode: Slider.SnapAlways; value: aj.atual
      onPressedChanged: if (!pressed) bar.visual(aj.chave, Math.round(value)) }
  }

  component Linha: Column {            // uma linha do Catalogo: slider, botões ou atalho para uma página
    id: ln
    property var d: ({})
    property bool mostraPg: false
    width: parent ? parent.width : 0; spacing: 4
    Txt { visible: ln.mostraPg && ln.d.tipo !== "pg"; text: Catalogo.titulo(ln.d.pg); color: bar.cMudo; font.pixelSize: Visual.fs(12) }
    Ajuste { visible: ln.d.tipo === "slide"; titulo: ln.d.t; chave: ln.d.k; de: ln.d.de; ate: ln.d.ate; passo: ln.d.passo; suf: ln.d.suf
      atual: Number(Visual[ln.d.k]); padrao: Number(Visual.padroes[ln.d.k]) }
    Escolha { visible: ln.d.tipo === "opc"; titulo: ln.d.t; chave: ln.d.k; atual: Visual[ln.d.k]; padrao: Visual.padroes[ln.d.k]; opcoes: ln.d.opcoes }
    Icone { visible: ln.d.tipo === "pg"; glifo: ln.d.g + "  " + ln.d.t; largura: ln.width; alto: 60; tamanho: 22; fundo: bar.cCartao
      onToque: cfg.sub = ln.d.sub }
  }

  component ItensBarra: DelegateChooser { role: "k"
          DelegateChoice { roleValue: "menu"
            Icone { alto: bar.altura - 12; glifo: Visual.menu; cor: bar.cRose; tamanho: bar.ico + 4; largura: Math.round(52 * bar.esc)
              onToque: { bar.aberto = false; bar.appsAberto = !bar.appsAberto } }
          }
          DelegateChoice { roleValue: "ws"
            Row { spacing: 2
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
            }
          }
          DelegateChoice { roleValue: "kbd"
            Icone { alto: bar.altura - 12; tamanho: bar.ico; glifo: "\uf11c"; largura: Math.round(60 * bar.esc); fundo: bar.cCartao
        onToque: Quickshell.execDetached(["tx-ctl", "kbd"]) }
          }
          DelegateChoice { roleValue: "janela"
        Icone { alto: bar.altura - 12; tamanho: bar.ico; glifo: "\uf24d"; largura: Math.round(42 * bar.esc); onToque: bar.mostrar("janela") }
          }
          DelegateChoice { roleValue: "sino"
        Icone { alto: bar.altura - 12; tamanho: bar.ico; glifo: bar.pausado ? "\uf1f6" : "\uf0f3"; largura: Math.round(42 * bar.esc); cor: bar.pausado ? bar.cLove : bar.cTexto; onToque: bar.mostrar("notif") }
          }
          DelegateChoice { roleValue: "clima"
        Chip { visible: Visual.clima === 1; glifo: "\uf0c2"; valor: (bar.wth.t || "?").replace("+", "").replace("C", ""); cor: bar.cFoam; onToque: bar.mostrar("paginas", bar.pgClima) }
          }
          DelegateChoice { roleValue: "bat"
        Chip { glifo: bar.iconeBateria(bar.bt.p, bar.bt.s); valor: Visual.bat === 1 ? (bar.bt.p || 0) + "%" : ""
        cor: bar.bt.s === "CHARGING" ? bar.cFoam : (bar.bt.p <= 20 ? bar.cLove : bar.cTexto)
        onToque: bar.mostrar("paginas", bar.pgRec) }
          }
          DelegateChoice { roleValue: "redes"
            Row {
              Chip { glifo: "\uf1eb"; cor: bar.radioOn("wifi") ? bar.cTexto : bar.cMudo; onToque: bar.abrirRede() }
              Chip { glifo: "\uf294"; cor: bar.radioOn("bt") ? bar.cFoam : bar.cMudo; onToque: bar.abrirRede() }
            }
          }
          DelegateChoice { roleValue: "hora"
        Chip { glifo: ""; valor: bar.hora() + bar.dataBarra(); onToque: bar.mostrar("calendario") }
          }
          DelegateChoice { roleValue: "vol"
            Chip { glifo: (Number(dVol.texto) || 0) > 0 ? "\uf028" : "\uf026"; valor: (Number(dVol.texto) || 0) + "%"; onToque: bar.mostrar("paginas") }
          }
          DelegateChoice { roleValue: "bri"
            Chip { glifo: "\uf185"; valor: (Number(dBri.texto) || 0) + "%"; onToque: bar.mostrar("paginas") }
          }
          DelegateChoice { roleValue: "ram"
            Chip { glifo: "\uf2db"; valor: (bar.sy.ramp || 0) + "%"; onToque: bar.mostrar("paginas", bar.pgRec) }
          }
          DelegateChoice { roleValue: "dnd"
            Icone { alto: bar.altura - 12; tamanho: bar.ico; glifo: "\uf186"; largura: Math.round(42 * bar.esc); cor: bar.pausado ? bar.cLove : bar.cTexto; onToque: bar.alternarDnd() }
          }
          DelegateChoice { roleValue: "ajustes"
            Icone { alto: bar.altura - 12; tamanho: bar.ico; glifo: "\uf013"; largura: Math.round(42 * bar.esc); onToque: bar.mostrar("config") }
          }
  }

  component OrdemEditor: Column {      // ordem e visibilidade dos itens de um lado da barra
    id: oe
    property string titulo: ""
    property string chave: ""
    property var todos: []
    property var nomes: bar.nomesItens
    readonly property var lista: bar.lado(chave)
    width: parent ? parent.width : 0; spacing: 6
    Txt { text: oe.titulo; color: bar.cSub; font.pixelSize: Visual.fs(16); width: parent.width; wrapMode: Text.Wrap }
    Repeater { model: oe.lista
      Rectangle { required property var modelData; required property int index
        width: oe.width; height: 52; radius: 14; color: bar.cCartao; opacity: modelData.on ? 1 : 0.55
        Txt { x: 14; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: Visual.fs(17); text: oe.nomes[modelData.k] || modelData.k }
        Row { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: 2
          Icone { glifo: "\uf0ec"; largura: 52; alto: 48; tamanho: 18; cor: bar.cFoam; onToque: bar.trocarLado(oe.chave, index) }
          Icone { glifo: "\uf062"; largura: 56; alto: 48; tamanho: 18; cor: index > 0 ? bar.cTexto : bar.cMudo; onToque: bar.moverItem(oe.chave, oe.todos, index, -1) }
          Icone { glifo: "\uf063"; largura: 56; alto: 48; tamanho: 18; cor: index < oe.lista.length - 1 ? bar.cTexto : bar.cMudo; onToque: bar.moverItem(oe.chave, oe.todos, index, 1) }
          Icone { glifo: modelData.on ? "\uf06e" : "\uf070"; largura: 56; alto: 48; tamanho: 20; cor: modelData.on ? bar.cRose : bar.cMudo; onToque: bar.alternarItem(oe.chave, oe.todos, index) } } } }
  }

  component Pagina: Flickable {        // página rolável das configurações (nome = valor de cfg.sub); os filhos entram numa coluna
    id: pg
    property string nome: ""
    readonly property bool mostra: cfg.sub === nome
    default property alias itens: col.data
    anchors.top: cabCfg.bottom; anchors.topMargin: 10; anchors.bottom: parent.bottom
    width: parent.width; clip: true; contentHeight: col.height; boundsBehavior: Flickable.StopAtBounds
    enabled: mostra
    opacity: mostra ? 1 : 0
    visible: opacity > 0.01
    scale: Visual.escT(mostra)
    transform: Translate { x: (pg.nome === "" ? -1 : 1) * Visual.offX(pg.mostra)
      Behavior on x { NumberAnimation { duration: Visual.durT(); easing.type: Visual.ease() } } }
    Behavior on opacity { NumberAnimation { duration: Visual.durT(); easing.type: Easing.OutCubic } }
    Behavior on scale { NumberAnimation { duration: Visual.durT(); easing.type: Visual.ease() } }
    Column { id: col; width: parent.width; spacing: 14 }
  }

  // ---------- dados (só consulta o que está visível) ----------
  Timer { interval: Visual.relogio === "seg" ? 1000 : 10000; running: true; repeat: true; onTriggered: bar.agora = new Date() }
  Dados { id: dTags;  comando: [bar.ctl, "tags"]; cada: 800; function onRecebeu(t) { bar.lerTags(t) } }
  Timer { id: atualizaTag; interval: 250; repeat: false; onTriggered: dTags.atualizar() }
  Dados { id: dBat;   comando: ["tx-ctl", "bat"];     cada: 60000 }
  Dados { id: dClima; comando: ["tx-ctl", "weather"]; cada: 1200000 }
  Dados { id: dSis;   comando: ["tx-ctl", "sys"];     cada: 5000; ativo: bar.aberto || bar.noBarra.indexOf("ram") >= 0 }
  Dados { id: dVol;   comando: ["tx-ctl", "vol"];     cada: 4000; ativo: bar.aberto || bar.noBarra.indexOf("vol") >= 0 }
  Dados { id: dBri;   comando: ["tx-ctl", "bri"];     cada: 4000; ativo: bar.aberto || bar.noBarra.indexOf("bri") >= 0 }
  Dados { id: dTog;   comando: ["tx-ctl", "toggles"]; cada: 4000; ativo: bar.aberto }
  Dados { id: dGpu;   comando: ["tx-gpu", "show"];    cada: 600000; ativo: bar.aberto && cfg.sub === "sessao" }
  Dados { id: dWifi;  comando: ["tx-ctl", "wifi"];    cada: 15000; ativo: bar.aberto }
  Dados { id: dRad;   comando: [bar.ctl, "radios"];   cada: bar.aberto ? 4000 : 30000; ativo: bar.aberto || bar.redeNaBarra }
  Dados { id: dCidade; comando: [bar.ctl, "cidade"]; cada: 3600000; ativo: bar.aberto && bar.vista === "config" && cfg.sub === "clima"
    onRecebeu: function (t) { bar.cidadeSalva = t.trim() } }
  Timer { id: atrasoClima; interval: 1500; onTriggered: dClima.atualizar() }
  Timer { id: atrasoRad; interval: 900; onTriggered: dRad.atualizar() }
  Timer { id: atrasoTog; interval: 700; onTriggered: dTog.atualizar() }

  Timer { id: orient; interval: 150; onTriggered: Quickshell.execDetached(["tx-ctl", "orient"]) }
  Timer { id: recVis; interval: 1500; onTriggered: Visual.recarregar() }

  // ---------- barra ----------
  MouseArea { width: parent.width; height: bar.altura; onClicked: bar.mostrar("paginas") }

  // ---------- barra: uma pílula só; o miolo fica livre para o recorte da câmera ----------
  Rectangle {
    id: pilula
    visible: !bar.semBarra
    x: Visual.margem; width: parent.width - 2 * Visual.margem
    y: (bar.altura - height) / 2; height: bar.altura - 12
    radius: Visual.forma === "pilula" ? height / 2 : Visual.forma === "medio" ? 16 : 4
    color: bar.cFundo; border.width: Visual.borda; border.color: bar.cCartao
    Behavior on color { ColorAnimation { duration: 250 } }

    Row { id: esq; anchors.left: parent.left; anchors.leftMargin: 8; anchors.verticalCenter: parent.verticalCenter; spacing: 2
      Repeater { model: modEsq; delegate: ItensBarra {} }
    }

    Rectangle {                        // contorno do recorte da câmera: só aparece em Configurações > Barra
      visible: bar.aberto && bar.vista === "config" && cfg.sub === "barra"
      anchors.centerIn: parent; width: Visual.cutout; height: parent.height - 10; radius: 8
      color: "transparent"; border.width: 2; border.color: bar.cLove }

    Row { id: dir; anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter
      Repeater { model: modDir; delegate: ItensBarra {} }
    }
  }
}

  // ---------- papel de parede (o tx-ctl grava ~/.cache/tx/wallpaper: linha 1 = arquivo, linha 2 = miniatura do vídeo) ----------
  PanelWindow {
    id: fundo
    WlrLayershell.namespace: "tx-fundo"
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: -1   // cobre tudo, inclusive sob a barra e o teclado (senão a transparência mostra o vazio)
    focusable: false
    color: "transparent"
    mask: Region { item: vazioFundo }   // fundo não intercepta toque
    Item { id: vazioFundo }
    property string fonte: ""
    property string alvoAnim: ""          // arquivo animado tocado por cima da imagem estática ("" = nenhum)
    property real escIni: 1.045
    property real xIni: 0
    readonly property bool pausar: Visual.wp_pausa === 1 && (bar.aberto || bar.appsAberto || bar.visaoAberta)

    Rectangle { anchors.fill: parent; color: Tema.base }

    Image {                               // imagem antiga: sai em fade
      id: wpA
      anchors.fill: parent; fillMode: Image.PreserveAspectCrop
      asynchronous: true; cache: true; opacity: 0
    }
    Image {                               // imagem nova: entra em fade (+ zoom ou deslize, conforme Visual.wp_trans)
      id: wpB
      anchors.fill: parent; fillMode: Image.PreserveAspectCrop
      asynchronous: true; cache: true; opacity: 0
      transformOrigin: Item.Center
      transform: Translate { id: trB }
    }
    AnimatedImage {                       // gif / webp / apng animados, por cima da imagem estática
      id: wpAni
      anchors.fill: parent; fillMode: Image.PreserveAspectCrop
      cache: false; opacity: 0; visible: String(source) !== ""
      playing: !fundo.pausar
      onStatusChanged: if (status === Image.Ready) revelaAni.restart()
    }
    NumberAnimation { id: revelaAni; target: wpAni; property: "opacity"; to: 1; duration: 400 }
    Loader {                              // vídeo (mp4 / webm): arquivo à parte, precisa do QtMultimedia
      id: wpVid
      anchors.fill: parent; active: false; source: "FundoVideo.qml"; opacity: 0
      property string alvo: ""
      onStatusChanged: if (status === Loader.Error) console.log("tx: wallpaper em video indisponivel (falta o QtMultimedia?)")
    }
    Binding { target: wpVid.item; property: "fonte"; value: wpVid.alvo; when: wpVid.item !== null }
    Binding { target: wpVid.item; property: "tocando"; value: !fundo.pausar; when: wpVid.item !== null }
    Connections { target: wpVid.item; ignoreUnknownSignals: true; function onPronto() { revelaVid.restart() } }
    NumberAnimation { id: revelaVid; target: wpVid; property: "opacity"; to: 1; duration: 400 }

    ParallelAnimation {
      id: fade
      NumberAnimation { target: wpA; property: "opacity"; to: 0; duration: Visual.wp_dur; easing.type: Easing.InOutQuad }
      NumberAnimation { target: wpB; property: "opacity"; to: 1; duration: Visual.wp_dur; easing.type: Easing.OutCubic }
      NumberAnimation { target: wpB; property: "scale"; from: fundo.escIni; to: 1; duration: Math.round(Visual.wp_dur * 1.45); easing.type: Easing.OutCubic }
      NumberAnimation { target: trB; property: "x"; from: fundo.xIni; to: 0; duration: Visual.wp_dur; easing.type: Easing.OutCubic }
      onFinished: { wpA.source = wpB.source; wpA.opacity = 1; wpB.opacity = 0; wpB.scale = 1; trB.x = 0; fundo.ligarAnim() }
    }

    function tipo(u) {                    // "img" = animado que o AnimatedImage toca, "vid" = vídeo, "" = estático
      var e = String(u).split("?")[0].split(".").pop().toLowerCase()
      return (e === "gif" || e === "apng" || e === "webp") ? "img" : (e === "mp4" || e === "webm" || e === "mkv" || e === "mov") ? "vid" : ""
    }
    function paraAnim() {
      revelaAni.stop(); revelaVid.stop()
      wpAni.opacity = 0; wpAni.source = ""
      wpVid.opacity = 0; wpVid.active = false; wpVid.alvo = ""
    }
    function ligarAnim() {
      if (alvoAnim === "") return
      if (tipo(alvoAnim) === "img") wpAni.source = alvoAnim
      else { wpVid.alvo = alvoAnim; wpVid.active = true }
    }
    function reaplicarAnim() {            // Visual.wpanim mudou
      paraAnim(); alvoAnim = (Visual.wpanim === 1 && tipo(fonte) !== "") ? fonte : ""; ligarAnim()
    }
    function trocar(texto) {
      var l = String(texto || "").split("\n")
      var u = (l[0] || "").trim(), p = (l[1] || "").trim()
      if (u !== "" && u.indexOf("://") < 0) u = "file://" + u
      if (p !== "" && p.indexOf("://") < 0) p = "file://" + p
      if (u === fonte) return
      fonte = u
      paraAnim()
      var t = tipo(u)
      alvoAnim = (t !== "" && Visual.wpanim === 1) ? u : ""
      var est = t === "vid" ? p : u       // imagem estática por baixo (o vídeo usa a miniatura)
      if (est === "") {                   // sem wallpaper (ou vídeo sem miniatura): fica só a cor do tema
        fade.stop(); wpA.source = ""; wpB.source = ""; wpA.opacity = 0; wpB.opacity = 0
        ligarAnim(); return
      }
      if (String(wpA.source) === "" || Visual.wp_trans === "nenhuma" || Visual.wp_dur <= 0) {   // primeira imagem ou sem transição
        fade.stop(); wpB.opacity = 0; wpB.scale = 1; trB.x = 0
        wpA.source = est; wpA.opacity = 1
        ligarAnim(); return
      }
      escIni = Visual.wp_trans === "zoom" ? 1.045 : 1
      xIni = Visual.wp_trans === "deslizar" ? width * 0.25 : 0
      wpB.source = est; wpB.opacity = 0; wpB.scale = escIni; trB.x = xIni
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
    Connections { target: Visual; function onWpanimChanged() { fundo.reaplicarAnim() } }
    // trocar sozinho (Configurações > Wallpaper)
    Timer { interval: Math.max(1, Visual.wp_auto) * 60000; running: Visual.wp_auto > 0; repeat: true
      onTriggered: Quickshell.execDetached([bar.ctl, "wallnext"]) }
  }

  IpcHandler {                         // chamado pelo tx-ctl volstep (teclas de volume)
    target: "vol"
    function mostrar(p: int): void { bar.volPop = p; dVol.texto = String(p); bar.volVisivel = true; volTimer.restart() }
  }
  IpcHandler {                         // atalhos do compositor / terminal
    target: "panel"
    function barra(v: int): void { bar.semBarra = v === 0 }
    function visao(): void { if (bar.visaoAberta) bar.visaoAberta = false; else pJan.running = true }
    function visaoFechar(): void { bar.visaoAberta = false }
    function apps(): void { bar.aberto = false; bar.appsAberto = true }
    function fechar(): void { bar.aberto = false; bar.appsAberto = false }
    function config(): void { bar.mostrar("config") }
    function tema(): void { Tema.recarregar() }
    function visuais(): void { Visual.recarregar(true) }     // tx-visual preset load
    // ações dos gestos (Configurações > Gestos)
    function painel(): void { bar.mostrar("paginas") }
    function aba(k: string): void { bar.aberto = true; bar.irAba(k) }     // modo cards: inicio | rede | midia | sistema | clima | notif | agenda | janela | ajustes
    function notif(): void { bar.mostrar("notif") }
    function terminal(): void { Quickshell.execDetached(["foot"]) }
    function tarefas(): void { bar.mostrar("todo") }
    function teclado(): void { Quickshell.execDetached(["tx-ctl", "kbd"]) }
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
    WlrLayershell.keyboardFocus: (bar.aberto && (cfg.teclado || bar.vista === "todo")) ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    anchors { top: Visual.pos !== "base"; bottom: Visual.pos === "base"; left: true; right: true }
    // a camada overlay ja e deslocada pela zona exclusiva da barra: margem 0 encosta nela
    margins { top: 0; bottom: 0; left: Visual.margem; right: Visual.margem }
    implicitHeight: Math.max(560, bar.painelAltura + 6)
    exclusiveZone: 0
    focusable: bar.aberto && (cfg.teclado || bar.vista === "todo")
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
      radius: Visual.praio; color: bar.cFundoPainel; border.width: 2; border.color: bar.cCartao
      Row { anchors.centerIn: parent; spacing: 14
        Txt { text: bar.volPop === 0 ? "\uf026" : bar.volPop < 50 ? "\uf027" : "\uf028"; color: bar.cRose; font.pixelSize: Visual.fs(26); width: 34 }
        Rectangle { width: 220; height: 12; radius: 6; color: bar.cCartao; anchors.verticalCenter: parent.verticalCenter
          Rectangle { width: parent.width * bar.volPop / 100; height: parent.height; radius: 6; color: bar.cRose } }
        Txt { text: bar.volPop + "%"; width: 56 } } }

    Loader {                           // cartões de notificação (Notificacoes.qml)
      id: nt
      source: "Notificacoes.qml"
      property bool mostrando: item ? item.temCartao : false
      width: Visual.notif_larg; height: item ? item.altura : 0
      x: Visual.notif_pos === "esquerda" ? 0 : Visual.notif_pos === "centro" ? (parent.width - width) / 2 : parent.width - width
      y: Visual.pos === "base" ? parent.height - height : 0
      onLoaded: item.fonte = bar.fonte }
    Binding { target: nt.item; property: "silencio"; value: bar.pausado; when: nt.item !== null }
    Binding { target: nt.item; property: "mostrar"; value: !bar.aberto; when: nt.item !== null }

  // ---------- painel ----------
  Rectangle {
    id: cx
    width: parent.width; height: bar.painelAltura - 6; y: Visual.pos === "base" ? parent.height - height + (bar.aberto ? 0 : 24) : (bar.aberto ? 0 : -24); opacity: bar.aberto ? 1 : 0
    Behavior on y { NumberAnimation { duration: Visual.anim; easing.type: Visual.ease() } }
    Behavior on opacity { NumberAnimation { duration: Visual.anim; easing.type: Easing.OutCubic } }
    radius: Visual.praio; color: bar.cFundoPainel; border.width: 2; border.color: bar.cCartao; clip: true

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

    Rectangle {                        // barra lateral do modo cards: Início, abas escolhidas e Ajustes
      id: lateral
      visible: bar.cartoes
      z: 50
      width: bar.larguraLateral
      anchors.top: parent.top; anchors.bottom: parent.bottom
      anchors.left: Visual.p_lado === "dir" ? undefined : parent.left
      anchors.right: Visual.p_lado === "dir" ? parent.right : undefined
      color: "transparent"
      Rectangle { width: 1; anchors.top: parent.top; anchors.bottom: parent.bottom; anchors.topMargin: 14; anchors.bottomMargin: 14; color: bar.cCartao
        anchors.right: Visual.p_lado === "dir" ? undefined : parent.right
        anchors.left: Visual.p_lado === "dir" ? parent.left : undefined }
      AbaBotao { id: abaIni; x: 4; y: 8; width: parent.width - 9; glifo: "\uf015"; nome: "Início"; ativa: bar.abaAtiva("inicio"); onToque: bar.irAba("inicio") }
      Flickable { x: 4; width: parent.width - 9; anchors.top: abaIni.bottom; anchors.topMargin: 4; anchors.bottom: abaAjustes.top; anchors.bottomMargin: 4
        clip: true; contentHeight: colAbas.height; boundsBehavior: Flickable.StopAtBounds
        Column { id: colAbas; width: parent.width; spacing: 2
          Repeater { model: bar.abasAtivas
            AbaBotao { required property string modelData; width: colAbas.width
              glifo: bar.abaGlifo(modelData); nome: bar.abaNome(modelData); ativa: bar.abaAtiva(modelData); selo: bar.abaSelo(modelData)
              onToque: bar.irAba(modelData) } } } }
      AbaBotao { id: abaAjustes; x: 4; width: parent.width - 9; anchors.bottom: parent.bottom; anchors.bottomMargin: 8
        glifo: "\uf013"; nome: "Ajustes"; ativa: bar.abaAtiva("ajustes"); onToque: bar.irAba("ajustes") }
    }

    // --- abas deslizáveis ---
    Vista { nome: "paginas"; ordem: 0; anchors.fill: parent
    Item {                             // modo cards: Início, Rede, Mídia, Sistema e Clima ao lado da barra lateral
      id: areaCards
      visible: bar.cartoes
      anchors.fill: parent
      anchors.leftMargin: bar.mEsq; anchors.rightMargin: bar.mDir; anchors.topMargin: 14; anchors.bottomMargin: 14

      Aba { nome: "inicio"; anchors.fill: parent
        Flickable { anchors.fill: parent; clip: true; contentHeight: fluxoIni.height; boundsBehavior: Flickable.StopAtBounds
          Flow { id: fluxoIni; width: parent.width; spacing: Visual.p_gap
            Cartao { width: bar.larg(9); height: 96; tocavel: true; onToque: bar.mostrarAba("clima")
              Column { anchors.left: parent.left; anchors.leftMargin: 18; anchors.verticalCenter: parent.verticalCenter
                Txt { text: bar.hora(); font.pixelSize: Visual.fs(38); font.bold: true; color: bar.cRose }
                Txt { text: Qt.locale("pt_BR").toString(bar.agora, "dddd, d 'de' MMMM"); font.pixelSize: Visual.fs(14); color: bar.cSub } }
              Column { anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter; spacing: 2
                Txt { anchors.right: parent.right; text: "\uf0c2  " + (bar.wth.t || "?").replace("+", ""); font.pixelSize: Visual.fs(22); color: bar.cFoam }
                Txt { anchors.right: parent.right; text: bar.wth.c || ""; font.pixelSize: Visual.fs(13); color: bar.cSub } } }
            CartaoSlider { width: bar.larg(9); height: 64; glifo: "\uf028"; valor: Number(dVol.texto) || 50
              onSolto: function (x) { Quickshell.execDetached(["tx-ctl", "vol", String(x)]) } }
            CartaoSlider { width: bar.larg(9); height: 64; glifo: "\uf185"; de: 20; valor: Number(dBri.texto) || 60
              onSolto: function (x) { Quickshell.execDetached(["tx-ctl", "bri", String(x)]) } }
            Repeater { model: bar.togAtivos
              Ladrilho { required property string modelData; width: bar.larg(1); height: 84
                glifo: bar.togGlifo(modelData); nome: bar.togNome(modelData); estado: bar.togEstado(modelData); ligado: bar.togLigado(modelData)
                onToque: bar.togAcao(modelData) } }
            Medidor { width: bar.larg(1); height: 108; tocavel: true; onToque: bar.mostrarAba("sistema")
              glifo: bar.iconeBateria(bar.bt.p || 0, bar.bt.s); titulo: "bateria"; numero: (bar.bt.p || 0) + "%"; legenda: bar.estadoBat()
              fracao: (bar.bt.p || 0) / 100; realce: bar.corBat() }
            Medidor { width: bar.larg(1); height: 108; glifo: "\uf2db"; titulo: "memória"; numero: (bar.sy.ramp || 0) + "%"; legenda: bar.sy.ram || ""
              fracao: (bar.sy.ramp || 0) / 100; realce: bar.cRose }
            Medidor { width: bar.larg(1); height: 108; glifo: "\uf0a0"; titulo: "armazenamento"; numero: (bar.sy.diskp || 0) + "%"; legenda: bar.sy.disk || ""
              fracao: (bar.sy.diskp || 0) / 100; realce: bar.cPine }
          } } }

      Aba { nome: "rede"; anchors.fill: parent
        Flickable { anchors.fill: parent; clip: true; contentHeight: fluxoRede.height; boundsBehavior: Flickable.StopAtBounds
          Flow { id: fluxoRede; width: parent.width; spacing: Visual.p_gap
            Cartao { width: bar.larg(9); height: 104; tocavel: true; onToque: bar.radio("wifi")
              Row { anchors.fill: parent; anchors.margins: 16; spacing: 14
                Txt { anchors.verticalCenter: parent.verticalCenter; width: 44; text: "\uf1eb"; font.pixelSize: Visual.fs(34); color: bar.radioOn("wifi") ? bar.cFoam : bar.cMudo }
                Column { anchors.verticalCenter: parent.verticalCenter; width: parent.width - 58
                  Txt { width: parent.width; elide: Text.ElideRight; font.bold: true
                    text: bar.wf.on === 1 ? bar.wf.s : (bar.radioOn("wifi") ? "ligado, sem conexão" : "desligado") }
                  Txt { width: parent.width; elide: Text.ElideRight; font.pixelSize: Visual.fs(14); color: bar.cSub
                    text: bar.wf.on === 1 ? bar.wf.r + " dBm  ·  " + bar.wf.v + " Mb/s  ·  " + (bar.wf.f > 5000 ? "5 GHz" : "2,4 GHz") : "toque para " + (bar.radioOn("wifi") ? "desligar" : "ligar") } } } }
            Ladrilho { width: bar.larg(1); height: 92; glifo: "\uf294"; nome: "Bluetooth"; estado: bar.estadoRadio("bt"); ligado: bar.radioOn("bt"); onToque: bar.radio("bt") }
            Ladrilho { width: bar.larg(1); height: 92; glifo: "\uf012"; nome: "Dados móveis"; estado: bar.estadoRadio("dados"); ligado: bar.radioOn("dados"); onToque: bar.radio("dados") }
            Ladrilho { width: bar.larg(1); height: 92; glifo: "\uf072"; nome: "Modo avião"; estado: bar.estadoRadio("aviao"); ligado: bar.radioOn("aviao"); onToque: bar.radio("aviao") }
            Cartao { width: bar.larg(9); height: 56; tocavel: true; onToque: bar.android("android.settings.WIFI_SETTINGS")
              Txt { anchors.centerIn: parent; text: "\uf1eb  ajustes de Wi-Fi do Android"; font.pixelSize: Visual.fs(16); color: bar.cSub } }
            Cartao { width: bar.larg(9); height: 56; tocavel: true; onToque: bar.android("android.settings.BLUETOOTH_SETTINGS")
              Txt { anchors.centerIn: parent; text: "\uf294  ajustes de Bluetooth do Android"; font.pixelSize: Visual.fs(16); color: bar.cSub } }
            Txt { visible: bar.rd.root !== 1; width: parent.width; wrapMode: Text.Wrap; color: bar.cMudo; font.pixelSize: Visual.fs(13)
              text: "Sem root agora: os botões abrem o painel do Android em vez de ligar e desligar direto." }
          } } }

      Aba { nome: "midia"; anchors.fill: parent
        Cartao { anchors.fill: parent; clip: true
          Loader { id: midiaC; anchors.fill: parent; source: "Midia.qml"; onLoaded: item.fonte = bar.fonte }
          Binding { target: midiaC.item; property: "ativo"; when: midiaC.item !== null
            value: bar.aberto && bar.cartoes && bar.vista === "paginas" && bar.aba === "midia" }
          Txt { anchors.centerIn: parent; visible: midiaC.status !== Loader.Ready; color: bar.cMudo; text: "\uf001  mídia indisponível" } } }

      Aba { nome: "sistema"; anchors.fill: parent
        Flickable { anchors.fill: parent; clip: true; contentHeight: fluxoSis.height; boundsBehavior: Flickable.StopAtBounds
          Flow { id: fluxoSis; width: parent.width; spacing: Visual.p_gap
            Medidor { width: bar.larg(9); height: 112; glifo: bar.iconeBateria(bar.bt.p || 0, bar.bt.s); titulo: "bateria"; numero: (bar.bt.p || 0) + "%"; legenda: bar.detalheBat()
              fracao: (bar.bt.p || 0) / 100; realce: bar.corBat() }
            Medidor { width: bar.larg(bar.meia()); height: 112; glifo: "\uf2db"; titulo: "memória"; numero: (bar.sy.ramp || 0) + "%"; legenda: bar.sy.ram || ""
              fracao: (bar.sy.ramp || 0) / 100; realce: bar.cRose }
            Medidor { width: bar.larg(bar.meia()); height: 112; glifo: "\uf0a0"; titulo: "armazenamento"; numero: (bar.sy.diskp || 0) + "%"; legenda: bar.sy.disk || ""
              fracao: (bar.sy.diskp || 0) / 100; realce: bar.cPine }
          } } }

      Aba { nome: "clima"; anchors.fill: parent
        Cartao { anchors.fill: parent
          Column { anchors.centerIn: parent; width: parent.width - 32; spacing: 6
            Txt { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: bar.hora(); font.pixelSize: Visual.fs(64); font.bold: true; color: bar.cRose }
            Txt { width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; color: bar.cSub
              text: Qt.locale("pt_BR").toString(bar.agora, "dddd, d 'de' MMMM") }
            Txt { width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; font.pixelSize: Visual.fs(24); color: bar.cFoam
              text: "\uf0c2  " + (bar.wth.t || "?").replace("+", "") + "   " + (bar.wth.c || "") }
            Txt { width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; font.pixelSize: Visual.fs(15); color: bar.cSub
              text: "sensação " + (bar.wth.f || "?") + "   vento " + (bar.wth.w || "?") + "   umidade " + (bar.wth.h || "?") }
            Txt { width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; font.pixelSize: Visual.fs(14); color: bar.cMudo; text: "\uf124  " + (bar.wth.l || "definir o local") + "  (toque para mudar)"
              MouseArea { anchors.fill: parent; anchors.margins: -10; onClicked: { bar.vista = "config"; cfg.sub = "clima" } } } } } }
    }

    SwipeView {
      id: paginas
      visible: !bar.cartoes; enabled: !bar.cartoes
      anchors.fill: parent; anchors.bottomMargin: 28

      // ferramentas (página 0)
      Item {
        Column { anchors.centerIn: parent; spacing: 14
          Row { spacing: 14
            Txt { text: "\uf028"; color: bar.cRose; font.pixelSize: Visual.fs(26); width: 36; anchors.verticalCenter: parent.verticalCenter }
            Barra { width: 560; from: 0; to: 100; value: Number(dVol.texto) || 50
              onPressedChanged: if (!pressed) Quickshell.execDetached(["tx-ctl", "vol", String(Math.round(value))]) } }
          Row { spacing: 14
            Txt { text: "\uf185"; color: bar.cRose; font.pixelSize: Visual.fs(26); width: 36; anchors.verticalCenter: parent.verticalCenter }
            Barra { width: 560; from: 20; to: 100; value: Number(dBri.texto) || 60
              onPressedChanged: if (!pressed) Quickshell.execDetached(["tx-ctl", "bri", String(Math.round(value))]) } }
          Row { spacing: 8
          Rectangle { width: 546; height: 56; radius: 18; color: bar.cCartao
            Txt { x: 18; width: parent.width - 36; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; font.pixelSize: Visual.fs(17)
              color: bar.wf.on === 1 ? bar.cFoam : bar.cMudo
              text: bar.wf.on === 1 ? "\uf1eb  " + bar.wf.s + "   " + bar.wf.r + " dBm   " + bar.wf.v + " Mb/s   " + (bar.wf.f > 5000 ? "5G" : "2.4G") : "\uf1eb  sem Wi-Fi" }
            MouseArea { anchors.fill: parent
              onClicked: { Quickshell.execDetached(["sh", "-c", "timeout -s KILL 10 am start -a android.settings.panel.action.INTERNET_CONNECTIVITY </dev/null >/dev/null 2>&1"]); bar.aberto = false } } }
          Rectangle { width: 56; height: 56; radius: 18; color: bar.radioOn("bt") ? bar.cPine : bar.cCartao
            Txt { anchors.centerIn: parent; text: "\uf294"; font.pixelSize: Visual.fs(22); color: bar.radioOn("bt") ? Tema.base : bar.cTexto }
            MouseArea { anchors.fill: parent; onClicked: { bar.tocar(); bar.radio("bt") } } }
          }
          Row { spacing: 6
            Icone { glifo: "\uf0eb"; largura: 92; alto: 84; tamanho: 32; fundo: bar.tg.torch === 1 ? bar.cPine : bar.cCartao
              onToque: { Quickshell.execDetached(["setsid", "-f", "sh", "-c", "exec tx-ctl torch </dev/null >/dev/null 2>&1"]); dTog.atualizar() } }
            Item { id: botaoToque; width: 92; height: 84
              readonly property var m: ({ direct: ["\udb81\udf41", "toque", Tema.foam], trackpad: ["\udb81\udff8", "trackpad", Tema.iris],
                                          simulated: ["\udb80\udf7d", "mouse", Tema.gold] })[bar.tg.modo] || ["\uf25a", "modo", bar.cTexto]
              Rectangle { anchors.fill: parent; anchors.margins: 3; radius: 16; color: bar.cCartao; border.width: 2; border.color: botaoToque.m[2] }
              Column { anchors.centerIn: parent
                Txt { anchors.horizontalCenter: parent.horizontalCenter; text: botaoToque.m[0]; color: botaoToque.m[2]; font.pixelSize: Visual.fs(32) }
                Txt { anchors.horizontalCenter: parent.horizontalCenter; text: botaoToque.m[1]; color: botaoToque.m[2]; font.pixelSize: Visual.fs(14) } }
              Timer { id: releTog; interval: 700; onTriggered: dTog.atualizar() }
              MouseArea { anchors.fill: parent; onClicked: { Quickshell.execDetached(["tx-ctl", "touchmode"]); releTog.restart() } } }
            Icone { glifo: bar.pausado ? "\uf1f6" : "\uf0f3"; largura: 92; alto: 84; tamanho: 32; fundo: bar.pausado ? bar.cPine : bar.cCartao
              onToque: bar.alternarDnd() }
            Icone { glifo: bar.togGlifo("print"); largura: 92; alto: 84; tamanho: 32; fundo: bar.cCartao; onToque: bar.togAcao("print") }
            Icone { glifo: bar.togGlifo("rec"); largura: 92; alto: 84; tamanho: 32; fundo: bar.tg.rec === 1 ? bar.cLove : bar.cCartao; onToque: bar.togAcao("rec") }
            Icone { glifo: "\uf120"; largura: 92; alto: 84; tamanho: 32; fundo: bar.cCartao
              onToque: { Quickshell.execDetached(["foot"]); bar.aberto = false } }
            Icone { glifo: "\uf013"; largura: 92; alto: 84; tamanho: 32; fundo: bar.cCartao
              onToque: bar.vista = "config" }
          }
        }
      }
      // clima, hora e data (página 1)
      Item {
        Column { anchors.centerIn: parent; spacing: 6
          Txt { anchors.horizontalCenter: parent.horizontalCenter; text: bar.hora()
            font.pixelSize: Visual.fs(64); font.bold: true; color: bar.cRose }
          Txt { anchors.horizontalCenter: parent.horizontalCenter; color: bar.cSub
            text: Qt.locale("pt_BR").toString(bar.agora, "dddd, d 'de' MMMM") }
          Item { width: 1; height: 14 }
          Txt { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: Visual.fs(30); color: bar.cFoam
            text: "\uf0c2  " + (bar.wth.t || "?") + "  " + (bar.wth.c || "") }
          Txt { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: Visual.fs(15); color: bar.cSub
            text: "\uf2c9 " + (bar.wth.f || "?") + "   \uf72e " + (bar.wth.w || "?") + "   \uf043 " + (bar.wth.h || "?") }
        }
      }

      // mídia + cava (página 2)
      Item {
        Loader { id: midia; anchors.fill: parent; source: "Midia.qml"
          onLoaded: item.fonte = bar.fonte }
        Binding { target: midia.item; property: "ativo"; when: midia.item !== null
          value: bar.aberto && bar.vista === "paginas" && !bar.cartoes && paginas.currentIndex === bar.pgMidia }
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
                font.pixelSize: Visual.fs(28); color: parent.modelData.c }
              Txt { anchors.horizontalCenter: parent.horizontalCenter; text: parent.modelData.n
                font.pixelSize: Visual.fs(44); font.bold: true; color: parent.modelData.c }
              Txt { anchors.horizontalCenter: parent.horizontalCenter; text: parent.modelData.t
                font.pixelSize: Visual.fs(13); color: bar.cSub }
            }
          }
        }
      }

    }

    PageIndicator {
      visible: !bar.cartoes
      count: paginas.count; currentIndex: paginas.currentIndex
      anchors.bottom: parent.bottom; anchors.bottomMargin: 6; anchors.horizontalCenter: parent.horizontalCenter
      delegate: Rectangle { required property int index
        implicitWidth: 10; implicitHeight: 10; radius: 5
        color: index === paginas.currentIndex ? bar.cRose : bar.cMudo }
    }
    }

    // --- janela em foco (opera no cliente focado do mango) ---
    Vista {
      id: jan
      nome: "janela"; ordem: 1
      anchors.fill: parent; anchors.margins: 14; anchors.leftMargin: bar.mEsq; anchors.rightMargin: bar.mDir
      Column { anchors.centerIn: parent; spacing: 10
        Row { spacing: 8
          Repeater {
            model: [ { g: "\uf0db", c: "tile" }, { g: "\uf0c9", c: "scroller" },
                     { g: "\uf00a", c: "grid" }, { g: "\uf2d0", c: "monocle" } ]
            Icone { required property var modelData; glifo: modelData.g; largura: Math.floor((jan.width - 40) / 6); alto: 64; tamanho: 26; fundo: bar.cCartao
              onToque: Quickshell.execDetached([bar.ctl, "dispatch", "setlayout," + modelData.c]) }
          }
          Icone { glifo: "\uf2d2"; largura: Math.floor((jan.width - 40) / 6); alto: 64; tamanho: 26; fundo: bar.cCartao
            onToque: Quickshell.execDetached([bar.ctl, "dispatch", "togglefloating"]) }
          Icone { glifo: "\uf065"; largura: Math.floor((jan.width - 40) / 6); alto: 64; tamanho: 26; fundo: bar.cCartao
            onToque: Quickshell.execDetached([bar.ctl, "dispatch", "togglefullscreen"]) }
        }
        Row { spacing: 8
          Txt { text: "\uf061  enviar para"; color: bar.cSub; width: 150; anchors.verticalCenter: parent.verticalCenter }
          Repeater {
            model: 4
            Icone { required property int index; glifo: String(index + 1); largura: Math.floor((jan.width - 190) / 4); alto: 64; tamanho: 26; fundo: bar.cCartao
              onToque: Quickshell.execDetached([bar.ctl, "dispatch", "tagsilent," + (index + 1) + ",0"]) }
          }
        }
        Icone { glifo: "\uf00d  fechar janela"; largura: jan.width; alto: 64; tamanho: 22; cor: bar.cLove; fundo: Qt.alpha(bar.cLove, 0.2)
          onToque: { Quickshell.execDetached([bar.ctl, "dispatch", "killclient"]); bar.aberto = false } }
      }
    }

    // --- notificações (sino) ---
    Vista {
      nome: "notif"; ordem: 2
      anchors.fill: parent; anchors.margins: 14; anchors.leftMargin: bar.mEsq; anchors.rightMargin: bar.mDir
      property var itens: nt.item ? nt.item.lista.values.slice().reverse() : []
      Row { id: nTopo; spacing: 8
        Txt { text: "\uf0f3  notificações"; color: bar.cRose; width: Math.max(120, parent.parent.width - 316); anchors.verticalCenter: parent.verticalCenter }
        Icone { glifo: bar.pausado ? "\uf1f6" : "\uf0f3"; largura: 150; alto: 52; tamanho: 24; cor: bar.pausado ? bar.cLove : bar.cTexto; fundo: bar.cCartao
          onToque: bar.alternarDnd() }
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
            Txt { text: modelData.appName; font.pixelSize: Visual.fs(13); color: bar.cSub }
            Txt { text: modelData.summary; font.bold: true; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight }
            Txt { text: modelData.body; font.pixelSize: Visual.fs(16); color: bar.cSub; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight }
          }
          MouseArea { anchors.fill: parent; onClicked: modelData.dismiss() }
        }
      }
      Txt { anchors.centerIn: parent; visible: parent.itens.length === 0; color: bar.cMudo; text: "\uf0f3  nenhuma notificação" }
    }

    // --- calendário (abre ao tocar na hora) ---
    Vista {
      id: cal
      nome: "calendario"; ordem: 3
      anchors.fill: parent; anchors.margins: 14; anchors.leftMargin: bar.mEsq; anchors.rightMargin: bar.mDir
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
      Item { anchors.right: parent.right; anchors.top: parent.top; width: 56; height: 44    // abre a lista de tarefas
        Icone { anchors.fill: parent; glifo: "\uf0ae"; largura: 56; cor: bar.cRose; onToque: bar.vista = "todo" }
        Txt { visible: bar.pendentes > 0; anchors.right: parent.right; anchors.top: parent.top; anchors.rightMargin: 4; text: bar.pendentes
          font.bold: true; font.pixelSize: Visual.fs(13); color: bar.cLove } }
      Grid { anchors.top: cab.bottom; anchors.topMargin: 6; columns: 7
        Repeater { model: ["D", "S", "T", "Q", "Q", "S", "S"]
          Txt { required property string modelData; width: cal.width / 7; height: 28
            horizontalAlignment: Text.AlignHCenter; text: modelData; color: bar.cSub; font.pixelSize: Visual.fs(15) } }
        Repeater { model: 42
          Item { required property int index
            property int dia: index - cal.primeiro + 1
            width: cal.width / 7; height: 36
            Rectangle { anchors.centerIn: parent; width: 36; height: 32; radius: 10; color: bar.cPine
              visible: cal.mes === 0 && parent.dia === bar.agora.getDate() }
            Txt { anchors.centerIn: parent; font.pixelSize: Visual.fs(16)
              visible: parent.dia >= 1 && parent.dia <= cal.dias; text: parent.dia } }
        }
      }
    }

    // --- tarefas ---
    Vista {
      id: todo
      nome: "todo"; ordem: 4
      anchors.fill: parent; anchors.margins: 14; anchors.leftMargin: bar.mEsq; anchors.rightMargin: bar.mDir
      property bool confirmaTudo: false      // sem nenhuma marcada, limpar pede um segundo toque
      Timer { id: rearmaTodo; interval: 3000; onTriggered: todo.confirmaTudo = false }
      function limpar() {
        var marcadas = bar.tarefas.some(function (x) { return x.ok })
        if (marcadas) { bar.limparTarefas(false); return }
        if (bar.tarefas.length === 0) return
        if (confirmaTudo) { confirmaTudo = false; bar.limparTarefas(true) } else { confirmaTudo = true; rearmaTodo.restart() }
      }
      Row { id: cabTodo; spacing: 14; height: 44
        Icone { glifo: "\uf053"; cor: bar.cRose; onToque: bar.vista = "calendario" }
        Txt { text: "\uf0ae  Tarefas" + (bar.pendentes > 0 ? "  (" + bar.pendentes + ")" : ""); color: bar.cRose; font.bold: true; anchors.verticalCenter: parent.verticalCenter } }
      Row { id: campoTodo; anchors.top: cabTodo.bottom; anchors.topMargin: 6; width: parent.width; spacing: 8
        Rectangle { width: parent.width - 68; height: 52; radius: 16; color: bar.cCartao
          TextInput { id: entTodo; anchors.fill: parent; anchors.margins: 12; anchors.rightMargin: 48; color: bar.cTexto; clip: true; maximumLength: 200
            font.family: bar.fonte; font.pixelSize: Visual.fs(18); selectByMouse: true
            onAccepted: { bar.addTarefa(text); text = "" }
            onActiveFocusChanged: Quickshell.execDetached(["tx-ctl", activeFocus ? "kbdshow" : "kbdhide"]) }
          Txt { visible: entTodo.text === ""; x: 12; anchors.verticalCenter: parent.verticalCenter; text: "nova tarefa..."; color: bar.cMudo; font.pixelSize: Visual.fs(15) }
          Txt { anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter; text: "\uf067"; color: bar.cRose
            MouseArea { anchors.fill: parent; anchors.margins: -12; onClicked: { bar.addTarefa(entTodo.text); entTodo.text = "" } } } }
        Icone { glifo: todo.confirmaTudo ? "\uf071" : "\uf1f8"; largura: 60; alto: 52; tamanho: 20; fundo: bar.cCartao; cor: bar.cLove; onToque: todo.limpar() } }
      ListView { id: lstTodo; anchors.top: campoTodo.bottom; anchors.topMargin: 10; anchors.bottom: parent.bottom; width: parent.width
        clip: true; spacing: 6; boundsBehavior: Flickable.StopAtBounds
        model: bar.tarefas
        delegate: Rectangle { required property var modelData; required property int index
          width: lstTodo.width; height: Math.max(52, rotTar.implicitHeight + 20); radius: 14; color: bar.cCartao
          Rectangle { id: caixaTar; x: 14; anchors.verticalCenter: parent.verticalCenter; width: 28; height: 28; radius: 8
            color: modelData.ok ? bar.cRose : "transparent"; border.width: 2; border.color: modelData.ok ? bar.cRose : bar.cMudo
            Txt { visible: modelData.ok; anchors.centerIn: parent; text: "\uf00c"; color: Tema.base; font.pixelSize: 16 } }
          Txt { id: rotTar; anchors.left: caixaTar.right; anchors.leftMargin: 14; anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter
            text: modelData.t; wrapMode: Text.Wrap; font.strikeout: modelData.ok; color: modelData.ok ? bar.cMudo : bar.cTexto; font.pixelSize: Visual.fs(17) }
          MouseArea { anchors.fill: parent; onClicked: bar.alternarTarefa(index) } } }
      Txt { visible: bar.tarefas.length === 0; anchors.centerIn: lstTodo; text: "nenhuma tarefa"; color: bar.cMudo; font.pixelSize: Visual.fs(16) }
    }

    // --- configurações ---
    Vista {
      id: cfg
      nome: "config"; ordem: 5
      anchors.fill: parent; anchors.margins: 14; anchors.leftMargin: bar.mEsq; anchors.rightMargin: bar.mDir
      property string termo: ""      // busca nos ajustes
      readonly property real cw: width                              // largura útil (muda com as abas laterais)
      readonly property real cw2: Math.floor((width - 12) / 2)
      readonly property real cw4: Math.floor((width - 30) / 4)
      readonly property bool teclado: busca || (bar.vista === "config" && ["", "barra", "notif", "presets", "clima", "captura"].indexOf(sub) >= 0)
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
      Dados { id: dPre; comando: ["tx-visual", "preset", "list"]; cada: 3600000; ativo: bar.aberto && bar.vista === "config" && cfg.sub === "presets" }
      Timer { id: rePre; interval: 700; onTriggered: dPre.atualizar() }
      function salvarPreset() {
        var n = campoPre.text.trim()
        if (n === "") return
        Quickshell.execDetached(["tx-visual", "preset", "save", n]); campoPre.text = ""; rePre.restart()
      }

      property string fam: ""
      property var tm: { try { return JSON.parse(dTemas.texto) } catch (e) { return ({ atual: "", familias: [] }) } }
      property var variantes: { var r = tm.familias.filter(function (x) { return x.f === fam }); return r.length ? r[0].v : [] }
      Dados { id: dTemas; comando: ["tx-tema", "list"]; cada: 60000; ativo: bar.aberto && bar.vista === "config" && cfg.sub === "tema" }
      Process { id: pTema; property string nome: ""; command: ["tx-tema", "set", nome]
        onExited: { dTemas.atualizar(); veu.temaGravado() } }
      ListView { id: lvFam; readonly property bool mostra: cfg.sub === "tema" && cfg.fam === ""
        enabled: mostra; opacity: mostra ? 1 : 0; visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: Visual.durT(); easing.type: Easing.OutCubic } }
        transform: Translate { x: -Visual.offX(lvFam.mostra); Behavior on x { NumberAnimation { duration: Visual.durT(); easing.type: Visual.ease() } } }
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
      ListView { id: lvVar; readonly property bool mostra: cfg.sub === "tema" && cfg.fam !== ""
        enabled: mostra; opacity: mostra ? 1 : 0; visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: Visual.durT(); easing.type: Easing.OutCubic } }
        transform: Translate { x: Visual.offX(lvVar.mostra); Behavior on x { NumberAnimation { duration: Visual.durT(); easing.type: Visual.ease() } } }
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
        Txt { text: "\uf013  " + (cfg.sub === "tema" && cfg.fam !== "" ? cfg.fam : Catalogo.titulo(cfg.sub))
              color: bar.cRose; font.bold: true; anchors.verticalCenter: parent.verticalCenter } }

      Pagina { nome: ""                  // menu: busca + páginas
        Rectangle { width: parent.width; height: 52; radius: 16; color: bar.cCartao
          Txt { x: 14; anchors.verticalCenter: parent.verticalCenter; text: "\uf002"; color: bar.cMudo }
          TextInput { id: campoAj; anchors.fill: parent; anchors.margins: 12; anchors.leftMargin: 44; anchors.rightMargin: 48
            color: bar.cTexto; clip: true; font.family: bar.fonte; font.pixelSize: Visual.fs(18); selectByMouse: true
            onTextChanged: cfg.termo = text
            Keys.onEscapePressed: text = ""
            onActiveFocusChanged: Quickshell.execDetached(["tx-ctl", activeFocus ? "kbdshow" : "kbdhide"]) }
          Txt { visible: campoAj.text === ""; x: 44; anchors.verticalCenter: parent.verticalCenter; text: "buscar ajuste (blur, gestos, fonte...)"; color: bar.cMudo; font.pixelSize: Visual.fs(15) }
          Txt { visible: campoAj.text !== ""; anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter; text: "\uf00d"; color: bar.cSub
            MouseArea { anchors.fill: parent; anchors.margins: -12; onClicked: campoAj.text = "" } } }
        Grid { visible: cfg.termo === ""; columns: 2; spacing: 12
          Repeater { model: Catalogo.paginas
            Icone { required property var modelData; glifo: modelData.g + "  " + modelData.t; largura: cfg.cw2; alto: 72; tamanho: 22; fundo: bar.cCartao
              onToque: { cfg.sub = modelData.sub; if (modelData.sub === "wall") Quickshell.execDetached(["tx-ctl", "wallcache"]) } } } }
        Repeater { model: Catalogo.buscar(cfg.termo); Linha { required property var modelData; d: modelData; mostraPg: true } }
        Txt { visible: cfg.termo !== "" && Catalogo.buscar(cfg.termo).length === 0; text: "nenhum ajuste encontrado"; color: bar.cMudo }
      }
      Pagina { nome: "tiling"
        Txt { text: "layout das janelas deste workspace"; color: bar.cSub; font.pixelSize: Visual.fs(16) }
        Grid { columns: 2; spacing: 10
          Repeater {
            model: [ { t: "\uf0db  lado a lado", c: "tile" }, { t: "\uf0c9  rolagem", c: "scroller" },
                     { t: "\uf00a  grade", c: "grid" }, { t: "\uf2d0  uma janela", c: "monocle" } ]
            Icone { required property var modelData; glifo: modelData.t; largura: cfg.cw2; alto: 64; tamanho: 22; fundo: bar.cCartao
              onToque: Quickshell.execDetached([bar.ctl, "dispatch", "setlayout," + modelData.c]) }
          }
        }
        Txt { text: "espaço entre janelas"; color: bar.cSub; font.pixelSize: Visual.fs(16) }
        Row { spacing: 10
          Repeater {
            model: [0, 4, 8, 14]
            Icone { required property int modelData; glifo: String(modelData); largura: cfg.cw4; alto: 56; tamanho: 22; fundo: bar.cCartao
              onToque: bar.visual("i3_gaps", modelData) }
          }
        }
      }
      Pagina { nome: "wall"
        Item { width: parent.width; height: 42
          Txt { text: "\uf10b  retrato"; color: bar.cSub; font.pixelSize: Visual.fs(16)
            anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter }
          Row { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: 8
            Txt { text: "buscar no wallhaven"; color: bar.cMudo; font.pixelSize: Visual.fs(13)
              anchors.verticalCenter: parent.verticalCenter }
            Icone { glifo: "\uf002"; largura: 54; alto: 42; tamanho: 18; fundo: bar.cCartao
              anchors.verticalCenter: parent.verticalCenter
              onToque: { cfg.busca = true; Qt.callLater(function () { campoBusca.forceActiveFocus() }) } } }
        }
        Tira { width: parent.width; pasta: "wallpapers-v"; destino: "v" }
        Txt { text: "\uf108  paisagem"; color: bar.cSub; font.pixelSize: Visual.fs(16) }
        Tira { width: parent.width; pasta: "wallpapers-h"; destino: "h"; larg: 190; alt: 110 }
        Txt { text: "\uf04b animado (cor + formato)    \uf03e estático"; color: bar.cMudo; font.pixelSize: Visual.fs(14) }
        Icone { glifo: "\uf074  sortear agora"; largura: cfg.cw; alto: 56; tamanho: 20; fundo: bar.cCartao
          onToque: Quickshell.execDetached([bar.ctl, "wallnext"]) }
        Repeater { model: Catalogo.filtrar("wall"); Linha { required property var modelData; d: modelData } }
        Txt { width: parent.width; wrapMode: Text.Wrap; color: bar.cMudo; font.pixelSize: Visual.fs(14)
          text: "Wallpapers animados gastam bateria e CPU: prefira webm/mp4 pequenos ou gif até 720p. Vídeo precisa do QtMultimedia; sem ele fica a imagem parada." }
      }
      // busca no wallhaven.cc: o tx-ctl baixa, detecta o ratio e guarda na pasta certa
      Rectangle {
        id: busca
        visible: cfg.busca
        z: 60
        anchors.fill: parent; anchors.margins: 4
        radius: 18; color: bar.cFundoPainel; border.width: 2; border.color: bar.cCartao
        Column {
          anchors.fill: parent; anchors.margins: 12; spacing: 10
          Row {
            spacing: 8; width: parent.width
            Rectangle {
              width: parent.width - 124; height: 50; radius: 14; color: bar.cCartao
              TextInput {
                id: campoBusca
                anchors.fill: parent; anchors.margins: 12
                color: bar.cTexto; font.family: bar.fonte; font.pixelSize: Visual.fs(18)
                selectByMouse: true; focus: cfg.busca; clip: true
                onAccepted: cfg.pesquisar()
                Keys.onEscapePressed: cfg.busca = false
              }
              Txt { visible: campoBusca.text === ""; x: 12; anchors.verticalCenter: parent.verticalCenter
                text: "o que você procura? (floresta, cidade, anime...)"; color: bar.cMudo; font.pixelSize: Visual.fs(15) }
            }
            Icone { glifo: "\uf002"; largura: 56; alto: 50; tamanho: 20; fundo: bar.cCartao; onToque: cfg.pesquisar() }
            Icone { glifo: "\uf00c"; largura: 56; alto: 50; tamanho: 20; fundo: bar.cCartao; onToque: cfg.busca = false }
          }
          Txt { width: parent.width; height: 20; color: cfg.achados.length ? bar.cSub : bar.cMudo
            font.pixelSize: Visual.fs(14); elide: Text.ElideRight; text: cfg.status }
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
                  Txt { anchors.centerIn: parent; text: modelData.res; font.pixelSize: Visual.fs(13) } }
                MouseArea { anchors.fill: parent; onClicked: cfg.baixar(modelData) }
              }
            }
            Txt { visible: cfg.achados.length === 0; anchors.centerIn: parent; width: parent.width - 40
              horizontalAlignment: Text.AlignHCenter; color: bar.cMudo; font.pixelSize: Visual.fs(14)
              wrapMode: Text.Wrap; text: cfg.buscaDica }
          }
        }
      }
      Pagina { nome: "sessao"
      Grid { columns: 2; spacing: 10
        Icone { glifo: "\uf120  abrir Termux"; largura: cfg.cw2; alto: 72; tamanho: 22; fundo: bar.cCartao
          onToque: { bar.aberto = false
            Quickshell.execDetached(["sh", "-c", 'f=$(grep -lx "Name=Termux" "$PREFIX"/share/applications/*.desktop "$HOME"/.local/share/applications/*.desktop 2>/dev/null | head -1); e=$(grep -m1 "^Exec=" "$f" 2>/dev/null | cut -c6- | sed "s/ *%[a-zA-Z]//g"); if [ -n "$e" ]; then timeout --foreground -s KILL 20 sh -c "$e" </dev/null >/dev/null 2>&1; else timeout -s KILL 10 am start -n com.termux/.app.TermuxActivity </dev/null >/dev/null 2>&1; fi']) } }
        Icone { glifo: "\uf021  reiniciar barras"; largura: cfg.cw2; alto: 72; tamanho: 22; fundo: bar.cCartao
          onToque: { bar.aberto = false; Quickshell.execDetached(["pkill", "-x", "quickshell"]) } }
        Icone { glifo: "\uf2db  GPU: AHB (Mali)"; largura: cfg.cw2; alto: 72; tamanho: 22; fundo: bar.cCartao
          onToque: { Quickshell.execDetached([bar.ctl, "dispatch", "reload_config"]) } }
        Icone { glifo: "\uf021  recarregar compositor"; largura: cfg.cw2; alto: 72; tamanho: 22; fundo: bar.cCartao
          onToque: { bar.aberto = false; Quickshell.execDetached([bar.ctl, "dispatch", "reload_config"]) } }
        Icone { glifo: cfg.armado === "tudo" ? "\uf071  toque de novo" : "\uf01e  reiniciar tudo"; largura: cfg.cw2; alto: 72; tamanho: 22
          cor: bar.cLove; fundo: cfg.armado === "tudo" ? Qt.alpha(bar.cLove, 0.4) : Qt.alpha(bar.cLove, 0.2)
          onToque: { if (cfg.armado === "tudo") { cfg.armado = ""; bar.aberto = false
              Quickshell.execDetached(["sh", "-c", 'pkill -x quickshell; sleep 1; exec tx-ctl boot </dev/null >/dev/null 2>&1'])
            } else { cfg.armado = "tudo"; rearma.restart() } } }
        Icone { glifo: cfg.armado === "fechar" ? "\uf071  toque de novo" : "\uf00d  fechar todas as janelas"; largura: cfg.cw2; alto: 72; tamanho: 20
          cor: bar.cLove; fundo: cfg.armado === "fechar" ? Qt.alpha(bar.cLove, 0.4) : Qt.alpha(bar.cLove, 0.2)
          onToque: { if (cfg.armado === "fechar") { cfg.armado = ""; bar.aberto = false
              Quickshell.execDetached(["tx-ctl", "closeall"])
            } else { cfg.armado = "fechar"; rearma.restart() } } }
      }
      }
      Pagina { nome: "barra"
        Repeater { model: Catalogo.filtrar("barra"); Linha { required property var modelData; d: modelData } }
        Column { width: parent.width; spacing: 6
          Txt { text: "ícone do menu de apps"; color: bar.cSub; font.pixelSize: Visual.fs(16) }
          Flow { width: parent.width; spacing: 6
            Repeater { model: ["\uf1b0", "\uf0c9", "\uf015", "\uf120", "\uf00a", "\uf135", "\uf005", "\uf0e7", "\uf004", "\uf17c", "\uf1d8", "\uf0ac"]
              Icone { required property string modelData; glifo: modelData; largura: 52; alto: 48; tamanho: 24
                fundo: Visual.menu === modelData ? bar.cPine : bar.cCartao; onToque: bar.visual("menu", modelData) } } }
          Row { spacing: 8
            Rectangle { width: cfg.cw - 76 - 150 - 16; height: 52; radius: 16; color: bar.cCartao
              TextInput { id: campoGlifo; anchors.fill: parent; anchors.margins: 12; color: bar.cTexto; clip: true
                font.family: bar.fonte; font.pixelSize: Visual.fs(22); selectByMouse: true
                onAccepted: { var g = Array.from(text.trim())[0]; if (g) bar.visual("menu", g) } }
              Txt { visible: campoGlifo.text === ""; x: 12; anchors.verticalCenter: parent.verticalCenter; text: "digite ou cole um glifo"; color: bar.cMudo; font.pixelSize: Visual.fs(16) } }
            Icone { glifo: "\uf00c"; largura: 76; alto: 52; tamanho: 22; fundo: bar.cCartao
              onToque: { var g = Array.from(campoGlifo.text.trim())[0]; if (g) bar.visual("menu", g) } }
            Icone { glifo: "\uf0ea  colar"; largura: 150; alto: 52; tamanho: 20; fundo: bar.cCartao; onToque: pCola.running = true } }
          Process { id: pCola; command: ["sh", "-c", "timeout -s KILL 5 termux-clipboard-get </dev/null"]
            stdout: StdioCollector { onStreamFinished: { var g = Array.from(text.trim())[0]; if (g) bar.visual("menu", g) } } }
        }
        OrdemEditor { titulo: "itens da esquerda (setas: ordem · ⇄ manda pro outro lado · olho liga/desliga)"; chave: "esq_itens"; todos: bar.todosEsq }
        OrdemEditor { titulo: "itens da direita"; chave: "dir_itens"; todos: bar.todosDir }
      }
      Pagina { nome: "clima"
        Txt { width: parent.width; wrapMode: Text.Wrap; color: bar.cSub; font.pixelSize: Visual.fs(16)
          text: "Agora: " + (bar.wth.l || "descobrindo...") }
        Rectangle { width: parent.width; height: 52; radius: 16; color: bar.cCartao
          TextInput { id: campoCidade; anchors.fill: parent; anchors.margins: 12; anchors.rightMargin: 56; color: bar.cTexto; clip: true; maximumLength: 60
            font.family: bar.fonte; font.pixelSize: Visual.fs(18); selectByMouse: true
            text: bar.cidadeSalva === "gps" ? "" : bar.cidadeSalva
            onAccepted: bar.definirCidade(text)
            onActiveFocusChanged: Quickshell.execDetached(["tx-ctl", activeFocus ? "kbdshow" : "kbdhide"]) }
          Txt { visible: campoCidade.text === ""; x: 12; anchors.verticalCenter: parent.verticalCenter; text: "cidade (ex.: Curitiba ou Paris, FR)"; color: bar.cMudo; font.pixelSize: Visual.fs(15) }
          Txt { anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter; text: "\uf00c"; color: bar.cRose
            MouseArea { anchors.fill: parent; anchors.margins: -12; onClicked: bar.definirCidade(campoCidade.text) } } }
        Icone { glifo: "\uf124  usar o GPS (acompanha onde você está)"; largura: cfg.cw; alto: 56; tamanho: 20; fundo: bar.cidadeSalva === "gps" ? bar.cPine : bar.cCartao
          onToque: bar.definirCidade("gps") }
        Icone { glifo: "\uf0ac  descobrir pelo IP"; largura: cfg.cw; alto: 56; tamanho: 20; fundo: bar.cidadeSalva === "" ? bar.cPine : bar.cCartao
          onToque: bar.definirCidade("ip") }
        Txt { width: parent.width; wrapMode: Text.Wrap; color: bar.cMudo; font.pixelSize: Visual.fs(14)
          text: "A cidade fica só neste aparelho (~/.config/tx/cidade), nunca no repositório. O GPS usa o Termux:API (permissão de localização) e manda só as coordenadas ao wttr.in. Pelo IP, no 4G, o local costuma sair errado." }
      }
      Pagina { nome: "painel"
        Repeater { model: Catalogo.filtrar("painel"); Linha { required property var modelData; d: modelData } }
        OrdemEditor { titulo: "abas da barra lateral (Início e Ajustes ficam sempre; setas mudam a ordem, o olho liga ou desliga)"; chave: "p_abas"; todos: bar.todosAbas; nomes: bar.nomesAbas }
        OrdemEditor { titulo: "botões do Início"; chave: "p_toggles"; todos: bar.todosTog; nomes: bar.nomesTog }
        Txt { width: parent.width; wrapMode: Text.Wrap; color: bar.cMudo; font.pixelSize: Visual.fs(14)
          text: "Com root, Wi-Fi, Bluetooth, dados e modo avião ligam e desligam direto; sem root o botão abre o painel do Android. Também dá para abrir uma aba pelo terminal: quickshell ipc -c tx call panel aba rede" }
      }
      Pagina { nome: "captura"
        Repeater { model: [ { k: "cap_fotos", t: "pasta dos prints" }, { k: "cap_videos", t: "pasta das gravações" } ]
          Column { required property var modelData; width: parent.width; spacing: 6
            Txt { text: modelData.t + " (Enter salva)"; color: bar.cSub; font.pixelSize: Visual.fs(16) }
            Rectangle { width: parent.width; height: 52; radius: 16; color: bar.cCartao
              TextInput { anchors.fill: parent; anchors.margins: 12; color: bar.cTexto; clip: true; font.family: bar.fonte; font.pixelSize: Visual.fs(18); selectByMouse: true
                text: Visual[modelData.k]
                onEditingFinished: if (text.trim() !== "" && text.trim() !== Visual[modelData.k]) Visual.definir(modelData.k, text.trim())
                onActiveFocusChanged: Quickshell.execDetached(["tx-ctl", activeFocus ? "kbdshow" : "kbdhide"]) } } } }
        Repeater { model: Catalogo.filtrar("captura"); Linha { required property var modelData; d: modelData } }
      }
      Pagina { nome: "toque"
        Repeater { model: Catalogo.filtrar("toque"); Linha { required property var modelData; d: modelData } }
        Icone { glifo: "\uf0e7  testar vibração"; largura: cfg.cw; alto: 56; tamanho: 20; fundo: bar.cCartao
          onToque: Quickshell.execDetached([bar.ctl, "vibrar", String(Visual.vibra_ms)]) }
      }
      Pagina { nome: "teclado"
        Repeater { model: Catalogo.filtrar("teclado"); Linha { required property var modelData; d: modelData } }
        Icone { glifo: "\uf0e7  testar som e vibração"; largura: cfg.cw; alto: 56; tamanho: 20; fundo: bar.cCartao
          onToque: Quickshell.execDetached([bar.ctl, "kbdteste"]) }
        Icone { glifo: "\uf11c  abrir ou fechar o teclado agora"; largura: cfg.cw; alto: 56; tamanho: 20; fundo: bar.cCartao
          onToque: Quickshell.execDetached([bar.ctl, "kbd"]) }
        Icone { glifo: "\uf0e2  restaurar o teclado"; largura: cfg.cw; alto: 56; tamanho: 20; fundo: bar.cCartao
          onToque: { Quickshell.execDetached(["tx-visual", "reset", "kb_"]); recVis.restart() } }
        Txt { width: parent.width; wrapMode: Text.Wrap; color: bar.cMudo; font.pixelSize: Visual.fs(14)
          text: "O mostrar e esconder automático precisa de app com text-input-v3 (foot, Firefox/GTK). O som e a vibração vêm do que o teclado imprime ao digitar (wvkbd -o): teclas Shift, Ctrl e troca de camada não fazem feedback. A vibração é instantânea com root (sysfs do vibrador); sem root usa o Termux:API e chega atrasada. Mudar altura, letras, opacidade ou o modo automático recria o teclado." }
      }
      Pagina { nome: "aparencia"
        Repeater { model: Catalogo.filtrar("aparencia"); Linha { required property var modelData; d: modelData } }
      }
      Pagina { nome: "anim"
        Repeater { model: Catalogo.filtrar("anim"); Linha { required property var modelData; d: modelData } }
        Icone { glifo: "\uf0e2  restaurar animações"; largura: cfg.cw; alto: 56; tamanho: 20; fundo: bar.cCartao
          onToque: { Quickshell.execDetached(["tx-visual", "reset", "c_", "curva"]); recVis.restart() } }
      }
      Pagina { nome: "comp"
        Txt { text: "Efeitos do compositor (mango, GPU). Mudanças aplicam na hora; se travar, a tela continua e você pode reabrir."
          color: bar.cMudo; font.pixelSize: Visual.fs(14); width: parent.width; wrapMode: Text.Wrap }
        Repeater { model: Catalogo.filtrar("comp"); Linha { required property var modelData; d: modelData } }
        Icone { glifo: "\uf0e2  restaurar padrões"; largura: cfg.cw; alto: 56; tamanho: 20; fundo: bar.cCartao
          onToque: { Quickshell.execDetached(["tx-visual", "reset", "c_", "i3_"]); recVis.restart() } }
      }
      Pagina { nome: "gestos"
        Txt { text: "O que cada deslize de 3 dedos faz. As bordas da tela continuam livres para o Android; a distância mínima do gesto é do app tx-home."
          color: bar.cMudo; font.pixelSize: Visual.fs(14); width: parent.width; wrapMode: Text.Wrap }
        Repeater { model: Catalogo.filtrar("gestos"); Linha { required property var modelData; d: modelData } }
      }
      Pagina { nome: "notif"
        Repeater { model: Catalogo.filtrar("notif"); Linha { required property var modelData; d: modelData } }
        Column { width: parent.width; spacing: 6
          Txt { width: parent.width; wrapMode: Text.Wrap; text: "apps urgentes (nomes separados por vírgula): nunca somem sozinhos e aparecem mesmo com o não perturbar"; color: bar.cSub; font.pixelSize: Visual.fs(16) }
          Rectangle { width: parent.width; height: 52; radius: 16; color: bar.cCartao
            TextInput { id: campoUrg; anchors.fill: parent; anchors.margins: 12; color: bar.cTexto; clip: true
              font.family: bar.fonte; font.pixelSize: Visual.fs(18); selectByMouse: true
              text: Visual.notif_urg === "-" ? "" : Visual.notif_urg
              onEditingFinished: bar.visual("notif_urg", text.trim() === "" ? "-" : text.trim())
              onActiveFocusChanged: Quickshell.execDetached(["tx-ctl", activeFocus ? "kbdshow" : "kbdhide"]) }
            Txt { visible: campoUrg.text === ""; x: 12; anchors.verticalCenter: parent.verticalCenter; text: "ex.: whatsapp, telegram"; color: bar.cMudo; font.pixelSize: Visual.fs(15) } } }
        Icone { glifo: "\uf0f3  enviar notificação de teste"; largura: cfg.cw; alto: 56; tamanho: 20; fundo: bar.cCartao
          onToque: Quickshell.execDetached(["notify-send", "-a", "tx-home", "Teste", "Cartão de notificação"]) }
      }
      Pagina { nome: "presets"
        Txt { width: parent.width; wrapMode: Text.Wrap; color: bar.cMudo; font.pixelSize: Visual.fs(14)
          text: "Salva a aparência atual (barra, painéis, desfoque, animações, gestos, tema...) com um nome para voltar a ela depois. Wallpapers não entram." }
        Row { spacing: 8; width: parent.width
          Rectangle { width: parent.width - 196; height: 52; radius: 16; color: bar.cCartao
            TextInput { id: campoPre; anchors.fill: parent; anchors.margins: 12; color: bar.cTexto; clip: true; maximumLength: 24
              font.family: bar.fonte; font.pixelSize: Visual.fs(18); selectByMouse: true
              onAccepted: cfg.salvarPreset()
              onActiveFocusChanged: Quickshell.execDetached(["tx-ctl", activeFocus ? "kbdshow" : "kbdhide"]) }
            Txt { visible: campoPre.text === ""; x: 12; anchors.verticalCenter: parent.verticalCenter; text: "nome do preset"; color: bar.cMudo; font.pixelSize: Visual.fs(15) } }
          Icone { glifo: "\uf0c7  salvar"; largura: 188; alto: 52; tamanho: 20; fundo: bar.cCartao; onToque: cfg.salvarPreset() } }
        Repeater { model: dPre.texto.split("\n").filter(function (x) { return x !== "" })
          Rectangle { required property string modelData
            width: parent.width; height: 60; radius: 16; color: bar.cCartao
            Txt { x: 16; anchors.verticalCenter: parent.verticalCenter; text: modelData; width: parent.width - 260; elide: Text.ElideRight }
            Row { anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter
              Icone { glifo: "\uf00c  aplicar"; largura: 150; alto: 52; tamanho: 18; cor: bar.cRose
                onToque: { Quickshell.execDetached(["tx-visual", "preset", "load", modelData]) } }
              Icone { glifo: cfg.armado === "del:" + modelData ? "\uf071" : "\uf1f8"; largura: 70; alto: 52; tamanho: 20; cor: bar.cLove
                onToque: { if (cfg.armado === "del:" + modelData) { cfg.armado = ""; Quickshell.execDetached(["tx-visual", "preset", "del", modelData]); rePre.restart() }
                           else { cfg.armado = "del:" + modelData; rearma.restart() } } } } } }
        Txt { visible: dPre.texto.trim() === ""; text: "nenhum preset salvo ainda"; color: bar.cMudo; font.pixelSize: Visual.fs(15) }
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
      anchors.fill: parent; radius: 24; color: bar.cFundoApps; border.width: 2; border.color: bar.cCartao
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
    Txt { visible: bar.janelas.length === 0; anchors.centerIn: parent; text: "nenhuma janela aberta"; color: bar.cSub; font.pixelSize: Visual.fs(22) }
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
                Txt { anchors.centerIn: parent; text: String(slot.modelData.app || slot.modelData.title || "?").charAt(0).toUpperCase(); font.pixelSize: Visual.fs(44); font.bold: true } } }
            Txt { text: slot.modelData.title; width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; maximumLineCount: 3; wrapMode: Text.Wrap; font.pixelSize: Visual.fs(18) }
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
            Txt { anchors.centerIn: parent; text: "\uf00d"; color: bar.cLove; font.pixelSize: Visual.fs(20) }
            MouseArea { anchors.fill: parent; anchors.margins: -8
              onClicked: { Quickshell.execDetached([bar.ctl, "close", String(slot.modelData.id)])
                bar.janelas = bar.janelas.filter(function (w) { return w.id !== slot.modelData.id }) } }
          }
        }
      }
    }
  }
}
