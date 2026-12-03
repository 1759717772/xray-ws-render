#!/bin/bash
set -u
cd "$(dirname "$0")/.."
say(){ curl -s -m 6 -d "$1" https://ntfy.sh/noded8k2n4x >/dev/null 2>&1 || true; }
mkdir -p /tmp/xr && cd /tmp/xr
if [ ! -x xray ]; then
  curl -sL -m 60 -o x.zip https://github.com/XTLS/Xray-core/releases/latest/download/Xray-linux-64.zip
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
pgrep -f "xray run -c cfg.json" >/dev/null || nohup ./xray run -c cfg.json > xr.log 2>&1 &
sleep 2
say "gh xr=$(pgrep -c xray)"
mkdir -p ~/.ssh; [ -f ~/.ssh/id_ed25519 ] || ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519 -N "" -q
cat > pub.py <<'P'
import json,os,sys,base64,urllib.request
hosts=[h for h in sys.argv[1:] if h]
if not hosts: sys.exit(1)
tok=os.environ['GH_TOKEN']
U="e70eb4c8-09c1-42a8-b16e-d52704364d09"
prox=[]
for i,h in enumerate(hosts,1):
    prox.append(f"""  - name: ZZ{i}
    type: vmess
    server: {h}
    port: 443
    uuid: {U}
    alterId: 0
    cipher: auto
    tls: true
    servername: {h}
    network: ws
    ws-opts:
      path: /cf
      headers:
        Host: {h}""")
names=", ".join(f"ZZ{i}" for i in range(1,len(hosts)+1))
y="mixed-port: 7890\nallow-lan: true\nmode: rule\nlog-level: warning\nproxies:\n"+"\n".join(prox)+f"""
proxy-groups:
  - name: PROXY
    type: fallback
    proxies: [{names}]
    url: https://api.github.com/zen
    interval: 120
rules:
  - GEOIP,CN,DIRECT
  - MATCH,PROXY
"""
H={'Authorization':'Bearer '+tok,'User-Agent':'xr','Accept':'application/vnd.github+json','Content-Type':'application/json'}
u='https://api.github.com/repos/1759717772/xray-ws-render/contents/clash-live.yaml'
try:
    cur=json.loads(urllib.request.urlopen(urllib.request.Request(u,headers=H),timeout=30).read()).get('sha')
except Exception: cur=None
body={'message':'live '+' '.join(hosts),'content':base64.b64encode(y.encode()).decode(),'branch':'main'}
if cur: body['sha']=cur
print(urllib.request.urlopen(urllib.request.Request(u,data=json.dumps(body).encode(),headers=H,method='PUT'),timeout=40).status)
try:
    urllib.request.urlopen('https://purge.jsdelivr.net/gh/1759717772/xray-ws-render@main/clash-live.yaml',timeout=40).read()
except Exception: pass
P
SSHO="-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ServerAliveInterval=10 -o ServerAliveCountMax=2 -o ExitOnForwardFailure=yes -o ConnectTimeout=15"
probe(){ curl -s -m 12 -o /dev/null -w '%{http_code}' "https://$1/cf" -H 'Connection: Upgrade' -H 'Upgrade: websocket' -H 'Sec-WebSocket-Version: 13' -H 'Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ=='; }
URL1=""; URL2=""; PID1=""; PID2=""
spawn2(){
  local log=/tmp/xr/t$2.log pidf=/tmp/xr/p$2.pid
  [ -f "$pidf" ] && kill $(cat "$pidf") 2>/dev/null
  nohup ssh $SSHO -p 443 -R0:localhost:2087 a.pinggy.io > $log 2>&1 &
  echo $! > $pidf
}
geturl(){ grep -oE "https://[a-z0-9.-]+\.pinggy\.(link|net|online)" /tmp/xr/t$1.log 2>/dev/null | tail -1 | sed 's#https://##'; }
startslot(){ # $1 slot
  spawn2 $1
  local i u
  for i in $(seq 1 10); do
    sleep 4
    u=$(geturl $1)
    [ -n "$u" ] && break
  done
  [ -z "${u:-}" ] && { say "gh_s$1 nourl"; return 1; }
  local c1 c2
  c1=$(probe "$u"); sleep 6; c2=$(probe "$u")
  say "gh_s$1 $u ws=$c1/$c2"
  [ "$c1" = "101" ] && [ "$c2" = "101" ] || { say "gh_s$1 bad"; return 1; }
  if [ "$1" = "1" ]; then URL1="$u"; else URL2="$u"; fi
  return 0
}
publish(){
  local a="${URL1:-}" b="${URL2:-}"
  [ -z "$a$b" ] && return
  timeout 60 python3 pub.py $a $b && say "gh_pub ${a:-none} ${b:-none}"
}
startslot 1; publish
startslot 2; publish
END=$((SECONDS+19800))
while [ $SECONDS -lt $END ]; do
  sleep 15
  ch=0
  if [ -n "$URL1" ] && [ "$(probe $URL1)" != "101" ]; then say "gh_lost1 $URL1"; URL1=""; startslot 1 && ch=1; fi
  if [ -n "$URL2" ] && [ "$(probe $URL2)" != "101" ]; then say "gh_lost2 $URL2"; URL2=""; startslot 2 && ch=1; fi
  [ -z "$URL1" ] && startslot 1 && ch=1
  [ -z "$URL2" ] && startslot 2 && ch=1
  [ $ch = 1 ] && publish
done
