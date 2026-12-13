#Requires -RunAsAdministrator
param([Parameter(Mandatory=$true)][ValidateSet('Check','Install','Remove')][string]$Action,
      [string]$ExpectedHash = '')
$ErrorActionPreference = 'Stop'
$program = if ($env:ProgramW6432) { $env:ProgramW6432 } else { $env:ProgramFiles }
$install = Join-Path $program 'SpotifastEQ'
$cfg = Join-Path $program 'EqualizerAPO\config\config.txt'
$newDll = Join-Path $install 'SpotifastEffect_v03.dll'
$oldDll = Join-Path $install 'SpotifastEffect.dll'
$newLine = 'VSTPlugin: Library "' + $newDll + '"'
$oldLine = 'VSTPlugin: Library "' + $oldDll + '"'
$utf8 = New-Object System.Text.UTF8Encoding($false)
if (!(Test-Path -LiteralPath $cfg -PathType Leaf)) {
    if ($Action -eq 'Remove') { exit 0 }
    throw 'Install Equalizer APO x64 in its default Program Files directory first; select only stereo playback devices.'
}
$text = [IO.File]::ReadAllText($cfg)
$lines = [regex]::Split($text,'\r?\n')
# Match only our exact, supported config lines. Refuse unexpected configurations instead of rewriting them.
$known = @($lines | Where-Object { $_.Trim() -ieq $oldLine -or $_.Trim() -ieq $newLine })
$mentions = @($lines | Where-Object { $_ -match '(?i)^\s*VSTPlugin\s*:.*SpotifastEffect' })
if ($known.Count -ne $mentions.Count -or $known.Count -gt 1) { throw 'Unexpected or duplicate Spotifast VST references. Resolve manually in Equalizer APO first.' }
if ($Action -ne 'Remove' -and (Test-Path -LiteralPath $newDll)) {
    if (!$ExpectedHash -or (Get-FileHash -LiteralPath $newDll).Hash -ne $ExpectedHash) { throw 'A different V0.3 DLL already exists. No configuration changed.' }
}
# Avoid adding a new global filter to a device/channel-scoped root configuration.
if ($Action -ne 'Remove' -and $known.Count -eq 0 -and $text -match '(?im)^\s*(Device|Channel)\s*:') { throw 'Device/channel-specific APO configuration detected. Add the VST manually; installer will not change it.' }
# Scan non-backup text configuration files for hidden duplicate Spotifast references.
$nested = @(Get-ChildItem -LiteralPath (Split-Path -Parent $cfg) -Filter '*.txt' -Recurse -File | Where-Object { $_.FullName -ne $cfg } | Where-Object { (Get-Content -LiteralPath $_.FullName -Raw) -match '(?im)^\s*VSTPlugin\s*:.*SpotifastEffect' })
if ($nested.Count) { throw 'Spotifast VST reference found in another APO text file. Resolve manually before continuing.' }
if ($Action -eq 'Check') { exit 0 }
if ($Action -eq 'Install') {
    if (!(Test-Path -LiteralPath $newDll -PathType Leaf) -or (Get-FileHash -LiteralPath $newDll).Hash -ne $ExpectedHash) { throw 'Installed DSP hash does not match package.' }
    $data = Join-Path $env:ProgramData 'SpotifastEQ'
    New-Item -ItemType Directory -Path $data -Force | Out-Null
    $sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    & icacls.exe $data /grant ('*{0}:(OI)(CI)M' -f $sid) '*S-1-5-19:(OI)(CI)RX' | Out-Host
    if ($LASTEXITCODE -ne 0) { throw 'Settings permissions failed.' }
    $settings = Join-Path $data 'settings.json'
    if (!(Test-Path -LiteralPath $settings)) { [IO.File]::WriteAllText($settings,'{"on":false,"preamp_db":0,"bands_db":[0,0,0,0,0,0,0,0,0,0],"balance":0,"mono":false}',$utf8) }
}
# Preserve every other line, line endings, and existing filters. Never restore the crashing v0.1 DLL.
$pattern = '(?im)^[ \t]*'+[regex]::Escape($oldLine)+'[ \t]*(?=\r?$)|^[ \t]*'+[regex]::Escape($newLine)+'[ \t]*(?=\r?$)'
if ($Action -eq 'Install') {
    if ($known.Count -eq 1) { $updated = [regex]::Replace($text,$pattern,[System.Text.RegularExpressions.MatchEvaluator]{param($m) $newLine}) }
    else { $updated = $newLine + "`r`n" + $text }
} else {
    # Only remove our managed v03 line. Never remove a legacy filter that was independently added.
    $removePattern = '(?im)^[ \t]*'+[regex]::Escape($newLine)+'[ \t]*(?:\r?\n|$)'
    $updated = [regex]::Replace($text,$removePattern,'')
}
if ($updated -cne $text) {
    if ([IO.File]::ReadAllText($cfg) -cne $text) { throw 'APO config changed during setup. No changes made.' }
    $backup = "$cfg.spotifast-$Action-$(Get-Date -Format yyyyMMdd-HHmmssfff).bak"
    Copy-Item -LiteralPath $cfg -Destination $backup -ErrorAction Stop
    [IO.File]::WriteAllText($cfg,$updated,$utf8)
    Write-Host "APO config backup: $backup"
}
Write-Host "$Action completed."
