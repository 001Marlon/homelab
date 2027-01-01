# Architektur

## Überblick

```mermaid
flowchart TB
    Repo[GitHub Repository]
    Secrets[homelab-secrets.yml<br/>nur lokal, nie im Git]

    subgraph Zuhause
        Proxmox[Proxmox Host<br/>ZFS-Pool + Samba/NFS]
        Debian[Debian VM]
        Apps[Docker-Compose Apps]
        Proxmox --> Debian
        Debian --> Apps
        Pi[Raspberry Pi 5<br/>homelab-pi-5]
        PiApps[Docker-Compose Apps<br/>von Hand gepflegt]
        Pi --> PiApps
    end

    subgraph VPS
        NBServer[NetBird Server]
        NBProxy[NetBird Reverse Proxy]
        NBServer --> NBProxy
    end

    Repo -->|Terraform| Proxmox
    Repo -->|Ansible| Debian
    Secrets -->|Terraform-Werte & .env| Repo
    Apps -->|WireGuard Mesh| NBProxy
    PiApps -->|WireGuard Mesh| NBProxy
    Apps -.->|Arcane-Agent| PiApps
    Internet((Internet)) --> NBProxy
```

## Bausteine

**Proxmox** ist der physische Host zu Hause. Auf ihm läuft eine VM: Debian (Docker-Host für alle Anwendungen aus diesem Repository). Die beiden 4-TB-HDDs hängen direkt am Host als ZFS-Mirror (Pool `tank`, Dataset `tank/media`); der Host teilt die Medien per **NFS** mit der Debian-VM und per **Samba** mit dem Windows-PC. Eingerichtet wird das von der Ansible-Rolle `fileserver` (`playbooks/proxmox-host.yml`), den Pool selbst importiert man beim Neuaufbau von Hand (siehe [Disaster Recovery](disaster-recovery.md)).

**Terraform** (`infrastructure/proxmox/terraform`) erstellt die Debian-VM deklarativ - VM-ID, IP-Adresse, Disk. Die Werte liest Terraform direkt aus dem Block `terraform:` in `homelab-secrets.yml`. Läuft von der Kontrollmaschine aus, bevor der Debian-Host überhaupt existiert.

**Ansible** (`infrastructure/ansible`) konfiguriert den Debian-Host danach: installiert Docker, klont das Repository nach `/opt/homelab`, kopiert die Apps des Hosts nach `/homelab/apps`, rendert die Secrets jeder App und startet alle Docker-Compose-Stacks. Ein einzelner Playbook-Lauf reicht für den kompletten Zustand. Für den Proxmox-Host selbst gibt es `playbooks/proxmox-host.yml` (Wake-on-LAN und die Rolle `fileserver` für Samba/NFS).

**Raspberry Pi 5** (`homelab-pi-5`) ist ein zweiter Docker-Host im Heimnetz, außerhalb von Proxmox. Er ist nicht Teil von Terraform, Ansible oder der Pipeline: Seine Stacks (z. B. Matchday) werden von Hand gepflegt, ihre Compose-Dateien sind unter `hosts/homelab-pi-5/apps` versioniert. Über NetBird hängt er im selben Mesh, öffentliche Apps erreicht der Reverse Proxy per `peer:`. Er trägt außerdem die Verwaltungs- und Monitoring-Oberflächen (Arcane, Beszel, Glance), damit sie auch bei Ausfall der Debian-VM erreichbar bleiben. Debian-VM und VPS hängen per Arcane-Agent am Manager auf dem Pi. Details unter [Weitere Hosts](services.md#weitere-hosts).

**Docker Compose** startet jede Anwendung isoliert unter `/homelab/apps/<app>`. Jede App hat ihr eigenes Compose-File im Repository (`hosts/<host>/apps/<app>`) und ihre eigene, generierte `.env`-Datei. Die Daten der App liegen im selben Ordner und bleiben bei jedem Deploy unberührt.

**homelab-secrets.yml** ist die einzige Quelle für alle Zugangsdaten - Terraform-Variablen, App-Secrets, NetBird-API-Token. Liegt nur auf der Kontrollmaschine, nie im Repository. Mehr dazu unter [Sicherheit](security.md).

**NetBird** verbindet Docker-Host, Raspberry Pi und VPS über ein WireGuard-Mesh. Der VPS betreibt zusätzlich die selbstgehostete NetBird-Management-Instanz und die Reverse-Proxy-Funktion, die einzelne Apps unter eigener Domain mit automatischem TLS-Zertifikat öffentlich erreichbar macht.

## Repository-Struktur

```text
homelab/
├── hosts/
│   └── homelab-debian/      Ein Ordner pro Host, Name wie im Ansible-Inventory
│       └── apps/            Ein Ordner pro Anwendung, je ein docker-compose.yml
├── infrastructure/
│   ├── proxmox/terraform/   VM-Provisionierung
│   └── ansible/
│       ├── roles/           common, docker, storage, homelab, proxmox_wol, fileserver
│       └── playbooks/       docker-host.yml, proxmox-host.yml,
│                             github-runner.yml, sync-reverse-proxy.yml
└── homelab-secrets.yml.example
```

## Automatisierungs-Playbooks

| Playbook | Zweck |
| --- | --- |
| `docker-host.yml` | Debian-Host konfigurieren, Secrets rendern, alle Apps des Hosts starten |
| `proxmox-host.yml` | Proxmox-Host selbst konfigurieren (Wake-on-LAN, Samba/NFS-Fileserver) |
| `github-runner.yml` | GitHub-Actions-Runner einrichten (Bootstrap, nur von Hand) |
| `sync-reverse-proxy.yml` | Öffentliche NetBird-Services anlegen, aktualisieren, entfernen |

Alle sind idempotent: ein erneuter Lauf bringt den Zustand auf das, was in `homelab-secrets.yml` und dem Repository deklariert ist - unabhängig vom vorherigen Zustand.
