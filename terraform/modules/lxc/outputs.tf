output "ipv4" {
  value = split("/", var.ipv4_cidr)[0]
}
