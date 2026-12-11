# 📡 VMware Broadcast Monitor

[![CI](https://github.com/steiner-dominik/vmware-broadcast-monitor/actions/workflows/ci.yml/badge.svg)](https://github.com/steiner-dominik/vmware-broadcast-monitor/actions/workflows/ci.yml)
[![Latest release](https://img.shields.io/github/v/release/steiner-dominik/vmware-broadcast-monitor)](https://github.com/steiner-dominik/vmware-broadcast-monitor/releases)
[![OpenSSF Scorecard](https://api.scorecard.dev/projects/github.com/steiner-dominik/vmware-broadcast-monitor/badge)](https://scorecard.dev/viewer/?uri=github.com/steiner-dominik/vmware-broadcast-monitor)
[![License: MIT](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)
[![Container](https://img.shields.io/badge/ghcr.io-container-blue)](https://github.com/steiner-dominik/vmware-broadcast-monitor/pkgs/container/vmware-broadcast-monitor)

[![GitHub Sponsors](https://img.shields.io/badge/GitHub%20Sponsors-%E2%9D%A4-EA4AAA?logo=githubsponsors&logoColor=white)](https://github.com/sponsors/steiner-dominik)
[![Ko-fi](https://img.shields.io/badge/Ko--fi-donate-FF5E5B?logo=kofi&logoColor=white)](https://ko-fi.com/dominik_steiner)
[![Buy Me a Coffee](https://img.shields.io/badge/Buy%20Me%20a%20Coffee-support-FFDD00?logo=buymeacoffee&logoColor=black)](https://buymeacoffee.com/dominik.st)

**Watches vSphere for broadcast storms and VM-internal bridging loops and alerts via
Telegram and/or Slack.**

`bcast-monitor` is a small container that polls vCenter's real-time network counters
with a read-only account, tells the VM that *causes* a storm apart from the VMs that
only *suffer* from it, and notifies you within a minute or two.

---

## ✨ Features

- Detects **broadcast sources** (high TX) and **broadcast storms** (many vNICs with high RX) per portgroup.
- Flags a likely **in-guest bridge or loop** when two vNICs of one VM send on the same network.
- Names the suspected source VM, or says the source is outside this vCenter.
- Alert lifecycle: one alert, reminders while it lasts, a "resolved" message afterwards.
- Alerts when vCenter itself cannot be polled.
- Telegram (incl. forum topics) and Slack, one or both.
- One **read-only** vCenter account; no SSH to the ESXi hosts.
- Multi-arch image (amd64, arm64), runs as non-root.

## 🔍 How it works

Every `POLL_INTERVAL` seconds the container reads the vCenter **real-time**
performance counters (20 s samples) for every vNIC of every powered-on VM:

| Counter | Meaning (VM perspective) | Used for |
|---|---|---|
| `net.broadcastTx.summation` | broadcasts the VM **sends** | finding the **source** |
| `net.broadcastRx.summation` | broadcasts the VM **receives** | detecting the **storm** |

Two kinds of findings are raised:

* **Broadcast source**: a vNIC sends more than `TX_THRESHOLD_PPS`. If two or more
  vNICs of the same VM do this on the same network, the alert says it is most likely
  a bridge or loop inside the guest. Typical case: a virtual firewall
  with an inline/transparent interface pair whose two vNICs sit on the same portgroup.
* **Broadcast storm**: at least `RX_PORTS_MIN` vNICs in one portgroup receive more
  than `RX_THRESHOLD_PPS`. The alert names the suspected source, or says that no VM
  in this vCenter is sending at that rate, which points to a source outside it.

Victims of the storm only show high RX, so they are not reported as sources. Each
finding is notified once, with a reminder every `REMIND_MINUTES` while it lasts and
a "resolved" message after `RESOLVE_POLLS` quiet polls.

No SSH to the ESXi hosts is needed. One read-only vCenter account covers all hosts.

## 🚀 Quick start (Docker)

1. **vCenter account**: create a user with the built-in **Read-only** role on the
   vCenter root (propagate).
2. **Telegram bot**: create a bot with @BotFather and note the token. Add the bot to
   your group or send it a message, then read the chat ID from
   `https://api.telegram.org/bot<TOKEN>/getUpdates` (group IDs are negative).
3. **Slack (optional)**: create an incoming webhook and set `SLACK_WEBHOOK_URL`.
4. Configure and start. The image is published for amd64 and arm64 as
   `ghcr.io/steiner-dominik/vmware-broadcast-monitor` (tags `latest`, the release
   version, e.g. `2026.12.0`, and the month, e.g. `2026.12`), so the monitoring host only needs `compose.yaml` and `.env`:

```sh
cp .env.example .env      # fill in VC_* and TELEGRAM_* / SLACK_*
docker compose pull
docker compose run --rm bcast-monitor --test-notify   # test message to all channels
docker compose run --rm bcast-monitor --once          # top-25 table, no alerts
docker compose up -d
docker compose logs -f
```

Without compose:

```sh
docker run -d --name bcast-monitor --restart unless-stopped --env-file .env \
  ghcr.io/steiner-dominik/vmware-broadcast-monitor:latest
```

To build from source instead, run `docker compose build`.

## ⚙️ Configuration

All settings are environment variables, documented with their defaults in
[`.env.example`](.env.example).

### Tuning

Values seen in a lab incident: the normal baseline is about 5–15 bcast pps per
vNIC. During an in-guest bridging loop it was about 3700–4000 pps on every vNIC in the VLAN.
The defaults (TX 500 / RX 1000 pps) sit well clear of both.

* Lab-measured with this container (vCenter 8.0 and 9.1, quiet day): RX 4–42 bcast pps per vNIC (highest on trunk / NSX edge uplink portgroups), TX below
  1.5 pps everywhere. One poll of ~370 vNICs takes about 0.5 s.
* Run `--once` a few times on a normal day. If anything legitimately sits near the
  thresholds (nested ESXi, sniffers, some appliances), raise the threshold or add it
  to `EXCLUDE_VMS` / `EXCLUDE_NETWORKS`.
* Detection delay: real-time samples are 20 s, vCenter delivers them with some lag,
  and `MIN_HOT_SAMPLES=2` needs about 40 s of storm. Expect an alert within roughly
  1–2 minutes. For faster detection, use `POLL_INTERVAL=20` with `WINDOW_SAMPLES=2`
  and `MIN_HOT_SAMPLES=2`.
* `INCLUDE_MULTICAST=true` adds multicast to both counters (mDNS/SSDP loops).

## ⚠️ Limits

* Only VMs registered in this vCenter are seen. Host vmkernel ports and storms that
  originate in the physical network show up only as an RX storm with no VM source.
* vCenter must reach the hosts. If the storm also takes down the management VLAN,
  polling fails and you get a "cannot poll" alert after `FAIL_ALERT_POLLS` failures
  instead.
* This only detects storms. Prevention still needs Forged Transmits = Reject on
  shared portgroups, plus storm-control / CoPP on the physical switches.

## 🏷️ Versioning & releases

Releases use **calendar versioning** `YYYY.M.N`, e.g. `2026.12.0`: year, month and a
counter within the month. **Actions → Release → Run workflow** cuts the next version
from `main` as a draft, which is published (and from then on immutable) once all images and
assets are attached; the tests run against the
tag, then the multi-arch image is pushed to GHCR as `<version>`, `<year>.<month>` and
`latest`, with SBOM and build provenance (see [release.yml](.github/workflows/release.yml)).
Releases before December 2026 used `v1.0.x`. Changes are listed in the [changelog](CHANGELOG.md) and the GitHub release notes.

## 🔒 Security

The monitor only needs a **read-only** vCenter account and makes outbound connections
only (vCenter, Telegram, Slack). Keep TLS verification on and use `VC_CA_FILE` for your
own CA. See [SECURITY.md](SECURITY.md) for how to report a vulnerability.

## 🛠️ Development

Requires [uv](https://docs.astral.sh/uv/).

```sh
uv sync                     # Python 3.15 + dependencies from uv.lock
uv run ruff check .
uv run pytest -q
uv run python monitor.py --once   # needs VC_* in the environment
```

Dependencies live in `pyproject.toml` and are locked in `uv.lock`; Dependabot keeps
them current and patch/minor updates merge automatically once CI is green.

Background, incident and design notes: [docs/background.md](docs/background.md).

## ❤️ Support the project

If VMware Broadcast Monitor is useful to you, you can support its development:

- [GitHub Sponsors](https://github.com/sponsors/steiner-dominik)
- [Ko-fi](https://ko-fi.com/dominik_steiner)
- [Buy Me a Coffee](https://buymeacoffee.com/dominik.st)

## 📄 License

[MIT](LICENSE)

## ⚖️ Disclaimer

**This project is not affiliated with, endorsed by, or sponsored by Broadcom Inc. or
VMware.** All product names, trademarks and registered trademarks are property of their
respective owners.

This software is provided "as is" and without any warranty. Use at your own risk.
