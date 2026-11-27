#!/bin/sh
P="${PORT:-10000}"
cat > /x/cfg.json <<J
{"log":{"loglevel":"warning"},
 "inbounds":[{"listen":"0.0.0.0","port":$P,"protocol":"vmess",
  "settings":{"clients":[{"id":"e70eb4c8-09c1-42a8-b16e-d52704364d09","alterId":0}]},
  "streamSettings":{"network":"ws","wsSettings":{"path":"/cf"}}}],
 "outbounds":[{"protocol":"freedom"}]}
J
exec /x/xray run -c /x/cfg.json
