# Greenbone Community Edition

| | |
|---|---|
| **Purpose** | Network vulnerability scanner: what an attacker on the LAN would see, with a fix for every finding |
| **Runs on** | VM `greenbone` (VMID 200), 4 vCPU / 8 GB / 100 GB, Debian 13 cloud image |
| **Provisioned by** | `terraform/terraform.tfvars` → `vms.greenbone` |
| **Configured by** | `ansible/playbooks/greenbone.yml` |
| **Exposed via** | Nothing: web UI bound to `127.0.0.1` on the VM, reached through an SSH tunnel |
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
- **Disk: 100 GB, not Greenbone's suggested 60 GB.** The feed database in Postgres alone reached
  about 30 GB, the raw SCAP data another 12 GB and the images 13–16 GB, and a feed import briefly
  needs extra room on top. At 60 GB the disk filled up, Postgres stopped, and the web UI only said
  "GMP error during authentication".

## Deploy
```bash
cd terraform && terraform apply                 # creates the VM
cd ../ansible && ansible-playbook playbooks/greenbone.yml --ask-vault-pass
```
The first feed load takes from several minutes to a few hours. Scans started before it finishes
miss checks.

## Using it
```bash
ssh -L 8443:127.0.0.1:443 debian@<greenbone-ip>
```
Then open <https://localhost:8443> and log in as `admin`. The certificate is self-signed.

Start with an unauthenticated scan of the LAN with the default **Full and fast** scan config, on a
weekend: a full scan uses all 4 cores and can slow down other guests on the same host.

## Backups
Scan results and settings live in Docker volumes on the VM; covered by the nightly vzdump.

## Lessons learned
_To be written after the first deploy._
