# Disaster Recovery

Vollständige Wiederherstellung des Homelabs nach einem Totalausfall oder einer Neuinstallation. Die Schritte bauen aufeinander auf.

## 1. Proxmox installieren

Bootbaren USB-Stick (z. B. mit Ventoy) mit der vorbereiteten Proxmox-ISO verwenden (`proxmox-ve_9.2-1-auto-homelab.iso`), am Server einstecken, davon booten. Die automatisierte Installation läuft selbstständig durch.

## 2. Repository klonen

Auf der Kontrollmaschine (unter Windows z. B. via WSL):

```bash
git clone https://github.com/001Marlon/homelab.git
cd homelab
```

## 3. Terraform installieren

```bash
terraform --version
# falls nicht vorhanden:
sudo snap install terraform
```

## 4. Secrets und Terraform-Variablen vorbereiten

Alle Zugangsdaten kommen aus einer zentralen, nicht versionierten Datei:

```bash
cp homelab-secrets.yml.example homelab-secrets.yml
```

`homelab-secrets.yml` öffnen und sämtliche Platzhalter mit echten Werten befüllen - SSH-Keys, Proxmox-Zugangsdaten, App-Secrets, NetBird-API-Token. Details zur Struktur: [Sicherheit](security.md).

Terraform arbeitet mit einem eingeschränkten API-Token statt mit `root@pam`. Auf einer frischen Proxmox-Installation User, Rolle und Token einmalig anlegen (auf dem Proxmox-Host):

```bash
pveum role add TerraformRole -privs "Datastore.Allocate,Datastore.AllocateSpace,Datastore.AllocateTemplate,Datastore.Audit,Pool.Allocate,SDN.Use,Sys.AccessNetwork,Sys.Audit,Sys.Console,Sys.Modify,VM.Allocate,VM.Audit,VM.Clone,VM.Config.CDROM,VM.Config.CPU,VM.Config.Cloudinit,VM.Config.Disk,VM.Config.HWType,VM.Config.Memory,VM.Config.Network,VM.Config.Options,VM.Migrate,VM.PowerMgmt,VM.Snapshot"
pveum user add terraform@pve
pveum aclmod / -user terraform@pve -role TerraformRole
pveum user token add terraform@pve github-actions-homelab-runner01 --privsep 0   --comment "GitHub Actions Runner homelab-runner01 (Terraform-Pipeline)"
```

Die ausgegebene `full-tokenid` und `value` als `proxmox_api_token: "<full-tokenid>=<value>"` in `homelab-secrets.yml` eintragen.

Terraform initialisieren (die Werte liest Terraform direkt aus `homelab-secrets.yml`, eine `terraform.tfvars` braucht es nicht):

```bash
cd infrastructure/proxmox/terraform
terraform init
```

## 5. Infrastruktur erstellen

```bash
terraform plan
terraform apply
```

Mit `yes` bestätigen. Danach existiert die Debian-VM.

## 6. Storage auf dem Proxmox-Host

Die beiden 4-TB-HDDs hängen direkt am Proxmox-Host und bilden den ZFS-Mirror
`tank`. TrueNAS gibt es nicht mehr - Pool, Samba und NFS liegen auf dem Host.

**Vorhandenen Pool importieren** (Neuaufbau mit den alten Platten):

```bash
zpool import tank          # ggf. -f, wenn der Pool zuletzt woanders lief
zpool status tank          # mirror-0, beide Platten ONLINE, keine Fehler
```

TrueNAS hatte die Datasets unter `/mnt/tank` gemountet (altroot). Fehlen nach
dem Import die Mountpoints, umstellen:

```bash
zfs set mountpoint=/mnt/tank/media tank/media
zfs set mountpoint=/mnt/tank tank
```

!!! warning
    **Kein `zpool upgrade` ausführen.** TrueNAS setzt neuere Feature-Flags; ein
    Upgrade macht den Pool für ältere OpenZFS-Versionen unlesbar.

**Neuen Pool anlegen** (leere Platten):

```bash
zpool create -o ashift=12 tank mirror \
  /dev/disk/by-id/ata-<disk1> /dev/disk/by-id/ata-<disk2>
zfs create tank/media
zfs set recordsize=1M compression=lz4 atime=off tank/media
```

