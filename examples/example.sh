#!/data/data/com.termux/files/usr/bin/bash
# gesto de 3 dedos para o lado = troca de workspace. Uso: example.sh &
F="$PREFIX/var/run/tx-home/touchbridge.fifo"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-$PREFIX/tmp}"
declare -A x0 x
n=0; done_=0
exec 3<>"$F"
while read -r t kind id px _ _ <&3; do
  case $kind in
    down) x0[$id]=$px; x[$id]=$px; n=${#x0[@]} ;;
    move) x[$id]=$px
      if [ "$n" -ge 3 ] && [ "$done_" = 0 ]; then
        d=0; for i in "${!x0[@]}"; do d=$((d + x[$i] - x0[$i])); done; d=$((d / ${#x0[@]}))
        if [ "${d#-}" -gt 150 ]; then
          [ "$d" -lt 0 ] && c=viewnext_have_client || c=viewprev_have_client
          tx-ctl dispatch "$c"; done_=1
        fi
      fi ;;
    up|cancel) unset "x0[$id]" "x[$id]"; [ ${#x0[@]} = 0 ] && { n=0; done_=0; } ;;
  esac
done
