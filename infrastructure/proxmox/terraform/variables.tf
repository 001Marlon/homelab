# Alle Einstellungen kommen direkt aus dem Block "terraform:" in
# homelab-secrets.yml (Repo-Root, gitignored), genau wie beim Bootstrap.
# Eine terraform.tfvars gibt es nicht mehr. Fehlt ein Schlüssel, bricht
# terraform plan mit "Unsupported attribute" ab.

variable "secrets_file" {
  type    = string
  default = "../../../homelab-secrets.yml"
}

locals {
  tf = yamldecode(file(var.secrets_file)).terraform

  # War vorher eine Variable mit sensitive = true: bleibt aus dem Plan-Output
  # (und damit aus der Job-Zusammenfassung) heraus.
  ssh_public_keys = sensitive(local.tf.ssh_public_keys)
}
