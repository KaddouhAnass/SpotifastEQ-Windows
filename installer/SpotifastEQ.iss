#include "payload-hash.iss"
[Setup]
AppId={{BE2E7786-B20F-4A5B-81FC-8922A194F6E1}
AppName=Spotifast EQ
AppVersion=0.3
AppPublisher=Spotifast EQ (unofficial project)
DefaultDirName={autopf}\SpotifastEQ
DisableDirPage=yes
UsePreviousAppDir=no
DefaultGroupName=Spotifast EQ
DisableProgramGroupPage=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
PrivilegesRequired=admin
OutputDir=Output
OutputBaseFilename=SpotifastEQ_Setup_0.3_x64
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
UninstallDisplayIcon={app}\SpotifastEQ.exe
CloseApplications=yes
CloseApplicationsFilter=SpotifastEQ.exe
RestartApplications=no
SetupLogging=yes
InfoBeforeFile=INSTALL-NOTES.txt
LicenseFile=payload\LICENSE-Spotifast.txt
[Files]
Source: "payload\SpotifastEQ.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "payload\SpotifastEffect_v03.dll"; DestDir: "{app}"; Flags: onlyifdoesntexist uninsrestartdelete
Source: "payload\LICENSE-Spotifast.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "payload\REVISION.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "payload\SHA256.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "payload\BINARY-SHA256.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "payload\ThirdPartyNotices\*"; DestDir: "{app}\ThirdPartyNotices"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "INSTALL-NOTES.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "Configure.ps1"; Flags: dontcopy
Source: "Configure.ps1"; DestDir: "{app}"; Flags: ignoreversion
[Icons]
Name: "{autoprograms}\Spotifast EQ"; Filename: "{app}\SpotifastEQ.exe"; WorkingDir: "{app}"
Name: "{commondesktop}\Spotifast EQ"; Filename: "{app}\SpotifastEQ.exe"; WorkingDir: "{app}"; Tasks: desktopicon
[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; GroupDescription: "Shortcuts:"
[Code]
function RunConfig(const ScriptPath, Action: String): Boolean;
var
  ResultCode: Integer;
  Params: String;
begin
  Params := '-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "' + ScriptPath + '" -Action ' + Action + ' -ExpectedHash {#DspHash}';
  Result := Exec(ExpandConstant('{sys}\WindowsPowerShell\v1.0\powershell.exe'), Params, '', SW_SHOW, ewWaitUntilTerminated, ResultCode);
  if Result then Result := ResultCode = 0;
end;

function InitializeSetup(): Boolean;
begin
  Result := FileExists(ExpandConstant('{autopf}\EqualizerAPO\config\config.txt'));
  if not Result then
    MsgBox('Install Equalizer APO x64 first at its default path. Select only your intended stereo playback devices, restart if required, then rerun this setup.' + #13#10 + 'Official download: https://sourceforge.net/projects/equalizerapo/files/', mbError, MB_OK);
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
begin
  Result := '';
  if CompareText(ExpandConstant('{app}'), ExpandConstant('{autopf}\SpotifastEQ')) <> 0 then begin
    Result := 'Use the default Program Files\SpotifastEQ location.';
    exit;
  end;
  ExtractTemporaryFile('Configure.ps1');
  if not RunConfig(ExpandConstant('{tmp}\Configure.ps1'), 'Check') then
    Result := 'APO preflight failed. Check the console and configuration. No audio files have been replaced.';
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssPostInstall then begin
    if not RunConfig(ExpandConstant('{tmp}\Configure.ps1'), 'Install') then
      RaiseException('Spotifast EQ files were copied, but activation failed. Check APO configuration and rerun setup.');
  end;
end;

function NeedRestart(): Boolean;
begin
  Result := True;
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if CurUninstallStep = usUninstall then begin
    if not RunConfig(ExpandConstant('{app}\Configure.ps1'), 'Remove') then
      RaiseException('Cannot safely remove the VST reference. Remove it manually from Equalizer APO and retry uninstall.');
  end;
end;
