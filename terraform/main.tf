module "lxc" {
  source   = "./modules/lxc"
  for_each = var.containers

  node_name       = var.node_name
  hostname        = each.key
  vmid            = each.value.vmid
  ipv4_cidr       = each.value.ip
  gateway         = var.gateway
  bridge          = each.value.bridge
  cores           = each.value.cores
  memory          = each.value.memory
  disk_gb         = each.value.disk_gb
  tags            = concat(["terraform"], each.value.tags)
  template        = var.lxc_template
  ssh_public_keys = var.ssh_public_keys
}

module "vm" {
  source   = "./modules/vm"
  for_each = var.vms

  node_name       = var.node_name
  hostname        = each.key
  vmid            = each.value.vmid
  ipv4_cidr       = each.value.ip
  gateway         = var.gateway
  bridge          = each.value.bridge
  extra_nics      = each.value.extra_nics
  cores           = each.value.cores
  memory          = each.value.memory
  disk_gb         = each.value.disk_gb
  tags            = concat(["terraform"], each.value.tags)
  image_file_id   = proxmox_download_file.debian_cloud[0].id
  ssh_public_keys = var.ssh_public_keys
}
