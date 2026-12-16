# 🏠 homelab

Infrastructure-as-code for my self-hosted homelab: a Proxmox VE host running LXC containers and VMs,
provisioned with **Terraform** and configured with **Ansible**. The goal is that every service here is
reproducible from this repo: `terraform apply` builds the guest, `ansible-playbook` makes it useful.

> **Work in progress.** The repository is being built up one piece at a time, alongside the articles
> on [my website](https://kerim-kilic.com/) that describe it.

## What's running

```mermaid
flowchart LR
    laptop["Laptop<br/>Terraform · Ansible · browser"]
    subgraph pve["Proxmox VE host"]
        proxy["VM proxy<br/>Traefik<br/>(Docker Compose)"]:::running
        gb["VM greenbone<br/>Greenbone Community Edition<br/>(Docker Compose)"]:::running
        ui["Proxmox web UI"]
    end
    lan[("Home LAN")]
    laptop -- "terraform apply (API)" --> pve
    laptop -- "ansible-playbook (SSH)" --> proxy & gb
    laptop -- "https://*.internal-domain" --> proxy
    proxy -- "HTTPS" --> gb & ui
    laptop -. "SSH tunnel (fallback)" .-> gb
    gb -- "vulnerability scans" --> lan
    classDef running fill:#d4edda,stroke:#28a745,color:#000
```

| Service | What it does | Runs on | Write-up |
|---|---|---|---|
| Traefik | HTTPS with a trusted wildcard certificate in front of the web UIs, LAN only | VM, 1 vCPU / 1 GB / 10 GB | [services/traefik](services/traefik/README.md) |
| Greenbone Community Edition | Scans the LAN for vulnerabilities and explains how to fix each finding | VM, 4 vCPU / 8 GB / 100 GB | [services/greenbone](services/greenbone/README.md) |

How the pieces fit together: [docs/architecture.md](docs/architecture.md).

## Stack

Proxmox VE · Terraform (`bpg/proxmox`) · Ansible · Docker Compose · Debian 13 · Traefik · Let's Encrypt
