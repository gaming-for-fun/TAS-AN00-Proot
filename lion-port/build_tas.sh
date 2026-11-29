#!/bin/bash
# TAS-AN00 构建（复刻 build_all.bat，本机 NDK 28.2 + API 35）
set -u
NDK="C:/Users/FanXing_Starry/AppData/Local/Android/Sdk/ndk/28.2.13676358/toolchains/llvm/prebuilt/windows-x86_64"
CLANG="$NDK/bin/clang.exe"
SYSROOT="$NDK/sysroot"
RESDIR="$NDK/lib/clang/19"
TGT=aarch64-linux-android35
P=src/targets/TAS-AN00
OUT=build/TAS-AN00/bin
mkdir -p "$OUT" build/embed

DEF='-DTARGET_HEADER_PATH="targets/TAS-AN00/target.h"'

COMMON="--target=$TGT --sysroot=$SYSROOT -resource-dir $RESDIR --rtlib=compiler-rt --unwindlib=none -O2 -g0 -Isrc -I$P -Wno-unused-parameter -Wno-sign-compare -Wno-unused-function -Wformat=2 -Wno-format-nonliteral -Werror=return-type -fuse-ld=lld -Wl,-rpath-link,$SYSROOT/usr/lib/aarch64-linux-android/35 -L$SYSROOT/usr/lib/aarch64-linux-android/35 -L$SYSROOT/usr/lib/aarch64-linux-android"

echo "[1/3] exp64"
"$CLANG" $COMMON $DEF -Wall -fno-pie -pthread "$P/exp64/main.c" "$P/exp64/stack.c" -static -pthread -o build/embed/cve_exp64_arm64 2> build/exp64.log
[ $? -ne 0 ] && { echo FAILED; tail -25 build/exp64.log; exit 1; }

echo "[2/3] hu"
"$CLANG" $COMMON $DEF -Wall -Wextra -fPIE -pie "$P/hu.c" -Wl,-dynamic-linker,/system/bin/linker64 -o build/embed/hu_arm64 2> build/hu.log
[ $? -ne 0 ] && { echo FAILED; tail -25 build/hu.log; exit 1; }

echo "[3/3] preload"
"$CLANG" $COMMON $DEF -Wall -Wextra -fPIC \
  "$P/main.c" "$P/util.c" "$P/slide.c" "$P/fops.c" "$P/relay.c" \
  "$P/hvc_rw.c" "$P/selinux_spoof.c" src/vmemmap.c "$P/api.c" \
  "$P/exp64_blob.S" "$P/hu_blob.S" "$P/root.c" "$P/preload.c" \
  -shared -o "$OUT/cve-2026-43499" -pthread -ldl 2> build/preload.log
[ $? -ne 0 ] && { echo FAILED; tail -30 build/preload.log; exit 1; }

cp -f build/embed/cve_exp64_arm64 "$OUT/cve-exp64"
cp -f build/embed/hu_arm64 "$OUT/hu"
echo "============ BUILD OK ============"
ls -l "$OUT"
