#!/data/data/com.termux/files/usr/bin/bash
# setup.sh: instala o tx-home no Termux.
# Esta branch (mango) usa o compositor Wayland mango com GPU (AHardwareBuffer).
# O modo X11/lorie continua na branch "main".
# uso: git clone https://github.com/Cosmic-BitFlip/dotfiles-termux && bash dotfiles-termux/setup.sh
#      bash setup.sh --sem-pacotes   só copia arquivos e compila o que falta (não roda pkg update/install)
#      (também vale TX_SKIP_PKGS=1 no ambiente)
set -u
R=$(cd "$(dirname "$0")" && pwd)
T=${TMPDIR:-$PREFIX/tmp}/tx-setup.$$
B=$HOME/.tx-backup/$(date +%Y%m%d-%H%M%S)
say(){ printf '\033[1;35m==> %s\033[0m\n' "$*"; }
mkdir -p "$T"

SKIP_PKGS=${TX_SKIP_PKGS:-0}
for a in "$@"; do
  case $a in
    --sem-pacotes|--skip-pkgs|-s) SKIP_PKGS=1;;
    -h|--help) sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'; exit 0;;
    *) echo "opção desconhecida: $a (use --sem-pacotes ou --help)" >&2; exit 1;;
  esac
done

if [ "$SKIP_PKGS" = 1 ]; then
say "pacotes: pulado (--sem-pacotes)"
else
say "pacotes"
pkg update -y && pkg install -y x11-repo && apt update -y
# instala um por um para que, se falhar, o script nao abandone silenciosamente
say "instalando pacotes um a um"
FAILED=()
for pkg in \
  dbus cava quickshell wlr-randr inotify-tools python termux-api libnotify \
  foot libwayland xwayland \
  pulseaudio papirus-icon-theme ttf-nerd-fonts-symbols fontconfig fontconfig-utils \
  firefox pcmanfm mpv imagemagick jq ripgrep git curl unzip \
  procps util-linux coreutils \
  clang make pkg-config pango libcairo libxkbcommon \
  libxcb xcb-util-wm xcb-util-renderutil termux-gui-c \
  vulkan-loader-generic mesa libdrm cjson libandroid-wordexp \
  pcre2 libpixman libandroid-stub glib harfbuzz wlroots; do
  if pkg install -y "$pkg" 2>/dev/null; then
    true
  else
    FAILED+=("$pkg")
  fi
