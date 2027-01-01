# ---------- Debian - Mainly used for docker to run applications ----------

resource "proxmox_virtual_environment_vm" "debian" {
  name      = local.tf.debian_vm_name
  node_name = local.tf.proxmox_node_name
  vm_id = local.tf.debian_vm_id
  description = "Debian - Managed by Terraform"

  on_boot         = true
  started         = true
  stop_on_destroy = true
  keyboard_layout = "de"

  # Startreihenfolge 2: der Runner-Container startet danach (3), siehe
  # infrastructure/bootstrap/terraform
  startup {
    order = 2
  }

  cpu {
    cores = 8
    sockets = 1
    type = "host"
  }

  # 9 GiB: Dauerlast der Container liegt bei rund 4,5 GiB, der Rest ist Reserve
  # für Lastspitzen (Immich, Paperless) und den Minecraft-Server.
  memory {
    dedicated = 9216
  }

  disk {
    datastore_id = "local-lvm"

    import_from = proxmox_download_file.debian_cloud_image.id

    interface = "virtio0"
    iothread  = true
    discard   = "on"

    size = 512
  }

  network_device {
    bridge = "vmbr0"
  }

  initialization {
    ip_config {
      ipv4 {
        address = local.tf.debian_vm_ip
        gateway = local.tf.default_gateway
      }
    }

    dns {
      servers = [local.tf.default_dns_server]
    }

    user_account {
      username = "root"
      keys     = local.ssh_public_keys
    }
  }
}