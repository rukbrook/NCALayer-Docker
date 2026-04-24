#!/bin/bash
set -e

vncserver -kill :1 2>/dev/null || true
rm -f /tmp/.X1-lock /tmp/.X11-unix/X1 2>/dev/null || true

mkdir -p ~/.vnc
cat > ~/.vnc/xstartup << 'EOF'
#!/bin/bash
unset SESSION_MANAGER
unset DBUS_SESSION_BUS_ADDRESS
exec startxfce4
EOF
chmod +x ~/.vnc/xstartup

vncserver :1 -geometry 1280x800 -depth 24 -localhost no

echo "======================================="
echo "VNC запущен. Подключайся: localhost:5901"
echo "Пароль: ncapass"
echo "======================================="

sleep 3

# Watchdog: перезапускает NCALayer если не запущен
(
  while true; do
    if ! pgrep -f "ncalayer.sh" > /dev/null 2>&1 && ! pgrep -f "jre8_ncalayer" > /dev/null 2>&1; then
      echo "NCALayer не запущен, запускаем..."
      DISPLAY=:1 ~/NCALayer/ncalayer.sh --run &
    fi
    sleep 5
  done
) &

echo "NCALayer запущен"

# Ждём пока XFCE и NCALayer полностью поднимутся, затем открываем Firefox
(
  # Ждём появления xfce4-session
  while ! pgrep -x xfce4-session > /dev/null 2>&1; do sleep 1; done
  # Ещё немного для полной инициализации рабочего стола
  sleep 5
  DISPLAY=:1 firefox --no-sandbox --new-window "https://egov.kz"
  # Ждём пока NCALayer откроет своё окно, затем поднимаем Firefox поверх
  sleep 10
  DISPLAY=:1 wmctrl -a "Mozilla Firefox" 2>/dev/null || true
) &

tail -f /dev/null