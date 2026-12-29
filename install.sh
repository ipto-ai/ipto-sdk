#!/bin/sh
set -eu

repo=https://github.com/ipto-ai/ipto-network
version=v0.1.0
bin_dir=$HOME/.local/bin
source_only=false
fallback=false

die() { echo "ipto-network: $*" >&2; exit 1; }
while [ "$#" -gt 0 ]; do
    case "$1" in
        --version) version=${2:?missing version}; shift ;;
        --bin-dir) bin_dir=${2:?missing bin directory}; shift ;;
        --source) source_only=true ;;
        --fallback-to-source) fallback=true ;;
        -h|--help)
            echo 'Usage: sh install.sh [--version vX.Y.Z] [--bin-dir PATH] [--source | --fallback-to-source]'
            exit 0 ;;
        *) die "unknown option: $1" ;;
    esac
    shift
done
case "$version" in *[!0-9.v]*) die "invalid version" ;; esac
printf '%s\n' "$version" | grep -Eq '^v[0-9]+\.[0-9]+\.[0-9]+$' || die "expected vX.Y.Z"
case "$bin_dir" in /*) ;; *) bin_dir=$PWD/$bin_dir ;; esac

tmp=$(mktemp -d "${TMPDIR:-/tmp}/ipto-network.XXXXXXXX")
stage=
cleanup() {
    if [ -n "$stage" ]; then rm -f "$stage"; fi
    rm -rf "$tmp"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM

download() {
    curl --disable --proto '=https' --proto-redir '=https' --silent --show-error \
        --location --output "$tmp/$1" --write-out '%{http_code}' \
        "$repo/releases/download/$version/$1"
}

if [ "$source_only" = false ]; then
    case "$(uname -s):$(uname -m)" in
        Darwin:arm64) target=aarch64-apple-darwin ;;
        Darwin:x86_64) target=x86_64-apple-darwin ;;
        Linux:x86_64) target=x86_64-unknown-linux-gnu ;;
        *) target= ;;
    esac
    if [ -z "$target" ]; then
        [ "$fallback" = true ] || die "unsupported platform; try --source"
        source_only=true
    else
        asset=ipto-network-$target
        status=$(download "$asset")
        if [ "$status" = 404 ] && [ "$fallback" = true ]; then
            source_only=true
        elif [ "$status" != 200 ]; then
            die "$asset: HTTP $status"
        fi
    fi
fi

if [ "$source_only" = true ]; then
    cargo install --git "$repo" --locked --tag "$version" --root "$tmp/build" \
        --bin ipto-network ipto-network
    binary=$tmp/build/bin/ipto-network
else
    status=$(download SHA256SUMS)
    [ "$status" = 200 ] || die "SHA256SUMS: HTTP $status"
    expected=$(awk -v file="$asset" '$2 == file {print $1}' "$tmp/SHA256SUMS")
    binary=$tmp/$asset
    if command -v sha256sum >/dev/null 2>&1; then
        actual=$(sha256sum < "$binary")
    else
        actual=$(shasum -a 256 < "$binary")
    fi
    [ "${actual%% *}" = "$expected" ] || die "SHA-256 verification failed for $asset"
fi

mkdir -p "$bin_dir"
dest=$bin_dir/ipto-network
[ ! -d "$dest" ] || die "$dest is a directory"
stage=$(mktemp "$bin_dir/.ipto-network.XXXXXXXX")
cp "$binary" "$stage"
chmod 755 "$stage"
mv -f "$stage" "$dest"
echo "Installed $version to $dest"
