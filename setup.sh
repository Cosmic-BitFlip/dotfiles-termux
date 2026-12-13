#!/data/data/com.termux/files/usr/bin/bash
# setup.sh: instala o tx-home no Termux.
# Esta branch (mango) usa o compositor Wayland mango com GPU (AHardwareBuffer).
# O modo X11/lorie continua na branch "main".
# uso: git clone https://github.com/Cosmic-BitFlip/dotfiles-termux && bash dotfiles-termux/setup.sh
set -u
R=$(cd "$(dirname "$0")" && pwd)
T=${TMPDIR:-$PREFIX/tmp}/tx-setup.$$
B=$HOME/.tx-backup/$(date +%Y%m%d-%H%M%S)
say(){ printf '\033[1;35m==> %s\033[0m\n' "$*"; }
mkdir -p "$T"

say "pacotes"
pkg update -y && pkg install -y x11-repo && apt update -y
pkg install -y \
  dbus cava quickshell python termux-api libnotify \
  foot swaybg wayland wayland-protocols xwayland \
  pulseaudio papirus-icon-theme ttf-nerd-fonts-symbols fontconfig fontconfig-utils \
  firefox pcmanfm mpv imagemagick jq ripgrep git curl unzip \
  clang make pkg-config pango cairo libxkbcommon

say "fonte JetBrainsMono Nerd Font"
if ! ls "$HOME"/.fonts/JetBrainsMono/*.ttf >/dev/null 2>&1; then
  mkdir -p "$HOME/.fonts/JetBrainsMono"
  curl -fL -o "$T/jb.zip" https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip \
    && unzip -qo "$T/jb.zip" '*.ttf' -d "$HOME/.fonts/JetBrainsMono" \
    && fc-cache -f || echo "AVISO: fonte falhou"
fi

# wvkbd (teclado virtual Wayland). No Android não há POSIX shm: o patch usa memfd_create.
if ! command -v wvkbd-mobintl >/dev/null; then
  say "wvkbd-mobintl (compilando)"
  git clone -q --depth 1 https://github.com/jjsullivan5196/wvkbd.git "$T/wvkbd" \
    && git -C "$T/wvkbd" apply "$R/wvkbd/shm-android.patch" \
    && make -C "$T/wvkbd" CC=clang LAYOUT=mobile-intl \
    && install -m755 "$T/wvkbd/wvkbd-mobintl" "$PREFIX/bin/" || echo "AVISO: wvkbd falhou"
fi

# compositor mango-termux (backend txwl + renderer AHardwareBuffer).
# Nesta instalação ele já existe; se não, aproveita um build local do mango-gpu.
if [ ! -x "$PREFIX/lib/mango-termux/mango" ]; then
  say "mango-termux (instalando)"
  if [ -x "$HOME/mango-gpu/build/mango" ]; then
    install -Dm755 "$HOME/mango-gpu/build/mango" "$PREFIX/lib/mango-termux/mango"
  else
    echo "AVISO: $PREFIX/lib/mango-termux/mango não existe."
    echo "       compile em ~/mango-gpu (build-termux.sh) e copie para lá antes de usar o tx-wayland."
  fi
fi

say "arquivos (backup do que existir em $B)"
cd "$R" && find . -type f ! -path './.git/*' ! -path "./svkbd/*" ! -path "./wvkbd/*" ! -path './.config/wallpaper*' ! -name setup.sh ! -name .gitignore ! -name README.md | while read -r f; do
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
# gera tema/efeitos do mango já na instalação
TX_SESSION=wayland "$HOME/.local/bin/tx-tema" gen 2>/dev/null
TX_SESSION=wayland "$HOME/.local/bin/tx-visual" apply 2>/dev/null
rmdir "$B" "$HOME/.tx-backup" 2>/dev/null
rm -rf "$T"
say "pronto: rode 'tx-wayland' e pressione Home quando a tela Wayland abrir"
