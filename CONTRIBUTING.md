# Contributing

Feedback, bug reports, compatibility testing and pull requests are welcome.

## Report a problem

Use [GitHub Issues](https://github.com/KaddouhAnass/SpotifastEQ-Windows/issues/new/choose). Search existing issues first, then include your Windows version, Spotifast and Equalizer APO versions, playback mode (Soloist or otherwise), audio device, sample rate if known, and steps to reproduce. Never upload credentials or entire personal configuration files. Redact logs and screenshots.

For audio problems, test at low volume. If playback becomes unstable, remove the Spotifast VST filter and restore the backed-up Equalizer APO configuration.

## Submit a fix

1. Discuss substantial changes in an issue first.
2. Fork the repository when public and create a feature branch.
3. Keep changes focused. Preserve upstream attribution and license notices.
4. Follow [BUILDING.md](BUILDING.md), run relevant tests, and describe manual audio tests and limitations.
5. Open a pull request referencing the issue.

Please preserve the original DSP behavior unless a change is explicitly justified. Report subjective listening impressions separately from measured results. Compatibility reports from different devices and Windows configurations are particularly useful.

Public distribution and contribution licensing remain subject to the checks in [LICENSE-REVIEW.md](LICENSE-REVIEW.md).
