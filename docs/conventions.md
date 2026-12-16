# Conventions

## IDs and addressing
| Range | Purpose |
|---|---|
| VMID 100–109 | Infrastructure (DNS, etc.) |
| VMID 110–119 | Edge (reverse proxy) |
| VMID 120–129 | Observability |
| VMID 130–199 | Apps |
| VMID 200+ | Full VMs, whatever their role (`greenbone` 200, `proxy` 210) |

Addresses don't follow from the VMID. The LAN is split into fixed ranges instead, kept in the private
repo: one for DHCP, one for guests with a static address (set in `terraform.tfvars`), one for the
Kubernetes load balancer. A new guest takes the next free address in the static range.

## Tags
Every guest gets `terraform` (added by `terraform/main.tf`) plus a role tag — visible in the Proxmox UI:
`edge` (reverse proxy), `security`, `observability`, `app`.

## Adding a service
1. Add the guest to `vms` or `containers` in `terraform/terraform.tfvars`, `terraform apply`.
2. Add the host to `ansible/inventory/hosts.yml`.
3. Create `services/<name>/` with the compose file and a `README.md` (copy [the template](services/_template.md)).
   When the project publishes an official compose file, download that at deploy time and keep local
   changes in a `compose.override.yaml(.j2)` next to it, as Greenbone does.
4. Create `ansible/playbooks/<name>.yml` (copy an existing one) and import it in `site.yml`.
5. If it has a web UI: add it to `traefik_routes` for `https://<name>.<internal domain>`
   ([Traefik](../services/traefik/README.md#adding-a-backend)). If the UI should only be reachable
   through the proxy, give the host a firewall rule like Greenbone's.
6. Add a row to the services table in the root README.

## What is public
**In this repo:** Terraform/Ansible code, compose files, diagrams, write-ups.
**Never in this repo:** `.env` files, API tokens, `terraform.tfvars`, Terraform state, real inventory,
vault files, private projects. `.gitignore`, the gitleaks pre-commit hook and CI enforce this.
