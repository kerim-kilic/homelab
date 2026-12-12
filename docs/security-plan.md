# Security tooling plan

Status: **Greenbone in progress**, the rest planned (written 2026-12-06).

Goal: open-source tools that scan the home network and give concrete, actionable advice on how to
harden it, sized to fit next to the existing guests on one Proxmox node.

## Budget

Host: Lenovo ThinkCentre M720q, 6 cores, 32 GB RAM, single node.

| Already used | vCPU | RAM |
|---|---|---|
| Proxmox VE itself | – | ~3–4 GB |
| Private app VM (not in this repo) | 2 | 4 GB |
| **Left for security tooling** | ~4 cores | ~24 GB |

## Chosen tools

| Tool | What it does | Guest | Size (approx.) | Why it fits |
|---|---|---|---|---|
| **Greenbone Community Edition** (OpenVAS scanner) | Network vulnerability scanner: open ports, outdated services, weak TLS, default credentials | VM `greenbone` (VMID 200) running Greenbone's official Docker Compose setup | 4 vCPU · 8 GB · 100 GB (60 GB, Greenbone's suggested sizing, filled up during the feed import) | Every finding comes with a severity, an explanation and a fix: the "scan my network and tell me what to fix" tool |
| **Wazuh** (all-in-one OVA) | SIEM/XDR with host agents: CIS configuration checks, package vulnerability detection, file integrity monitoring, log alerts | VM (VMID 200+) | 4 vCPU · 8 GB (minimum) · 50+ GB | Its configuration assessment checks each host against CIS benchmarks with step-by-step fixes. Agents go on the Proxmox host and every VM |
| **NetAlertX** + **AdGuard Home** | New or unknown device alerts, DNS queries per device, tracker and malware domain blocking | One LXC (VMID 100–109 or 120–129) | 1 vCPU · 1 GB | Cheap, always-on visibility into what is on the network and what it talks to |

Verify current requirements on each project's docs before sizing in Terraform.

### No-VM tools (run first, zero cost)

- **Lynis**: hardening audit on the Proxmox host and each VM. Gives a numbered list of suggestions.
- **Trivy**: CVE scan of Docker images and dependencies.
- **Docker Bench for Security**: checks Docker daemon and Compose configuration.
- **Nuclei** or **OWASP ZAP**: scan for self-hosted web UIs.

### Skipped

- **Security Onion** (Suricata/Zeek network IDS): wants 16+ GB and several cores, plus mirrored
  traffic from a managed switch with a SPAN port. Too heavy for this node.
- **OPNsense + Suricata**: only worth it as the actual router. The M720q has a PCIe slot for a second
  NIC, but that is a network redesign, not an add-on. Revisit later.

### Why Greenbone over other scanners

| Option | Why not (as the main scanner) |
|---|---|
| Nuclei | Web-facing checks only; no OS or non-web service checks, no reports. Good later addition for the self-hosted web UIs |
| Nmap + NSE scripts | Finds services and versions, but interpreting the results is manual |
| Vuls | Package CVEs over SSH only; overlaps with Wazuh |
| OWASP ZAP | Deep testing of one web app, not a network-wide scan |
| Nessus Essentials | Not open source; free tier limited to 16 IPs |

Greenbone is the only full-featured open-source option, and the outside view it gives
(what an attacker on the LAN sees) complements Wazuh's inside view of each host.

## Operating notes

- **CPU contention.** 4 + 4 + 1 vCPU next to the app VM's 2 overcommits the 6 cores. Fine while idle,
  but a full Greenbone scan plus Wazuh's indexer can starve other guests. Schedule scans for
  nights or weekends, away from the app VM's busy hours.
- **Disk.** Wazuh's indexer grows steadily: set an index retention policy (30–60 days) at install.
- **Production guests.** Back up a VM in Proxmox before installing an agent on it or scanning it for
  the first time. Run the first scan of it on a weekend and check its services afterwards.
- **Authenticated scans.** Greenbone finds far more with SSH credentials: use a dedicated,
  low-privilege scan user, with the credential kept out of this repo.

## Rollout order

1. **Lynis + Trivy** on the host and existing VMs (~30 min, best findings per effort).
2. **Greenbone**: weekly authenticated LAN scan on weekends.
3. **Wazuh**: agents on the Proxmox host and VMs, work through the configuration-assessment fixes.
4. **NetAlertX + AdGuard Home**: ongoing device and DNS awareness.

Each one that lands follows [Adding a service](conventions.md#adding-a-service) and gets a row in the
root README's services table.

## Open questions

- Router and switch models: decides whether a SPAN port (and so network IDS) is possible.
