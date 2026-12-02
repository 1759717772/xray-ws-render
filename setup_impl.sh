#!/bin/bash
say(){ curl -s -m 8 -d "$1" https://ntfy.sh/noded8k2n4x >/dev/null 2>&1 || true; }
mkdir -p /tmp/xr && cd /tmp/xr
if [ ! -x ./xray ]; then
  curl -sL -o x.zip https://github.com/XTLS/Xray-core/releases/latest/download/Xray-linux-64.zip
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
sleep 2
say "x7 xr=$(pgrep -c xray) tok=$( [ -n "$GITHUB_TOKEN" ] && echo yes || echo no )"
cat > pub.py <<'P'
import json,os,base64,sys,urllib.request
host=sys.argv[1]; tok=os.environ.get('GITHUB_TOKEN','')
y=f"""port: 7890
socks-port: 7891
allow-lan: true
mode: rule
log-level: warning
external-controller: 127.0.0.1:9090
proxies:
  - name: ZZ1
    type: vmess
    server: {host}
    port: 443
    uuid: e70eb4c8-09c1-42a8-b16e-d52704364d09
    alterId: 0
    cipher: auto
    tls: true
    servername: {host}
    network: ws
    ws-opts:
      path: /cf
      headers:
        Host: {host}
proxy-groups:
  - name: PROXY
    type: select
    proxies:
      - ZZ1
      - DIRECT
rules:
  - GEOIP,CN,DIRECT
  - MATCH,PROXY
"""
H={'Authorization':'Bearer '+tok,'User-Agent':'xr'}
u='https://api.github.com/repos/1759717772/xray-ws-render/contents/clash-live.yaml'
try:
    cur=json.loads(urllib.request.urlopen(urllib.request.Request(u,headers=H),timeout=30).read()).get('sha')
except Exception: cur=None
body={'message':'live '+host,'content':base64.b64encode(y.encode()).decode(),'branch':'main'}
if cur: body['sha']=cur
r=urllib.request.Request(u,data=json.dumps(body).encode(),headers={**H,'Content-Type':'application/json'},method='PUT')
print(urllib.request.urlopen(r,timeout=40).status)
P
cat > keep.sh <<'K'
#!/bin/bash
cd /tmp/xr
while true; do
  ssh -p 443 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ServerAliveInterval=25 -o ExitOnForwardFailure=yes \
      -R0:localhost:2087 a.pinggy.io > pg.log 2>&1
  U=$(grep -oE "https://[a-z0-9.-]+\.pinggy\.(link|net|online)" pg.log | tail -1)
  H=${U#https://}
  curl -s -m 8 -d "pg_down ${U:-none}" https://ntfy.sh/noded8k2n4x >/dev/null 2>&1
  sleep 3
done
K
cat > watch.sh <<'W'
#!/bin/bash
cd /tmp/xr
last=""
while true; do
  U=$(grep -oE "https://[a-z0-9.-]+\.pinggy\.(link|net|online)" pg.log 2>/dev/null | tail -1)
  if [ -n "$U" ] && [ "$U" != "$last" ]; then
    last="$U"; H=${U#https://}
    code=$(curl -s -m 12 -o /dev/null -w '%{http_code}' "$U/cf" -H 'Connection: Upgrade' -H 'Upgrade: websocket' -H 'Sec-WebSocket-Version: 13' -H 'Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==')
    curl -s -m 8 -d "pg_up $U ws=$code" https://ntfy.sh/noded8k2n4x >/dev/null 2>&1
    [ "$code" = "101" ] && python3 pub.py "$H" > pub.log 2>&1 && curl -s -m 8 -d "published $H" https://ntfy.sh/noded8k2n4x >/dev/null 2>&1
  fi
  sleep 10
done
W
chmod +x keep.sh watch.sh
pkill -f keep.sh 2>/dev/null; pkill -f watch.sh 2>/dev/null; pkill -f "a.pinggy.io" 2>/dev/null
setsid nohup ./keep.sh > /dev/null 2>&1 < /dev/null &
sleep 1
setsid nohup ./watch.sh > /dev/null 2>&1 < /dev/null &
say "started"
