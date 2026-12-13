# Spotifast EQ for Windows

**Keep your Spotifast equalizer when using Spotify Soloist on Windows.**

An unofficial Rust-based stereo, system-wide equalizer for Windows. The standalone graphical controller uses the original [Spotifast](https://github.com/crmne/spotifast) DSP algorithms and presets, with a VST2 bridge hosted by [Equalizer APO](https://sourceforge.net/projects/equalizerapo/). No Spotify account is required to use the standalone EQ.

## Screenshot

![Spotifast EQ Windows controller showing the frequency response, ten-band EQ and three automatically imported presets](docs/SpotifastEQ-screenshot.png)

*Actual V0.3 Windows controller with three saved Spotifast presets loaded.*

## Why this project exists

This project was created primarily for Spotifast users who prefer Spotify Soloist playback but lose access to Spotifast's audible equalizer on Windows.

The motivation comes from personal listening experience. After trying numerous equalizers and being dissatisfied with their bass reproduction, I found Spotifast's original EQ to deliver a smoother, more enjoyable listening experience, particularly with bass-heavy music. Rather than substitute another EQ, I wanted to retain the original DSP and its look-ahead limiter while using Soloist. This is a subjective listening preference, not a claim of measured superiority over other equalizers.

Soloist handles playback separately from Spotifast. According to the [upstream playback documentation](https://github.com/crmne/spotifast/blob/main/docs/_reference/what-spotify-allows.md) and [release notes](https://github.com/crmne/spotifast/releases), native audible EQ is unavailable with Windows Soloist playback.

SpotifastEQ-Windows provides an independent workaround: it runs Spotifast's original EQ and limiter through Equalizer APO at the Windows playback-device level. The goal is to keep Soloist enabled while regaining familiar EQ controls and personal presets, without modifying Spotifast or Soloist.

This affects other shared-mode audio on the selected device too, not just Soloist. It requires compatible Windows audio routing; exclusive/raw/offload playback may bypass APO. Audible EQ changes have been confirmed on the development PC, but compatibility with every Soloist configuration is not guaranteed.

## Features

- Original ten-band EQ, preamp, response curve and look-ahead limiter.
- Original factory presets and automatic loading of your saved personal Spotifast EQ presets at startup — no need to recreate them manually.
- Stereo balance and mono controls; settings persist when the controller is closed.
- System-wide shared-mode audio on compatible configured stereo playback devices.
- Windows x64 installer with configuration backups and uninstall support.

## Your presets come with you

Already spent time perfecting your EQ in Spotifast? No need to start over. SpotifastEQ-Windows automatically loads your saved personal EQ presets from your existing local Spotifast settings when the standalone app launches. Your preset names, ten-band gain values and preamp settings are retained.

- Select your saved presets under **My Spotifast presets**.
- Use **Refresh Spotifast presets** to reload any newly saved or updated presets.
- Use **Copy current Spotifast EQ** to import your current EQ settings, even if you have not saved them as a named preset.

The importer reads the existing local configuration without modifying it. Presets are loaded automatically at startup; changes made while the standalone app is open can be picked up using the refresh button.

## Installation

> **Security notice:** v0.3.0 is an unsigned experimental preview. Installer hardening and dependency review are in progress. Until the updated installer has passed validation, avoid installing it on production or sensitive systems. See [SECURITY.md](SECURITY.md).

1. Install [Equalizer APO x64](https://sourceforge.net/projects/equalizerapo/files/) and select only the desired stereo playback devices. Restart if required.
2. Download `SpotifastEQ_Setup_0.3_x64.exe` and its SHA-256 file from the repository's Releases page when available.
3. Verify the SHA-256 with `Get-FileHash -Algorithm SHA256 .\SpotifastEQ_Setup_0.3_x64.exe`. Run the installer only if it matches.
4. Accept the configuration changes, restart Windows, and launch Spotifast EQ normally (not as administrator). Test at low volume.
5. Keep Soloist enabled in Spotifast and select a preset or adjust preamp in the standalone EQ while playing music. If using a playback mode that supports the original Spotifast EQ, disable that EQ to avoid double processing.

## Status and limitations

Version 0.3 is experimental. On the development PC, 18 core tests, two importer tests, and one host compatibility regression test passed; audible EQ changes were reported after fixing the VST host-owned pointer collision. The installer compiled successfully, but clean installation and uninstallation on a separate machine are not yet verified. The executable is unsigned. Equalizer APO is required and is not bundled. Some exclusive/raw/offload streams bypass APO; stereo is the supported use case, and sample rates below 44.1 kHz are bypassed. Settings are machine-wide. The original limiter adds look-ahead latency, and changing settings may cause glitches. This is not a custom native Windows APO. In case of audio problems, remove the Spotifast VST filter from APO and restore the backed-up config. Do not use in critical audio systems.

## Community feedback and contributions

This is an early preview built to solve a real listening problem. Your feedback is welcome, particularly if you use Soloist, different headphones or speakers, or another Windows configuration.

- [Report a bug](https://github.com/KaddouhAnass/SpotifastEQ-Windows/issues/new?template=bug_report.yml)
- [Suggest a feature](https://github.com/KaddouhAnass/SpotifastEQ-Windows/issues/new?template=feature_request.yml)
- [Browse existing issues](https://github.com/KaddouhAnass/SpotifastEQ-Windows/issues)
- [Contribute a fix](CONTRIBUTING.md)

Please include reproducible steps and relevant audio-device details. Pull requests are welcome; preserve the original DSP and attribution. Never share credentials or unredacted personal configuration files.

## Build from source

See [BUILDING.md](BUILDING.md). The pinned upstream DSP and the corrected VST wrapper are retained in the source tree. The build does not modify Windows audio settings.

## Credits and licensing

Original DSP and presets: **Carmine Paolino**, [crmne/spotifast](https://github.com/crmne/spotifast), upstream commit `f2c2d40a2a9b91ccfce9f9a0b11937ed7f1cee17`. The original MIT notice is preserved in `LICENSE-Spotifast.txt` and `upstream/LICENSE`. The wrapper uses the patched RustAudio `vst` 0.4.0 crate; its license and available dependency notices are retained. See [LICENSE-REVIEW.md](LICENSE-REVIEW.md) for remaining distribution checks.

This is an independent, unofficial project. It is not endorsed by or affiliated with Spotify, Spotifast, Equalizer APO or their maintainers. Product names identify their respective projects.
