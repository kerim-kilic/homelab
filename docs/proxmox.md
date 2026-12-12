# Proxmox host

Document the host itself here — it's the one thing Terraform doesn't build.

## Hardware
| Part | Spec |
|---|---|
| CPU | _e.g._ |
| RAM | |
| Storage | |
| NIC | |

## Storage
| Storage id | Backing | Used for |
|---|---|---|
| `local` | ext4 on boot SSD | ISOs, CT templates |
| `local-lvm` | LVM-thin | Guest disks |
| `backup` | _second drive_ | vzdump backups |

## Networking
- `vmbr0` — LAN bridge

## Node name
`node_name` in `terraform.tfvars` must be the node's real name: the name under Datacenter in the
web UI, which is the host's `hostname`. The provider default, `pve`, only works if the node is
really called that. Otherwise the image download fails with `hostname lookup 'pve' failed`.

## API token for Terraform
```bash
pveum role add TerraformProv -privs "Datastore.AllocateSpace Datastore.AllocateTemplate Datastore.Audit Pool.Allocate Sys.Audit Sys.Console Sys.Modify VM.Allocate VM.Audit VM.Clone VM.Config.CDROM VM.Config.Cloudinit VM.Config.CPU VM.Config.Disk VM.Config.HWType VM.Config.Memory VM.Config.Network VM.Config.Options VM.Migrate VM.PowerMgmt SDN.Use"
pveum user add terraform@pve
pveum aclmod / -user terraform@pve -role TerraformProv
pveum user token add terraform@pve tf --privsep 0
```

- `Datastore.AllocateTemplate` lets Terraform download the VM cloud image to the host. To add it to
  a role created without it:
  `pveum role modify TerraformProv -privs "Datastore.AllocateTemplate" -append 1`
- `Datastore.Allocate` is left out on purpose: it would also let the token delete files on the
  storage. `terraform/images.tf` sets `overwrite = false`, so Terraform never needs to delete the
  image, even when Debian publishes a newer build.

## LXC template
```bash
pveam update
pveam download local debian-12-standard_12.7-1_amd64.tar.zst
```

## VM cloud image
VMs are built from the Debian 13 cloud image, which Terraform downloads once (`terraform/images.tf`)
and imports as each VM's OS disk. Proxmox only accepts that if the storage allows the **Import**
content type, which is off by default:

Datacenter → Storage → `local` → Edit → Content: add **Import**.

Use Proxmox VE 8.4 or later: older versions reject `.qcow2` file names on download.

## Backups
Datacenter → Backup: nightly `vzdump`, snapshot mode, keep last 3.
