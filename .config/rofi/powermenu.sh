#!/data/data/com.termux/files/usr/bin/sh
c=$(printf 'Recarregar i3\nReiniciar i3\nSair do i3\n' | rofi -dmenu -i -p "Sessão")
case "$c" in
  "Recarregar i3") i3-msg reload ;;
  "Reiniciar i3") i3-msg restart ;;
  "Sair do i3") i3-msg exit ;;
esac
