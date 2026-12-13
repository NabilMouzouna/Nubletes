variable "ssh_public_key_files" {
  description = "Public key files authorised for the ops user."
  type        = list(string)
  default     = ["~/.ssh/id_ed25519.pub"]
}

variable "ssh_public_keys" {
  description = "Extra literal public keys (e.g. the MacBook key, added later)."
  type        = list(string)
  default     = []
}

variable "kernel_modules" {
  description = "Kernel modules the containers may load (keep in sync with lab/host/vars.yml)."
  type        = list(string)
  default = [
    "overlay", "br_netfilter", "nf_conntrack", "ip_tables", "ip6_tables",
    "iptable_nat", "iptable_filter", "xt_conntrack", "wireguard",
  ]
}
