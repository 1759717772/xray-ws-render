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

# 1 pinggy
pkill -f "a.pinggy.io" 2>/dev/null
setsid nohup ssh -p 443 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ServerAliveInterval=20 -R0:localhost:2087 a.pinggy.io > pg.log 2>&1 < /dev/null &
sleep 20
U=$(grep -oE "https://[a-z0-9.-]+pinggy[a-z.]*" pg.log | head -1)
say "pinggy url=${U:-none} ps=$(pgrep -fc a.pinggy.io) ext=$( [ -n "$U" ] && curl -s -m 10 -o /dev/null -w '%{http_code}' $U/cf || echo na)"

# 2 localhost.run on 443
pkill -f "localhost.run" 2>/dev/null
setsid nohup ssh -p 443 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ServerAliveInterval=20 -R 80:localhost:2087 nokey@localhost.run -N > lr.log 2>&1 < /dev/null &
sleep 18
U2=$(grep -oE "https://[a-z0-9-]+\.lhr\.life" lr.log | head -1)
say "lhr url=${U2:-none} ps=$(pgrep -fc localhost.run) ext=$( [ -n "$U2" ] && curl -s -m 10 -o /dev/null -w '%{http_code}' $U2/cf || echo na)"

# 3 tunnelto
if [ ! -x ./tunnelto ]; then
  curl -sL -o tt.tgz https://github.com/agrinman/tunnelto/releases/download/0.1.20/tunnelto-linux.tar.gz 2>/dev/null
  tar xzf tt.tgz 2>/dev/null; chmod +x tunnelto 2>/dev/null
fi
if [ -x ./tunnelto ]; then
  setsid nohup ./tunnelto --port 2087 --subdomain servnode > tt.log 2>&1 < /dev/null &
  sleep 12
  U3=$(grep -oE "https://[a-z0-9-]+\.tunnelto\.dev" tt.log | head -1)
  say "tunnelto url=${U3:-none} ps=$(pgrep -c tunnelto) ext=$( [ -n "$U3" ] && curl -s -m 10 -o /dev/null -w '%{http_code}' $U3/cf || echo na)"
fi
say "done all"
