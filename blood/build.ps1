$ErrorActionPreference = 'Stop'
$oldDb = $env:BLOOD_DB
$oldToolchain = $env:BLOOD_TOOLCHAIN
$oldCalls = $env:BLOOD_CALLS
$stage = Join-Path ([IO.Path]::GetTempPath()) ("ticker-" + [Guid]::NewGuid())
$src = Join-Path $stage "src"
$out = Join-Path $PSScriptRoot "../dist/blood"
New-Item -ItemType Directory -Force -Path $src,$out | Out-Null
Copy-Item "$PSScriptRoot/*.blood","$PSScriptRoot/package.lock" $src
Copy-Item "$PSScriptRoot/hosts/windows.src" "$src/host.blood" -Force
$ffi = [IO.File]::ReadAllText("$PSScriptRoot/hosts/windows.ffi").TrimEnd()
$manifest = [IO.File]::ReadAllText("$PSScriptRoot/package.blood") -replace '(?m)^ ffi:Ffi .*$', $ffi
[IO.File]::WriteAllText("$src/package.blood", $manifest, [Text.UTF8Encoding]::new($false))
Push-Location $src
try {
    $env:BLOOD_DB = Join-Path $stage "db"
    $env:BLOOD_TOOLCHAIN = 'local'
    $env:BLOOD_CALLS = 'off'
    blood pkg fetch
    if ($LASTEXITCODE) { throw 'Package fetch failed' }
    blood test --frozen
    if ($LASTEXITCODE) { throw 'Blood tests failed' }
    blood build --frozen -o "$out/TickerBlood.exe"
    if ($LASTEXITCODE) { throw 'Windows build failed' }
    # Retain the compiler's entry point while launching without a console.
    editbin /SUBSYSTEM:WINDOWS "$out/TickerBlood.exe"
    if ($LASTEXITCODE) { throw 'Could not set Windows GUI subsystem' }
} finally {
    Pop-Location
    $env:BLOOD_DB = $oldDb
    $env:BLOOD_TOOLCHAIN = $oldToolchain
    $env:BLOOD_CALLS = $oldCalls
}
