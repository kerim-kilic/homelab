# Traefik (reverse proxy)

| | |
|---|---|
| **Purpose** | HTTPS with a trusted certificate in front of the homelab's web UIs, at `<name>.<internal domain>` |
| **Runs on** | VM `proxy` (VMID 210), 1 vCPU / 1 GB / 10 GB, Debian 13 cloud image |
| **Provisioned by** | `terraform/terraform.tfvars` → `vms.proxy` |
| **Configured by** | `ansible/playbooks/traefik.yml` |
| **Exposed via** | Ports 80 (redirect) and 443 on the LAN; every route behind an IP allow list. Nothing from the internet. |
| **Secrets** | `traefik_cloudflare_dns_token` (Cloudflare API token), from an ansible-vault file outside this repo |

## Why
Before this, every web UI had its own self-signed certificate, and Greenbone was only reachable
through an SSH tunnel. Now each one has a name such as `greenbone.<internal domain>` and a
certificate the browser trusts, without a port open to the internet.

- **Traefik** over Caddy or nginx: it gets Let's Encrypt certificates through Cloudflare's DNS API
  out of the box (Caddy needs a custom build for that), and it's the same proxy as in the k3s
  cluster.
- **Its own small VM**, not in k3s: the cluster gets rebuilt, and access to Proxmox and Greenbone
  shouldn't depend on it.

## Architecture
- **Names.** One public DNS record, `*.<internal domain>` → the proxy's LAN address ("DNS only", not
  proxied by Cloudflare). Every name under it reaches Traefik; Traefik picks the backend by name.
  The catch: one private address is visible in public DNS. And routers with DNS rebinding
  protection drop such answers; this LAN's devices use the ISP's resolvers directly, so it works.
- **Certificate.** One Let's Encrypt **wildcard** certificate for `<domain>` and `*.<domain>`,
  through the **DNS challenge**: Traefik proves control of the domain by creating a TXT record
  through the Cloudflare API, so nothing has to be reachable from the internet. As a wildcard, the
  service names don't show up in the public Certificate Transparency logs either. Traefik renews
  it 30 days before it expires. The API token may only edit DNS records of that one zone.
- **Routes** come from one list in the inventory (`traefik_routes`) and are rendered into
  [`dynamic/routes.yml.j2`](dynamic/routes.yml.j2). Traefik watches that directory and picks up
  changes without a restart. The static config, [`traefik.yml.j2`](traefik.yml.j2), only changes with
  a restart, which the playbook does.
- **Access.** Every route, the dashboard included, sits behind an IP allow list
  (`traefik_allowed_cidrs`, the LAN). The backends keep their own logins. Headers whose names only
  alias another (`X_Forwarded_For`) are dropped (`aliasHeadersStrategy: delete`), so a client can't
  spoof headers through nginx-style backends.
- **No Docker socket** in the container: Traefik reads its routes from files, not from Docker
  labels. Whoever controls the socket controls the host, so it stays out.

```mermaid
flowchart LR
    browser["Browser on the LAN"] -- "https://greenbone.int-domain" --> traefik
    dns["Cloudflare DNS<br/>*.int-domain → proxy"] -. resolves .- browser
    subgraph proxy ["VM proxy"]
        traefik["Traefik<br/>wildcard cert, IP allow list"]
    end
    traefik -- "https, self-signed" --> greenbone["Greenbone UI<br/>(only the proxy may connect)"]
    traefik -- "https, self-signed" --> pve["Proxmox UI :8006"]
    traefik -. "DNS challenge (API)" .-> cf["Cloudflare API"]
```

## Adding a backend
Add an entry to `traefik_routes` and run the playbook:

```yaml
traefik_routes:
  - name: proxmox                  # answers at proxmox.<domain>
    url: https://10.10.0.100:8006  # where the backend listens
    insecure_tls: true             # the backend has a self-signed certificate
```

`insecure_tls` keeps the connection to the backend encrypted but skips checking whose certificate it
is. That's fine on the LAN; the stricter option is to trust each backend's own CA.

A backend that should only be reachable through the proxy needs a firewall rule on its own host, as
[Greenbone](../greenbone/README.md#reaching-the-web-ui) has.

## Deploy
```bash
cd terraform && terraform apply                 # creates the VM
cd ../ansible && ansible-playbook playbooks/traefik.yml --ask-vault-pass
```
Before the first run: create the DNS record and an API token in Cloudflare (template "Edit zone
DNS", only this zone), and put the token in the vault. Set `traefik_acme_ca_server` to Let's
Encrypt's staging URL for the first run, so a mistake doesn't hit the production rate limits. Once
the staging certificate is issued, remove it, delete `acme/acme.json` on the VM and run the playbook
again: Traefik doesn't replace a certificate that is still valid, staging or not.

## Backups
Nothing to back up beyond the VM itself: the config is rendered from this repo, and `acme.json`
(the certificate) is requested again if it's lost.

## Lessons learned
- **Test against Let's Encrypt staging first.** The whole flow (DNS record, token, challenge, routes)
  worked on the first try against staging, without spending production rate limits on the way.
- **Check where the LAN's DNS answers come from before choosing public records.** The router turned
  out not to resolve names at all: DHCP hands out the ISP's resolvers, so its rebinding protection
  never came into play.
- **Read Traefik's startup warnings.** Version 3.8 warns when `aliasHeadersStrategy` is left at
  `keep`. With nginx behind it (Greenbone), that's a real header-spoofing gap, closed with one line.
- **A vault file must be named `vault.yml`.** Ansible loads any file in `host_vars/<host>/`, so a
  typo (`vaul.yml`) still works, but the pre-commit hook only checks files named `vault.yml` for
  encryption.
