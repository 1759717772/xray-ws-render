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
for n in 1 2 3; do
  pkill -f "localhost.run" 2>/dev/null
  setsid nohup ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ServerAliveInterval=20 -o ExitOnForwardFailure=yes -R 80:localhost:2087 nokey@localhost.run -N > lr$n.log 2>&1 < /dev/null &
  sleep 18
  U=$(grep -oE "https://[a-z0-9-]+\.lhr\.life" lr$n.log | head -1)
  say "try$n url=${U:-none} ps=$(pgrep -fc 'localhost.run')"
  if [ -n "$U" ]; then
    echo "$U" > /tmp/lr_url
    say "probe=$U/cf code=$(curl -s -m 10 -o /dev/null -w '%{http_code}' $U/cf)"
    break
  fi
done
say "done"
