# Debian cloud image shared by every VM. Downloaded once to the Proxmox host.
# Requires the "Import" content type on the target storage (see docs/proxmox.md).
resource "proxmox_download_file" "debian_cloud" {
  count = length(var.vms) > 0 ? 1 : 0

  node_name    = var.node_name
  datastore_id = var.image_datastore
  content_type = "import"
  url          = var.vm_image_url
  file_name    = basename(var.vm_image_url)

  # The URL points at Debian's "latest" build. Without this, every new upstream build
  # makes Terraform delete and re-download the image, which needs Datastore.Allocate.
  # Existing VMs don't need a newer image; delete the file by hand to refresh it.
  overwrite = false
}
