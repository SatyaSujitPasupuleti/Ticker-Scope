#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
mkdir -p .cache/targets
out=$PWD/.cache/targets
. ./blood/env.sh
. ./stage.sh
if [ "$#" -eq 0 ]; then set -- x86_64-pc-windows-msvc x86_64-unknown-linux-gnu aarch64-unknown-linux-gnu; fi
for target do
  (
    case "$target" in *windows*) stage_host windows ;; *linux*) stage_host linux ;; *) exit 2;; esac
    blood build --frozen --target "$target" --emit ir -o "$out/$target.ll"
  )
done
