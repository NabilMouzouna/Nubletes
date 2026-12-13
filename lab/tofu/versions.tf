terraform {
  required_version = ">= 1.6"
  required_providers {
    incus = {
      source  = "lxc/incus"
      version = "~> 1.2"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

# Local unix socket for now (/var/lib/incus/unix.socket; needs incus-admin group).
provider "incus" {}
