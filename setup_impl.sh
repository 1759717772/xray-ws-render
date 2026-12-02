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

pkill -f "a.pinggy.io" 2>/dev/null
setsid nohup ssh -p 443 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ServerAliveInterval=20 -R0:localhost:2087 a.pinggy.io > pg.log 2>&1 < /dev/null &
sleep 22
U=$(grep -oE "https://[a-z0-9-]+\.(a\.)?free\.pinggy\.link" pg.log | head -1)
[ -z "$U" ] && U=$(grep -oE "https://[a-z0-9-]+\.pinggy\.link" pg.log | head -1)
say "pg url=${U:-none} ps=$(pgrep -fc a.pinggy.io)"
say "pglog $(tail -c 350 pg.log | tr '\n' ' ')"
if [ -n "$U" ]; then
  say "pgext $(curl -s -m 12 -o /dev/null -w '%{http_code}' $U/cf)"
fi
say "impl done"
