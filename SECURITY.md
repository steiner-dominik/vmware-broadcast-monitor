# Security Policy

## Reporting a vulnerability

Please report security issues privately via
[GitHub private vulnerability reporting](https://github.com/steiner-dominik/vmware-broadcast-monitor/security/advisories/new)
or by email to `contact@dominik.st`. Please do **not** open a public issue.

You can expect an initial response within a few days. Fixes ship as a new release
as soon as they are verified.

## Supported versions

Only the latest release is supported. Please update before reporting.

## Design notes

- No secrets are committed to this repository. The vCenter password and notifier
  tokens come from environment variables (or `VC_PASSWORD_FILE`, e.g. a Docker secret).
- A vCenter account with the built-in **Read-only** role is enough; the monitor never
  changes anything in vSphere and needs no SSH access to the ESXi hosts.
- TLS verification of vCenter is on by default (`VC_INSECURE=false`); `VC_CA_FILE`
  lets you trust your own CA instead of disabling verification.
- The container runs as an unprivileged user and only makes outbound connections
  (vCenter, Telegram, Slack).
