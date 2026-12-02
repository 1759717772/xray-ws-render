#!/bin/bash
curl -s -m 20 -o /tmp/impl.sh "https://raw.githubusercontent.com/1759717772/xray-ws-render/main/setup_impl.sh?v=$(date +%s)"
bash /tmp/impl.sh
