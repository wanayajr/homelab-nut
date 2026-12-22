# homelab-nut

A [NUT](https://networkupstools.org) container that watches a UPS, sends ntfy
alerts, and shuts hosts down in order when the battery runs low. One image, two
roles:

- **server:** USB driver, `upsd` and `upsmon`. Shuts down last, then
  has the UPS power-cycle its output so every device cold-boots.
- **client:** `upsmon` only. Shuts its host down when the server says so.

Published to `ghcr.io/wanayajr/homelab-nut` as `latest` and under each commit's
SHA. Rebuilt every Monday for Alpine package updates.

## Settings

| Variable | Default | |
|---|---|---|
| `ROLE` | required | `server` or `client` |
| `HOST_LABEL` | container hostname | Host's name in notifications |
| `DRY_RUN` | `false` | `true`: log instead of power-cycling the UPS and powering off |
| `UPS_VENDORID` | required on the server | USB vendor ID, e.g. `09ae` for Tripp Lite |
| `UPS_HOST` | required on clients | The server's address |
| `UPS_NAME`, `UPS_DRIVER`, `UPS_DESC` | `ups`, `usbhid-ups`, `UPS` | |
| `BATTERY_LOW` | `50` | Shut down at this battery % |
| `RUNTIME_LOW` | unset | Also shut down below this many seconds of runtime |
| `BOOT_REPORT_DELAY` | `300` | Seconds to wait for clients before reporting recovery |
| `NTFY_URL`, `NTFY_TOPIC` | required | |

Secrets, as files in `/run/secrets`: `nut_monitor_password` (the same on every
host, no spaces or quotes) and `ntfy_token`.

## Mounts

| Mount | Why |
|---|---|
| `/run/dbus/system_bus_socket` | Powers the host off through logind |
| `/var/lib/nut-state` (persistent) | Remembers a UPS shutdown across the reboot |
| `/run/nut` (tmpfs) | Sockets and generated passwords |
| `/run/nut-powercut` | Server only. Asks the host to power-cycle the UPS, see below |
| `/dev/bus/usb` + `device_cgroup_rules: ["c 189:* rmw"]` | Server only. Unlike `devices:`, this survives the UPS reconnecting |

The container can't cut the UPS's power itself: it stops before the host does, and the
cut would hit a host that's still writing to disk. It creates `/run/nut-powercut/cut`
instead, and a service on the host cuts the power as its last step. The host creates
`/run/nut-powercut/installed` to show that it has that service. There's an example in
[homelab](https://github.com/wanayajr/homelab/tree/main/docker/stacks/nut/powercut).

Use host networking so clients can reach `upsd` on port 3493.

## Testing

`./smoke-test.sh <image>` starts both roles without a UPS and checks that they
stay up. It can't power anything off. The workflow runs it before publishing.
