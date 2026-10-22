#!/bin/sh
# One-click installer: PassWall v1 dual-core (sing-box + xray) for GL.iNet GL-MG1300 stock firmware 4.10.x.
# Downloads the self-extracting offline package (.run) from the GitHub release,
# verifies its sha256, then runs it. The package itself installs fully offline.
#
# Usage (SSH into the router first):
#   curl -fsSL https://raw.githubusercontent.com/d5f6y7/passwall/main/install-mg1300-dual.sh | sh
#   or: wget -qO- https://raw.githubusercontent.com/d5f6y7/passwall/main/install-mg1300-dual.sh | sh

FILE="passwall_26.10.16-dual_mipsel_24kc_openwrt-22.03-mg1300.run"
URL="https://github.com/d5f6y7/passwall/releases/download/mg1300-dual-26.10.16/${FILE}"
SHA256="42c1eb8839e9bbd471e73685c6cd0965179f72f4b0be3f21c4bd36bd3cb7b9c4"
DEST="/root/${FILE}"

echo "== PassWall v1 dual-core (sing-box + xray) for GL-MG1300 stock firmware - one-click =="

if [ "$(id -u)" != "0" ]; then
	echo "ABORT: run as root."
	exit 1
fi

# Quick platform pre-check (the package installer checks again, strictly).
if [ -f /etc/openwrt_release ]; then
	. /etc/openwrt_release
	if [ "${DISTRIB_ARCH}" != "mipsel_24kc" ] || [ "${DISTRIB_RELEASE}" != "22.03.4" ]; then
		echo "ABORT: this one-click is for GL-MG1300 stock firmware (OpenWrt 22.03.4 / mipsel_24kc) only."
		echo "Detected: ${DISTRIB_DESCRIPTION}"
		exit 1
	fi
fi

echo "Downloading ${FILE} ..."
if command -v curl >/dev/null 2>&1; then
	curl -fL --retry 3 -o "${DEST}" "${URL}" || {
		echo "ABORT: download failed. Check the router's internet connection,"
		echo "or download the .run on a computer and install offline (see README)."
		exit 1
	}
elif command -v wget >/dev/null 2>&1; then
	wget -O "${DEST}" "${URL}" || {
		echo "ABORT: download failed. Check the router's internet connection,"
		echo "or download the .run on a computer and install offline (see README)."
		exit 1
	}
else
	echo "ABORT: neither curl nor wget is available."
	exit 1
fi

if command -v sha256sum >/dev/null 2>&1; then
	echo "${SHA256}  ${DEST}" > /tmp/pw-mg1300-dual.sha256
	if sha256sum -c /tmp/pw-mg1300-dual.sha256 >/dev/null 2>&1; then
		echo "sha256 OK"
	else
		echo "ABORT: sha256 mismatch - the downloaded file is corrupted, deleting it."
		rm -f "${DEST}"
		exit 1
	fi
	rm -f /tmp/pw-mg1300-dual.sha256
fi

chmod +x "${DEST}"
PW_DELETE_SELF=1 "${DEST}"
RC=$?
if [ "${RC}" = "0" ]; then
	rm -f "${DEST}"
	echo "Cleaned up the downloaded package (re-run this one-click to reinstall)."
else
	echo "Installer exited with code ${RC}; the package file is kept at ${DEST} for retry."
fi
exit ${RC}
