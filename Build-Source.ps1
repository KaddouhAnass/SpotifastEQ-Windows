$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$env:Path = "$env:USERPROFILE\.cargo\bin;$env:Path"
$t = 'x86_64-pc-windows-msvc'
& rustup target add --toolchain stable $t
if ($LASTEXITCODE -ne 0) { throw 'Rust target setup failed' }
& cargo +stable test --locked -p spotifast_core --target $t
if ($LASTEXITCODE -ne 0) { throw 'DSP tests failed' }
& cargo +stable test --locked -p spotifast_eq --target $t
if ($LASTEXITCODE -ne 0) { throw 'Preset tests failed' }
& cargo +stable test --locked --release -p spotifast_effect --target $t
if ($LASTEXITCODE -ne 0) { throw 'VST compatibility test failed' }
& cargo +stable build --locked --release --workspace --target $t
if ($LASTEXITCODE -ne 0) { throw 'Build failed' }
New-Item -ItemType Directory -Path dist -Force | Out-Null
Copy-Item "target\$t\release\spotifast_eq.exe" 'dist\SpotifastEQ.exe' -Force
Copy-Item "target\$t\release\spotifast_effect.dll" 'dist\SpotifastEffect_v03.dll' -Force
Copy-Item 'upstream\LICENSE' 'dist\LICENSE-Spotifast.txt' -Force
Copy-Item 'upstream\REVISION.txt','upstream\SHA256.txt' 'dist' -Force
Write-Host 'Build and tests passed. No system installation was performed.' -ForegroundColor Green
