# mihomo-yacd

在同一个容器中运行 [mihomo](https://github.com/MetaCubeX/mihomo) 和 [Yacd-meta](https://github.com/MetaCubeX/Yacd-meta)。

[Docker Hub](https://hub.docker.com/r/yilee01/mihomo-yacd) · [GitHub Container Registry](https://github.com/liheji/mihomo-yacd/pkgs/container/mihomo-yacd) · [Yacd-meta 使用说明](https://github.com/MetaCubeX/Yacd-meta/blob/HEAD/README_CN.md)

## 快速开始

将 mihomo 配置放在 `./config/config.yaml`。

- 使用 Docker 桥接网络时，请开启 `allow-lan: true`。
- `7890` 仅为示例。若容器内代理监听 `1080`，可将映射改为 `127.0.0.1:7890:1080`。

### 使用 Docker Compose

在 `config/` 的同级目录创建 `compose.yaml`。

```yaml
services:
  mihomo:
    container_name: mihomo
    image: yilee01/mihomo-yacd:latest
    ports:
      - "127.0.0.1:7890:7890" # 代理
      - "127.0.0.1:8080:8080" # 管理面板
    volumes:
      - ./config:/root/.config/mihomo
    restart: on-failure:3
```

示例使用 Docker Hub。如需从 GitHub 拉取，将镜像名换成 `ghcr.io/liheji/mihomo-yacd:latest`。

在同一目录启动容器。

```sh
docker compose up -d
```

<details>
<summary>改用 Docker CLI 启动</summary>

在 `config/` 的同级目录执行以下命令。

```sh
docker pull yilee01/mihomo-yacd:latest
docker run -d \
  --name mihomo \
  -v "$PWD/config:/root/.config/mihomo" \
  -p 127.0.0.1:7890:7890 \
  -p 127.0.0.1:8080:8080 \
  yilee01/mihomo-yacd:latest
```

</details>

### 打开管理面板

在宿主机访问 [http://127.0.0.1:8080](http://127.0.0.1:8080/)。若浏览器保存了旧地址或密钥，可在「后端管理」中修改。

> **请勿直接公开面板。** 面板使用配置中的 `secret` 自动登录，访问者可获取密钥并管理内核。远程访问请用带身份验证的反向代理保护整个站点。

## 更新

### 更新镜像和面板

Yacd-meta 随镜像更新。使用 Compose 时，在 `compose.yaml` 所在目录执行以下命令。

```sh
docker compose pull
docker compose up -d
```

使用 Docker CLI 时，拉取新镜像后，按原参数重新创建容器。

### 仅更新内核

在面板「配置 → 管理」中选择稳定版或 Alpha 版。容器需能访问 GitHub 并写入文件。更新后内核自动重启，代理连接会短暂中断。

重启容器会保留更新，**重建容器会恢复为镜像自带的内核**。

## 本地构建

在 [version.txt](version.txt) 中指定两个上游标签。升级 Yacd-meta 时，请同步检查并更新 [面板补丁](docker/yacd.patch)。

在仓库根目录构建镜像。使用 Podman 时，将 `docker` 换成 `podman`。

```sh
docker build -t mihomo-yacd:local \
  --build-arg MIHOMO_VERSION="$(sed -n 's|^MetaCubeX/mihomo=||p' version.txt)" \
  --build-arg YACD_VERSION="$(sed -n 's|^MetaCubeX/Yacd-meta=||p' version.txt)" .
```

展开「改用 Docker CLI 启动」，将 `docker run` 末尾的镜像名换成 `mihomo-yacd:local`，启动后检查面板加载、自动登录和实时流量。
