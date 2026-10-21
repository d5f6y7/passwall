# MG1300 双内核版构建脚本（sing-box + xray）

组装 GL-MG1300 官固（OpenWrt 22.03.4 / mipsel_24kc）专用的 PassWall v1 离线 .run —— **双内核版**，与 `../mg1300-singbox/` 的仅 sing-box 版分开，两者不要混用。

## 一键安装（路由器能联网时）

SSH 登录路由器后跑一行，自动下载离线包、校验 sha256 并安装（装过仅 sing-box 版的可直接跑，已装的包自动跳过，只补 xray 部分）：

```sh
curl -fsSL https://raw.githubusercontent.com/d5f6y7/passwall/main/install-mg1300-dual.sh | sh
```

## 内容

- PassWall 26.10.16 官方 22.03 构建 + sing-box 1.14.3（自编，标签 with_gvisor/with_quic/with_utls/with_clash_api/with_wireguard）+ **xray-core 26.10.17**（官方 mips32le softfloat 静态二进制）+ **xray-geodata 26.10.17**（geoip.dat / geosite.dat）。
- 其余依赖与 sing-box 版相同：GL 官方源的 userspace 包与 4 个 kmod（vermagic 对官固 5.10.176 内核）、ImmortalWrt 23.05 源的小工具；LuCI 装机时从设备 /etc/luci_ipks 取。

## 协议覆盖（对 full.sh 的 9 组合为 8/9）

- Sing-Box 类型：VLESS+REALITY+Vision、Trojan+REALITY、SS-2022、VMess+WS、Hysteria2、TUIC、AnyTLS+REALITY，外加 WireGuard / Hysteria v1 / SSH / Snell / Socks / HTTP。
- Xray 类型：以上之外再加 **VLESS+XHTTP+REALITY**。
- 不行：NaiveProxy（sing-box 自编版没 with_naive_outbound 标签）、SSR（没带 ssr-libev）。

## 占用

逻辑约 112MB；官固 UBIFS 带压缩，实测物理约 35MB（sing-box 47.8→14.0、xray 34.3→10.7、geo 27.8→7.2，gzip-9 口径）。install.sh 空间门槛为 /overlay 可用 ≥50MB。

## 本地组装

把 18 个 ipk 放进 `dl/`（清单见 build.sh），运行 `./build.sh`，产出 `passwall_26.10.16-dual_mipsel_24kc_openwrt-22.03-mg1300.run` 与同内容 `.tar.gz`。

xray 两个 ipk 的做法：从 XTLS 官方 release 下载 `Xray-linux-mips32le.zip`（v26.10.17，sha256 9ad6e49a48b55a71ec2976f3893f506cd96f11ae4ac672b28f179adff5a25a11），取其中的 `xray_softfloat` 作 /usr/bin/xray 打成 xray-core，geoip.dat + geosite.dat 打成 xray-geodata（ar 格式 ipk，control 与本仓 RunFilesBuilder 工作流里的一致）。
