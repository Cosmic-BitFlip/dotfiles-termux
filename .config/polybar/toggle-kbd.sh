#!/data/data/com.termux/files/usr/bin/bash

if pgrep -x svkbd-mobile-intl >/dev/null; then
  pkill -x svkbd-mobile-intl
else
  svkbd-mobile-intl -d >/dev/null 2>&1 &
fi
