#!/bin/sh
# Test the same sources with the window host and its dependency tree absent.
set -eu
cd "$(dirname "$0")/.."
. ./blood/env.sh
work=$(mktemp -d)
export BLOOD_DB="$work/db"
work="$work/src"
mkdir "$work"
for f in *.blood; do
    case "$f" in main.blood|host.blood|package.blood) continue;; esac
    cp "$f" "$work/"
done
sed '/ffi:Ffi/d' package.blood > "$work/package.blood"
cp package.lock "$work/"
cd "$work"
printf 'namespace scope\npub fn main() {}\n' > main.blood
blood pkg fetch --frozen
blood test --frozen
