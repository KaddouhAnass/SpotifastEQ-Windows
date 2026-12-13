param([string]$Project = (Join-Path ([Environment]::GetFolderPath('Desktop')) 'SpotifastEQ_Windows'))
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
if (-not [Environment]::Is64BitOperatingSystem) { throw 'Windows x64 required.' }
$program = if ($env:ProgramW6432) { $env:ProgramW6432 } else { $env:ProgramFiles }
$installed = Join-Path $program 'SpotifastEQ'
$dist = Join-Path $Project 'dist'
$stage = Join-Path $PSScriptRoot 'payload'
New-Item -ItemType Directory -Path $stage -Force | Out-Null
foreach ($name in @('SpotifastEQ.exe','SpotifastEffect_v03.dll')) {
    $a = Join-Path $installed $name; $b = Join-Path $dist $name
    if (!(Test-Path -LiteralPath $a -PathType Leaf) -or !(Test-Path -LiteralPath $b -PathType Leaf)) { throw "Missing installed or dist binary: $name. Build and activate V0.3 first." }
    if ((Get-FileHash -LiteralPath $a).Hash -ne (Get-FileHash -LiteralPath $b).Hash) { throw "Installed and dist binary differ: $name. No package created." }
    Copy-Item -LiteralPath $a -Destination (Join-Path $stage $name) -Force
}
foreach ($name in @('LICENSE-Spotifast.txt','REVISION.txt','SHA256.txt')) {
    $source = Join-Path $dist $name
    if (!(Test-Path -LiteralPath $source -PathType Leaf)) { throw "Missing provenance file: $source" }
    Copy-Item -LiteralPath $source -Destination $stage -Force
}
$hash = (Get-FileHash -LiteralPath (Join-Path $stage 'SpotifastEffect_v03.dll')).Hash
$hashes = Get-FileHash -LiteralPath (Join-Path $stage 'SpotifastEQ.exe'),(Join-Path $stage 'SpotifastEffect_v03.dll') | ForEach-Object { $_.Hash + '  ' + [IO.Path]::GetFileName($_.Path) }
$hashes | Set-Content -LiteralPath (Join-Path $stage 'BINARY-SHA256.txt') -Encoding ASCII
Set-Content -LiteralPath (Join-Path $PSScriptRoot 'payload-hash.iss') -Value ('#define DspHash "' + $hash + '"') -Encoding ASCII
# Retain cached dependency license texts when available; this is not a complete redistribution audit.
$notices = Join-Path $stage 'ThirdPartyNotices'
New-Item -ItemType Directory -Path $notices -Force | Out-Null
$cargoHome = if ($env:CARGO_HOME) { $env:CARGO_HOME } else { Join-Path $env:USERPROFILE '.cargo' }
$lock = Join-Path $Project 'Cargo.lock'
if (Test-Path $lock) {
    $raw = [IO.File]::ReadAllText($lock)
    $roots = @(Get-ChildItem (Join-Path $cargoHome 'registry\src') -Directory -ErrorAction SilentlyContinue)
    foreach ($m in [regex]::Matches($raw,'(?m)^name = "([^"\r\n]+)"\r?\nversion = "([^"\r\n]+)"')) {
        $n = $m.Groups[1].Value + '-' + $m.Groups[2].Value
        foreach ($r in $roots) {
            $crate = Join-Path $r.FullName $n
            if (Test-Path -LiteralPath $crate -PathType Container) {
                $files = @(Get-ChildItem -LiteralPath $crate -File | Where-Object { $_.Name -match '^(LICENSE|LICENCE|COPYING|NOTICE|COPYRIGHT)' })
                if ($files.Count) { $d = Join-Path $notices $n; New-Item -ItemType Directory -Path $d -Force | Out-Null; $files | Copy-Item -Destination $d -Force }
                break
            }
        }
    }
}
'Spotifast original DSP: see LICENSE-Spotifast.txt and REVISION.txt. Cached dependency notices are supplied where available. Review all dependency licenses before redistributing. Unofficial project; not affiliated with Spotify or Spotifast.' | Set-Content -LiteralPath (Join-Path $notices 'NOTICE.txt') -Encoding UTF8
function Find-Compiler {
    $cmd = Get-Command ISCC.exe -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $paths = @("${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe", "$program\Inno Setup 6\ISCC.exe", "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe", "$program\Inno Setup 7\ISCC.exe", "$env:LOCALAPPDATA\Programs\Inno Setup 7\ISCC.exe")
    foreach ($path in $paths) { if (Test-Path -LiteralPath $path -PathType Leaf) { return $path } }
    return $null
}
$compiler = Find-Compiler
if (!$compiler) {
    Write-Host 'Installing Inno Setup 6 from winget (installer builder only)...' -ForegroundColor Cyan
    & winget install --id JRSoftware.InnoSetup -e --source winget --accept-package-agreements --accept-source-agreements --silent
    $compiler = Find-Compiler
    if (!$compiler) { throw 'Inno Setup compiler not found. Install Inno Setup 6 from https://jrsoftware.org/isdl.php and rerun.' }
}
Write-Host "Compiler: $compiler" -ForegroundColor Cyan
& $compiler (Join-Path $PSScriptRoot 'SpotifastEQ.iss')
if ($LASTEXITCODE -ne 0) { throw 'Installer compilation failed.' }
$out = Join-Path $PSScriptRoot 'Output\SpotifastEQ_Setup_0.3_x64.exe'
if (!(Test-Path -LiteralPath $out -PathType Leaf)) { throw 'Expected installer output not found.' }
(Get-FileHash -LiteralPath $out).Hash + '  ' + [IO.Path]::GetFileName($out) | Set-Content -LiteralPath "$out.sha256.txt" -Encoding ASCII
Write-Host "INSTALLER BUILT: $out" -ForegroundColor Green
Start-Process explorer.exe -ArgumentList ('/select,"' + $out + '"')
