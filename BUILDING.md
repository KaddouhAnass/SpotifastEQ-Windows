# Building on Windows x64

Install Rust with rustup and the Microsoft Visual Studio C++ Build Tools (MSVC and Windows SDK). Use a normal PowerShell session in the repository root:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Build-Source.ps1
```

The source is copied from the locally tested V0.3 workspace, including `Cargo.lock`, the original pinned DSP, and the corrected vendored VST library. The helper runs all three test suites and produces `dist/SpotifastEQ.exe` and `dist/SpotifastEffect_v03.dll`. The helper itself has not been tested in a fresh Windows environment. It needs internet access to fetch uncached crates. Do not replace the patched dependency with the stock VST crate: the old wrapper conflicted with Equalizer APO's use of `AEffect.user`.

The original Inno Setup installer build source is retained under `installer/`. That builder was designed for the original development workstation: it requires matching installed and `dist` binaries and the provenance files. Pass the intended project path with `-Project` to `Build-Installer.ps1`. It does not compile Rust and does not automatically install newly built binaries. Review the installer and test it in a disposable Windows VM before publishing. The archived builder uses Inno Setup 6; observe its applicable license terms.
