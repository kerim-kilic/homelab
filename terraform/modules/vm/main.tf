terraform {
  required_version = ">= 1.6"

  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = ">= 0.125"
    }
  }
}

resource "proxmox_virtual_environment_vm" "this" {
  node_name   = var.node_name
  vm_id       = var.vmid
  name        = var.hostname
  description = "Managed by Terraform — github.com/kerim-kilic/homelab"
  tags        = var.tags
  on_boot     = true
  started     = true

  machine       = "q35"
  scsi_hardware = "virtio-scsi-single"

  cpu {
    cores = var.cores
    type  = "x86-64-v2-AES"
  }

  memory {
    dedicated = var.memory
  }

  # OS disk, imported from the cloud image on first creation and grown to disk_gb.
  disk {
    datastore_id = var.datastore
    import_from  = var.image_file_id
    interface    = "scsi0"
    size         = var.disk_gb
    discard      = "on"
    iothread     = true
    ssd          = true
  }

  initialization {
    datastore_id = var.datastore

    # One ip_config per NIC, in the same order as the network devices below.
    # Only the first NIC gets the default gateway.
    ip_config {
      ipv4 {
        address = var.ipv4_cidr
        gateway = var.gateway
      }
    }

    dynamic "ip_config" {
      for_each = var.extra_nics
      content {
        ipv4 {
          address = ip_config.value.ip
        }
      }
    }

    user_account {
      username = var.username
      keys     = var.ssh_public_keys
    }
  }

  network_device {
    bridge = var.bridge
  }

  dynamic "network_device" {
    for_each = var.extra_nics
    content {
      bridge = network_device.value.bridge
    }
  }

  operating_system {
    type = "l26"
  }

  # Cloud images expect a serial console.
  serial_device {}

  lifecycle {
    # The image only matters at creation; a newer image must not rebuild the VM.
    ignore_changes = [disk[0].import_from]
  }
}
