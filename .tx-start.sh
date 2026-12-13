# executado com "." ao apertar Home: sobe X e i3. O i3 chama "tx-ctl boot" pro resto.
# (No modo Wayland/mango este script NÃO roda: use "tx-wayland" no terminal.)
export DISPLAY=:0
export XDG_RUNTIME_DIR="${TMPDIR:-$PREFIX/tmp}"
export PATH="$HOME/.local/bin:$PATH"
export MOZ_USE_XINPUT2=1
export PULSE_SERVER=127.0.0.1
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
# GPU: VirGL (Mali via Android). Zink nao funciona no termux-x11.
if [ "$(cat "$HOME/.config/tx/gpu" 2>/dev/null)" = off ]; then
  pkill -f virgl_test_server 2>/dev/null
elif command -v virgl_test_server_android >/dev/null 2>&1; then
  vprobe() { GALLIUM_DRIVER=virpipe MESA_GL_VERSION_OVERRIDE=4.0 timeout 8 glxinfo -B </dev/null 2>&1 | grep -q 'renderer string: virgl'; }
  vstart() { pkill -f virgl_test_server 2>/dev/null; sleep 0.3; (virgl_test_server_android >"$L/virgl.log" 2>&1 &); sleep 1; }
  pgrep -f virgl_test_server >/dev/null 2>&1 || vstart
  if timeout 3 xset q >/dev/null 2>&1; then
    { vprobe || { vstart; vprobe; }; } && export GALLIUM_DRIVER=virpipe MESA_GL_VERSION_OVERRIDE=4.0
  else
    pgrep -f virgl_test_server >/dev/null 2>&1 && export GALLIUM_DRIVER=virpipe MESA_GL_VERSION_OVERRIDE=4.0
  fi
fi
mkdir -p "$HOME/.cache"
export DBUS_SESSION_BUS_ADDRESS="unix:path=$HOME/.cache/tx-bus"
pgrep -f 'dbus-daemon.*tx-bus' >/dev/null || { rm -f "$HOME/.cache/tx-bus"; dbus-daemon --session --address="$DBUS_SESSION_BUS_ADDRESS" --fork; }
# audio: pulseaudio com TCP em 127.0.0.1 (log em ~/.tx-home/pulse.log)
if ! timeout 3 pactl info >/dev/null 2>&1; then
  pkill -x pulseaudio 2>/dev/null; sleep 0.3
  pulseaudio -D --exit-idle-time=-1 --log-target="file:$L/pulse.log" \
    --load="module-native-protocol-tcp auth-ip-acl=127.0.0.1 auth-anonymous=1" >>"$L/pulse.log" 2>&1
fi
"$HOME/.local/bin/tx-tema" gen 2>/dev/null
"$HOME/.local/bin/tx-visual" apply 2>/dev/null   # i3-visual e picom.conf antes do i3 subir
if ! pgrep -x i3 >/dev/null 2>&1; then
  nohup i3 -c "$HOME/.config/i3/config" >"$L/i3.log" 2>&1 &
fi
