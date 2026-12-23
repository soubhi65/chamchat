#!/usr/bin/env bash
# Put SimpleX's released chat core where the app build looks for it, instead of compiling the Haskell code.
# Usage: scripts/chamchat/fetch-core.sh android|linux|windows
#
# ChamChat does not change the core. The files come from SimpleX's release of the same version as the
# source in this repository (src/, simplex-chat.cabal), and are checked against the hashes below.
# After merging a new upstream version, update TAG and the hashes.
set -euo pipefail

TAG=v7.1.10
URL=https://github.com/simplex-chat/simplex-chat/releases/download/$TAG
root=$(cd "$(dirname "$0")/../.." && pwd)
cpp=$root/apps/multiplatform/common/src/commonMain/cpp
links=$root/apps/multiplatform/build/links
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

fetch() { # name sha256
  curl -fsSL --retry 3 -o "$tmp/$1" "$URL/$1"
  echo "$2  $tmp/$1" | sha256sum -c - >/dev/null || { echo "error: $1 does not match its expected hash" >&2; exit 1; }
}

case "${1:-}" in
  android)
    fetch simplex-aarch64.apk 8240ff68c2ee53fc87d198150000875d2b5167af8fa830ea3283de0fa1ccac62
    fetch simplex-armv7a.apk 9ec054f5ac87a1f43f349322e69f62d9db93a289ee95c6fcd34ca9aaaba91c3a
    for pair in simplex-aarch64.apk:arm64-v8a simplex-armv7a.apk:armeabi-v7a; do
      abi=${pair#*:}
      mkdir -p "$cpp/android/libs/$abi"
      unzip -qoj "$tmp/${pair%%:*}" "lib/$abi/libsimplex.so" "lib/$abi/libsupport.so" -d "$cpp/android/libs/$abi"
    done ;;
  linux)
    fetch simplex-desktop-ubuntu-22_04-x86_64.deb def4321ed6adf891415f7c660f2d282fef7a70bf9c70da118ebb92c4d748705f
    dpkg-deb -x "$tmp"/*.deb "$tmp/x"
    libs=$cpp/desktop/libs/linux-x86_64
    rm -rf "$libs"; mkdir -p "$libs" "$links"
    cp -a "$tmp/x/opt/simplex/lib/app/resources/." "$libs/"
    rm -f "$libs/libapp-lib.so"
    ln -sfT "$libs" "$links/linux-x64" ;;
  windows)
    fetch simplex-desktop-windows-x86_64.msi a750260de75796027b6066ec0b9ad560768797fca875f056b80dc1db7982000b
    mkdir -p "$tmp/x"
    if command -v msiextract >/dev/null; then msiextract -C "$tmp/x" "$tmp"/*.msi >/dev/null
    else MSYS2_ARG_CONV_EXCL='*' msiexec.exe /a "$(cygpath -w "$tmp"/*.msi)" /qn "TARGETDIR=$(cygpath -w "$tmp/x")"; fi
    res=$(find "$tmp/x" -type d -path '*app/resources' | head -n 1)
    [ -n "$res" ] || { echo "error: no core in the installer" >&2; exit 1; }
    libs=$cpp/desktop/libs/windows-x86_64
    rm -rf "$libs" "$links/windows-x64"; mkdir -p "$libs" "$links/windows-x64"
    cp -rp "$res/." "$libs/"
    rm -f "$libs/libapp-lib.dll"
    # copied, not linked: links need extra rights on Windows. The build adds libapp-lib.dll to both folders.
    cp -rp "$libs/." "$links/windows-x64/" ;;
  *) echo "usage: $0 android|linux|windows" >&2; exit 2 ;;
esac
echo "core $TAG ready for $1"
