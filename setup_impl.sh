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
say "xr ps=$(pgrep -c xray)"

# serveo
pkill -f "serveo.net" 2>/dev/null
setsid nohup ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ServerAliveInterval=20 -R 80:localhost:2087 serveo.net > sv.log 2>&1 < /dev/null &
sleep 18
U=$(grep -oE "https://[a-z0-9.-]+serveo[a-z.]*" sv.log | head -1)
say "serveo url=${U:-none} ps=$(pgrep -fc serveo.net) log=$(tail -c 200 sv.log | tr '\n' ' ')"

# tunnelto
if [ ! -x ./tunnelto ]; then
  curl -sL -o tt.tgz https://github.com/agrinman/tunnelto/releases/download/0.1.20/tunnelto-linux.tar.gz 2>/dev/null
  tar xzf tt.tgz 2>/dev/null; chmod +x tunnelto 2>/dev/null
fi
if [ -x ./tunnelto ]; then
  pkill -f tunnelto 2>/dev/null
  setsid nohup ./tunnelto --port 2087 > tt.log 2>&1 < /dev/null &
  sleep 12
  U2=$(grep -oE "https://[a-z0-9-]+\.tunnelto\.dev" tt.log | head -1)
  say "tunnelto url=${U2:-none} ps=$(pgrep -c tunnelto) log=$(tail -c 160 tt.log | tr '\n' ' ')"
fi

# pinggy (works, 60min)
pkill -f "a.pinggy.io" 2>/dev/null
setsid nohup ssh -p 443 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ServerAliveInterval=20 -R0:localhost:2087 a.pinggy.io > pg.log 2>&1 < /dev/null &
sleep 20
U3=$(grep -oE "https://[a-z0-9-]+\.free\.pinggy\.net" pg.log | head -1)
say "pinggy url=${U3:-none} ps=$(pgrep -fc a.pinggy.io)"
[ -n "$U3" ] && say "pgext $(curl -s -m 12 -o /dev/null -w '%{http_code}' $U3/cf)"
say "impl2 done"
