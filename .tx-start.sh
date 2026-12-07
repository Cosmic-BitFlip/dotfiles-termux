# executado com "." ao apertar Home: sobe X e i3. O i3 chama "tx-ctl boot" pro resto.
export DISPLAY=:0
export XDG_RUNTIME_DIR="${TMPDIR:-$PREFIX/tmp}"
export PATH="$HOME/.local/bin:$PATH"
export MOZ_USE_XINPUT2=1
# termux-exec: faz shebangs /usr/bin/env funcionarem
if [ -z "$LD_PRELOAD" ]; then
  for l in "$PREFIX/lib/libtermux-exec-ld-preload.so" "$PREFIX/lib/libtermux-exec.so"; do
    [ -f "$l" ] && { export LD_PRELOAD="$l"; break; }
  done
fi
L="$HOME/.tx-home"; mkdir -p "$L"
# (socket do termux-x11 e interno: checa pelo processo)
if ! pgrep -f "termux-x11 .*:0" >/dev/null 2>&1; then
  termux-x11 :0 >"$L/x11.log" 2>&1 &
  for _ in $(seq 1 50); do xrandr >/dev/null 2>&1 && break; sleep 0.2; done
fi
(timeout 5 termux-x11-preference "fullscreen:true" "showAdditionalKbd:false" >/dev/null 2>&1 &)
if ! pgrep -x i3 >/dev/null 2>&1; then
  if command -v dbus-launch >/dev/null 2>&1; then
    nohup dbus-launch --exit-with-session i3 -c "$HOME/.config/i3/config" >"$L/i3.log" 2>&1 &
  else
    nohup i3 -c "$HOME/.config/i3/config" >"$L/i3.log" 2>&1 &
  fi
fi
