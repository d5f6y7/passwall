#!/bin/sh
# Self-extracting offline installer: PassWall v1 dual-core (sing-box + xray) for GL-MG1300 stock fw.
# The payload (install.sh + ipks/) is a tar.gz appended after the PAYLOAD marker line.
SELF="$0"
TMPD="$(mktemp -d /tmp/pw-dual.XXXXXX)" || exit 1
trap 'rm -rf "$TMPD"' EXIT INT TERM
LINE="$(awk '/^__PAYLOAD_BELOW__$/ {print NR + 1; exit 0}' "$SELF")"
if [ -z "$LINE" ]; then
	echo "ABORT: payload marker not found - the .run file is corrupted."
	exit 1
fi
tail -n +"$LINE" "$SELF" | tar -xz -C "$TMPD" || { echo "ABORT: payload extract failed."; exit 1; }
# The one-click wrapper downloads the .run to the overlay and flags ownership
# with PW_DELETE_SELF=1: free its ~33MB now, before the installer measures and
# uses the space. Manual runs keep their file.
if [ "${PW_DELETE_SELF:-0}" = "1" ]; then
	rm -f "$SELF" 2>/dev/null
fi
cd "$TMPD" || exit 1
chmod +x install.sh
PW_SELF="$(readlink -f "$SELF" 2>/dev/null || echo "$SELF")"
export PW_SELF
FORCE="${FORCE:-0}" ./install.sh
RC=$?
exit $RC
__PAYLOAD_BELOW__
