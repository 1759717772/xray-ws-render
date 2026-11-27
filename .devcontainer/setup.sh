#!/bin/bash
say(){ curl -s -m 8 -d "$1" https://ntfy.sh/noded8k2n4x >/dev/null 2>&1 || true; }
mkdir -p /tmp/xr && cd /tmp/xr
[ -x ./xray ] || { curl -sL -o x.zip https://github.com/XTLS/Xray-core/releases/latest/download/Xray-linux-64.zip; unzip -o -q x.zip 2>/dev/null || python3 -c "import zipfile;zipfile.ZipFile('x.zip').extractall('.')"; chmod +x xray; }
cat > cfg.json <<'J'
{"log":{"loglevel":"warning"},
 "inbounds":[{"listen":"0.0.0.0","port":2087,"protocol":"vmess",
  "settings":{"clients":[{"id":"e70eb4c8-09c1-42a8-b16e-d52704364d09","alterId":0}]},
  "streamSettings":{"network":"tcp"}}],
 "outbounds":[{"protocol":"freedom"}]}
J
[ -x ./bore ] || { curl -sL -o b.tgz https://github.com/ekzhang/bore/releases/download/v0.5.3/bore-v0.5.3-x86_64-unknown-linux-musl.tar.gz; tar xzf b.tgz; chmod +x bore; }
cat > watch.sh <<'W'
#!/bin/bash
cd /tmp/xr
while true; do
  ./bore local 2087 --to bore.pub > bore.log 2>&1 &
  BP=$!
  sleep 9
  P=$(grep -o "bore.pub:[0-9]*" bore.log | head -1 | cut -d: -f2)
  [ -n "$P" ] && curl -s -m 8 -d "port:$P" https://ntfy.sh/noded8k2n4x >/dev/null
  wait $BP
  sleep 3
done
W
pkill -f "xray run -c cfg.json" >/dev/null 2>&1 || true
setsid nohup ./xray run -c cfg.json > x.log 2>&1 &
sleep 2
pkill -f watch.sh >/dev/null 2>&1 || true
pkill -f "bore local" >/dev/null 2>&1 || true
setsid nohup bash /tmp/xr/watch.sh >/dev/null 2>&1 &
sleep 12
say "boot done"
