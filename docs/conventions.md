# Conventions

## IDs and addressing
| Range | Purpose |
|---|---|
| VMID 100–109 | Infrastructure (DNS, etc.) |
| VMID 110–119 | Edge (reverse proxy) |
| VMID 120–129 | Observability |
| VMID 130–199 | Apps |
| VMID 200+ | Full VMs |

IP last octet = VMID − 100 (VMID 120 → `.20`). Easy to remember, no lookup table needed.

## Tags
Every guest gets `terraform` plus a role tag (`edge`, `observability`, `app`) — visible in the Proxmox UI.

## Adding a service
1. Add the guest to `containers` in `terraform/terraform.tfvars`, `terraform apply`.
2. Add the host to `ansible/inventory/hosts.yml`.
3. Create `services/<name>/docker-compose.yml` + `README.md` (copy [the template](services/_template.md)).
4. Create `ansible/playbooks/<name>.yml` (copy `greenbone.yml`) and import it in `site.yml`.
5. Add a row to the services table in the root README.

## What is public
**In this repo:** Terraform/Ansible code, compose files, diagrams, write-ups.
**Never in this repo:** `.env` files, API tokens, `terraform.tfvars`, Terraform state, real inventory,
vault files, private projects. `.gitignore`, the gitleaks pre-commit hook and CI enforce this.
