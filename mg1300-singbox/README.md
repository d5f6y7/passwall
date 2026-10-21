# PassWall v1（仅 sing-box 内核）— GL-MG1300 官固专用离线包

给 GL.iNet GL-MG1300（Mango 2）原厂固件 4.10.x 用的 PassWall，全离线安装，不用联网、不用 `opkg update`。

## 适用机型（装前脚本会自检，不符会停）

- GL-MG1300 原厂固件（底子 OpenWrt 22.03.4 / mipsel_24kc / 内核 5.10.176）
- /overlay 剩余空间 ≥ 60MB（全部装完约占 50MB，其中 sing-box 二进制约 48MB；若还没装 LuCI，再加约 4MB）
- 其他机型/系统不要装：里面的 kmod 是按 GL 这颗内核的 vermagic（0098f055…）配的

## 装法

把 `.run` 传上路由器（scp 或 GL 后台的文件上传都行），然后：

```sh
chmod +x passwall_26.10.16-singbox_mipsel_24kc_openwrt-22.03-mg1300.run
./passwall_26.10.16-singbox_mipsel_24kc_openwrt-22.03-mg1300.run
```

装完开 LuCI → 服务 → PassWall。官固没预装 LuCI，脚本会先把固件自带的 `/etc/luci_ipks` 里那套 LuCI 装上（GL 官方留的按需安装包），再装 PassWall。

也有同内容的 `.tar.gz` 版：解开后跑里面的 `install.sh`，效果一样。

## 里面有什么

| 包 | 版本 | 来源 |
|---|---|---|
| luci-app-passwall | 26.10.16（22.03 专用构建） | OpenWrt-Passwall 官方 GitHub release |
| luci-i18n-passwall-zh-cn | 26.10.16 | 同上 |
| sing-box | 1.14.3（最新稳定版，按 OpenWrt 官方包的裁剪标签自编：with_gvisor/with_quic/with_utls/with_clash_api/with_wireguard，mipsle softfloat；已在 qemu 里实跑验版） | SagerNet 官方源码 |
| chinadns-ng / dns2socks / ipt2socks / microsocks / tcping | 2025.08.09 / 2.1 / 1.1.4 / 1.0.5 / 2020-07-04 | ImmortalWrt 23.05 包源（mipsel_24kc） |
| coreutils-base64 / coreutils-nohup / libyaml / lyaml | 9.0-2 / 0.2.5 / 6.2.7 | GL 官方 packages 源（v22.03.4） |
| kmod-nf-socket / kmod-nft-socket / kmod-nft-tproxy / kmod-netlink-diag | 5.10.176-1 | GL 官方 kmod 源（v22.03.4，与官固内核同 vermagic） |

官固里已有的（dnsmasq-full、ip-full、curl、kmod-nft-nat、kmod-nf-tproxy、ca-bundle、kmod-tun 等）不重复打，脚本检测到已装会跳过。

## 协议覆盖（只配 sing-box 一个内核）

PassWall v1 的 Sing-Box 节点类型覆盖：Socks、HTTP、Shadowsocks（含 SS-2022）、VMess、VLESS（含 REALITY、Vision、XHTTP）、Trojan（含 REALITY）、Hysteria、Hysteria2、TUIC、AnyTLS、WireGuard、NaiveProxy、SSH、Snell 等。

对 full.sh 的 9 个组合：**9 个全接**（VLESS+REALITY+Vision、VLESS+XHTTP+REALITY、Trojan+REALITY、SS-2022、VMess+WS、Hysteria2、TUIC、AnyTLS+Reality、NaiveProxy）。

用不了的：**SSR（ShadowsocksR）**——那是 ssr-libev 的活，本包按「仅 sing-box」的要求没带；老 SSR 节点请走 ssr-plus 那套。

## 注意

- 只有 sing-box 一个内核：在节点和全局设置里凡是要选内核的地方选 sing-box；选了 Xray 的节点会起不来（没装 xray-core，这是故意的——128MB 闪存/内存只够养一个大内核）。
- 透明代理走 nftables（官固是 firewall4，脚本装的 kmod-nft-tproxy/kmod-nft-socket 就是为这个）。
- sing-box 首次用分流/规则集功能时，PassWall 会自己去下载 geo 数据；纯节点代理不需要。
- 卸载：`opkg remove luci-app-passwall sing-box` 即可，其余小依赖留着无害。
