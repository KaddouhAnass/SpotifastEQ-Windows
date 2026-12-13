# Security release gate

The security branch is a candidate only. It does not modify the already distributed v0.3.0 installer. Do not publish a replacement until the following are completed.

- Verify the dependency audit results and review advisories, including unmaintained dependencies. Do not blanket-ignore findings.
- Review the elevated installer, including preflight and uninstall paths, trusted ACLs, hard links, race conditions, and handling of existing settings.
- Test clean installation, upgrade from 0.3.0, refusal of unexpected paths/permissions, configuration rollback, and uninstall in disposable Windows VMs. Do not use a production PC for adversarial tests.
- Test installation with standard user credentials and separate administrator elevation; verify the intended non-elevated user can save presets and the audio service can read them. If permissions are incompatible, stop and design a safe migration; do not loosen privileged directory permissions.
- Confirm the original EQ/limiter regression tests and audible response on compatible stereo devices. Test at low volume.
- Rebuild the installer from the reviewed commit, preserve the complete license notices, verify hashes, and sign with a trusted code-signing identity if available.
- Keep release marked experimental and communicate known limitations.

The patch reduces risk; it is not a security certification. No DSP or limiter algorithm was changed.
