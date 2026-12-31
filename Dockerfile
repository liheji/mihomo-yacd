ARG MIHOMO_VERSION

# Builder
FROM --platform=$BUILDPLATFORM docker.io/oven/bun:1.4.4-slim AS builder
WORKDIR /app

# 下载指定标签的 Yacd-meta，按上游锁文件安装依赖
RUN apt-get update && apt-get install -y --no-install-recommends patch
ARG YACD_VERSION
ADD https://codeload.github.com/MetaCubeX/Yacd-meta/tar.gz/refs/tags/${YACD_VERSION} /tmp/yacd.tar.gz
RUN tar -xzf /tmp/yacd.tar.gz --strip-components=1 && bun install --frozen-lockfile

# 适配同源 API 和自动登录
COPY docker/yacd.patch /tmp/yacd.patch
RUN patch -p1 --fuzz=0 --forward < /tmp/yacd.patch && bun run build \
  && rm -f public/*.map

# Release
FROM docker.io/metacubex/mihomo:${MIHOMO_VERSION}

# 用 Nginx 提供面板并反向代理 mihomo API
RUN apk update && apk add nginx

ADD docker/default.conf /etc/nginx/http.d/
RUN rm -rf /usr/share/nginx/html/*
COPY --from=builder /app/public /usr/share/nginx/html
ADD docker/start.sh /
ENTRYPOINT [ "sh", "/start.sh" ]
