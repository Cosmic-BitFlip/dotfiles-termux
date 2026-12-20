# tx-home — branch `mango` (Wayland com GPU)

Desktop para Android/Termux rodando **mango** (Wayland) com **GPU via
AHardwareBuffer**: barra e painéis em Quickshell, wallpaper com transição,
teclado virtual (wvkbd) e terminal foot transparente.

A branch `main` mantém a versão X11 (Termux:X11 + i3). Esta branch é o
Wayland nativo, desenhado direto na tela do app `tx-home`.

## Instalação (usuário novo)

1. Instale o app **tx-home** no Android:
   https://github.com/Cosmic-BitFlip/tx-home
2. No Termux (F-Droid, Android 10+):

```sh
pkg update
git clone -b mango https://github.com/Cosmic-BitFlip/dotfiles-termux
bash dotfiles-termux/setup.sh
tx-wayland
```

3. Toque em **Home** no app. A tela Wayland abre com a barra e os painéis.
   O `tx-wayland` já grava `~/.tx-home/session` para a Home abrir o Wayland.
   Para voltar ao X11 depois: `printf 'x11\n' > ~/.tx-home/session`.

O `setup.sh` instala os pacotes, a fonte JetBrainsMono Nerd Font e os
binários prontos de `prebuilt/`:

| arquivo | destino |
| --- | --- |
| `mango` + `libwlroots`/`libscenefx` | `$PREFIX/lib/mango-termux/` |
| `mmsg` (IPC do compositor) | `$PREFIX/bin/` |
| `wvkbd-mobintl` (teclado, layout do svkbd + patch memfd) | `$PREFIX/bin/` |

Ele também copia as configurações para `~/.config`, cria os atalhos em
`$PREFIX/bin` (`tx-ctl`, `tx-tema`, `tx-visual`, `tx-wayland`, ...) e gera o
tema/efeitos. Nada existente é perdido: o que já existir vai para
`~/.tx-backup/<data>/`.

## O que tem na barra

- **Workspaces** (pílulas/pontos/números — Ajustes › Barra).
- **Teclado**: cópia do svkbd no wvkbd (5 fileiras, teclas chapadas, fonte
  DejaVu Sans Bold 22 pt — o mesmo tamanho do svkbd, com as dicas `1..0`,
  `@#$_&-+()`, etc. no canto de cada tecla). O ícone abre/fecha na hora (o
  processo fica vivo escondido) e a busca do Wallhaven abre o teclado sozinha.
  **Modo automático** (padrão): o wvkbd sobe escondido com `--auto` e aparece
  sozinho ao focar um campo de texto (precisa de app com text-input-v3, como
  foot e Firefox/GTK; o mango já expõe input-method-v2). Desligar:
  `tx-ctl kbdauto off` (ou `touch ~/.config/tx/kbd-noauto`). O botão da barra
  continua funcionando como override manual.
  **Configurações › Teclado**: automático, sobrepor/empurrar janelas, altura,
  tamanho das letras, opacidade, **vibração** (duração) e **som** (estalo,
  macio, grave; volume). O feedback não é do wvkbd: o `tx-ctl` sobe
  `wvkbd-mobintl -o | tx-kbdfeel`, que lê cada tecla impressa e toca um clique
  (`paplay`) e vibra (com root, escreve direto no sysfs do vibrador por um shell
  root persistente; sem root usa `termux-vibrate`, que chega atrasado). Shift,
  Ctrl e troca de camada não geram feedback porque o `-o` não imprime essas
  teclas. Os ajustes ficam em `~/.config/tx/visual` (`kb_*`) e o `tx-kbdfeel`
  os relê a cada tecla.
  O tamanho acompanha a tela (~1/3), as cores vêm do tema e o teclado fica
  sobreposto (não empurra o wallpaper/janelas para cima).
- **Papel de parede**: Ajustes › Wallpaper mostra as pastas
  `~/.config/wallpapers-v` (retrato) e `wallpapers-h` (paisagem). Tocar em
  qualquer miniatura aplica na hora (mesmo da outra orientação), com fade
  suave; ao girar a tela ele volta para a pasta da orientação atual.
- **Buscar no Wallhaven**: no topo da aba Wallpaper. Busca SFW, mostra
  miniaturas e baixa a imagem com o ratio detectado para a pasta correta.
- **Tema**: troca a paleta (barra, painéis, foot, teclado e bordas do mango) ao
  vivo, com transição.
- **Aparência**: opacidade da barra/painéis e do terminal (foot), formas,
  margens, recorte da câmera, relógio, clima, bateria.
- **Sessão/Compositor**: reiniciar a barra, recarregar o compositor, fechar
  todas as janelas, GPU em uso (`tx-gpu show`).

## Terminal (foot)

`~/.config/foot/foot.ini` só define fonte/padding. Cores e transparência são
regeneradas em `~/.cache/tx/foot.ini` pelo `tx-tema` a cada troca de tema ou
ajuste de opacidade (Ajustes › Aparência › opacidade do terminal).

## Firefox (toque)

O `setup.sh` aplica um bloco de ajustes de toque no `user.js` dos perfis do
Firefox que já existirem (`pointer: coarse`, sem hover, toque longo = menu de
contexto, pinch para zoom e barras finas). Quem abrir o Firefox depois do
setup roda uma vez:

```sh
tx-firefox
```

Rode de novo sempre que quiser reaplicar. O bloco é substituído sem mexer no
resto do `user.js`; depois feche e abra o Firefox.

## Comandos úteis

```sh
tx-wayland            # sobe o compositor (espera a tela Wayland do app)
tx-wayland --restart  # reinicia o compositor
tx-ctl wallset        # reaplica o wallpaper da orientação atual
tx-ctl wallset FOTO   # aplica FOTO agora (o toque na tira usa isso)
tx-ctl wallcache      # pré-gera as versões recortadas dos wallpapers
tx-ctl wallsearch rio # resultados do wallhaven em JSON
tx-ctl walldl URL ID  # baixa e guarda na pasta certa
tx-ctl kbd            # abre/fecha o teclado
tx-ctl kbdshow        # só mostra (usado ao abrir a busca)
tx-ctl kbdhide        # só esconde (sem matar o processo)
tx-ctl kbdreload      # recria o teclado (rotação/tema)
tx-ctl kbdauto [on|off]  # mostrar/esconder automático pelo foco (wvkbd --auto)
tx-ctl kbdteste       # um clique + uma vibração com os ajustes atuais
tx-kbdfeel --gen      # regenera os sons do teclado (~/.cache/tx/kbd-sounds)
tx-firefox            # aplica os ajustes de toque nos perfis do Firefox
tx-tema gen           # regenera tema, cores do mango, foot e teclado
tx-visual apply       # reaplica efeitos/cores do compositor
```

Logs: `~/.tx-home/wayland.log` (compositor), `~/.tx-home/qs.log` (barra).

## Desenvolvimento sem a tela do app

`tools/headless.sh` sobe um host Wayland falso (`tools/txhost.c`) + mango +
Quickshell em um framebuffer, com screenshot e toque:

```sh
tools/headless.sh start 720 1640
tools/headless.sh shot tela          # salva $TMPDIR/txtest/tela.png
tools/headless.sh tap 360 900
tools/headless.sh ipc call panel walltab
tools/headless.sh stop
```

`tools/pix.py` analisa os PPM (cores por linha, diferença entre capturas) e
`tools/pixrows.py` acha as áreas com fotos — útil para validar layout sem
depender de olhar a imagem.
