#!/data/data/com.termux/files/usr/bin/bash
# harness headless: host txwl falso + mango (AHB) + quickshell do repo.
# uso:
#   tools/headless.sh start [largura altura]   (padrao 720 1640)
#   tools/headless.sh stop
#   tools/headless.sh shot [nome]              -> imprime o PNG
#   tools/headless.sh tap X Y
#   tools/headless.sh ipc <args do quickshell ipc>
#   tools/headless.sh log
# O shell roda direto do repo (-p), sem copiar nada para ~/.config.
set -u
R=$(cd "$(dirname "$0")/.." && pwd)
T=${TXTEST_DIR:-${TMPDIR:-$PREFIX/tmp}/txtest}
UI="$R/.config/quickshell/tx/shell.qml"
HOSTBIN="$T/txhost"
SOCK="$T/txwl.sock"
export XDG_RUNTIME_DIR="$T"
export WAYLAND_DISPLAY=wayland-0
export PATH="$R/.local/bin:$HOME/.local/bin:$PATH"
export TXWL_SHOT_DIR="$T"
export TXWL_SOCK="$SOCK"

mkhost() {
  [ -x "$HOSTBIN" ] && [ "$HOSTBIN" -nt "$R/tools/txhost.c" ] && return 0
  clang -O2 -o "$HOSTBIN" "$R/tools/txhost.c" -ldl || exit 1
}

case ${1:-} in
start)
  W=${2:-720}; H=${3:-1640}
  "$0" stop >/dev/null 2>&1
  mkdir -p "$T"; rm -f "$T"/shot-*.ppm
  mkhost
  printf 'touch_enable=1\n' > "$T/mango.conf"
  "$HOSTBIN" "$W" "$H" > "$T/host.log" 2>&1 &
  echo $! > "$T/host.pid"
  sleep 0.5
  WLR_BACKENDS=txwl MANGO_TERMUX_RENDERER=ahb WLR_LIBINPUT_NO_DEVICES=1 \
    XDG_RUNTIME_DIR="$T" XDG_SESSION_TYPE=wayland TXWL_SOCK="$SOCK" \
    "$PREFIX/lib/mango-termux/mango" -c "$T/mango.conf" > "$T/mango.log" 2>&1 &
  echo $! > "$T/mango.pid"
  for i in $(seq 1 40); do [ -S "$T/wayland-0" ] && break; sleep 0.25; done
  env QT_QPA_PLATFORM=wayland QT_QUICK_BACKEND=software \
    XDG_RUNTIME_DIR="$T" WAYLAND_DISPLAY=wayland-0 PATH="$PATH" \
    quickshell -p "$UI" </dev/null > "$T/qs.log" 2>&1 &
  echo $! > "$T/qs.pid"
  sleep 3
  echo "started: $W x $H  (dir $T)"
  ;;
stop)
  for f in qs mango host; do
    [ -f "$T/$f.pid" ] && kill "$(cat "$T/$f.pid")" 2>/dev/null
    rm -f "$T/$f.pid"
  done
  sleep 0.5
  ;;
shot)
  n=${2:-tela}
  rm -f "$T/shot.req"
  before=$(ls "$T"/shot-*.ppm 2>/dev/null | wc -l)
  touch "$T/shot.req"
  for i in $(seq 1 60); do
    now=$(ls "$T"/shot-*.ppm 2>/dev/null | wc -l)
    [ "$now" -gt "$before" ] && break
    sleep 0.1
  done
  p=$(ls -t "$T"/shot-*.ppm 2>/dev/null | head -1)
  [ -n "$p" ] || { echo "sem screenshot"; exit 1; }
  o="$T/$n.png"
  magick "$p" "$o" 2>/dev/null || convert "$p" "$o"
  echo "$o"
  ;;
tap)
  echo "tap ${2:-360} ${3:-900}" > "$T/touch"
  sleep ${4:-0.5}
  ;;
ipc)
  shift
  env XDG_RUNTIME_DIR="$T" WAYLAND_DISPLAY=wayland-0 PATH="$PATH" quickshell ipc -p "$UI" "$@"
  ;;
log)
  tail -40 "$T/qs.log"
  ;;
*)
  echo "uso: $0 start|stop|shot [nome]|tap X Y|ipc ...|log"
  ;;
esac
