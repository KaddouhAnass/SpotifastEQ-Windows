# Security policy

SpotifastEQ-Windows is an experimental project. The 0.3.0 preview is unsigned and has not undergone a complete security audit or independent clean-install testing. Do not use it in critical audio environments.

## Report privately

Please use [GitHub Security Advisories](https://github.com/KaddouhAnass/SpotifastEQ-Windows/security/advisories/new) to submit security concerns privately if the reporting feature is enabled. If it is not available, ask the maintainer for a private contact channel without posting vulnerability details.

Include the affected version, Windows version, reproduction steps and impact. Redact credentials, tokens, personal paths and configuration files. Please do not post exploit details or attach executables to public Issues.

## Safe testing

Use a disposable Windows VM for installer/uninstaller tests, obtain Equalizer APO from its official distribution, verify the published SHA-256, and run the controller without elevation. A checksum detects changes relative to a trusted published hash; it is not a code signature or proof of safety.

Review all proposed code, dependency updates and binaries before running or merging them. No security fix is considered released until the corresponding installer has been rebuilt and validated.
