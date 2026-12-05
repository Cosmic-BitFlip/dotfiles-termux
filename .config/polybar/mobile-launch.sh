#!/usr/bin/env sh
. "$HOME/.config/mobile-ui.env" 2>/dev/null
export MOBILE_TOP_H MOBILE_BOT_H
pkill -x polybar
while pgrep -x polybar >/dev/null; do sleep 0.1; done
polybar -c "$HOME/.config/polybar/mobile.ini" mtop >/dev/null 2>&1 &
polybar -c "$HOME/.config/polybar/mobile.ini" mbottom >/dev/null 2>&1 &
pgrep -f mobile-statusd >/dev/null || nohup "$HOME/.local/bin/mobile-statusd" >/dev/null 2>&1 &
