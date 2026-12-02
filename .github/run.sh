#!/bin/bash
set -u
cd "$(dirname "$0")/.."
say(){ curl -s -m 8 -d "$1" https://ntfy.sh/noded8k2n4x >/dev/null 2>&1 || true; }
mkdir -p /tmp/xr && cd /tmp/xr
curl -sL -o x.zip https://github.com/XTLS/Xray-core/releases/latest/download/Xray-linux-64.zip
(unzip -o -q x.zip || python3 -c "import zipfile;zipfile.ZipFile('x.zip').extractall('.')") 
chmod +x xray
cat > cfg.json <<'J'
{"log":{"loglevel":"warning"},
 "inbounds":[{"listen":"0.0.0.0","port":2087,"protocol":"vmess",
  "settings":{"clients":[{"id":"e70eb4c8-09c1-42a8-b16e-d52704364d09","alterId":0}]},
  "streamSettings":{"network":"ws","wsSettings":{"path":"/cf"}}}],
 "outbounds":[{"protocol":"freedom"}]}
J
nohup ./xray run -c cfg.json > xr.log 2>&1 &
sleep 2
say "gh xr=$(pgrep -c xray)"
mkdir -p ~/.ssh; [ -f ~/.ssh/id_ed25519 ] || ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519 -N "" -q
cat > pub.py <<'P'
import json,os,sys,base64,urllib.request
host=sys.argv[1]; tok=os.environ['GH_TOKEN']
y=f"""mixed-port: 7890
allow-lan: true
mode: rule
log-level: warning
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
    proxies: [ZZ1, DIRECT]
rules:
  - GEOIP,CN,DIRECT
  - MATCH,PROXY
"""
H={'Authorization':'Bearer '+tok,'User-Agent':'xr','Accept':'application/vnd.github+json','Content-Type':'application/json'}
u='https://api.github.com/repos/1759717772/xray-ws-render/contents/clash-live.yaml'
try:
    cur=json.loads(urllib.request.urlopen(urllib.request.Request(u,headers=H),timeout=30).read()).get('sha')
except Exception: cur=None
body={'message':'live '+host,'content':base64.b64encode(y.encode()).decode(),'branch':'main'}
if cur: body['sha']=cur
print(urllib.request.urlopen(urllib.request.Request(u,data=json.dumps(body).encode(),headers=H,method='PUT'),timeout=40).status)
try:
    urllib.request.urlopen('https://purge.jsdelivr.net/gh/1759717772/xray-ws-render@main/clash-live.yaml',timeout=40).read(); print('purged')
except Exception as e: print('purge err',e)
P
ssh -p 443 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ServerAliveInterval=20 -o ServerAliveCountMax=2 -o ExitOnForwardFailure=yes -R0:localhost:2087 a.pinggy.io > pg.log 2>&1 &
last=""
END=$((SECONDS+19800))
while [ $SECONDS -lt $END ]; do
  U=$(grep -oE "https://[a-z0-9.-]+\.pinggy\.(link|net|online)" pg.log 2>/dev/null | tail -1)
  if [ -n "$U" ] && [ "$U" != "$last" ]; then
    last="$U"; H=${U#https://}
    code=$(curl -s -m 12 -o /dev/null -w '%{http_code}' "$U/cf" -H 'Connection: Upgrade' -H 'Upgrade: websocket' -H 'Sec-WebSocket-Version: 13' -H 'Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==')
    say "gh_up $U ws=$code"
    [ "$code" = "101" ] && timeout 60 python3 pub.py "$H" && say "gh_pub $H"
  fi
  bad=0
  if [ -n "$last" ]; then
    code=$(curl -s -m 10 -o /dev/null -w '%{http_code}' "https://$last/cf" -H 'Connection: Upgrade' -H 'Upgrade: websocket' -H 'Sec-WebSocket-Version: 13' -H 'Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==')
    [ "$code" != "101" ] && bad=1
  fi
  if ! pgrep -f "a.pinggy.io" >/dev/null || [ $bad = 1 ]; then
    say "gh_reconnect bad=$bad"
    pkill -f "a.pinggy.io" 2>/dev/null; sleep 2
    ssh -p 443 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ServerAliveInterval=20 -o ServerAliveCountMax=2 -o ExitOnForwardFailure=yes -R0:localhost:2087 a.pinggy.io > pg.log 2>&1 &
    sleep 12
  fi
  sleep 10
done
