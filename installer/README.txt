SPOTIFAST EQ V0.3 - INSTALLER BUILDER

1. Extract this ZIP anywhere writable (Desktop recommended).
2. Double-click Build-Installer.cmd, or run Build-Installer.ps1 in Windows PowerShell.
   The builder locates the working project on your Desktop and compares the installed EXE
   and V0.3 DLL against dist. It does NOT compile Rust or modify the audio installation.
   If Inno Setup 6/7 is absent, it installs Inno Setup 6 through winget; approve UAC if asked.
3. The actual installer is Output\SpotifastEQ_Setup_0.3_x64.exe, with a SHA256 sidecar.
4. Keep that EXE for future installs. It contains the binaries, not source or build tools.

On a new computer, install official Equalizer APO x64 first, select stereo playback devices,
then run the setup EXE. No Rust, Build Tools or Inno Setup needed on the target PC.
The installer preserves existing settings and does not bundle personal presets or the APO host.
The GUI imports presets from the original installed Spotifast on the target computer.

This builder has not been executed with Windows/Inno Setup in the authoring environment.
The existing GUI/DSP binaries were built and tested on the user's own Windows PC.
The installer is unsigned, and setup/uninstall require a Windows validation run.
For distribution beyond personal use, review all dependency licenses and obtain signing as needed.
