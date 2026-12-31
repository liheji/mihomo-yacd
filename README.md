# mihomo-yacd

在同一个容器中运行 [mihomo](https://github.com/MetaCubeX/mihomo) 和 [Yacd-meta](https://github.com/MetaCubeX/Yacd-meta)。Nginx 在 `8080` 提供面板，将同源 `/api/` 下的 HTTP 和 WebSocket 请求转发到容器内的 `127.0.0.1:9090`。无需对外映射控制端口。

## 配置

将自己的 mihomo 配置放在 `./config/config.yaml`。代理类型和监听端口由你决定。下文假设容器内的混合代理端口是 `7890`，请按实际配置调整端口映射。例如，使用 `mixed-port: 1080` 时可将映射改为 `127.0.0.1:7890:1080`，宿主机仍使用 `7890`。

使用下方 Docker 桥接网络示例时，请自行在 mihomo 配置中开启 `allow-lan: true`。关闭时，常规代理端口只监听容器内的回环地址，宿主机无法通过映射端口连接。如果设置了 `bind-address`，请确保它允许从容器网卡访问。镜像不会覆盖这些设置。

容器通过 mihomo 的 `-ext-ctl` 参数将 `external-controller` 固定为 `127.0.0.1:9090`。启动、重启内核或重载配置时，即使省略该项或填写其他地址，面板仍通过同一地址连接。挂载的 `config.yaml` 保持原样。

> **请限制管理端口的访问范围。** 启动脚本从配置读取 `secret`，通过 `/yacd-runtime.js` 提供给面板自动登录。能打开页面的人也能获取密钥、管理内核。下方示例仅将端口绑定到宿主机回环地址。需要远程管理时，请使用带身份验证的反向代理保护整个站点。

## 运行

镜像同时发布到 [Docker Hub](https://hub.docker.com/r/yilee01/mihomo-yacd) 和 [GitHub Container Registry](https://github.com/liheji/mihomo-yacd/pkgs/container/mihomo-yacd)。以下示例默认使用 Docker Hub。如需从 GitHub 拉取，将镜像名替换为 `ghcr.io/liheji/mihomo-yacd:latest` 即可。

### Docker CLI

```sh
docker pull yilee01/mihomo-yacd:latest
docker run -d \
  --name mihomo \
  -v "$PWD/config:/root/.config/mihomo" \
  -p 127.0.0.1:7890:7890 \
  -p 127.0.0.1:8080:8080 \
  yilee01/mihomo-yacd:latest
```

### Docker Compose

在 `config/` 的同级目录创建 `compose.yaml`。

```yaml
services:
  mihomo:
    container_name: mihomo
    image: yilee01/mihomo-yacd:latest
    ports:
      - "127.0.0.1:7890:7890"
      - "127.0.0.1:8080:8080"
    volumes:
      - ./config:/root/.config/mihomo
    restart: on-failure:3
```

首次启动或更新镜像时，在 `compose.yaml` 所在目录执行以下命令。

```sh
docker compose pull
docker compose up -d
```

### 访问面板

启动后访问 [管理面板](http://127.0.0.1:8080/)。若浏览器保存了其他后端或旧密钥，可在后端管理中修改。

## 更新

- **Yacd 面板** 随镜像更新。点击「更新面板 UI」会提示更新容器镜像。使用 Docker Compose 时，执行 `docker compose pull && docker compose up -d` 即可。
- **mihomo 内核** 可在「配置 → 管理」中选择稳定版或 Alpha 版。点击后，mihomo 会自动下载并安装更新，然后重启内核。代理连接会短暂中断。

在线更新内核需要容器能访问 GitHub 并写入文件。重启同一容器会保留更新，重新创建容器后会使用镜像自带的内核。

更多面板功能和 URL 参数见 [Yacd-meta 使用说明](https://github.com/MetaCubeX/Yacd-meta/blob/HEAD/README_CN.md)。

## 本地构建与发布

在 [version.txt](version.txt) 中指定两个上游仓库的标签。升级 Yacd-meta 时，请同步检查并更新[面板补丁](docker/yacd.patch)。在仓库根目录执行以下命令构建镜像。

```sh
docker build -t mihomo-yacd:local \
  --build-arg MIHOMO_VERSION="$(sed -n 's|^MetaCubeX/mihomo=||p' version.txt)" \
  --build-arg YACD_VERSION="$(sed -n 's|^MetaCubeX/Yacd-meta=||p' version.txt)" .
```

使用 Podman 时可将 `docker` 换成 `podman`。将上文 `docker run` 命令末尾的镜像名换成 `mihomo-yacd:local`，在本地确认面板加载、自动登录和实时流量正常。

将 `version.txt` 中 `MetaCubeX/mihomo` 的版本变更推送到 `master` 后，GitHub Actions 会去掉版本号开头的 `v` 作为发布标签。工作流向两个镜像仓库推送版本标签和 `latest`，成功后自动创建同名 GitHub Release。单独更新 Yacd-meta 会等到下次内核发布时一起打包。

同名 Git 标签已存在时跳过构建。确需重发同一内核版本时，手动删除对应的 Release 和 Git 标签，再从 Actions 页面选择 `master` 运行工作流。
