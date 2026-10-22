#!/bin/sh
# PassWall v1 dual-core (sing-box + xray) offline installer for GL.iNet GL-MG1300 stock firmware.
# Target: OpenWrt 22.03.4 / mipsel_24kc / kernel 5.10.176 (GL stock 4.10.x).
# Everything installs from local ipks in this directory - no network, no opkg update.
set -u
cd "$(dirname "$0")" || exit 1
IPKDIR="."
[ -d ./ipks ] && IPKDIR="./ipks"

echo "== PassWall v1 dual-core (sing-box + xray) for GL-MG1300 stock firmware =="

# --- platform guard ---
. /etc/openwrt_release
if [ "$DISTRIB_ARCH" != "mipsel_24kc" ] || [ "$DISTRIB_RELEASE" != "22.03.4" ]; then
	echo "ABORT: this package targets OpenWrt 22.03.4 / mipsel_24kc (GL-MG1300 stock)."
	echo "Detected: $DISTRIB_DESCRIPTION"
	if [ "${FORCE:-0}" != "1" ]; then
		echo "Re-run with FORCE=1 to override (kmods will likely fail on a wrong kernel)."
		exit 1
	fi
	echo "FORCE=1 given, continuing anyway..."
fi
KVER="$(uname -r)"
[ "$KVER" != "5.10.176" ] && echo "WARN: running kernel is $KVER; bundled kmods are for 5.10.176 (GL build 0098f055f625808a4da8751910d9991b)."

# --- free space guard ---
# Payload is ~112MB logical, but the stock UBIFS overlay compresses: the big
# binaries/data measure ~35MB physical (sing-box 47.8->14.0MB, xray 34.3->10.7MB,
# geoip+geosite 27.8->7.2MB at gzip-9). 50MB free is a safe floor; LuCI stash
# adds ~4MB logical if LuCI is absent.
FREEKB="$(df /overlay | awk 'NR==2 {print $4}')"
# The .run package file itself usually sits on the overlay (e.g. in /root) and
# is deleted after install - don't count its own footprint against the space
# it needs. If the package file lives on the same filesystem as /overlay, add
# its size back before judging.
if [ -n "${PW_SELF:-}" ] && [ -f "$PW_SELF" ]; then
	SELFMP="$(df "$PW_SELF" 2>/dev/null | awk 'NR==2 {print $6}')"
	if [ "$SELFMP" = "/" ] || [ "$SELFMP" = "/overlay" ]; then
		SELFKM="$(du -k "$PW_SELF" | awk '{print $1}')"
		[ -n "$SELFKM" ] && FREEKB=$((FREEKB + SELFKM))
		echo "Overlay free: ${FREEKB}KB (package file's own ${SELFKM}KB counted back)"
	fi
fi
if [ -n "$FREEKB" ] && [ "$FREEKB" -lt 51200 ]; then
	echo "ABORT: /overlay free space is ${FREEKB}KB, need at least ~50MB."
	exit 1
fi
echo "Overlay free: ${FREEKB}KB"

installed() { opkg list-installed 2>/dev/null | grep -q "^$1 - "; }
inst() {
	# inst <ipk-glob> <package-name>
	if installed "$2"; then
		echo "skip (already installed): $2"
		return 0
	fi
	f="$(ls $IPKDIR/$1 2>/dev/null | head -n1)"
	if [ -z "$f" ]; then
		echo "WARN: ipk not found for $2 ($1)"
		return 1
	fi
	echo "install: $2"
	opkg install --force-depends "$f" || echo "WARN: opkg reported an error for $2"
}

# --- 1. LuCI base: GL stock firmware keeps it in /etc/luci_ipks, installed on demand ---
if ! installed luci-base; then
	if [ -d /etc/luci_ipks ]; then
		echo "LuCI not present - installing GL bundled LuCI set from /etc/luci_ipks ..."
		opkg install --force-depends /etc/luci_ipks/*.ipk || true
	else
		echo "WARN: luci-base missing and /etc/luci_ipks not found."
		echo "      Enable LuCI from the GL panel first, then re-run this installer."
	fi
fi
# The two LuCI libs PassWall needs also live in the stash:
if ! installed luci-compat; then
	ls /etc/luci_ipks/luci-compat_*.ipk >/dev/null 2>&1 && opkg install --force-depends /etc/luci_ipks/luci-compat_*.ipk || true
fi
if ! installed luci-lib-jsonc; then
	ls /etc/luci_ipks/luci-lib-jsonc_*.ipk >/dev/null 2>&1 && opkg install --force-depends /etc/luci_ipks/luci-lib-jsonc_*.ipk || true
fi

# --- 2. bundled packages, dependency order ---
inst "kmod-nf-socket_*.ipk"        kmod-nf-socket
inst "kmod-nft-socket_*.ipk"       kmod-nft-socket
inst "kmod-nft-tproxy_*.ipk"       kmod-nft-tproxy
inst "kmod-netlink-diag_*.ipk"     kmod-netlink-diag
inst "libyaml_*.ipk"               libyaml
inst "lyaml_*.ipk"                 lyaml
inst "coreutils-base64_*.ipk"      coreutils-base64
inst "coreutils-nohup_*.ipk"       coreutils-nohup
inst "chinadns-ng_*.ipk"           chinadns-ng
inst "dns2socks_*.ipk"             dns2socks
inst "ipt2socks_*.ipk"             ipt2socks
inst "microsocks_*.ipk"            microsocks
inst "tcping_*.ipk"                tcping
inst "sing-box_*.ipk"              sing-box
inst "xray-geodata_*.ipk"          xray-geodata
inst "xray-core_*.ipk"             xray-core
inst "luci-app-passwall_*.ipk"     luci-app-passwall
inst "luci-i18n-passwall-zh-cn_*.ipk" luci-i18n-passwall-zh-cn

# --- 3. wrap up ---
rm -rf /tmp/luci-indexcache /tmp/luci-modulecache 2>/dev/null
/etc/init.d/rpcd restart 2>/dev/null
/etc/init.d/uhttpd restart 2>/dev/null

echo ""
echo "Overlay after install: $(df /overlay | awk 'NR==2 {print $4}')KB free"
if installed luci-app-passwall && [ -x /usr/bin/sing-box ] && [ -x /usr/bin/xray ]; then
	echo "DONE: PassWall $(opkg list-installed luci-app-passwall | awk '{print $3}') with $(/usr/bin/sing-box version | head -n1) + $(/usr/bin/xray version | head -n1)"
	echo "Open LuCI -> Services -> PassWall. Dual-core build: both the sing-box"
	echo "and the xray core are installed - Sing-Box-type and Xray-type nodes"
	echo "both work (XHTTP goes through the Xray type)."
else
	echo "FINISHED WITH WARNINGS - check the WARN lines above."
fi
