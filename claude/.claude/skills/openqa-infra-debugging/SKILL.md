---
name: openqa-infra-debugging
description: Known gotchas and investigation commands for openQA infrastructure incidents (OSD/o3 hosts and workers) — systemd units and timers, Salt, Xen/libvirt, btrfs, OBS/zypper, Grafana/Telegraf, nginx, qem-bot hashes, multimachine GRE/OVS networking. Use when investigating a failure, outage or flaky behaviour on that infrastructure.
---

# openQA infrastructure: gotchas and toolbox

Check the relevant section before forming a hypothesis. These are confirmed
past root causes, not guesses.

## Known gotchas

**systemd**
- `OnUnitInactiveSec` alone never fires on a fresh install — pair with
  `OnBootSec`. `Persistent=true` is not a substitute.
- `reload-or-restart` starts inactive units; `try-reload-or-restart` doesn't.
- openQA cacheservice + minion exit non-zero on SIGTERM (56 / 192) with no
  `SuccessExitStatus=` → show up as "failed" after `%post` restarts during
  `zypper dup`, though they recover immediately.

**Salt**
- `[ERROR] Event with bad payload` = AES session-key desync. States run, returns
  are silently dropped. `auth_safemode: true` doesn't self-heal (upstream bug).
- Salt journals are full of Python 3.13 `DeprecationWarning` noise — filter it
  (`| grep -v DeprecationWarning`) before reading.
- Hourly highstate (`pkg.*`, `pkgrepo.managed`) can collide with `auto-update`
  `zypper ref` on libzypp → sporadic "Error reading solv-file". Check timing first.
- Salt only manages OSD. o3 workers have no Salt; access goes through the o3
  host — ask for the route, don't connect on your own.

**Boot / kernel / virt**
- `GRUB_CMDLINE_LINUX_XEN_REPLACE_DEFAULT` *replaces* `GRUB_CMDLINE_LINUX_DEFAULT`
  under Xen — restate SELinux and crashkernel params. `kdump`/`pbl` isn't Xen-aware.
- Leaked Xen domain holding a name → `libxl__domain_rename: Domain with name
  already exists` (-6), masked by libvirt. Real errors: `/var/log/libvirt/libxl/`.
- Slow btrfs mounts: compression doesn't matter; `block-group-tree`
  (`btrfstune -b`, offline) does. For boot ordering use `x-systemd.automount`
  without `x-systemd.idle-timeout`; watch Salt `mount.mounted` drift on
  `x-systemd.*` opts.

**Packaging / OBS**
- `zypper -n in` exit 4 on a proposed downgrade = OBS snapshot skew. Retrigger
  the publish / `osc rebuild` before filing a ticket or touching a Dockerfile.

**Monitoring / web**
- Grafana `noDataState: OK` hides broken pipelines — use `Alerting` for infra.
  Expired Telegraf tokens are a classic cause.
- nginx `max_conns` without Plus's `queue` returns 502 at saturation. Not a queue.
- Anubis-style JS PoW blocks openqa-cli and probes too — prefer robots.txt, UA
  blocklist map, `limit_req` with geo-whitelist, `proxy_cache`.

**qem-bot**
- Changing any string format fed to `_compute_repohash` silently invalidates
  every stored hash. Land it deliberately. Namespace settings entries with key
  names.

**Networking (o3 multimachine)**
- GRE mesh lives in the NetworkManager dispatcher script; rerunning
  `os-autoinst-setup-multi-machine` overwrites it with a bare template. Check
  symmetry across both ends of each tunnel.
- OVS db is `/var/lib/openvswitch/conf.db`; use `ovsdb-tool show-log -mm`.
  Look for moved-aside `conf.db_BROKEN_*` files before declaring history lost.

## Toolbox

```bash
# Locale over SSH breaks --since/--until — always prefix
LC_ALL=C TZ=UTC journalctl -u <unit> --since '...' --until '...'

# File history via snapper snapshots
for s in /.snapshots/*/snapshot; do stat -c '%y %s %n' "$s/<path>"; done 2>/dev/null

# Upstream unit file (URL-encode '@' as %40)
curl -s "https://raw.githubusercontent.com/os-autoinst/openQA/master/systemd/openqa-reload-worker-auto-restart%40.service"

# Ticket with journals and relations
curl -s "https://progress.opensuse.org/issues/<id>.json?include=journals,relations"
```

Prefer `raw.githubusercontent.com` over the GitHub contents API.
