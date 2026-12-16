# Greenbone Community Edition

| | |
|---|---|
| **Purpose** | Network vulnerability scanner: what an attacker on the LAN would see, with a fix for every finding |
| **Runs on** | VM `greenbone` (VMID 200), 4 vCPU / 8 GB / 100 GB, Debian 13 cloud image |
| **Provisioned by** | `terraform/terraform.tfvars` → `vms.greenbone` |
| **Configured by** | `ansible/playbooks/greenbone.yml` |
| **Exposed via** | The [Traefik reverse proxy](../traefik/README.md) at `greenbone.<internal domain>`, the only client allowed to reach the UI; an SSH tunnel as fallback |
| **Secrets** | `greenbone_admin_password`, from an ansible-vault file outside this repo |

## Why
Greenbone Community Edition is the open-source network vulnerability scanner: it finds open ports,
outdated services, weak TLS and default logins, and explains how to fix each one. "OpenVAS" is the
scanner engine inside it. It runs as a VM rather than an LXC because it is heavy (around 15
containers) and scans with raw sockets. The full comparison with other scanners is in
[the security plan](../../docs/security-plan.md).

## Architecture
- Greenbone's **official `compose.yaml`** is downloaded at deploy time rather than copied into this
  repo, because Greenbone asks users to always run the latest version of it.
- The admin password is set by Ansible right after the first start; the default `admin`/`admin`
  login never stays in place.
- Feeds (vulnerability tests, CVE and CERT data) ship as container images. A cron job pulls new ones
  every Saturday at 02:00, ahead of weekend scans, and removes the images they replace. Its output
  goes to `/var/log/greenbone-update.log` on the VM.
- **Disk: 100 GB, not Greenbone's suggested 60 GB.** In normal operation the disk holds about
  55 GB: the feed database in Postgres about 27 GB, plus the raw SCAP data and the images. A SCAP
  import briefly needs about 25 GB more, because gvmd builds the new SCAP data next to the old copy
  before swapping them; during one import the disk peaked at 82 of 99 GB. At 60 GB the disk filled
  up, Postgres stopped, and the web UI only said "GMP error during authentication".
- **After a reboot or a Docker restart, about half the containers stay "Exited".** Those are the
  feed data containers (`scap-data`, `vulnerability-tests`, …) and `gsa`: they copy their data into
  volumes and then only idle, and the official file gives them no restart policy. The services
  that matter (gvmd, ospd-openvas, Postgres, nginx, …) come back by themselves, so the UI and scans
  work. The next `docker compose up -d`, at the latest the weekly cron, starts the rest again.

## Workaround: gvmd's 32-second scanner timeout
**Symptoms.** The feed status page shows "Update in progress…" for days, and the gvmd log repeats
`update_nvt_cache_osp: failed to get VTs` about every 45 seconds, while ospd-openvas logs
`Error sending data to the client. [Errno 32] Broken pipe`. Meanwhile ospd-openvas grows until the
kernel kills it for lack of memory, every few hours, and Postgres runs at full CPU. Scans keep
running, but with old vulnerability tests.

**Cause.** gvm-libs 23.16 (in the gvmd 26.44+ images) hard-codes a 32-second timeout on gvmd's
connection to the scanner. Sending the full list of ~196,000 vulnerability tests takes minutes, so
every sync fails, gvmd retries, and the scanner keeps working on the requests gvmd gave up on.
Upstream: [greenbone/gvmd#3253](https://github.com/greenbone/gvmd/issues/3253) (open at the time
of writing, no fix released).

**Fix.** A small library, [`osp-timeout-shim/osp_timeout_shim.c`](osp-timeout-shim/osp_timeout_shim.c),
is loaded into gvmd with `LD_PRELOAD` and calls gvm-libs' own `osp_set_connection_timeout()` at
startup. That function exists, but gvmd never calls it. No Greenbone file is changed:
- The compose override, [`compose.override.yaml.j2`](compose.override.yaml.j2), mounts the library
  into gvmd and sets the timeout (`OSP_TIMEOUT_SHIM_SECONDS`, 600 s). `docker compose` merges it in
  by itself, so the weekly cron keeps it too.
- The playbook compiles the library on the VM in a throwaway `gcc` container, only when the source
  changes, then removes the compiler image again.

**Check that it works.**
```bash
docker compose logs gvmd | grep osp_timeout_shim      # "OSP connection timeout set to 600 s"
docker compose logs gvmd | grep -c "failed to get VTs" # should stop growing
```

**Remove it** once gvmd makes the timeout configurable (proposed: `GVMD_OSP_CONNECTION_TIMEOUT`):
set that variable in `compose.override.yaml.j2` instead, and delete the shim directory, the
`LD_PRELOAD` lines and the shim tasks and handlers in the playbook.

## Deploy
```bash
cd terraform && terraform apply                 # creates the VM
cd ../ansible && ansible-playbook playbooks/greenbone.yml --ask-vault-pass
```
The first feed load takes from several minutes to a few hours. Scans started before it finishes
miss checks.

## Reaching the web UI
**Through the reverse proxy:** open `https://greenbone.<internal domain>` and log in as `admin`.
[Traefik](../traefik/README.md) holds the trusted certificate and talks to Greenbone's own nginx,
which keeps its self-signed one.

For that, nginx also publishes the UI on the VM's LAN address, but only when the inventory sets
`greenbone_ui_proxy_ip`. A firewall rule then lets only the proxy connect:
[`greenbone-ui-firewall.service.j2`](greenbone-ui-firewall.service.j2) puts it in Docker's
`DOCKER-USER` chain, because ports published by Docker bypass the host's normal input rules. The
rule matches the original destination address (Docker has already rewritten it to the container's
by then), sits in its own chain that is emptied on every start, and is restarted with Docker, so it
survives reboots and Docker restarts. To check it:
```bash
sudo iptables -S GREENBONE-UI   # one DROP rule: <lan-ip>:443 unless from <proxy-ip>
```

**Through an SSH tunnel**, the fallback when the proxy is down (nginx still listens on
`127.0.0.1:443`):
```bash
ssh -L 8443:127.0.0.1:443 debian@<greenbone-ip>
```
Then open <https://localhost:8443>. The certificate is self-signed.

## Using it
Start with an unauthenticated scan of the LAN with the default **Full and fast** scan config, on a
weekend: a full scan uses all 4 cores and can slow down other guests on the same host.

## Backups
Scan results and settings live in Docker volumes on the VM; covered by the nightly vzdump.

## Lessons learned
_To be written after the first deploy._
