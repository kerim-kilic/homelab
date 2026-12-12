# The bundled Terraform ruleset only; there is no TFLint plugin for the Proxmox provider.
plugin "terraform" {
  enabled = true
  preset  = "recommended"
}
