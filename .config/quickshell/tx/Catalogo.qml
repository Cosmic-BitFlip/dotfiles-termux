pragma Singleton
// Catálogo dos ajustes: cada linha vira um slider ou um grupo de botões nas páginas de Configurações
// e também aparece na busca. Para criar um ajuste novo: uma propriedade em Visual.qml + uma linha aqui.
import Quickshell
import QtQuick

Singleton {
  id: c

  function norm(s) {
    return String(s).toLowerCase().replace(/[áàâãä]/g, "a").replace(/[éèêë]/g, "e").replace(/[íìîï]/g, "i")
      .replace(/[óòôõö]/g, "o").replace(/[úùûü]/g, "u").replace(/ç/g, "c")
  }
  function s(pg, t, k, de, ate, passo, suf, tags) {
    return { tipo: "slide", pg: pg, t: t, k: k, de: de, ate: ate, passo: passo, suf: suf || "", tags: tags || "" }
  }
  function o(pg, t, k, opcoes, tags) { return { tipo: "opc", pg: pg, t: t, k: k, opcoes: opcoes, tags: tags || "" } }

  readonly property var paginas: [
    { sub: "painel", g: "\uf2d0", t: "Painel", tags: "cards abas lateral colunas layout deslizante paginas noctalia botoes inicio" },
    { sub: "tiling", g: "\uf009", t: "Tiling", tags: "layout janelas grade rolagem espaco" },
    { sub: "wall", g: "\uf03e", t: "Wallpaper", tags: "papel de parede fundo animado gif video" },
    { sub: "sessao", g: "\uf011", t: "Sessão", tags: "reiniciar desligar termux fechar tudo" },
    { sub: "tema", g: "\uf1fc", t: "Tema", tags: "cores paleta rose pine" },
    { sub: "barra", g: "\uf0c9", t: "Barra", tags: "workspaces relogio icones ordem itens widgets" },
    { sub: "aparencia", g: "\uf1fc", t: "Aparência", tags: "transparencia opacidade vidro desfoque fonte texto cores" },
    { sub: "anim", g: "\uf144", t: "Animação", tags: "transicao curva velocidade suave" },
    { sub: "comp", g: "\uf2d2", t: "Compositor", tags: "bordas gaps espaco sombra cantos arredondados" },
    { sub: "gestos", g: "\uf256", t: "Gestos", tags: "deslizar tres dedos swipe" },
    { sub: "toque", g: "\uf25a", t: "Toque e texto", tags: "vibrar haptico feedback negrito fonte letra" },
    { sub: "teclado", g: "\uf11c", t: "Teclado", tags: "wvkbd digitar teclas som clique vibrar vibracao haptico feedback automatico altura tamanho fonte opacidade sobrepor" },
    { sub: "clima", g: "\uf0c2", t: "Clima e local", tags: "cidade localizacao gps wttr previsao tempo" },
    { sub: "notif", g: "\uf0f3", t: "Notificações", tags: "avisos cartoes nao perturbe" },
    { sub: "captura", g: "\uf030", t: "Captura", tags: "print screenshot gravar tela video pasta audio" },
    { sub: "presets", g: "\uf0c7", t: "Presets", tags: "salvar perfis conjuntos aparencia" }
  ]
  function titulo(sub) {
    for (var i = 0; i < paginas.length; i++) if (paginas[i].sub === sub) return paginas[i].t
    return "Configurações"
  }

  readonly property var sn: [{ t: "ligado", v: 1 }, { t: "desligado", v: 0 }]
  readonly property var cores: [{ t: "", v: "rose", c: Tema.rose }, { t: "", v: "pine", c: Tema.pine }, { t: "", v: "iris", c: Tema.iris },
                                { t: "", v: "foam", c: Tema.foam }, { t: "", v: "gold", c: Tema.gold }, { t: "", v: "love", c: Tema.love }]
  readonly property var gestoAcoes: [
    { t: "fechar janela", v: "fechar" }, { t: "trocar de app", v: "overview" },
    { t: "workspace seguinte", v: "ws_prox" }, { t: "workspace anterior", v: "ws_ant" },
    { t: "janela p/ seguinte", v: "mover_prox" }, { t: "janela p/ anterior", v: "mover_ant" },
    { t: "painel", v: "painel" }, { t: "menu de apps", v: "apps" }, { t: "notificações", v: "notif" }, { t: "tarefas", v: "tarefas" },
    { t: "teclado", v: "teclado" }, { t: "terminal", v: "terminal" }, { t: "configurações", v: "config" },
    { t: "nenhuma", v: "nenhum" }]

  readonly property var lista: [
    // ---- barra ----
    o("barra", "posição (a barra reinicia ao tocar)", "pos", [{ t: "\uf077  topo", v: "topo" }, { t: "\uf078  base", v: "base" }]),
    s("barra", "altura (a barra reinicia ao soltar)", "alt", 40, 72, 4, " px"),
    s("barra", "tamanho dos ícones", "ico", 16, 30, 1, " px", "icone"),
    s("barra", "espaço do recorte da câmera (o contorno vermelho na barra mostra a reserva)", "cutout", 0, 260, 10, " px", "notch camera"),
    o("barra", "formato", "forma", [{ t: "pílula", v: "pilula" }, { t: "arredondada", v: "medio" }, { t: "reta", v: "reto" }]),
    s("barra", "margem lateral", "margem", 0, 24, 2, " px"),
    s("barra", "borda", "borda", 0, 6, 1, " px"),
    o("barra", "workspaces: estilo", "ws", [{ t: "pílula", v: "pilula" }, { t: "pontos", v: "pontos" }, { t: "linhas", v: "linhas" }, { t: "números", v: "numeros" }, { t: "glifos", v: "glifos" }], "area de trabalho tags"),
    s("barra", "workspaces: quantidade", "wsn", 2, 9, 1, "", "area de trabalho tags"),
    o("barra", "workspaces: cor", "wscor", cores, "area de trabalho tags"),
    o("barra", "relógio", "relogio", [{ t: "24h", v: "24h" }, { t: "12h", v: "12h" }, { t: "com segundos", v: "seg" }], "hora"),
    o("barra", "data junto do relógio", "relogio_data", [{ t: "nenhuma", v: "nenhuma" }, { t: "curta (qui 20)", v: "curta" }, { t: "longa (qui, 20 dez)", v: "longa" }], "hora dia"),
    o("barra", "clima na barra", "clima", [{ t: "mostrar", v: 1 }, { t: "esconder", v: 0 }]),
    o("barra", "bateria", "bat", [{ t: "ícone + %", v: 1 }, { t: "só o ícone", v: 0 }]),
    // ---- aparência ----
    o("aparencia", "cor de destaque", "accent", cores, "cor"),
    s("aparencia", "opacidade da barra", "opac", 20, 100, 5, "%", "transparencia vidro"),
    s("aparencia", "opacidade dos painéis", "opac_painel", 20, 100, 5, "%", "transparencia vidro"),
    s("aparencia", "opacidade do menu de apps", "opac_apps", 20, 100, 5, "%", "transparencia vidro"),
    s("aparencia", "opacidade do terminal (foot)", "term_opac", 30, 100, 5, "%", "transparencia"),
    s("aparencia", "cantos dos painéis", "praio", 0, 40, 2, " px", "arredondado raio"),
    s("aparencia", "tamanho do texto", "fonte_pct", 80, 130, 5, "%", "fonte letra escala"),
    o("aparencia", "desfoque (blur) do compositor, vale para janelas translúcidas", "blur", sn, "vidro"),
    o("aparencia", "desfoque também sob a barra e os painéis", "blur_cam", sn, "vidro"),
    s("aparencia", "intensidade do desfoque", "blur_rad", 1, 15, 1, "", "vidro blur"),
    s("aparencia", "qualidade do desfoque (passes; mais = mais pesado)", "blur_pass", 1, 4, 1, "", "vidro blur"),
    o("aparencia", "desfoque econômico (usa cache, mais leve)", "blur_eco", sn, "vidro blur"),
    o("aparencia", "transição ao trocar de tema", "trans", [{ t: "expandir do toque", v: "expandir" }, { t: "nenhuma", v: "nenhuma" }]),
    // ---- animação ----
    s("anim", "duração dos painéis", "anim", 0, 500, 20, " ms"),
    o("anim", "curva das animações (painéis e janelas)", "curva", [{ t: "padrão", v: "padrao" }, { t: "suave", v: "suave" }, { t: "rápida", v: "rapida" }, { t: "linear", v: "linear" }, { t: "salto", v: "salto" }], "easing"),
    o("anim", "transição entre painéis", "transp", [{ t: "deslizar", v: "deslizar" }, { t: "fade", v: "fade" }, { t: "zoom", v: "zoom" }, { t: "nenhuma", v: "nenhuma" }], "paginas"),
    o("anim", "animações de janela", "c_anim", [{ t: "ligadas", v: 1 }, { t: "desligadas", v: 0 }]),
    o("anim", "ao abrir", "c_open", [{ t: "deslizar", v: "slide-in" }, { t: "crescer", v: "appear" }, { t: "nenhuma", v: "none" }]),
    s("anim", "duração ao abrir", "c_dopen", 0, 600, 20, " ms"),
    o("anim", "ao fechar", "c_close", [{ t: "deslizar", v: "slide-out" }, { t: "encolher", v: "disappear" }, { t: "nenhuma", v: "none" }]),
    s("anim", "duração ao fechar", "c_dclose", 0, 600, 20, " ms"),
    s("anim", "troca de workspace", "c_dtag", 0, 600, 20, " ms"),
    s("anim", "reorganizar janelas (0 = sem animação; pesado)", "c_dmove", 0, 600, 20, " ms"),
    o("anim", "fade ao abrir e fechar", "c_fade", sn),
    // ---- compositor ----
    s("comp", "cantos arredondados das janelas", "c_raio", 0, 30, 1, " px"),
    o("comp", "sombras", "c_sombra", [{ t: "sem", v: 0 }, { t: "suaves", v: 1 }, { t: "fortes", v: 2 }]),
    s("comp", "opacidade das janelas sem foco", "c_inativa", 50, 100, 5, "%"),
    s("comp", "escurecer janelas sem foco", "c_dim", 0, 60, 5, "%"),
    s("comp", "borda das janelas", "i3_borda", 0, 8, 1, " px"),
    s("comp", "espaço entre janelas", "i3_gaps", 0, 30, 1, " px", "gaps"),
    s("comp", "espaço externo", "i3_ext", 0, 40, 2, " px", "gaps"),
    // ---- gestos ----
    o("gestos", "3 dedos para cima", "g_up", gestoAcoes),
    o("gestos", "3 dedos para baixo", "g_down", gestoAcoes),
    o("gestos", "3 dedos para a esquerda", "g_left", gestoAcoes),
    o("gestos", "3 dedos para a direita", "g_right", gestoAcoes),
    // ---- notificações ----
    o("captura", "esperar antes do print", "cap_espera", [{ t: "não", v: 0 }, { t: "3 s", v: 3 }, { t: "5 s", v: 5 }, { t: "10 s", v: 10 }]),
    o("captura", "barra no print", "cap_barra", [{ t: "mostrar", v: 1 }, { t: "esconder", v: 0 }]),
    o("captura", "copiar o print", "cap_copiar", sn),
    o("captura", "gravar o som (PulseAudio)", "cap_audio", sn),
    o("captura", "quadros por segundo", "cap_fps", [{ t: "15", v: 15 }, { t: "30", v: 30 }, { t: "60", v: 60 }]),
    o("captura", "qualidade do vídeo", "cap_crf", [{ t: "alta", v: 20 }, { t: "média", v: 26 }, { t: "leve", v: 32 }]),
    o("captura", "formato do vídeo", "cap_ext", [{ t: "mp4", v: "mp4" }, { t: "mkv", v: "mkv" }]),
    o("notif", "posição dos cartões", "notif_pos", [{ t: "esquerda", v: "esquerda" }, { t: "centro", v: "centro" }, { t: "direita", v: "direita" }]),
    s("notif", "tempo na tela (quando o app não define)", "notif_seg", 2, 20, 1, " s", "duracao"),
    s("notif", "máximo de cartões ao mesmo tempo", "notif_max", 1, 6, 1),
    o("notif", "não perturbar", "dnd", sn, "silencio"),
    // ---- painel ----
    o("painel", "layout do painel", "painel", [{ t: "páginas deslizantes", v: "paginas" }, { t: "cards com abas", v: "cards" }], "cards paginas noctalia layout"),
    o("painel", "abas do modo cards: lado", "p_lado", [{ t: "esquerda", v: "esq" }, { t: "direita", v: "dir" }], "lateral barra"),
    o("painel", "abas do modo cards: aparência", "p_rotulos", [{ t: "só ícones", v: "icones" }, { t: "ícones e nomes", v: "texto" }], "lateral rotulos nomes"),
    o("painel", "ao abrir o painel", "p_aba_ini", [{ t: "sempre no Início", v: "inicio" }, { t: "na última aba", v: "ultima" }], "aba inicial"),
    s("painel", "cards por linha no Início", "p_colunas", 2, 4, 1, "", "colunas grade"),
    s("painel", "altura do painel (modo cards)", "p_altura", 380, 700, 20, " px", "tamanho"),
    s("painel", "espaço entre os cards", "p_gap", 4, 20, 2, " px", "gap"),
    s("painel", "opacidade dos cards", "p_cartao_opac", 20, 100, 5, "%", "transparencia vidro"),
    s("painel", "cantos dos cards", "p_cartao_raio", 0, 32, 2, " px", "arredondado raio"),
    s("painel", "borda dos cards", "p_cartao_borda", 0, 4, 1, " px"),
    // ---- toque e texto ----
    o("toque", "vibrar ao tocar nos botões", "vibra", sn, "haptico feedback"),
    s("toque", "duração da vibração", "vibra_ms", 10, 80, 5, " ms", "haptico"),
    o("toque", "texto em negrito", "negrito", sn, "fonte letra peso"),
    // ---- teclado (wvkbd) ----
    o("teclado", "mostrar e esconder sozinho ao focar um campo de texto", "kb_auto", sn, "automatico auto foco input method"),
    o("teclado", "quando aparece", "kb_overlay", [{ t: "empurra as janelas", v: 0 }, { t: "sobrepõe as janelas", v: 1 }], "exclusivo zona sobrepor"),
    s("teclado", "altura (% da tela)", "kb_altura", 28, 46, 2, "%", "tamanho"),
    s("teclado", "tamanho das letras", "kb_fonte", 16, 30, 1, " pt", "fonte"),
    s("teclado", "opacidade do fundo", "kb_opac", 40, 100, 5, "%", "transparencia vidro"),
    o("teclado", "vibrar ao digitar", "kb_vibra", sn, "haptico feedback"),
    s("teclado", "duração da vibração", "kb_vibra_ms", 10, 80, 5, " ms", "haptico"),
    o("teclado", "som de clique ao digitar", "kb_som", sn, "audio barulho clique"),
    o("teclado", "tipo do som", "kb_som_tipo", [{ t: "estalo", v: "click" }, { t: "macio", v: "soft" }, { t: "grave", v: "thock" }], "clique mecanico"),
    s("teclado", "volume do clique", "kb_vol", 10, 100, 5, "%", "som audio"),
    // ---- notificações (extras) ----
    s("notif", "largura dos cartões", "notif_larg", 300, 640, 20, " px", "tamanho"),
    s("notif", "cantos dos cartões", "notif_raio", 0, 32, 2, " px", "arredondado raio"),
    s("notif", "opacidade dos cartões", "notif_opac", 30, 100, 5, "%", "transparencia vidro"),
    // ---- wallpaper ----
    o("wall", "transição entre wallpapers", "wp_trans", [{ t: "zoom suave", v: "zoom" }, { t: "fade", v: "fade" }, { t: "deslizar", v: "deslizar" }, { t: "nenhuma", v: "nenhuma" }]),
    s("wall", "duração da transição", "wp_dur", 0, 2000, 50, " ms"),
    o("wall", "tocar wallpapers animados (gif, webp, mp4, webm)", "wpanim", sn, "animado video gif"),
    o("wall", "pausar a animação com painéis abertos (economiza bateria)", "wp_pausa", sn, "animado bateria"),
    o("wall", "trocar de wallpaper sozinho", "wp_auto", [{ t: "nunca", v: 0 }, { t: "5 min", v: 5 }, { t: "15 min", v: 15 }, { t: "30 min", v: 30 }, { t: "1 h", v: 60 }, { t: "3 h", v: 180 }], "automatico sortear")
  ]

  function filtrar(pg) { return lista.filter(function (e) { return e.pg === pg }) }
  // busca por título e palavras-chave (sem acento), todas as palavras precisam aparecer
  function buscar(termo) {
    var ws = norm(termo).split(" ").filter(function (x) { return x !== "" })
    if (ws.length === 0) return []
    var todos = paginas.map(function (p) { return { tipo: "pg", pg: "", t: p.t, g: p.g, sub: p.sub, tags: p.tags, k: "" } }).concat(lista)
    return todos.filter(function (e) {
      var h = norm(e.t + " " + e.tags + " " + e.k)
      return ws.every(function (w) { return h.indexOf(w) >= 0 })
    }).slice(0, 14)
  }
}
