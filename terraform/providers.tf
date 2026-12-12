terraform {
  required_version = ">= 1.6"

  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "~> 0.125"
    }
  }

  # Local state by default. To use a remote backend (e.g. self-hosted MinIO/S3),
  # create backend.hcl (git-ignored) and run: terraform init -backend-config=backend.hcl
}

provider "proxmox" {
  endpoint  = var.proxmox_endpoint
  api_token = var.proxmox_api_token # export TF_VAR_proxmox_api_token=... — never commit it
  insecure  = var.proxmox_insecure

  ssh {
    agent    = true
    username = "root"
  }
}
