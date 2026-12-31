#!/bin/sh
set -eu

# 等待挂载目录中的配置文件就绪
sleep 5s

# 用内核自带的 yq 读取密钥，供面板自动登录
config=/root/.config/mihomo/config.yaml
secret_json='""'
if [ -f "$config" ]; then
    secret_json=$(/mihomo yq -o=json -I=0 '.secret // "" | tostring' "$config")
fi
printf 'document.getElementById("app").dataset.secret = %s;\n' "$secret_json" > /run/yacd-runtime.js

# 固定控制地址，与 Nginx 的 /api 反向代理保持一致
/usr/sbin/nginx
exec /mihomo "$@" -ext-ctl 127.0.0.1:9090
