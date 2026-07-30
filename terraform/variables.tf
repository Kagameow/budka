# --- Proxmox provider connection ---
variable "pm_api_url" {
  type        = string
  description = "Proxmox API URL, e.g. https://proxmoxhost:8006/api2/json"
}

variable "pm_api_token_id" {
  type        = string
  description = "Proxmox API token ID, e.g. terraform@pam!terraform"
}

variable "pm_api_token_secret" {
  type        = string
  description = "Proxmox API token secret"
  sensitive   = true
}

variable "pm_tls_insecure" {
  type        = bool
  description = "Skip TLS verification (fine for a homelab with self-signed certs)"
  default     = true
}

# --- VM placement ---
variable "target_node" {
  type        = string
  description = "Proxmox node to create the VM on"
  default     = "budka"
}

variable "clone_template" {
  type        = string
  description = "Name of the template/VM to clone (an Ubuntu cloud-init template)"
  default     = "ubuntu-cloud"
}

# --- VM specs ---
variable "vm_name" {
  type        = string
  description = "Name of the arr-stack VM"
  default     = "arr-stack"
}

variable "vm_cores" {
  type        = number
  description = "vCPU cores"
  default     = 4
}

variable "vm_memory" {
  type        = number
  description = "RAM in MB"
  default     = 8192
}

variable "vm_disk_size" {
  type        = string
  description = "Root disk size"
  default     = "40G"
}

variable "vm_storage" {
  type        = string
  description = "Proxmox storage pool for the VM disk"
  default     = "local-lvm"
}

variable "vm_bridge" {
  type        = string
  description = "Network bridge"
  default     = "vmbr0"
}

# --- Cloud-init (optional but handy for a static IP + your SSH key) ---
variable "ci_user" {
  type        = string
  description = "cloud-init default user"
  default     = "ubuntu"
}

variable "ci_ssh_public_key" {
  type        = string
  description = "SSH public key injected into the VM via cloud-init"
  default     = ""
}

variable "ci_ip_config" {
  type        = string
  description = "cloud-init ipconfig0, e.g. ip=192.168.2.50/24,gw=192.168.2.1 (or 'dhcp')"
  default     = "dhcp"
}