Inhalt von `tank/media`: `movies`, `tv`, `music`, `downloads` usw. - alles in
einem Dataset, weil HolyArrs Hardlinks/Atomic-Moves braucht (siehe
`apps/holyarrs/docker-compose.yml`).

**Benutzer und Shares** legt die Ansible-Rolle `fileserver` an
(`playbooks/proxmox-host.yml`, siehe Schritt 10). Sie liest Pfade und
SMB-Zugang aus `homelab-secrets.yml`:

```yaml
storage:
  nfs_mounts:
    - src: "192.168.178.200:/mnt/tank/media"
      path: /homelab/data/media
  smb:
    user: marlon
    password: "<Passwort>"
```

Die Rolle legt Gruppe `media` (GID 3000) und Benutzer `marlon` (UID 3000,
nologin) an, schreibt `/etc/samba/smb.conf` (Share `media` → `/mnt/tank/media`)
und `/etc/exports` (nur `192.168.178.202`, `all_squash` auf 3000:3000), setzt
das SMB-Passwort und aktiviert `smbd`, `nmbd` und `nfs-server`.
Alles, was die Container über NFS schreiben, gehört danach UID/GID 3000 -
unabhängig davon, als wer der Container schreibt. Windows-Zugriff:
`\\192.168.178.200\media`.

Der NFS-Mount wird von der `storage`-Rolle (Schritt 10) eingehängt.

## 7. Docker-Host prüfen

```bash
ssh root@192.168.178.202
exit
```

Die Anmeldung sollte ohne Passwort funktionieren (SSH-Key aus Terraform). Falls nicht: Proxmox-, Netzwerk- und Cloud-Init-Konfiguration prüfen.

## 8. Ansible installieren

Auf der Kontrollmaschine, nicht auf dem Docker-Host:

```bash
sudo apt update
sudo apt install ansible -y
```

## 9. Verbindung testen

Das Inventory (`infrastructure/ansible/inventory/hosts.yml`) verweist auf den Docker-Host mit Hostname `homelab-debian`, IP `192.168.178.202`, SSH-Benutzer `root` und Python-Interpreter `/usr/bin/python3`.

```bash
cd infrastructure/ansible
ansible all -m ping
```

Erwartete Ausgabe:

```text
homelab-debian | SUCCESS => {
    "changed": false,
    "ping": "pong"
}
```

Erst bei erfolgreichem Test weitermachen.

## 10. Proxmox-Host und Docker-Host konfigurieren

Zuerst den Proxmox-Host selbst (Wake-on-LAN, Samba/NFS-Fileserver):

```bash
ansible-playbook playbooks/proxmox-host.yml
```

Dann den Docker-Host. Der einzelne Lauf erledigt alles:

1. `common`-Rolle: Grundpakete installieren (`ca-certificates`, `curl`, `git`, `gnupg`)
2. `docker`-Rolle: offizielles Docker-APT-Repository einrichten, Docker Engine, Docker CLI, `containerd`, Docker-Buildx-Plugin und Docker-Compose-Plugin installieren, Docker-Service aktivieren und starten
3. `storage`-Rolle:
      - `nfs-common` installieren
      - alle Shares aus `storage.nfs_mounts` mounten und in `/etc/fstab` eintragen (`_netdev,nofail,x-systemd.mount-timeout=180`)
      - den lokalen Mountpoint per `chattr +i` schreibgeschützt machen, damit ohne Share nichts auf die lokale Platte geschrieben wird
      - Docker per systemd-Drop-in (`/etc/systemd/system/docker.service.d/wait-for-nfs.conf`, `RequiresMountsFor=`) erst starten, wenn die Shares wirklich gemountet sind - sonst binden die Container nach einem Reboot den leeren lokalen Ordner statt des Shares ein. Ist der NFS-Server nicht erreichbar, startet Docker bewusst gar nicht
4. `homelab`-Rolle:
      - Repository nach `/opt/homelab` klonen
      - die Dateien der Apps dieses Hosts (`hosts/homelab-debian/apps/<app>`) nach `/homelab/apps/<app>` kopieren
      - `homelab-secrets.yml` von der Kontrollmaschine laden
      - für jede App eine `.env` rendern und nach `/homelab/apps/<app>/.env` übertragen
      - jede gefundene `docker-compose.yml` mit `docker compose up -d` starten

