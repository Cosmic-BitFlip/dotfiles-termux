#!/data/data/com.termux/files/usr/bin/sh
d="$HOME/Pictures"; mkdir -p "$d"
m="$1"
if [ "$m" = menu ]; then
  c=$(printf 'Tela cheia\nÁrea\nJanela\nTela em 5s\nTela em 10s\n' | rofi -dmenu -i -p "Captura")
  case "$c" in
    "Tela cheia") m=full ;; "Área") m=area ;; "Janela") m=win ;;
    "Tela em 5s") m=d5 ;; "Tela em 10s") m=d10 ;; *) exit 0 ;;
  esac
fi
f="$d/shot-$(date +%F_%H-%M-%S).png"
case "$m" in
  full) maim "$f" ;;
  area) maim -s "$f" ;;
  win)  maim -i "$(xdotool getactivewindow)" "$f" ;;
  d5)   sleep 5; maim "$f" ;;
  d10)  sleep 10; maim "$f" ;;
esac
[ -s "$f" ] && xclip -selection clipboard -t image/png < "$f"
