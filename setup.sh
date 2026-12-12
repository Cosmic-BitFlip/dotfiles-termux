#!/data/data/com.termux/files/usr/bin/bash
# setup.sh: instala o tx-home (i3 + Quickshell, Rose Pine) no Termux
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
  i3 dbus cava quickshell python termux-api libnotify picom st xdotool \
  xorg-xrdb xorg-xprop xorg-xrandr xorg-xsetroot xorg-setxkbmap \
  pulseaudio papirus-icon-theme ttf-nerd-fonts-symbols fontconfig fontconfig-utils \
  virglrenderer-android mesa-demos firefox pcmanfm mpv maim xclip imagemagick jq ripgrep git curl unzip \
  clang make pkg-config imlib2 libx11 libxft libxinerama libxtst freetype

say "fonte JetBrainsMono Nerd Font"
if ! ls "$HOME"/.fonts/JetBrainsMono/*.ttf >/dev/null 2>&1; then
  mkdir -p "$HOME/.fonts/JetBrainsMono"
  curl -fL -o "$T/jb.zip" https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip \
    && unzip -qo "$T/jb.zip" '*.ttf' -d "$HOME/.fonts/JetBrainsMono" \
    && fc-cache -f || echo "AVISO: fonte falhou"
fi

if ! command -v hsetroot >/dev/null; then
  say "hsetroot (compilando)"
  git clone -q --depth 1 https://github.com/himdel/hsetroot.git "$T/hsetroot" \
    && make -C "$T/hsetroot" \
    && install -m755 "$T/hsetroot/hsetroot" "$PREFIX/bin/" || echo "AVISO: hsetroot falhou"
fi

if ! command -v svkbd-mobile-intl >/dev/null; then
  say "svkbd-mobile-intl (compilando)"
  git clone -q https://github.com/smlavine/svkbd.git "$T/svkbd" \
    && git -C "$T/svkbd" checkout -q 37bfdd7 \
    && git -C "$T/svkbd" apply "$R/svkbd/custom.patch" \
    && make -C "$T/svkbd" CC=clang LAYOUT=mobile-intl X11INC="$PREFIX/include" X11LIB="$PREFIX/lib" FREETYPEINC="$PREFIX/include/freetype2" \
    && install -m755 "$T/svkbd/svkbd-mobile-intl" "$PREFIX/bin/" || echo "AVISO: svkbd falhou"
fi

say "arquivos (backup do que existir em $B)"
cd "$R" && find . -type f ! -path './.git/*' ! -path "./svkbd/*" ! -path './.config/wallpaper*' ! -name setup.sh ! -name .gitignore ! -name README.md | while read -r f; do
  f=${f#./}; d=$HOME/$f
  [ -e "$d" ] && { mkdir -p "$B/$(dirname "$f")"; cp -p "$d" "$B/$f"; }
  mkdir -p "$(dirname "$d")"; cp -p "$f" "$d"
done
# wallpapers: nunca sobrescreve; os padrões só entram se não existirem, e as pastas do picker são criadas vazias
for w in wallpaper wallpaper-land; do [ -e "$R/.config/$w" ] && [ ! -e "$HOME/.config/$w" ] && cp -r "$R/.config/$w" "$HOME/.config/$w"; done
mkdir -p "$HOME/.config/wallpapers-h" "$HOME/.config/wallpapers-v"
mkdir -p "$HOME/.cache/tx" "$HOME/.tx-home"
chmod +x "$HOME/.tx-start.sh" "$HOME"/.local/bin/tx-* 2>/dev/null
"$HOME/.local/bin/tx-visual" apply 2>/dev/null
rmdir "$B" "$HOME/.tx-backup" 2>/dev/null
rm -rf "$T"
say "pronto: abra o app (Home) para subir o desktop"
