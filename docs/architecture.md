# Architecture

One Proxmox VE host. Every guest on it is declared in `terraform/terraform.tfvars` (git-ignored; see
[the example](../terraform/terraform.tfvars.example)), in one of two maps:

| Map | Module | Built from | Used for |
|---|---|---|---|
| `vms` | `terraform/modules/vm` | Debian 13 cloud image, configured with cloud-init | Heavy services, or ones that need raw sockets |
| `containers` | `terraform/modules/lxc` | Debian 12 LXC template | Light services (none deployed yet) |

Running today: one VM, `greenbone` ([write-up](../services/greenbone/README.md)).

## Provisioning flow

```mermaid
sequenceDiagram
    participant Me as Laptop
    participant TF as Terraform
    participant PVE as Proxmox API
    participant AN as Ansible
    participant VM as VM (greenbone)

    Me->>TF: terraform apply
    TF->>PVE: download the Debian 13 cloud image (once)
    TF->>PVE: create the VM: CPU, RAM, disk, IP, SSH key (cloud-init)
    PVE-->>VM: boot, cloud-init sets IP, user and key
    Me->>AN: ansible-playbook site.yml
    AN->>VM: baseline: packages, security updates, no SSH passwords, Docker
    AN->>VM: download Greenbone's compose file, docker compose up
    AN->>VM: set the admin password, install the weekly update cron job
```

Terraform only builds the guest; Ansible makes it useful. Both can be re-run at any time and only
change what differs.

## Network

```mermaid
flowchart LR
    laptop["Laptop"]
    subgraph lan["LAN 10.10.0.0/24"]
        gw["Gateway .1"]
        pve["Proxmox host"]
        gb["greenbone .100<br/>web UI on 127.0.0.1 only"]
        devices["Other LAN devices"]
    end
    gw --- pve
    pve --- gb
    laptop -. "SSH tunnel to the web UI" .-> gb
    gb -- "vulnerability scans" --> devices
```

- Guests sit on the LAN bridge `vmbr0`. The VM module can add a second NIC on another bridge
  (`extra_nics`), for example to scan an isolated network; that is not in use yet.
- No web UI listens on the LAN. Greenbone's binds to `127.0.0.1` on the VM and is reached through
  an SSH tunnel, so an SSH key is needed to see it.

> Addresses in this repo are illustrative; the real ones live in git-ignored files.

## Secrets

Nothing secret is in this repo:

| What | Where it lives |
|---|---|
| Proxmox API token | Environment variable `TF_VAR_proxmox_api_token`, set per shell |
| Real addresses, node name | `terraform/terraform.tfvars` and `ansible/inventory/hosts.yml`, both git-ignored |
| Terraform state | `terraform/terraform.tfstate`, git-ignored (it contains secrets) |
| Service passwords | ansible-vault files outside this repo |
