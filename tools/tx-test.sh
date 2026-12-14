#!/data/data/com.termux/files/usr/bin/bash
# End-to-end test of compositor -> txwl -> fake host, no Android app needed.
set -u
T="$TMPDIR"
: > "$T/mango-test.conf"
rm -f "$T/txwl.sock" "$T/host.log" "$T/mango.log" "$T/swaybg.log" "$T/foot.log"
rm -f "$T/wayland-0" "$T/wayland-0.lock"

"$T/txhost" 720 1600 > "$T/host.log" 2>&1 &
HOST=$!
sleep 1
MANGOPROG="${MANGOPROG:-$PREFIX/lib/mango-termux/mango}"
WLR_BACKENDS=txwl MANGO_TERMUX_RENDERER=ahb WLR_LIBINPUT_NO_DEVICES=1 \
XDG_RUNTIME_DIR="$T" XDG_SESSION_TYPE=wayland \
"$MANGOPROG" -c "$T/mango-test.conf" > "$T/mango.log" 2>&1 &
MGO=$!
sleep 2
echo "wayland socket: $(ls -l "$T/wayland-0" 2>/dev/null || echo MISSING)"
WAYLAND_DISPLAY=wayland-0 XDG_RUNTIME_DIR="$T" timeout 20 swaybg -c '#3050a0' > "$T/swaybg.log" 2>&1 &
BG=$!
sleep 1
WAYLAND_DISPLAY=wayland-0 XDG_RUNTIME_DIR="$T" timeout 20 foot -T test sh -c 'for i in $(seq 1 200); do echo "hello frame $i"; sleep 0.1; done' > "$T/foot.log" 2>&1 &
FOOT=$!
sleep 8
kill "$FOOT" "$BG" "$MGO" 2>/dev/null
sleep 1
kill "$HOST" 2>/dev/null
wait 2>/dev/null
echo "===== HOST ====="; tail -50 "$T/host.log"
echo "===== SWAYBG ====="; tail -6 "$T/swaybg.log"
echo "===== FOOT ====="; tail -6 "$T/foot.log"
echo "===== MANGO errors ====="; grep -E 'ERROR|failed|assert' "$T/mango.log" | grep -v 'wlr_drm_lease' | tail -15
