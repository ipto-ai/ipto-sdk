#!/bin/sh
set -eu
installer=$(dirname "$0")/../install.sh
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export HOME="$work/home" PATH="$work:$PATH"
export ASSET=ipto-network-x86_64-unknown-linux-gnu TAG=v0.1.0
cat > "$work/uname" <<'EOF'
#!/bin/sh
case "$1" in
    -s) echo "${OS_NAME:-Linux}" ;;
    -m) echo "${ARCH_NAME:-x86_64}" ;;
esac
EOF
cat > "$work/curl" <<'EOF'
#!/bin/sh
set -eu
while [ "$1" != --output ]; do shift; done
file=$2
shift 4
name=${file##*/}
[ "$1" = "https://github.com/ipto-ai/ipto-network/releases/download/$TAG/$name" ]
case "$name" in
    "$ASSET")
        case "${MODE:-}" in
            missing) echo 404; exit ;;
            error) echo 500; exit ;;
            corrupt) echo corrupt > "$file" ;;
            *) echo '#!/bin/sh' > "$file" ;;
        esac ;;
    SHA256SUMS)
        if [ "${MODE:-}" = nohash ]; then echo 404; exit; fi
        printf '%s  %s\n' "$DIGEST" "$ASSET" > "$file"
        if [ "${MODE:-}" = duplicate ]; then printf '%s  %s\n' "$DIGEST" "$ASSET" >> "$file"; fi ;;
    *) exit 1 ;;
esac
echo 200
EOF
cat > "$work/cargo" <<'EOF'
#!/bin/sh
set -eu
[ "$*" = "install --git https://github.com/ipto-ai/ipto-network --locked --tag $TAG --root $8 --bin ipto-network ipto-network" ]
mkdir -p "$8/bin"
echo source > "$8/bin/ipto-network"
EOF
chmod +x "$work/curl" "$work/cargo" "$work/uname"
if command -v sha256sum >/dev/null; then
    DIGEST=$(echo '#!/bin/sh' | sha256sum)
else
    DIGEST=$(echo '#!/bin/sh' | shasum -a 256)
fi
export DIGEST=${DIGEST%% *}
bin=$HOME/.local/bin/ipto-network
sh "$installer"
[ -x "$bin" ]
[ "$(cat "$bin")" = '#!/bin/sh' ]
echo original > "$bin"
for mode in corrupt nohash duplicate error; do
    if MODE=$mode sh "$installer" --fallback-to-source; then exit 1; fi
    [ "$(cat "$bin")" = original ]
done
if MODE=missing sh "$installer"; then exit 1; fi
MODE=missing sh "$installer" --fallback-to-source
[ "$(cat "$bin")" = source ]
TAG=v1.2.3 sh "$installer" --version v1.2.3 --source --bin-dir "$work/new bin"
[ "$(cat "$work/new bin/ipto-network")" = source ]
for arch in arm64 x86_64; do
    target=$arch
    if [ "$arch" = arm64 ]; then target=aarch64; fi
    OS_NAME=Darwin ARCH_NAME=$arch ASSET=ipto-network-$target-apple-darwin sh "$installer"
    [ "$(cat "$bin")" = '#!/bin/sh' ]
done
if sh "$installer" --version '../bad'; then exit 1; fi
echo "Unix installer tests passed"
