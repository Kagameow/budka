output "vm_name" {
  description = "Name of the created VM"
  value       = proxmox_vm_qemu.arr.name
}

output "vm_ip" {
  description = "Default IPv4 address reported by the guest agent (needs qemu-guest-agent running)"
  value       = proxmox_vm_qemu.arr.default_ipv4_address
}
