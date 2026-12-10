# PassWall v1（仅 sing-box 内核）— GL-MG1300 官固专用离线包

给 GL.iNet GL-MG1300（Mango 2）原厂固件 4.10.x 用的 PassWall，全离线安装，不用联网、不用 `opkg update`。

## 适用机型（装前脚本会自检，不符会停）

- GL-MG1300 原厂固件（底子 OpenWrt 22.03.4 / mipsel_24kc / 内核 5.10.176）
- /overlay 可用空间：脚本按「还没装的包」动态计算实际需求（全套未装时约需 29MB），全新机（/overlay 共 72.6MB）直接够；全套装完实际写入约 20MB（官固 UBIFS 带压缩）
- 其他机型/系统不要装：里面的 kmod 是按 GL 这颗内核的 vermagic（0098f055…）配的

## 详细安装教程

### 一键安装（最省事，路由器要能联网）

SSH 登录路由器（登录方法见下面第 2 步），跑一行：

```sh
curl -fsSL https://raw.githubusercontent.com/d5f6y7/passwall/main/install-mg1300.sh | sh
```

没有 curl 时用 wget 版：`wget -qO- https://raw.githubusercontent.com/d5f6y7/passwall/main/install-mg1300.sh | sh`

脚本（v5.3，运行第一行会显示版本号）会自动做完这些事：自检机型/系统 → 从 Release 下载离线包 .tar.gz → 校验 sha256（d05001e3…，对不上会删掉并停）→ 解压到 /tmp 后删掉下载包 → 运行解压出的安装脚本 → 成功后顺带装上软浮点版 geoview（官方版在 MT7621 上会 Illegal instruction，见下「v5 说明」）。之后的安装过程和下面手动装法第 3 步完全一样。路由器连不上 GitHub 时下载会失败，那就走下面的手动离线装法（.run 本身是离线包，不需要路由器有网）。

### 手动安装（离线）

### 第 0 步：装前确认

1. 打开 GL 管理后台（默认 `http://192.168.8.1`），确认机型是 **GL-MG1300**、固件是 **4.10.x**。机型或固件不对不要装（脚本会自检拦截）。
2. 到 GitHub Release 下载安装包：https://github.com/d5f6y7/passwall/releases/tag/mg1300-sb-26.10.16 （下 `.run` 那个文件）。

### 第 1 步：把 .run 传上路由器

任选一种：

- **办法 A（命令行 scp）**：在电脑上进到 .run 所在目录，执行
  ```sh
  scp passwall_26.10.16-singbox_mipsel_24kc_openwrt-22.03-mg1300.run root@192.168.8.1:/root/
  ```
  密码是 GL 后台的管理员密码。如果你的路由器网关改过，IP 换成实际网关。
- **办法 B（Windows 图形工具）**：用 WinSCP，文件协议选 SCP，主机名 `192.168.8.1`，用户名 `root`，密码同上，登录后把 .run 拖到 `/root/` 目录。
- **办法 C（U 盘）**：把 .run 拷到 U 盘插上路由器，再用 SSH 登录后 `ls /mnt` 找到挂载目录，`cp /mnt/<挂载目录>/passwall_*.run /root/`。

### 第 2 步：SSH 登录路由器

```sh
ssh root@192.168.8.1
```

密码同 GL 后台密码（输密码时屏幕不显示是正常的）。GL 官固默认开着 LAN 口 SSH，不用另外开。

登录后可以看一眼剩余空间：`df -h /overlay`。不用预先算——安装脚本会按实际需求自检，全新机直接够；空间实在不足时它会停下来并写明还差多少。

### 第 3 步：运行安装

```sh
cd /root
chmod +x passwall_26.10.16-singbox_mipsel_24kc_openwrt-22.03-mg1300.run
./passwall_26.10.16-singbox_mipsel_24kc_openwrt-22.03-mg1300.run
```

过程说明（全程离线，不用任何网络）：

1. 先自检机型/架构/版本/剩余空间，不符会直接停并说明原因；
2. 还没 LuCI 的话，先把固件自带的 `/etc/luci_ipks` 里那套 LuCI 装上（GL 官方留的按需安装包），会刷出一串 ipk 安装记录，正常；
3. 再按依赖顺序装 16 个包：kmod × 4 → libyaml/lyaml → coreutils → chinadns-ng 等小工具 → sing-box → PassWall 本体和中文包。已经装着的会显示 `skip`；
4. 最后关闭 PassWall 的开机自启（防中继干扰，见下「v5 说明」）、装上中继感知自启钩子、重启 rpcd/uhttpd。看到这行就是装好了：
   ```
   DONE: PassWall 26.10.16 with sing-box version 1.14.3
   ```

若看到 `FINISHED WITH WARNINGS`，往上翻 WARN 行对照下面「常见问题」。

（同目录的 `.tar.gz` 版等效：解开后跑里面的 `install.sh` 即可。）

### 第 4 步：进 LuCI

浏览器打开 `http://192.168.8.1/cgi-bin/luci`（或在 GL 后台 → 更多设置 → 高级设置 里进 LuCI），用户名 `root`、密码同 GL 后台密码。菜单里应该能看到 **服务 → PassWall**。

### 第 5 步：PassWall 第一次配置

1. **加节点**：服务 → PassWall → 节点列表。
   - 有订阅：在「节点订阅」里加订阅链接更新即可；
   - 手动加：「添加」→ **类型选 Sing-Box**，再按你的节点协议填服务器、端口、密码/UUID 等，保存。
   - 注意：从外面导入的节点如果被设成了 **Xray 内核**，本包没装 xray-core，起不来——编辑节点把内核改成 sing-box。
