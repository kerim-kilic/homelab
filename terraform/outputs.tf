output "containers" {
  description = "Hostname -> IP, handy for generating the Ansible inventory"
  value       = { for name, c in module.lxc : name => c.ipv4 }
}

output "vms" {
  description = "Hostname -> IP of the full VMs"
  value       = { for name, v in module.vm : name => v.ipv4 }
}
