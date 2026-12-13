#Requires -RunAsAdministrator
param([Parameter(Mandatory=$true)][ValidateSet('Check','Install','Remove')][string]$Action,
      [string]$ExpectedHash = '')
$ErrorActionPreference = 'Stop'
if (![Environment]::Is64BitProcess) { throw 'Run setup in 64-bit Windows PowerShell.' }
$program = [Environment]::GetFolderPath([Environment+SpecialFolder]::ProgramFiles)
$commonData = [Environment]::GetFolderPath([Environment+SpecialFolder]::CommonApplicationData)
$trustedSids = @('S-1-5-18','S-1-5-32-544','S-1-5-80-956008885-3418522649-1831038044-1853292631-2271478464')
function Assert-NoReparse([string]$Path) {
    $current = [IO.Path]::GetFullPath($Path)
    while ($current) {
        if (Test-Path -LiteralPath $current) {
            $item = Get-Item -LiteralPath $current -Force
            if (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) { throw "Reparse point refused: $current" }
        }
        $current = [IO.Path]::GetDirectoryName($current)
    }
}
function Assert-Protected([string]$Path) {
    Assert-NoReparse $Path
    if (!(Test-Path -LiteralPath $Path)) { return }
    $acl = Get-Acl -LiteralPath $Path
    $owner = $acl.GetOwner([Security.Principal.SecurityIdentifier]).Value
    if ($trustedSids -notcontains $owner) { throw "Untrusted owner: $Path" }
    $writeMask = [int]([Security.AccessControl.FileSystemRights]::WriteData -bor [Security.AccessControl.FileSystemRights]::AppendData -bor [Security.AccessControl.FileSystemRights]::WriteAttributes -bor [Security.AccessControl.FileSystemRights]::WriteExtendedAttributes -bor [Security.AccessControl.FileSystemRights]::Delete -bor [Security.AccessControl.FileSystemRights]::DeleteSubdirectoriesAndFiles -bor [Security.AccessControl.FileSystemRights]::ChangePermissions -bor [Security.AccessControl.FileSystemRights]::TakeOwnership)
    foreach ($rule in $acl.GetAccessRules($true,$true,[Security.Principal.SecurityIdentifier])) {
        if ($rule.AccessControlType -eq 'Allow' -and ($rule.PropagationFlags -band [Security.AccessControl.PropagationFlags]::InheritOnly) -eq 0 -and ($trustedSids -notcontains $rule.IdentityReference.Value) -and ([int]$rule.FileSystemRights -band $writeMask) -ne 0) { throw "Non-admin writable protected path: $Path" }
    }
}
function Get-ProtectedFiles([string]$Directory) {
    Assert-Protected $Directory
    foreach ($entry in Get-ChildItem -LiteralPath $Directory -Force) {
        Assert-Protected $entry.FullName
        if ($entry.PSIsContainer) { Get-ProtectedFiles $entry.FullName } else { $entry }
    }
}
function Initialize-DataDirectory {
    $data = Join-Path $commonData 'SpotifastEQ'
    Assert-NoReparse $data
    if (Test-Path -LiteralPath $data) {
        if (!(Test-Path -LiteralPath $data -PathType Container)) { throw 'Invalid settings directory.' }
        # Never change permissions or write files in an existing user-writable settings directory as admin.
        return
    }
    $acl = New-Object Security.AccessControl.DirectorySecurity
    $acl.SetAccessRuleProtection($true,$false)
    $acl.SetOwner((New-Object Security.Principal.SecurityIdentifier('S-1-5-32-544')))
    $sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    foreach ($entry in @(@('S-1-5-18','FullControl'),@('S-1-5-32-544','FullControl'),@('S-1-5-19','ReadAndExecute'),@($sid,'Modify'))) {
        $id = New-Object Security.Principal.SecurityIdentifier($entry[0])
        $rule = New-Object Security.AccessControl.FileSystemAccessRule($id,$entry[1],'ContainerInherit,ObjectInherit','None','Allow')
        $acl.AddAccessRule($rule)
    }
    [IO.Directory]::CreateDirectory($data,$acl) | Out-Null
    Assert-NoReparse $data
    # The non-elevated controller creates its own settings file on first save.
}
$install = Join-Path $program 'SpotifastEQ'
$cfg = Join-Path $program 'EqualizerAPO\config\config.txt'
$newDll = Join-Path $install 'SpotifastEffect_v03.dll'
$oldDll = Join-Path $install 'SpotifastEffect.dll'
$newLine = 'VSTPlugin: Library "' + $newDll + '"'
$oldLine = 'VSTPlugin: Library "' + $oldDll + '"'
$utf8 = New-Object System.Text.UTF8Encoding($false)
Assert-Protected $program
Assert-Protected (Join-Path $program 'EqualizerAPO')
Assert-Protected (Split-Path -Parent $cfg)
Assert-Protected $cfg
Assert-Protected $install
if (Test-Path -LiteralPath $install -PathType Container) { $null = @(Get-ProtectedFiles $install) }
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
$nested = @(Get-ProtectedFiles (Split-Path -Parent $cfg) | Where-Object { $_.Extension -eq '.txt' -and $_.FullName -ne $cfg } | Where-Object { (Get-Content -LiteralPath $_.FullName -Raw) -match '(?im)^\s*VSTPlugin\s*:.*SpotifastEffect' })
if ($nested.Count) { throw 'Spotifast VST reference found in another APO text file. Resolve manually before continuing.' }
if ($Action -eq 'Check') { exit 0 }
if ($Action -eq 'Install') {
    if (!(Test-Path -LiteralPath $newDll -PathType Leaf) -or (Get-FileHash -LiteralPath $newDll).Hash -ne $ExpectedHash) { throw 'Installed DSP hash does not match package.' }
    Initialize-DataDirectory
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
    $id = [Guid]::NewGuid().ToString('N')
    $backup = "$cfg.spotifast-$Action-$id.bak"
    $temp = "$cfg.spotifast-$id.tmp"
    try {
        $bytes = $utf8.GetBytes($updated)
        $stream = [IO.File]::Open($temp,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
        try { $stream.Write($bytes,0,$bytes.Length); $stream.Flush() } finally { $stream.Dispose() }
        Assert-Protected $cfg
        if ([IO.File]::ReadAllText($cfg) -cne $text) { throw 'APO config changed during setup.' }
        [IO.File]::Replace($temp,$cfg,$backup)
    } finally { if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Force } }
    Write-Host "APO config backup: $backup"
}
Write-Host "$Action completed."
