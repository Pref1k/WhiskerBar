# Security policy

## Reporting a vulnerability

Please **do not open a public issue** for security problems. Use GitHub's private reporting instead:
**Security tab > Report a vulnerability** in this repository.

Describe what you found, how to reproduce it and the macOS version. You will get a reply as soon as possible; this is
a hobby project, so please be patient.

## Scope and notes

- WhiskerBar does not use the network and stores no personal data.
- It uses the Accessibility permission to read the position of other apps' menu bar icons, and undocumented Apple
  interfaces that are described in the README (Private APIs). Reports about those are welcome.
- Release builds are ad-hoc signed and not notarized. Verify downloads with the `SHA256SUMS.txt` attached to each release.
