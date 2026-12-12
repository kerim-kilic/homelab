variable "proxmox_endpoint" {
  description = "Proxmox API URL, e.g. https://pve.lan:8006/"
  type        = string
}

variable "proxmox_api_token" {
  description = "API token in the form user@realm!tokenid=secret"
  type        = string
  sensitive   = true
}

variable "proxmox_insecure" {
  description = "Skip TLS verification (self-signed Proxmox cert)"
  type        = bool
  default     = true
}

variable "node_name" {
  description = "Proxmox node to deploy onto"
  type        = string
  default     = "pve"
}

variable "gateway" {
  description = "Default gateway for guests"
  type        = string
}

variable "ssh_public_keys" {
  description = "Public keys injected into every guest"
  type        = list(string)
}

variable "lxc_template" {
  description = "LXC template volume id"
  type        = string
  default     = "local:vztmpl/debian-12-standard_12.7-1_amd64.tar.zst"
}

variable "containers" {
  description = "All LXC guests, keyed by hostname. This map is the single source of truth for sizing."
  type = map(object({
    vmid    = number
    ip      = string # CIDR, e.g. 10.10.0.21/24
    cores   = optional(number, 1)
    memory  = optional(number, 1024)
    disk_gb = optional(number, 8)
    bridge  = optional(string, "vmbr0")
    tags    = optional(list(string), [])
  }))
}

variable "vm_image_url" {
  description = "Cloud image every VM's OS disk is imported from"
  type        = string
  default     = "https://cloud.debian.org/images/cloud/trixie/latest/debian-13-genericcloud-amd64.qcow2"
}

variable "image_datastore" {
  description = "Storage the cloud image is downloaded to; must allow the Import content type"
  type        = string
  default     = "local"
}

variable "vms" {
  description = "All full VMs, keyed by hostname. Same idea as `containers`."
  type = map(object({
    vmid    = number
    ip      = string # CIDR
    cores   = optional(number, 2)
    memory  = optional(number, 4096)
    disk_gb = optional(number, 20)
    bridge  = optional(string, "vmbr0")
    tags    = optional(list(string), [])
    extra_nics = optional(list(object({
      bridge = string
      ip     = string
    })), [])
  }))
  default = {}
}
