#!/bin/sh
# Formato: Rótulo ^ flag ^ comando   (flag 1 = reabre o menu, 0 = fecha)

WID=$(xdotool getactivewindow)
WMCLASS=$(xprop -id "$WID" WM_CLASS | cut -d'"' -f4 | tr 'A-Z' 'a-z')
WMNAME=$(xdotool getwindowname "$WID")

case "$WMCLASS" in
  *firefox*|*navigator*)
    WINNAME=Firefox
    CHOICES="
Nova aba ^ 0 ^ xdotool key ctrl+t
Fechar aba ^ 0 ^ xdotool key ctrl+w
Zoom + ^ 1 ^ xdotool key ctrl+plus
Zoom - ^ 1 ^ xdotool key ctrl+minus
Voltar ^ 1 ^ xdotool key alt+Left
Avançar ^ 1 ^ xdotool key alt+Right
Atualizar ^ 0 ^ xdotool key ctrl+shift+r"
    ;;
  *mpv*)
    WINNAME=Mpv
    CHOICES="
Pausar ^ 0 ^ xdotool key space
Avançar ^ 1 ^ xdotool key Right
Voltar ^ 1 ^ xdotool key Left
Vol + ^ 1 ^ xdotool key 0
Vol - ^ 1 ^ xdotool key 9"
    ;;
  xterm|st|st-*|*alacritty*|*foot*|*terminal*)
    case " $WMNAME " in
      *" vim "*|*" nvim "*)
        WINNAME=Vim
        CHOICES="
Salvar e sair ^ 0 ^ xdotool key Escape; xdotool type ':wq'; xdotool key Return
Salvar ^ 0 ^ xdotool key Escape; xdotool type ':w'; xdotool key Return
Sair sem salvar ^ 0 ^ xdotool key Escape; xdotool type ':q!'; xdotool key Return
Scroll up ^ 1 ^ xdotool key ctrl+u
Scroll down ^ 1 ^ xdotool key ctrl+d"
        ;;
      *)
        WINNAME=Terminal
        CHOICES="
Copiar ^ 0 ^ xdotool key ctrl+shift+c
Colar ^ 0 ^ xdotool key ctrl+shift+v
Ctrl-C ^ 0 ^ xdotool key ctrl+c
Ctrl-D ^ 0 ^ xdotool key ctrl+d
Ctrl-L ^ 0 ^ xdotool key ctrl+l
Scroll up ^ 1 ^ xdotool key shift+Prior
Scroll down ^ 1 ^ xdotool key shift+Next"
        ;;
    esac
    ;;
  *)
    WINNAME=Global
    CHOICES=""
    ;;
esac

GLOBAL="
Fechar janela ^ 0 ^ i3-msg kill
Tela cheia ^ 0 ^ i3-msg fullscreen toggle
Flutuante ^ 0 ^ i3-msg floating toggle"

MENU=$(printf '%s\n%s\n' "$CHOICES" "$GLOBAL" | sed '/^[[:space:]]*$/d')
SELROW=0

while :; do
  IDX=$(printf '%s\n' "$MENU" | awk -F' \\^ ' '{print $1}' |