Ein erfolgreicher Lauf endet mit `failed=0`, `unreachable=0`. Beim erneuten Ausführen sollte `changed=0` erscheinen - das bestätigt Idempotenz.

## 11. Ergebnis prüfen

Auf dem Docker-Host prüfen, ob das Repository korrekt angekommen ist und Docker läuft:

```bash
ssh root@192.168.178.202
ls -la /opt/homelab /homelab/apps
docker --version
docker compose version
systemctl status docker
```

`/opt/homelab` sollte dieselbe Grundstruktur wie das lokale Repository haben und `/homelab/apps` einen Ordner je App, der Docker-Service sollte aktiv sein. Danach den Container-Status prüfen:

```bash
docker ps -a --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'
```

Alle Container aus [Services](services.md) sollten `Up` sein.

Der Medien-Share muss gemountet sein und die Medien enthalten:

```bash
findmnt /homelab/data/media
ls /homelab/data/media          # movies  tv  downloads
docker exec holyarrs ls /data   # dieselben Ordner im Container
```

Einzelne Rollen lassen sich per Tag gezielt ausführen, z. B. nur den Storage-Teil:

```bash
ansible-playbook playbooks/docker-host.yml --tags storage
```

!!! warning
    Wird der NFS-Mount nachträglich bei laufenden Containern eingehängt, sehen diese weiterhin den alten lokalen Ordner. Vorher `docker compose down` im betroffenen Stack, danach `docker compose up -d`.

## 12. Öffentlichen Zugriff wiederherstellen

Sobald der Docker-Host im NetBird-Mesh ist, die öffentlichen Reverse-Proxy-Services synchronisieren:

```bash
cd infrastructure/ansible
ansible-playbook playbooks/sync-reverse-proxy.yml
```

Legt alle in `homelab-secrets.yml` unter `netbird_reverse_proxy.services` gelisteten Domains neu an, falls sie nach der Neuinstallation noch nicht existieren.

!!! note
    Läuft der bestehende VPS mit NetBird-Server unverändert weiter, ist dieser Schritt meist nicht nötig - die Services zeigen bereits auf die richtige Peer-IP, sobald sich der Docker-Host neu mit dem Mesh verbindet.

## 13. Pipeline-Runner neu aufsetzen

Erst wenn Proxmox und der Docker-Host wieder laufen. Damit Pushes wieder automatisch deployt werden, braucht es den Runner-LXC. Er ist bewusst nicht Teil der Pipeline (siehe [Pipeline](pipeline.md)).

### Runner neu aufsetzen

```bash
# 1. LXC anlegen (State: terraform/bootstrap.tfstate im Secrets-Repo)
cd infrastructure/bootstrap/terraform
cp ../../../../private-homelab-secrets/terraform/bootstrap.tfstate terraform.tfstate
terraform init && terraform apply   # fragt das root-Passwort von Proxmox ab
cp terraform.tfstate ../../../../private-homelab-secrets/terraform/bootstrap.tfstate

# 2. Runner installieren und registrieren. Token (1 h gültig) im privaten Repo:
#    Settings -> Actions -> Runners -> New self-hosted runner
cd ../../ansible
ansible-playbook playbooks/github-runner.yml -e github_runner_token=<TOKEN>
```

Das Playbook richtet den Runner ein und trägt seinen Deploy-Schlüssel auf dem Debian- und dem Proxmox-Host ein. Danach den neuen State im Secrets-Repo committen.

## Kurzfassung

```text
Proxmox installieren
        ↓
Repository klonen
        ↓
homelab-secrets.yml aus der Vorlage befüllen
        ↓
Terraform erstellt die Infrastruktur
        ↓
ZFS-Pool auf dem Proxmox-Host importieren (Samba/NFS kommt per Ansible)
        ↓
Ansible konfiguriert Proxmox-Host (WoL, Samba/NFS) und Docker-Host (mountet den NFS-Share)
        ↓
Ansible rendert Secrets und startet alle Apps
        ↓
NetBird-Reverse-Proxy-Services synchronisieren
        ↓
Pipeline-Runner aufsetzen (Bootstrap)
        ↓
Homelab ist wiederhergestellt
```
