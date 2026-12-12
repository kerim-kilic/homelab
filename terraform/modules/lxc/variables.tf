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
variable "template" { type = string }
variable "ssh_public_keys" { type = list(string) }

variable "datastore" {
  type    = string
  default = "local-lvm"
}
