variable "node_name" { type = string }
variable "hostname" { type = string }
variable "vmid" { type = number }
variable "ipv4_cidr" { type = string }
variable "gateway" { type = string }
variable "bridge" { type = string }
variable "cores" { type = number }
variable "memory" { type = number }
variable "disk_gb" { type = number }
variable "tags" { type = list(string) }
variable "ssh_public_keys" { type = list(string) }

variable "image_file_id" {
  description = "Cloud image to import the OS disk from, e.g. local:import/debian-13-genericcloud-amd64.qcow2"
  type        = string
}

variable "username" {
  description = "Cloud-init user that gets the SSH keys"
  type        = string
  default     = "debian"
}

variable "extra_nics" {
  description = "Additional NICs without a gateway, e.g. a second bridge to reach an isolated network"
  type = list(object({
    bridge = string
    ip     = string # CIDR
  }))
  default = []
}

variable "datastore" {
  type    = string
  default = "local-lvm"
}
