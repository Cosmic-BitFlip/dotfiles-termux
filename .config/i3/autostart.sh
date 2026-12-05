#!/data/data/com.termux/files/usr/bin/sh
xrdb -merge ~/.Xresources
if [ -f ~/.config/wallpaper ]; then
  hsetroot -cover ~/.config/wallpaper
else
  hsetroot -add "#191724" -add "#26233a" -gradient 180
fi

command -v hsetroot >/dev/null || xsetroot -solid "#191724"

pkill xcompmgr; pkill picom; sleep 0.2
if command -v xcompmgr >/dev/null; then xcompmgr -n &
elif command -v picom >/dev/null; then picom --backend xrender &
fi
