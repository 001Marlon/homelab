# ---------- TrueNAS - Used for ZFS and NFS Shares and Raid Pool for HDDs ----------

resource "proxmox_virtual_environment_vm" "truenas" {
  name      = local.tf.truenas_vm_name
  node_name = local.tf.proxmox_node_name
  vm_id     = local.tf.truenas_vm_id
  description = "TrueNAS SCALE - Managed by Terraform"

  cdrom {
    file_id = proxmox_download_file.truenas_iso.id
  }

  cpu {
    cores   = 4
    sockets = 1
    type    = "host"
  }

  memory {
    dedicated = 8096
  }

  disk {
    datastore_id = "local-lvm"
    interface    = "scsi0"
    size         = 32
  }

  disk {
    datastore_id    = ""
    path_in_datastore = local.tf.truenas_hdd_ids[0]
    interface       = "scsi1"
  }

  disk {
    datastore_id    = ""
    path_in_datastore = local.tf.truenas_hdd_ids[1]
    interface       = "scsi2"
  }

  network_device {
    bridge = "vmbr0"
    model  = "virtio"
  }

  on_boot       = true
  started       = true
  stop_on_destroy = true
  keyboard_layout = "de"

  # Startet als erstes; Debian wartet up_delay Sekunden, damit die NFS-Shares
  # bereitstehen, bevor Docker auf dem Debian-Host hochfährt. 90 s reichten
  # nicht (TrueNAS braucht bis der NFS-Dienst antwortet deutlich länger).
  startup {
    order      = 1
    up_delay   = 180
    down_delay = 60
  }
}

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

  # Erst nach TrueNAS starten (NFS-Mount für den Medien-Stack), beim Herunterfahren
  # zuerst stoppen
  startup {
    order = 2
  }

  cpu {
    cores = 8
    sockets = 1
    type = "host"
  }

  memory {
    dedicated = 12288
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