#!/bin/bash
set -e
mkdir -p /tmp/xr && cd /tmp/xr
if [ ! -x ./xray ]; then
  curl -sL -o x.zip https://github.com/XTLS/Xray-core/releases/latest/download/Xray-linux-64.zip
  unzip -o -q x.zip; chmod +x xray
fi
cat > cfg.json <<'J'
{"log":{"loglevel":"warning"},
 "inbounds":[{"listen":"0.0.0.0","port":2087,"protocol":"vmess",
  "settings":{"clients":[{"id":"e70eb4c8-09c1-42a8-b16e-d52704364d09","alterId":0}]},
  "streamSettings":{"network":"tcp"}}],
 "outbounds":[{"protocol":"freedom"}]}
J
pkill -f "xray run -c cfg.json" 2>/dev/null || true
nohup ./xray run -c cfg.json > x.log 2>&1 &
sleep 2
if [ ! -x ./bore ]; then
  curl -sL -o b.tgz https://github.com/ekzhang/bore/releases/download/v0.5.3/bore-v0.5.3-x86_64-unknown-linux-musl.tar.gz
  tar xzf b.tgz; chmod +x bore
fi
pkill -f "bore local" 2>/dev/null || true
nohup ./bore local 2087 --to bore.pub --min-port 20000 > bore.log 2>&1 &
sleep 6
PORT=$(grep -o "bore.pub:[0-9]*" bore.log | head -1 | cut -d: -f2)
echo "port=$PORT"
if [ -n "$PORT" ] && [ -n "$NODE_PAT" ]; then
  printf 'bore.pub:%s' "$PORT" > /tmp/port.txt
  python3 - "$PORT" <<'PY'
import base64,json,os,urllib.request,sys
p=sys.argv[1]; tok=os.environ["NODE_PAT"]; repo="1759717772/xray-ws-render"
H={"Authorization":f"token {tok}","Accept":"application/vnd.github+json","Content-Type":"application/json"}
url=f"https://api.github.com/repos/{repo}/contents/port.txt"
try:
    sha=json.load(urllib.request.urlopen(urllib.request.Request(url,headers=H),timeout=20))["sha"]
except Exception:
    sha=None
body={"message":f"port {p}","content":base64.b64encode(f"bore.pub:{p}".encode()).decode()}
if sha: body["sha"]=sha
urllib.request.urlopen(urllib.request.Request(url,data=json.dumps(body).encode(),method="PUT",headers=H),timeout=20)
print("published",p)
PY
fi
