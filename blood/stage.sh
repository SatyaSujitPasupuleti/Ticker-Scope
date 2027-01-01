#!/bin/sh
# Source from the blood directory to select one desktop implementation.
stage_host() {
    base=$(mktemp -d)
    mkdir "$base/src"
    cp ./*.blood package.lock "$base/src/"
    cp "hosts/$1.src" "$base/src/host.blood"
    sed "/^ ffi:Ffi /d" package.blood | sed "/^ entry:/r hosts/$1.ffi" > "$base/src/package.blood"
    export BLOOD_DB="$base/db"
    cd "$base/src"
}
