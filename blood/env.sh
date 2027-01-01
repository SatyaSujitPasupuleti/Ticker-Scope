# Source from the checkout root. Blood requires its store outside Git.
export PATH="$PWD/.blood/bin:$PATH" BLOOD_TOOLCHAIN=local BLOOD_CALLS=off
if [ -n "${TMPDIR:-}" ]; then
    export BLOOD_DB="${BLOOD_DB:-$TMPDIR/ticker-blood-db}"
    export XDG_CACHE_HOME="${TICKER_BLOOD_CACHE:-$TMPDIR/ticker-blood-build}"
fi
cd blood
if [ -d /Applications/Xcode.app/Contents/Developer ]; then
    export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi
