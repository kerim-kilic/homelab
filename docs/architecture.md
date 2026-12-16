# Architecture

One Proxmox VE host. Every guest on it is declared in `terraform/terraform.tfvars` (git-ignored; see
[the example](../terraform/terraform.tfvars.example)), in one of two maps:

| Map | Module | Built from | Used for |
|---|---|---|---|
| `vms` | `terraform/modules/vm` | Debian 13 cloud image, configured with cloud-init | Heavy services, or ones that need raw sockets |
| `containers` | `terraform/modules/lxc` | Debian 12 LXC template | Light services (none deployed yet) |

Running today: two VMs, `greenbone` ([write-up](../services/greenbone/README.md)) and `proxy`, the
Traefik reverse proxy in front of the web UIs ([write-up](../services/traefik/README.md)).

## Provisioning flow

```mermaid
sequenceDiagram
    participant Me as Laptop
    participant TF as Terraform
    participant PVE as Proxmox API
    participant AN as Ansible
    participant VM as VM (e.g. greenbone)

    Me->>TF: terraform apply
    TF->>PVE: download the Debian 13 cloud image (once)
    TF->>PVE: create the VM: CPU, RAM, disk, IP, SSH key (cloud-init)
    PVE-->>VM: boot, cloud-init sets IP, user and key
    Me->>AN: ansible-playbook site.yml
    AN->>VM: baseline: packages, security updates, no SSH passwords, Docker
    AN->>VM: the service's playbook, e.g. Greenbone's compose file, docker compose up
    AN->>VM: e.g. set the admin password, install the weekly update cron job
```

Terraform only builds the guest; Ansible makes it useful. Both can be re-run at any time and only
change what differs.

## Network

```mermaid
flowchart LR
    laptop["Laptop (browser)"]
    cf["Cloudflare<br/>DNS *.int-domain → .105<br/>DNS API for the certificate"]
    subgraph lan["LAN 10.10.0.0/24"]
        gw["Gateway .1"]
        pve["Proxmox host<br/>web UI :8006"]
        proxy["proxy .105<br/>Traefik :443<br/>IP allow list: the LAN"]
        gb["greenbone .110<br/>UI :443 only for the proxy"]
        devices["Other LAN devices"]
    end
    laptop -- "https://greenbone.int-domain" --> proxy
    laptop -. "resolves" .-> cf
    proxy -. "DNS challenge" .-> cf
    proxy -- "HTTPS" --> gb & pve
    laptop -. "SSH tunnel (fallback)" .-> gb
    gw --- pve
    gb -- "vulnerability scans" --> devices
```

- Guests sit on the LAN bridge `vmbr0`. The VM module can add a second NIC on another bridge
  (`extra_nics`), for example to scan an isolated network; that is not in use yet.
- **Web UIs are reached through the reverse proxy** at `https://<name>.<internal domain>`. One
  public DNS record, `*.<internal domain>`, points at the proxy's LAN address ("DNS only"); Traefik
  holds a Let's Encrypt wildcard certificate, obtained through Cloudflare's DNS API, so no port is
  open to the internet. Every route sits behind an IP allow list for the LAN.
  Details: [Traefik write-up](../services/traefik/README.md).
- **Greenbone's UI** also listens on its VM's LAN address, but a firewall rule in Docker's
  `DOCKER-USER` chain drops every connection that doesn't come from the proxy. Its `127.0.0.1`
  binding stays for an SSH tunnel, the fallback when the proxy is down.
  Details: [Greenbone write-up](../services/greenbone/README.md#reaching-the-web-ui).

> Addresses in this repo are illustrative; the real ones live in git-ignored files.

## Secrets

Nothing secret is in this repo:

| What | Where it lives |
|---|---|
| Proxmox API token | Environment variable `TF_VAR_proxmox_api_token`, set per shell |
| Real addresses, node name | `terraform/terraform.tfvars` and `ansible/inventory/hosts.yml`, both git-ignored |
| Terraform state | `terraform/terraform.tfstate`, git-ignored (it contains secrets) |
| Service passwords | ansible-vault files outside this repo |
| Cloudflare API token (Traefik's DNS challenge; may only edit DNS records of one zone) | ansible-vault file outside this repo; on the proxy VM in Traefik's `.env` (mode 0600) |
| Let's Encrypt certificate and key | `acme/acme.json` on the proxy VM (directory mode 0700), not in any repo |
