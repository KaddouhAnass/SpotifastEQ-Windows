# Building on Windows x64

Install Rust with rustup and the Microsoft Visual Studio C++ Build Tools (MSVC and Windows SDK). Once the source has been pushed, use a normal PowerShell session in the repository root:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Build-Source.ps1
```

The helper runs all three test suites and produces `dist/SpotifastEQ.exe` and `dist/SpotifastEffect_v03.dll`. It has not been tested in a fresh Windows environment. Internet access is required to fetch uncached crates. Do not replace the patched dependency with the stock VST crate: the old wrapper conflicted with Equalizer APO's use of `AEffect.user`.

The installer builder requires matching installed and dist binaries and provenance files. Review and test the installer in a disposable Windows VM before publishing.
