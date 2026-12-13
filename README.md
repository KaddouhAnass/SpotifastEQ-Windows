# Spotifast EQ for Windows

**The original Spotifast equalizer engine, beyond Spotify.**

An unofficial Rust-based stereo system-wide equalizer for Windows, using the original [Spotifast](https://github.com/crmne/spotifast) DSP algorithms and presets through a VST bridge hosted by [Equalizer APO](https://sourceforge.net/projects/equalizerapo/).

## Features

- Ten-band equalizer, preamp, response curve and look-ahead limiter.
- Factory presets and personal preset import from Spotifast.
- Stereo balance, mono controls and persistent machine-wide settings.
- Windows x64 setup with configuration backup and uninstall support.

## Development status

Version 0.3 is an experimental preview. The development PC passed 18 core tests, two preset importer tests and one host compatibility regression test across development stages. Audible EQ changes were confirmed after the VST host-pointer compatibility fix. The Windows installer compiled successfully; clean install and uninstall remain untested on a separate machine. The installer is unsigned.

**Source and installer upload pending.** This repository is currently being prepared for release.

## Requirements

Windows x64, Equalizer APO configured for compatible stereo playback devices. Exclusive/raw/offload audio may bypass processing; sample rates below 44.1 kHz are bypassed. Disable the original Spotifast EQ to avoid double equalization. Test at low volume.

## Credits

Original DSP and presets: Carmine Paolino, [crmne/spotifast](https://github.com/crmne/spotifast), pinned commit `f2c2d40a2a9b91ccfce9f9a0b11937ed7f1cee17`. The original MIT license notice must accompany the source and distributed binaries. The bridge uses a modified RustAudio `vst` 0.4.0 crate. See [LICENSE-REVIEW.md](LICENSE-REVIEW.md) for pending licensing checks.

Independent, unofficial project; not affiliated with Spotify, Spotifast or Equalizer APO.
