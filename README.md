# 🏠 homelab

Infrastructure-as-code for my self-hosted homelab: a Proxmox VE host running LXC containers and VMs,
provisioned with **Terraform** and configured with **Ansible**. The goal is that every service here is
reproducible from this repo: `terraform apply` builds the guest, `ansible-playbook` makes it useful.

> **Work in progress.** The repository is being built up one piece at a time, alongside the articles
> on [my website](https://kerim-kilic.com/) that describe it.

## Stack

Proxmox VE · Terraform (`bpg/proxmox`) · Ansible · Docker Compose · Debian 12
