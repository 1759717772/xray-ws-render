#!/bin/bash
set -u
cd "$(dirname "$0")/.."
say(){ curl -s -m 6 -d "$1" https://ntfy.sh/noded8k2n4x >/dev/null 2>&1 || true; }
if [ -n "${NODE_PAT:-}" ]; then
  curl -s -m 20 -X POST -H "Authorization: Bearer $NODE_PAT" -H "Accept: application/vnd.github+json" \
    "https://api.github.com/repos/${GITHUB_REPOSITORY:-1759717772/xray-ws-render}/actions/workflows/node-srvus.yml/dispatches" \
    -d '{"ref":"main"}' >/dev/null 2>&1 && say "srv_next queued" || true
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
say "srvus xr=$(pgrep -c xray)"
mkdir -p ~/.ssh
if [ -n "${SRV_KEY:-}" ]; then printf '%s\n' "$SRV_KEY" > ~/.ssh/id_ed25519; chmod 600 ~/.ssh/id_ed25519; else [ -f ~/.ssh/id_ed25519 ] || ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519 -N "" -q; fi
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
F=os.environ.get('PUBFILE','clash-live-lhr.yaml')
u='https://api.github.com/repos/1759717772/xray-ws-render/contents/'+F
try:
    cur=json.loads(urllib.request.urlopen(urllib.request.Request(u,headers=H),timeout=30).read()).get('sha')
except Exception: cur=None
body={'message':'live '+' '.join(hosts),'content':base64.b64encode(y.encode()).decode(),'branch':'main'}
if cur: body['sha']=cur
print(urllib.request.urlopen(urllib.request.Request(u,data=json.dumps(body).encode(),headers=H,method='PUT'),timeout=40).status)
try:
    urllib.request.urlopen('https://purge.jsdelivr.net/gh/1759717772/xray-ws-render@main/'+F+'',timeout=40).read()
except Exception: pass
P

SSHO="-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ServerAliveInterval=10 -o ServerAliveCountMax=2 -o ExitOnForwardFailure=no -o ConnectTimeout=15"
probe(){ curl -s -m 12 -o /dev/null -w '%{http_code}' "https://$1/cf" -H 'Connection: Upgrade' -H 'Upgrade: websocket' -H 'Sec-WebSocket-Version: 13' -H 'Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ=='; }
URL=""
starttun(){
  if [ -f /tmp/xr/pl.pid ]; then kill $(cat /tmp/xr/pl.pid) 2>/dev/null; rm -f /tmp/xr/pl.pid; fi
  nohup ssh $SSHO -R 80:localhost:2087 nokey@srv.us > /tmp/xr/srvus.log 2>&1 &
  echo $! > /tmp/xr/pl.pid
  u=""
  for i in $(seq 1 15); do
    sleep 4
    u=$(grep -oE '[a-z0-9]+\.srv\.us' /tmp/xr/srvus.log 2>/dev/null | tail -1)
    [ -n "$u" ] && break
  done
  if [ -z "$u" ]; then say "srvus nourl"; return 1; fi
  c1=$(probe "$u"); sleep 5; c2=$(probe "$u")
  say "srvus_s $u ws=$c1/$c2"
  if [ "$c1" = "101" ] && [ "$c2" = "101" ]; then URL="$u"; return 0; fi
  return 1
}
publish(){ [ -z "$URL" ] && return 0; PUBFILE=clash-live-srvus.yaml timeout 60 python3 pub.py "$URL" && say "srvus_pub $URL"; PUBFILE=clash-live.yaml timeout 60 python3 pub.py "$URL" && say "srvus_pubmain $URL"; }
ghchk(){ local c; c=$(curl -s -m 15 -o /dev/null -w '%{http_code}' https://api.github.com/zen); say "srvus_gh $c"; }
verify(){
  cat > /tmp/xr/cli.json <<J
{"log":{"loglevel":"error"},
 "inbounds":[{"listen":"127.0.0.1","port":7899,"protocol":"socks","settings":{"udp":false}}],
 "outbounds":[{"protocol":"vmess","settings":{"vnext":[{"address":"$1","port":443,"users":[{"id":"e70eb4c8-09c1-42a8-b16e-d52704364d09","alterId":0,"security":"auto"}]}]},
  "streamSettings":{"network":"ws","security":"tls","tlsSettings":{"serverName":"$1"},"wsSettings":{"path":"/cf","headers":{"Host":"$1"}}}}]}
J
  pgrep -f "xray run -c cli.json" >/dev/null && kill $(pgrep -f "xray run -c cli.json") 2>/dev/null; sleep 1
  (cd /tmp/xr && nohup ./xray run -c cli.json > cli.log 2>&1 &); sleep 3
  d=$(curl -s -m 20 -o /dev/null -w '%{http_code}' --socks5-hostname 127.0.0.1:7899 https://discord.com/api/v9/gateway)
  y=$(curl -s -m 20 -o /dev/null -w '%{http_code}' --socks5-hostname 127.0.0.1:7899 https://www.youtube.com/generate_204)
  say "srvus_v dc=$d yt=$y"
}
publish_all(){ publish && ghchk && verify "$URL"; }
PUBLISHED=""
maybe_pub(){ if [ "$URL" != "$PUBLISHED" ]; then publish_all && PUBLISHED="$URL"; fi; }
starttun; maybe_pub
END=$((SECONDS+19800))
while [ $SECONDS -lt $END ]; do
  sleep 20
  if [ -n "$URL" ] && [ "$(probe "$URL")" != "101" ]; then say "srvus_lost $URL"; URL=""; fi
  [ -z "$URL" ] && starttun
  maybe_pub
done