done
if [ ${#FAILED[@]} -gt 0 ]; then
  echo "AVISO: os seguintes pacotes falharam ao instalar:"
  for f in "${FAILED[@]}"; do echo "  - $f"; done
fi
fi   # SKIP_PKGS

say "quickshell x Qt"
# decisao: tenta versao nova do quickshell; se continuar divergente, fixa os pacotes
# (apt-mark hold) e registra em ~/.tx-home/qt.diverge. Funciona, mas o ideal e recompilar.
mkdir -p "$HOME/.tx-home"
[ "$SKIP_PKGS" = 1 ] || pkg upgrade -y quickshell >/dev/null 2>&1 || true
QSV=$(dpkg-query -W -f='${Version}' quickshell 2>/dev/null)
QTV=$(dpkg-query -W -f='${Version}' qt6-qtbase 2>/dev/null)
if grep -qiE 'built against' "$HOME/.tx-home/qs.log" 2>/dev/null; then
  echo "quickshell $QSV / qt6-qtbase $QTV: $(grep -iE 'built against' "$HOME/.tx-home/qs.log" | tail -1)" > "$HOME/.tx-home/qt.diverge"
  dpkg-query -W -f='${Package}\n' 'qt6-*' quickshell 2>/dev/null | xargs -r apt-mark hold >/dev/null 2>&1
  echo "AVISO: quickshell compilado com outro Qt 6 (veja ~/.tx-home/qt.diverge); pacotes Qt fixados"
else
  rm -f "$HOME/.tx-home/qt.diverge"
fi

say "fonte JetBrainsMono Nerd Font"
if ! ls "$HOME"/.fonts/JetBrainsMono/*.ttf >/dev/null 2>&1; then
  mkdir -p "$HOME/.fonts/JetBrainsMono"
  curl -fL -o "$T/jb.zip" https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip \
    && unzip -qo "$T/jb.zip" '*.ttf' -d "$HOME/.fonts/JetBrainsMono" \
    && fc-cache -f || echo "AVISO: fonte falhou"
fi

# compositor mango-termux (backend txwl + renderer AHardwareBuffer) + mmsg:
# binários prontos no repo; se faltarem, tenta um build local em ~/mango-gpu.
say "mango-termux (compositor Wayland com GPU)"
if [ -x "$R/prebuilt/mango" ]; then
  install -Dm755 "$R/prebuilt/mango" "$PREFIX/lib/mango-termux/mango"
  install -Dm755 "$R/prebuilt/libwlroots-0.20.so" "$PREFIX/lib/mango-termux/libwlroots-0.20.so"
  install -Dm755 "$R/prebuilt/libscenefx-0.5.so" "$PREFIX/lib/mango-termux/libscenefx-0.5.so"
  install -Dm755 "$R/prebuilt/mmsg" "$PREFIX/lib/mango-termux/mmsg"
  # wrapper para garantir RUNPATH correto (libwlroots em mango-termux/)
  mkdir -p "$PREFIX/bin"
  cat > "$PREFIX/bin/mmsg" <<'WRAPPER'
#!/data/data/com.termux/files/usr/bin/sh
LD_LIBRARY_PATH="$PREFIX/lib/mango-termux${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" exec "$PREFIX/lib/mango-termux/mmsg" "$@"
WRAPPER
  chmod +x "$PREFIX/bin/mmsg"
elif [ -x "$HOME/mango-gpu/build/mango" ]; then
  install -Dm755 "$HOME/mango-gpu/build/mango" "$PREFIX/lib/mango-termux/mango"
  echo "AVISO: usei o build local; as libs (libwlroots/libscenefx) precisam estar em $PREFIX/lib/mango-termux."
else
  echo "AVISO: $R/prebuilt/mango não existe."
  echo "       compile em ~/mango-gpu (build-termux.sh) e copie para $PREFIX/lib/mango-termux/."
fi

# wvkbd (teclado virtual Wayland). No Android não há POSIX shm: o binário do
# repo já é o build com o patch memfd_create; sem ele, compila da fonte.
KREV=$(cat "$R"/wvkbd/*.patch | cksum | cut -d' ' -f1)   # binário do repo só vale se foi feito com estes patches
if [ -x "$R/prebuilt/wvkbd-mobintl" ] && [ "$(cat "$R/prebuilt/wvkbd-mobintl.rev" 2>/dev/null)" = "$KREV" ]; then
  say "wvkbd-mobintl (binário do repo)"
  install -Dm755 "$R/prebuilt/wvkbd-mobintl" "$PREFIX/bin/wvkbd-mobintl"
else
  say "wvkbd-mobintl (compilando)"
  git clone -q --depth 1 https://github.com/jjsullivan5196/wvkbd.git "$T/wvkbd" \
    && git -C "$T/wvkbd" apply "$R/wvkbd/shm-android.patch" \
    && git -C "$T/wvkbd" apply "$R/wvkbd/tx-keyboard.patch" \
    && git -C "$T/wvkbd" apply "$R/wvkbd/hide-key.patch" \
    && make -C "$T/wvkbd" CC=clang LAYOUT=mobintl wvkbd-mobintl \
    && install -m755 "$T/wvkbd/wvkbd-mobintl" "$PREFIX/bin/" \
    && install -Dm755 "$T/wvkbd/wvkbd-mobintl" "$R/prebuilt/wvkbd-mobintl" && echo "$KREV" > "$R/prebuilt/wvkbd-mobintl.rev" \
    || { echo "AVISO: wvkbd falhou"; [ -x "$R/prebuilt/wvkbd-mobintl" ] && install -Dm755 "$R/prebuilt/wvkbd-mobintl" "$PREFIX/bin/wvkbd-mobintl"; }
fi

say "arquivos (backup do que existir em $B)"
cd "$R" && find . -type f ! -path './.git/*' ! -path "./svkbd/*" ! -path "./wvkbd/*" ! -path "./prebuilt/*" ! -path "./tools/*" ! -path "./firefox/*" ! -path "./shim/*" ! -path "./docs/*" ! -path "./examples/*" ! -path './.config/wallpaper*' ! -name setup.sh ! -name .gitignore ! -name README.md | while read -r f; do
  f=${f#./}; d=$HOME/$f
  [ -e "$d" ] && { mkdir -p "$B/$(dirname "$f")"; cp -p "$d" "$B/$f"; }
  mkdir -p "$(dirname "$d")"; cp -p "$f" "$d"
done
# wallpapers: nunca sobrescreve; os padrões só entram se não existirem, e as pastas do picker são criadas vazias
for w in wallpaper wallpaper-land; do [ -e "$R/.config/$w" ] && [ ! -e "$HOME/.config/$w" ] && cp -r "$R/.config/$w" "$HOME/.config/$w"; done
mkdir -p "$HOME/.config/wallpapers-h" "$HOME/.config/wallpapers-v"
mkdir -p "$HOME/.cache/tx" "$HOME/.tx-home"
chmod +x "$HOME/.tx-start.sh" "$HOME"/.local/bin/tx-* 2>/dev/null
# comandos no PATH do Termux: symlinks em $PREFIX/bin (o shell não tem
# ~/.local/bin no PATH, e o mango chama o tx-ctl por caminho absoluto)
for f in "$HOME"/.local/bin/tx-* "$HOME/.local/bin/mango-gpu"; do
  [ -e "$f" ] && ln -sf "$f" "$PREFIX/bin/$(basename "$f")"
done
# variáveis de toque do Firefox também nos shells do Termux
mkdir -p "$PREFIX/etc/profile.d"
rm -f "$PREFIX/etc/profile.d/tx-mango.sh"  # XInput2 e so do X11
# Firefox: ajustes de toque para a tela do aparelho. Aplica nos perfis que ja
# existem; quem ainda nao abriu o Firefox roda "tx-firefox" depois.
say "Firefox (ajustes de toque)"
install -Dm644 "$R/firefox/user.js" "$HOME/.config/tx/firefox-user.js"
"$HOME/.local/bin/tx-firefox" || true
# cursor visivel (nao ha tema de cursor no Termux)
python3 "$HOME/.local/bin/tx-cursor" || echo "AVISO: cursor nao gerado"
# gera tema/efeitos do mango já na instalação
TX_SESSION=wayland "$HOME/.local/bin/tx-tema" gen 2>/dev/null
TX_SESSION=wayland "$HOME/.local/bin/tx-visual" apply 2>/dev/null

say "wl-clipboard e wtype (compilados; nao existem no repo do Termux)"
[ "$SKIP_PKGS" = 1 ] || for p in clang git meson ninja pkg-config libwayland libwayland-protocols wayland-protocols \
  libwayland-cross-scanner libxkbcommon libexpat libffi; do
  pkg install -y "$p" >/dev/null 2>&1 || true
done
# build_src nome url tag
build_src(){
  git clone -q --depth 1 --branch "$3" "$2" "$T/$1" || return 1
  if [ -f "$R/tools/captura-patch.py" ]; then python3 "$R/tools/captura-patch.py" "$1" "$T/$1" || return 1; fi
  # o Android nao tem /tmp gravavel
  grep -rl '"/tmp/' "$T/$1" --include='*.c' 2>/dev/null | xargs -r sed -i "s#\"/tmp/#\"$PREFIX/tmp/#g"
  meson setup "$T/$1/build" "$T/$1" --prefix="$PREFIX" --libdir=lib --buildtype=release "${@:4}" >"$T/$1.log" 2>&1 \
    && ninja -C "$T/$1/build" install >>"$T/$1.log" 2>&1 \
    || { tail -25 "$T/$1.log"; return 1; }
}
if ! command -v wl-copy >/dev/null || ! command -v wtype >/dev/null; then
  command -v wayland-scanner >/dev/null || build_src wayland-scanner https://gitlab.freedesktop.org/wayland/wayland.git \
    "$(pkg-config --modversion wayland-client)" \
    -Dlibraries=false -Dtests=false -Ddocumentation=false -Ddtd_validation=false || echo "AVISO: sem wayland-scanner"
fi
# binario antigo tem "/tmp/wl-copy-buffer" fixo (mkdtemp: Permission denied): recompila
grep -qaP '\x00/tmp/wl-copy-buffer' "$(command -v wl-copy)" 2>/dev/null && rm -f "$PREFIX/bin/wl-copy" "$PREFIX/bin/wl-paste"
command -v wl-copy >/dev/null || build_src wl-clipboard https://github.com/bugaevc/wl-clipboard.git v2.2.1 || install -m755 "$T/wl-clipboard/build/src/wl-copy" "$T/wl-clipboard/build/src/wl-paste" "$PREFIX/bin/" || echo "AVISO: wl-clipboard falhou"
command -v wtype >/dev/null || build_src wtype https://github.com/atx/wtype.git v0.4 || echo "AVISO: wtype falhou"

say "captura de tela: grim e wf-recorder (só se faltarem)"
if [ "$SKIP_PKGS" != 1 ]; then
  for p in grim wf-recorder; do command -v $p >/dev/null || pkg install -y $p >/dev/null 2>&1 || true; done
  if ! command -v grim >/dev/null || ! command -v wf-recorder >/dev/null; then
    for p in ffmpeg libpng libpixman libgbm libdrm pulseaudio wayland-protocols; do pkg install -y $p >/dev/null 2>&1 || echo "AVISO: pacote $p"; done
  fi
fi
command -v grim >/dev/null || build_src grim https://github.com/emersion/grim.git v1.4.0 \
  -Dc_link_args=-landroid-wordexp -Dwerror=false -Djpeg=disabled -Dman-pages=disabled || echo "AVISO: grim falhou"
command -v wf-recorder >/dev/null || build_src wf-recorder https://github.com/ammen99/wf-recorder.git master \
  -Dpulse=enabled -Dpipewire=disabled || echo "AVISO: wf-recorder falhou"

say "tx-home: libtxshim, ponte de toque"
mkdir -p "$PREFIX/var/run/tx-home" "$PREFIX/lib/mango-termux" "$HOME/.local/share/tx-home"
[ -p "$PREFIX/var/run/tx-home/touchbridge.fifo" ] || mkfifo "$PREFIX/var/run/tx-home/touchbridge.fifo"
clang -shared -fPIC -O2 -Wall "$R/shim/txshim.c" -o "$PREFIX/lib/mango-termux/libtxshim.so" -ldl \
  || echo "AVISO: libtxshim nao compilou (toque direto/volume/scroll ficam desligados)"
install -m755 "$R/examples/example.sh" "$HOME/.local/share/tx-home/example.sh"

# 2) bibliotecas faltando nos binários prontos (checagem Fase 0)
say "checando bibliotecas dependentes"
for b in prebuilt/mango prebuilt/mmsg prebuilt/wvkbd-mobintl prebuilt/libwlroots-0.20.so prebuilt/libscenefx-0.5.so; do
  echo "== $b"; readelf -d "$b" | sed -n 's/.*NEEDED.*\[\(.*\)\]/\1/p' | while read -r l; do
    case $l in /*) [ -e "$l" ] || echo "FALTA $l";; *)
      [ -e "$PREFIX/lib/$l" ] || [ -e "$PREFIX/lib/mango-termux/$l" ] || [ -e "/system/lib64/$l" ] || echo "FALTA $l";; esac
  done
done

rmdir "$B" "$HOME/.tx-backup" 2>/dev/null
rm -rf "$T"
say "pronto!"
cat <<'FIM'

  No Termux:   tx-wayland
  No celular:  abra o app tx-home (https://github.com/Cosmic-BitFlip/tx-home)
               e toque em Home. A tela Wayland abre com a barra e os painéis.

  Se a sessão estiver em X11 e você quiser voltar: printf 'x11\n' > ~/.tx-home/session
FIM
