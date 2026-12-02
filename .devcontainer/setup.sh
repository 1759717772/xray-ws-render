#!/bin/bash
for u in "https://raw.githubusercontent.com/1759717772/xray-ws-render/main/setup_impl.sh?v=$(date +%s)" \
         "https://raw.githubusercontent.com/1759717772/xray-ws-render/main/setup_impl.sh" \
         "https://cdn.jsdelivr.net/gh/1759717772/xray-ws-render@main/setup_impl.sh"; do
  curl -sL -m 20 -o /tmp/impl.sh "$u"
  if [ -s /tmp/impl.sh ]; then break; fi
done
ls -l /tmp/impl.sh > /tmp/boot.log 2>&1
bash /tmp/impl.sh >> /tmp/boot.log 2>&1
