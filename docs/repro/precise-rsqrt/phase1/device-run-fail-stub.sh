#!/bin/bash
# Proves device-run.sh exits non-zero when a case does. No GPU and no lock.
# A fake python3 exits 7 for one case. The real script must keep that code and exit 1.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
SCRIPT=$HERE/linux/device-run.sh
tmp=$(mktemp -d)
mkdir -p "$tmp/bin" "$tmp/home/.local/share/qween-p124/run-p1"
cat > "$tmp/bin/timeout" << 'EOF'
#!/bin/bash
shift
exec "$@"
EOF
cat > "$tmp/bin/python3" << 'EOF'
#!/bin/bash
case=$5
if [ "$case" = precise_rsqrt_fp32_special_values ]; then exit 7; fi
exit 0
EOF
chmod +x "$tmp/bin/timeout" "$tmp/bin/python3"
set +e
HOME="$tmp/home" PATH="$tmp/bin:/usr/bin:/bin" bash "$SCRIPT" > "$tmp/stdout"
rc=$?
set -e
echo "device-run.sh fail-stub rc=$rc"
cat "$tmp/home/.local/share/qween-p124/run-p1/case-exit-codes.txt"
grep -q 'precise_rsqrt_fp32_special_values rc=7' "$tmp/home/.local/share/qween-p124/run-p1/case-exit-codes.txt"
test "$rc" -ne 0
rm -rf "$tmp"
exit 0
