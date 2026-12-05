#!/bin/bash
set -u
cd "$(dirname "$0")/.."
say(){ curl -s -m 6 -d "$1" https://ntfy.sh/noded8k2n4x >/dev/null 2>&1 || true; }

# 自续跑：schedule 事件在本仓库从未触发，改为每次运行开始时投递下一轮（排队等本轮结束）
if [ -n "${NODE_PAT:-}" ]; then
  curl -s -m 20 -X POST -H "Authorization: Bearer $NODE_PAT" -H "Accept: application/vnd.github+json" \
    "https://api.github.com/repos/${GITHUB_REPOSITORY:-1759717772/xray-ws-render}/actions/workflows/node.yml/dispatches" \
    -d '{"ref":"main"}' >/dev/null 2>&1 && say "gh_next queued" || true
fi

mkdir -p /tmp/xr && cd /tmp/xr
if [ ! -x xray ]; then
  curl -sL -m 90 -o x.zip https://github.com/XTLS/Xray-core/releases/latest/download/Xray-linux-64.zip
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
tok=os.environ['GH_TOKEN']; U="e70eb4c8-09c1-42a8-b16e-d52704364d09"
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
    url: https://github.com/
    interval: 120
rules:
  - GEOIP,CN,DIRECT
  - MATCH,PROXY
"""
H={'Authorization':'Bearer '+tok,'User-Agent':'xr','Accept':'application/vnd.github+json','Content-Type':'application/json'}
u='https://api.github.com/repos/1759717772/xray-ws-render/contents/clash-live-pinggy.yaml'
try:
    cur=json.loads(urllib.request.urlopen(urllib.request.Request(u,headers=H),timeout=30).read()).get('sha')
except Exception: cur=None
body={'message':'live '+' '.join(hosts),'content':base64.b64encode(y.encode()).decode(),'branch':'main'}
if cur: body['sha']=cur
print(urllib.request.urlopen(urllib.request.Request(u,data=json.dumps(body).encode(),headers=H,method='PUT'),timeout=40).status)
try:
    urllib.request.urlopen('https://purge.jsdelivr.net/gh/1759717772/xray-ws-render@main/clash-live-pinggy.yaml',timeout=40).read()
except Exception: pass
P
SSHO="-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ServerAliveInterval=10 -o ServerAliveCountMax=2 -o ExitOnForwardFailure=no -o ConnectTimeout=15"
probe(){ curl -s -m 12 -o /dev/null -w '%{http_code}' "https://$1/cf" -H 'Connection: Upgrade' -H 'Upgrade: websocket' -H 'Sec-WebSocket-Version: 13' -H 'Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ=='; }
URL1=""; URL2=""
kill_slot(){ local s=$1; if [ -f /tmp/xr/p$s.pid ]; then kill $(cat /tmp/xr/p$s.pid) 2>/dev/null; rm -f /tmp/xr/p$s.pid; fi; }
startslot(){
  local s=$1 u="" i c1 c2
  kill_slot $s; sleep 1
  nohup ssh $SSHO -p 443 -R0:localhost:2087 a.pinggy.io > /tmp/xr/t$s.log 2>&1 &
  echo $! > /tmp/xr/p$s.pid
  for i in 1 2 3 4 5 6 7 8 9 10 11 12; do
    sleep 4
    u=$(grep -oE 'https://[a-z0-9.-]+\.free\.pinggy\.net' /tmp/xr/t$s.log 2>/dev/null | tail -1 | sed 's|https://||')
    [ -n "$u" ] && break
  done
  if [ -z "$u" ]; then say "gh_s$s nourl"; return 1; fi
  c1=$(probe "$u"); sleep 5; c2=$(probe "$u")
  say "gh_s$s $u ws=$c1/$c2"
  if [ "$c1" = "101" ] && [ "$c2" = "101" ]; then
    if [ "$s" = "1" ]; then URL1="$u"; else URL2="$u"; fi
    return 0
  fi
  return 1
}
publish(){ local a="${URL1:-}" b="${URL2:-}"; [ -z "$a$b" ] && return 0; timeout 60 python3 pub.py $a $b && say "gh_pub ${a:-none} ${b:-none}"; }
PUBLISHED=""
maybe_pub(){ local cur="$URL1|$URL2"; if [ "$cur" != "$PUBLISHED" ]; then publish && PUBLISHED="$cur"; fi; }
startslot 1; maybe_pub
END=$((SECONDS+19800))
while [ $SECONDS -lt $END ]; do
  sleep 20
  if [ -n "$URL1" ] && [ "$(probe "$URL1")" != "101" ]; then say "gh_lost1 $URL1"; URL1=""; fi
  [ -z "$URL1" ] && startslot 1
  maybe_pub
done
