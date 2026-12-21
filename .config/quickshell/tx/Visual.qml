pragma Singleton
// Ajustes visuais. Os valores abaixo são só o padrão: o que vale é ~/.config/tx/visual (chave=valor),
// escrito pelo "tx-visual set". O nome de cada propriedade é a própria chave do arquivo.
// c_*, i3_*, blur* e curva geram ~/.cache/tx/mango-visual.conf (compositor mango).
// i3_* é nome histórico do X11: no Wayland vale para borda e espaços das janelas.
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
  // itens da barra: ordem da lista; "!" na frente = escondido
  property string esq_itens: "menu,ws,kbd"
  property string dir_itens: "janela,sino,clima,bat,hora,!redes"
  // aparência geral
  property string accent: "rose"     // rose | pine | iris | foam | gold | love
  property int opac: 88              // opacidade da barra (%)
  property int opac_painel: 88       // opacidade dos painéis (%)
  property int opac_apps: 88         // opacidade do menu de apps (%)
  property int term_opac: 88         // opacidade do fundo do foot (terminal)
  property int praio: 24             // cantos dos painéis
  property int fonte_pct: 100        // escala do texto (%)
  property string trans: "expandir"  // transição de tema: expandir | nenhuma
  // desfoque (blur) do compositor
  property int blur: 0
  property int blur_cam: 0           // também sob barra e painéis
  property int blur_rad: 6
  property int blur_pass: 2
  property int blur_eco: 1           // modo econômico (blur_optimized)
  // animações
  property int anim: 160             // duração da animação dos painéis (ms), 0 = sem
  property string curva: "padrao"    // padrao | suave | rapida | linear | salto
  property string transp: "deslizar" // entre painéis: deslizar | fade | zoom | nenhuma
  // compositor e janelas
  property int c_anim: 1
  property string c_open: "slide-in"
  property string c_odir: "up"
  property string c_close: "slide-out"
  property string c_cdir: "down"
  property int c_dopen: 260
  property int c_dclose: 260
  property int c_dtag: 300
  property int c_dmove: 300
  property int c_move: 1
  property int c_raio: 0
  property int c_sombra: 0
  property int c_fade: 1
  property int c_inativa: 100
  property int c_dim: 0
  property int i3_borda: 3
  property int i3_gaps: 5
  property int i3_ext: 8
  // gestos de 3 dedos (o tx-ctl gesturewatch lê estas chaves)
  property string g_up: "overview"
  property string g_down: "fechar"
  property string g_left: "mover_prox"
  property string g_right: "mover_ant"
  // notificações
  property string notif_pos: "direita"   // esquerda | centro | direita
  property int notif_seg: 6
  property int notif_max: 3
  property string notif_urg: "-"         // apps urgentes (nomes separados por vírgula); "-" = nenhum
  property int dnd: 0                    // não perturbar
  // wallpaper
  property string wp_trans: "zoom"       // zoom | fade | deslizar | nenhuma
  property int wp_dur: 650
  property int wpanim: 1                 // tocar wallpapers animados
  property int wp_pausa: 1               // pausar a animação com painéis abertos
  property int wp_auto: 0                // trocar sozinho a cada N minutos (0 = nunca)

  // painel (Configurações > Painel)
  property string painel: "paginas"      // paginas (deslizante) | cards (único, com abas laterais)
  property string p_lado: "esq"          // lado das abas no modo cards: esq | dir
  property string p_rotulos: "icones"    // abas: icones | texto
  property int p_colunas: 3              // cards por linha no Início
  property int p_altura: 560             // altura do painel no modo cards
  property int p_gap: 8                  // espaço entre cards
  property int p_cartao_opac: 100        // opacidade dos cards (%)
  property int p_cartao_raio: 18
  property int p_cartao_borda: 0
  property string p_aba_ini: "inicio"    // ao abrir: inicio | ultima
  property string p_abas: "rede,midia,sistema,clima,notif,agenda,janela"
  property string p_toggles: "wifi,bt,lanterna,toque,dnd,terminal,config,!aviao,!dados,!teclado"
  // toque e texto
  property int vibra: 0                  // vibrar ao tocar nos botões
  property int vibra_ms: 25
  // teclado virtual (wvkbd): ver Configurações > Teclado. som e vibração são feitos pelo tx-kbdfeel
  property int kb_auto: 1                // aparece sozinho ao focar um campo de texto
  property int kb_overlay: 0             // 1 = sobrepõe as janelas em vez de empurrá-las
  property int kb_altura: 36             // % do lado maior da tela
  property int kb_fonte: 22              // pt
  property int kb_opac: 100              // %
  property int kb_vibra: 1               // vibrar ao digitar
  property int kb_vibra_ms: 25
  property int kb_som: 0                 // clique sonoro ao digitar
  property string kb_som_tipo: "click"   // click | soft | thock
  property int kb_vol: 60
  property int negrito: 0                // texto em negrito
  property string relogio_data: "nenhuma" // data junto do relógio da barra: nenhuma | curta | longa
  // cartões de notificação
  property int notif_larg: 460
  property int notif_raio: 18
  property int notif_opac: 100

  // captura (Configurações > Captura)
  property string cap_fotos: "~/Pictures"
  property string cap_videos: "~/Movies"
  property int cap_espera: 0
  property int cap_barra: 1
  property int cap_copiar: 0
  property int cap_audio: 1
  property int cap_fps: 30
  property int cap_crf: 26
  property string cap_ext: "mp4"

  property var padroes: ({})             // cópia dos valores acima, para o botão de restaurar
  property bool reiniciaSeMudar: false
  readonly property var chaves: ["pos", "alt", "ico", "cutout", "margem", "forma", "borda", "menu", "ws", "wsn", "wscor", "relogio", "clima", "bat", "esq_itens", "dir_itens", "accent", "opac", "opac_painel", "opac_apps", "term_opac", "praio", "fonte_pct", "trans", "blur", "blur_cam", "blur_rad", "blur_pass", "blur_eco", "anim", "curva", "transp", "c_anim", "c_open", "c_odir", "c_close", "c_cdir", "c_dopen", "c_dclose", "c_dtag", "c_dmove", "c_move", "c_raio", "c_sombra", "c_fade", "c_inativa", "c_dim", "i3_borda", "i3_gaps", "i3_ext", "g_up", "g_down", "g_left", "g_right", "notif_pos", "notif_seg", "notif_max", "notif_urg", "dnd", "wp_trans", "wp_dur", "wpanim", "wp_pausa", "wp_auto", "painel", "p_lado", "p_rotulos", "p_colunas", "p_altura", "p_gap", "p_cartao_opac", "p_cartao_raio", "p_cartao_borda", "p_aba_ini", "p_abas", "p_toggles", "vibra", "vibra_ms", "kb_auto", "kb_overlay", "kb_altura", "kb_fonte", "kb_opac", "kb_vibra", "kb_vibra_ms", "kb_som", "kb_som_tipo", "kb_vol", "negrito", "relogio_data", "notif_larg", "notif_raio", "notif_opac", "cap_fotos", "cap_videos", "cap_espera", "cap_barra", "cap_copiar", "cap_audio", "cap_fps", "cap_crf", "cap_ext"]
  Component.onCompleted: {
    var p = {}
    chaves.forEach(function (k) { p[k] = v[k] })
    padroes = p
  }

  Process {
    id: leitor
    running: true
    command: ["cat", Quickshell.env("HOME") + "/.config/tx/visual"]
    stdout: StdioCollector { onStreamFinished: v.carregar(text) }
  }
  // r = true: se posição ou altura da barra mudarem, reinicia o shell (usado ao aplicar um preset)
  function recarregar(r) { reiniciaSeMudar = !!r; leitor.running = true }
  function carregar(t) {
    var po = pos, ao = alt, m = {}
    t.split("\n").forEach(function (l) { var i = l.indexOf("="); if (i > 0) m[l.slice(0, i)] = l.slice(i + 1) })
    for (var k in padroes) {                       // o que não está no arquivo volta ao padrão
      var a = m.hasOwnProperty(k) ? m[k] : padroes[k]
      if (typeof padroes[k] === "number") { a = Number(a); if (isNaN(a)) continue } else a = String(a)
      if (v[k] !== a) v[k] = a
    }
    if (reiniciaSeMudar && (po !== pos || ao !== alt)) Quickshell.execDetached(["sh", "-c", "sleep 0.4; pkill -x quickshell"])
    reiniciaSeMudar = false
  }
  // muda na hora e grava (c_*, i3_*, blur* e curva também regeneram a config do mango)
  function definir(k, x) {
    v[k] = typeof v[k] === "number" ? Number(x) : String(x)
    Quickshell.execDetached(["tx-visual", "set", k, String(x)])
  }

  // ---- ajudas usadas pelo shell ----
  function fs(n) { return Math.max(8, Math.round(n * fonte_pct / 100)) }       // tamanho de texto escalado
  function ease() { return curva === "linear" ? Easing.Linear : curva === "suave" ? Easing.InOutCubic : curva === "rapida" ? Easing.OutQuart : curva === "salto" ? Easing.OutBack : Easing.OutCubic }
  function durT() { return transp === "nenhuma" ? 0 : anim }                   // duração da transição entre painéis
  function offX(ativa) { return (ativa || transp !== "deslizar") ? 0 : 36 }    // deslocamento de quem não está ativo
  function escT(ativa) { return (ativa || transp !== "zoom") ? 1 : 0.94 }
}
