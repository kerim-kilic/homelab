# Security policy

This is the infrastructure code for my homelab, published as a portfolio alongside the articles on my website. The
homelab itself runs on a private network and is not reachable from the internet. There is no bug bounty, and I reply
on a best-effort basis.

## Reporting a problem

If you find something that looks like a security problem, please tell me privately instead of opening a public issue.
Examples: a leaked secret, credential or real internal address in this repository, or a default in the Terraform, the
Ansible playbooks, the compose files or the workflows that would leave someone's homelab exposed when they reuse it.

- Use GitHub's private vulnerability reporting: the **Security** tab of this repository, then **Report a vulnerability**.
- Or email [hello@kerim-kilic.com](mailto:hello@kerim-kilic.com).

Please say what you found, where, and how to reproduce it.

## What to expect

I'll acknowledge your report as soon as I can, fix real problems promptly, and credit you if you'd like.

## Scope

- **In scope:** the code, Terraform, Ansible, compose files and workflows in this repository.
- **Out of scope:** the software the homelab runs (Proxmox VE, Debian, Docker images and the self-hosted services
  themselves) and GitHub: please report problems in those to their maintainers. Also out of scope: any attempt to
  reach or test the homelab itself.