2. **基本设置**：回到 PassWall 主页面 →
   - 打开「主开关」；
   - TCP 节点、UDP 节点选好刚才的节点；
   - TCP 代理模式按需选（常用：绕过中国大陆 / GFW 列表）；
   - DNS 用默认（ChinaDNS-NG 分流）即可；
   - 点「保存 & 应用」。
3. **看状态**：主页面「运行状态」显示运行中，节点列表里点节点的「测试」能测出延迟，就通了。

### 第 6 步：验证

连着这台路由器的手机/电脑打开一个平时上不了的网站，能开即成功。也可以 SSH 里看日志：`logread | grep -i passwall | tail`。

### 常见问题

| 现象 | 原因 / 解决 |
|---|---|
| `ABORT: this package targets OpenWrt 22.03.4...` | 不是 MG1300 官固（或是刷了第三方固件）。不要强装，`FORCE=1` 也救不了 kmod 不匹配。 |
| `ABORT: /overlay free space...` | 可用空间小于安装脚本算出的实际需求（报错里写了差多少）。先在 GL 后台删无用插件，或恢复出厂后再装。 |
| 装 kmod 时报错 | 固件不是 4.10.x（内核不是 5.10.176）。把官固升/降回 4.10.x 再装。 |
| 装完 LuCI 打不开 | SSH 执行 `/etc/init.d/uhttpd restart`；还不行换浏览器无痕窗口，或清缓存。确认装上了：`opkg list-installed \| grep luci-base`。 |
| 节点起不来 / 一直转圈 | 多数是节点内核选了 Xray。编辑节点改成 sing-box（类型选 Sing-Box、内核选 sing-box）。 |
| 开了 PassWall 后全屋没网 | 先到基本设置关主开关保存恢复网络，再查节点是否可用、DNS 设置是否被改乱；紧急情况 SSH 跑 `/etc/init.d/passwall stop`。 |
| 升级官固后 PassWall 失效 | 新固件若换了内核版本，kmod 就对不上，需要等对应新版本安装包，不要硬装旧包。 |

### 卸载

SSH 里执行：

```sh
opkg remove luci-app-passwall luci-i18n-passwall-zh-cn sing-box
```

其余小依赖留着无害；LuCI 可留着继续用。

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

PassWall v1 的 Sing-Box 节点类型覆盖：Socks、HTTP、Shadowsocks（含 SS-2022）、VMess、VLESS（含 REALITY、Vision）、Trojan（含 REALITY）、Hysteria、Hysteria2、TUIC、AnyTLS、WireGuard、SSH、Snell 等。

对 full.sh 的 9 个组合：**7/9**（VLESS+REALITY+Vision、Trojan+REALITY、SS-2022、VMess+WS、Hysteria2、TUIC、AnyTLS+REALITY）。

用不了的：**VLESS+XHTTP+REALITY**（要 XHTTP 请用双内核版）、**NaiveProxy**（自编 sing-box 没带 with_naive_outbound 标签）、**SSR（ShadowsocksR）**（那是 ssr-libev 的活，本包按「仅 sing-box」的要求没带；老 SSR 节点请走 ssr-plus 那套）。

## v5 说明（自启与 geoview）

- **自启与中继钩子**：opkg 装包时默认会把 PassWall 设为开机自启，在官固上「光装上、从未启用」就能让重启后的中继断掉（真机实测）。所以安装脚本收尾会无条件关掉 PassWall 的开机自启；同时默认把中继感知钩子装到 `/etc/hotplug.d/iface/99-passwall-autostart`：它等中继 wwan 起来、且 PassWall 主开关为开时才延迟 20 秒拉起 PassWall（中继先行、代理随后）。在 LuCI 里启用一次 PassWall 后，重启即全自动；删掉钩子文件即恢复全手动。
- **geoview**：PassWall 组件页里 geoview 显示【无】/「不适合当前设备」，是因为官方 linux-mipsle 版是硬浮点编译、MT7621 一运行就 Illegal instruction，与网络无关。一键安装会顺带装上 Release 里附的软浮点自编版 `geoview-softfloat-mipsle`（0.2.8 源码 GOMIPS=softfloat）；手动装 .run 的用户可自行下载它放到 /usr/bin 并 +x。装好后不要再点组件页的「检查更新」，它会去抓官方版、必然失败（已装的软浮点版不会被覆盖）。
- **百度直连名单**（installer v5.1 起）：开 GFW 列表模式时 ChinaDNS-NG 会把 www.baidu.com 回成 NXDOMAIN（其 CNAME 目标 a.shifen.com 不在任何内置名单、跨组判定丢弃答案，真机实测）。安装脚本收尾会把 `baidu.com`、`shifen.com` 幂等写入 `/etc/passwall/rules/direct_host`（直连名单默认启用、优先级最高），装完开 GFW 模式百度也正常。不需要这两行的话，装后自行删掉即可。

## 注意

- 只有 sing-box 一个内核：在节点和全局设置里凡是要选内核的地方选 sing-box；选了 Xray 的节点会起不来（没装 xray-core，这是故意的——128MB 闪存/内存只够养一个大内核）。
- 透明代理走 nftables（官固是 firewall4，脚本装的 kmod-nft-tproxy/kmod-nft-socket 就是为这个）。
- sing-box 首次用分流/规则集功能时，PassWall 会自己去下载 geo 数据；纯节点代理不需要。
