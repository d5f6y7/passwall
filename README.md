# passwall

OpenWrt 路由器 PassWall 一键安装脚本。

## 一键安装

**v1（经典版）**：

```sh
wget -O - https://raw.githubusercontent.com/d5f6y7/passwall/main/install.sh | sh
```

**v2（新版，推荐）**：支持 Hysteria2、TUIC、XHTTP、NaiveProxy 等新协议

```sh
wget -O - https://raw.githubusercontent.com/d5f6y7/passwall/main/install-v2.sh | sh
```

**MG1300 官固专用（PassWall v1 + 仅 sing-box 离线包）**：仅限 GL-MG1300 原厂固件 4.10.x，自动下载离线包、校验 sha256 并安装，详情见 [mg1300-singbox/README.md](mg1300-singbox/README.md)

```sh
curl -fsSL https://raw.githubusercontent.com/d5f6y7/passwall/main/install-mg1300.sh | sh
```

**MG1300 官固专用（PassWall v1 + 双内核版离线包：sing-box + xray）**：在仅 sing-box 版基础上多带 xray 内核（补上 XHTTP），同样仅限 GL-MG1300 原厂固件 4.10.x，详情见 [mg1300-dual/README.md](mg1300-dual/README.md)

```sh
curl -fsSL https://raw.githubusercontent.com/d5f6y7/passwall/main/install-mg1300-dual.sh | sh
```

注意：v1 和 v2 不要同时装，装之前先把另一个卸掉。

## 说明

- 自动识别 OpenWrt 版本与 CPU 架构，添加 PassWall 官方预编译软件源（SourceForge）
- 架构名映射：个别官固上报的架构带 `neon-vfpv4` 后缀（如 BE3600 的 `aarch64_cortex-a53_neon-vfpv4`，SourceForge 源里只有 `aarch64_cortex-a53`），脚本会自动映射，避免 feed 地址 404
- 安装 `luci-app-passwall` 或 `luci-app-passwall2`，及 `xray-core`、`sing-box` 内核
- 已在 GL.iNet GL-MG1300（Mango 2，原厂 4.x 固件，mipsel_24kc）上验证思路；BE3600（Slate 7，原厂 4.9.0 / OpenWrt 23.05）的软件源与架构映射已核对；理论上支持 OpenWrt 21.02 及以上的大部分架构
- 装完后在路由器管理页面进入「服务」->「PassWall」或「PassWall2」配置节点

## 软件源

https://github.com/Openwrt-Passwall/openwrt-passwall-build

## MG1300 官固专用离线包（仅 sing-box）

GL-MG1300 原厂固件 4.10.x 用离线包安装（全离线，不用 opkg update）：

- 一键安装（路由器能联网时）：SSH 登录后跑一行 `curl -fsSL https://raw.githubusercontent.com/d5f6y7/passwall/main/install-mg1300.sh | sh`，自动下载、校验并安装
- 手动安装：下载 [Release mg1300-sb-26.10.16](https://github.com/d5f6y7/passwall/releases/tag/mg1300-sb-26.10.16)，把 `.run` 传上路由器 `chmod +x` 后直接运行（全离线）
- 内容：PassWall v1 26.10.16 + sing-box 1.14.3（仅此一个内核），详细安装教程与协议覆盖见 [mg1300-singbox/README.md](mg1300-singbox/README.md)
- 构建源码（install.sh / stub.sh / build.sh）在 [mg1300-singbox/](mg1300-singbox/) 目录

## MG1300 官固专用离线包（双内核版：sing-box + xray）

与仅 sing-box 版分开的另一个独立包，多带 xray 内核：

- 一键安装（路由器能联网时）：SSH 登录后跑一行 `curl -fsSL https://raw.githubusercontent.com/d5f6y7/passwall/main/install-mg1300-dual.sh | sh`，自动下载、校验并安装；装过仅 sing-box 版的可直接跑（已装的包自动跳过，只补 xray 部分）
- 手动安装：下载 [Release mg1300-dual-26.10.16](https://github.com/d5f6y7/passwall/releases/tag/mg1300-dual-26.10.16)，把 `.run` 传上路由器 `chmod +x` 后直接运行（全离线）。注意：.run 有 33MB，**不要放在 /tmp 里运行**（内存盘上限约 64MB，解压会撑爆），放到 /root 再跑；一键脚本就是下载到 /root 的
- 内容：PassWall v1 26.10.16 + sing-box 1.14.3 + xray-core 26.10.17 + xray-geodata，对 full.sh 9 组合覆盖 8/9（多出 VLESS+XHTTP，走 Xray 类型），详见 [mg1300-dual/README.md](mg1300-dual/README.md)
- 构建源码（install.sh / stub.sh / build.sh）在 [mg1300-dual/](mg1300-dual/) 目录
