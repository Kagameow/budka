resource "proxmox_vm_qemu" "arr" {
  name        = var.vm_name
  target_node = var.target_node
  clone       = var.clone_template
  full_clone  = true

  agent   = 1
  memory  = var.vm_memory
  scsihw  = "virtio-scsi-single"
  os_type = "cloud-init"

  cpu {
    cores   = var.vm_cores
    sockets = 1
  }

  disk {
    slot    = "scsi0"
    type    = "disk"
    size    = var.vm_disk_size
    storage = var.vm_storage
    discard = true
  }

  # cloud-init drive — required for ciuser/sshkeys/ipconfig0 to take effect
  disk {
    slot    = "ide2"
    type    = "cloudinit"
    storage = var.vm_storage
  }

  network {
    id     = 0
    model  = "virtio"
    bridge = var.vm_bridge
  }

  # cloud-init
  ciuser  = var.ci_user
  sshkeys = var.ci_ssh_public_key
  ipconfig0 = var.ci_ip_config

  lifecycle {
    ignore_changes = [network]
  }
}
