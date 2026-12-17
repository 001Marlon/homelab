<p align="center">
  <img src=".github/assets/banner.png" alt="homelab – mein Zuhause als Code" width="100%">
</p>

<p align="center">
  <a href="https://github.com/001Marlon/homelab/actions/workflows/trigger-deploy.yml"><img src="https://img.shields.io/github/actions/workflow/status/001Marlon/homelab/trigger-deploy.yml?branch=main&style=flat-square&label=deploy&labelColor=1C201F&color=5CC8B8" alt="Deploy"></a>
  <img src="https://img.shields.io/badge/Proxmox-VE-5CC8B8?style=flat-square&logo=proxmox&logoColor=E6ECEA&labelColor=1C201F" alt="Proxmox">
  <img src="https://img.shields.io/badge/Terraform-IaC-5CC8B8?style=flat-square&logo=terraform&logoColor=E6ECEA&labelColor=1C201F" alt="Terraform">
  <img src="https://img.shields.io/badge/Ansible-Config-5CC8B8?style=flat-square&logo=ansible&logoColor=E6ECEA&labelColor=1C201F" alt="Ansible">
  <img src="https://img.shields.io/badge/Docker-Compose-5CC8B8?style=flat-square&logo=docker&logoColor=E6ECEA&labelColor=1C201F" alt="Docker Compose">
  <img src="https://img.shields.io/badge/NetBird-WireGuard-5CC8B8?style=flat-square&logo=wireguard&logoColor=E6ECEA&labelColor=1C201F" alt="NetBird">
  <img src="https://img.shields.io/badge/Raspberry%20Pi-5-5CC8B8?style=flat-square&logo=raspberrypi&logoColor=E6ECEA&labelColor=1C201F" alt="Raspberry Pi 5">
</p>

<p align="center">
  <a href="#überblick"><b>Überblick</b></a> ·
  <a href="#was-hier-läuft"><b>Apps</b></a> ·
  <a href="#so-kommt-eine-änderung-ins-homelab"><b>Pipeline</b></a> ·
  <a href="#repository-aufbau"><b>Aufbau</b></a> ·
  <a href="#dokumentation"><b>Doku</b></a>
</p>

---

Dieses Repository ist die **einzige Quelle der Wahrheit** für mein Homelab. Hier steht, welche VMs es gibt, wie die Server eingerichtet sind und welche Apps darauf laufen. Ein `git push` genügt: Eine Pipeline rollt die Änderung im Heimnetz aus, ohne dass von außen ein Port offen sein muss.

Alles hier ist öffentlich und enthält **keine Zugangsdaten**. Die liegen in einer einzigen Datei in einem privaten Repository (siehe [Secrets](#secrets)).

## Inhalt

- [Überblick](#überblick)
- [Was hier läuft](#was-hier-läuft)
- [Hardware](#hardware)
- [So kommt eine Änderung ins Homelab](#so-kommt-eine-änderung-ins-homelab)
- [Repository-Aufbau](#repository-aufbau)
- [Secrets](#secrets)
- [Häufige Aufgaben](#häufige-aufgaben)
- [Dokumentation](#dokumentation)

## Überblick

<p align="center">
  <img src=".github/assets/topology.png" alt="Topologie: Internet über den VPS und das NetBird-Mesh zu Proxmox und Raspberry Pi" width="100%">
</p>

| Ebene | Werkzeug | Aufgabe |
| --- | --- | --- |
| Hardware | **Proxmox VE** | Physischer Host zu Hause, trägt Debian-VM, TrueNAS und den Runner |
| VMs | **Terraform** | Erstellt die VMs deklarativ: IDs, Adressen, Platten |
| Server | **Ansible** | Installiert Docker, rendert die `.env` jeder App, startet alle Stacks |
| Apps | **Docker Compose** | Ein Ordner pro App unter `hosts/<host>/apps/<app>` |
| Zugriff | **NetBird** | WireGuard-Mesh zwischen allen Hosts, Reverse Proxy mit TLS auf dem VPS |

Ausführlich: [Architektur](hosts/homelab-debian/apps/mkdocs/docs/platform.md)

## Was hier läuft

● = über eine eigene Domain öffentlich erreichbar (mit Login und meist zusätzlichem Passwort-Gate), ○ = nur über VPN oder LAN.

| | App | Wofür | Host |
| :---: | --- | --- | --- |
| ● | [Immich](https://immich.app) | Fotos und Videos | Debian VM |
| ● | [Paperless-ngx](https://docs.paperless-ngx.com) | Dokumente scannen, durchsuchen, ablegen | Debian VM |
| ● | [Jellyfin](https://jellyfin.org) | Filme, Serien und Musik streamen | Debian VM |
| ● | HolyArrs | Mediathek verwalten | Debian VM |
| ○ | [SABnzbd](https://sabnzbd.org) | Downloads | Debian VM |
| ● | [Pelican](https://pelican.dev) | Gameserver: Minecraft mit Wake-on-Join, Factorio | Debian VM |
| ● | [Uptime Kuma](https://github.com/louislam/uptime-kuma) | Erreichbarkeit aller Dienste | Debian VM |
| ● | [MkDocs](https://www.mkdocs.org) | Die Doku zu diesem Homelab | Debian VM |
| ● | [Glance](https://github.com/glanceapp/glance) | Startseite mit Status aller Geräte | Raspberry Pi |
| ● | [Home Assistant](https://www.home-assistant.io) | Smart Home | Raspberry Pi |
| ● | [Matchday](https://github.com/001Marlon/matchday) | Aufstellungsplaner fürs Kicker-Team | Raspberry Pi |
| ● | [Wyoming Microsoft STT](https://github.com/hugobloem/wyoming-microsoft-stt) | Spracherkennung (Azure) für Home Assistant | Raspberry Pi |
| ● | [Arcane](https://github.com/getarcaneapp/arcane) | Docker auf allen Hosts verwalten | Raspberry Pi |
| ● | [Beszel](https://beszel.dev) | Monitoring: CPU, RAM, Platten, Container | Raspberry Pi |
| ○ | [Hermes Agent](https://github.com/NousResearch/hermes-agent) | KI-Agent mit Zugriff auf die Hosts | Raspberry Pi |

Dazu kommen auf jedem Host NetBird sowie Agents für Beszel und Arcane. Ports, Domains und Besonderheiten jeder App: [Services](hosts/homelab-debian/apps/mkdocs/docs/services.md)

> [!NOTE]
> Verwaltung und Monitoring laufen bewusst auf dem Raspberry Pi und nicht in der Debian-VM. So bleiben sie erreichbar, wenn die VM oder der ganze Proxmox-Host ausfällt.

## Hardware

<table>
<tr>
<td width="50%" valign="top">

**Proxmox-Host**

| | |
| --- | --- |
| CPU | AMD Ryzen 7 5700G (8C/16T) |
| RAM | 16 GB DDR4 |
| System | Samsung 990 PRO NVMe, 1 TB |
| Daten | 2× 4 TB HDD |

</td>
<td width="50%" valign="top">

**Raspberry Pi 5**

| | |
| --- | --- |
| RAM | 4 GB |
| System | NVMe über HAT, 256 GB |
| Boot | NVMe → SD → USB |
| Tempo | ~450 MB/s, ~110k IOPS |

</td>
</tr>
</table>

Dazu ein kleiner **VPS** als einziger Einstieg von außen. Details und Ausbaupläne: [Hardware](hosts/homelab-debian/apps/mkdocs/docs/hardware.md)

## So kommt eine Änderung ins Homelab

<p align="center">
  <img src=".github/assets/pipeline.png" alt="Pipeline: Push, Trigger deploy, Deploy auf dem Runner, dann Ansible und Terraform" width="100%">
</p>

1. **Push auf `main`** in diesem Repository oder im privaten Secrets-Repository.
2. **Trigger deploy** läuft in der GitHub-Cloud und stößt nur den Deploy im privaten Repository an. Pull Requests, auch von Forks, lösen nichts aus.
3. **Deploy** läuft auf einem eigenen Runner im Heimnetz. Er verbindet sich nur ausgehend zu GitHub, im Router ist kein Port offen.
4. Ansible rollt die Apps aus und gleicht die öffentlichen Domains im NetBird-Reverse-Proxy ab, Terraform zeigt den Plan. Ein Terraform-Apply passiert nur per Klick.

Jeder Lauf ist idempotent: Er bringt alles auf den Stand, der hier deklariert ist, egal wie es vorher aussah. Mehr dazu: [Pipeline](hosts/homelab-debian/apps/mkdocs/docs/pipeline.md)

## Repository-Aufbau

```text
homelab/
├── hosts/                        Ein Ordner pro Host, Name wie im Ansible-Inventory
│   ├── homelab-debian/apps/      Stacks der Debian-VM, werden von der Pipeline ausgerollt
│   │   └── mkdocs/docs/          Die komplette Dokumentation
│   └── homelab-pi-5/apps/        Stacks des Raspberry Pi, von Hand gepflegt
├── infrastructure/
│   ├── proxmox/terraform/        VMs auf dem Proxmox-Host
│   ├── proxmox/installer/        Vorlage für die automatische Proxmox-Installation
│   ├── bootstrap/terraform/      Der Runner selbst (verwaltet sich nicht selbst)
│   └── ansible/
│       ├── playbooks/            docker-host, proxmox-host, github-runner, sync-reverse-proxy
│       └── roles/                common, docker, storage, homelab, proxmox_wol
├── .github/workflows/            Trigger deploy
└── homelab-secrets.yml.example   Vorlage für alle Zugangsdaten
```

## Secrets

Alle Zugangsdaten stehen in **einer** Datei, `homelab-secrets.yml`: Terraform-Werte, App-Secrets, Domains, NetBird-Token.

- Sie wird **nie** in dieses Repository committet (`.gitignore`).
- Die Pipeline holt sie pro Lauf aus dem privaten Repository und löscht sie danach.
- Ansible rendert daraus die `.env` jeder App, Terraform liest seinen Block direkt.
- Welche Werte es gibt, zeigt die Vorlage [`homelab-secrets.yml.example`](homelab-secrets.yml.example).

Mehr dazu: [Sicherheit](hosts/homelab-debian/apps/mkdocs/docs/security.md)

## Häufige Aufgaben

| Ich will … | So geht's |
| --- | --- |
| eine neue App hinzufügen | Ordner `hosts/<host>/apps/<app>` mit `docker-compose.yml` anlegen, pushen. Schritt für Schritt im [Runbook](hosts/homelab-debian/apps/mkdocs/docs/operations.md) |
| eine App öffentlich machen | Eintrag unter `netbird_reverse_proxy.services` in den Secrets, bei anderen Geräten mit `peer:` |
| eine VM ändern | Terraform-Datei anpassen, pushen, Plan prüfen, *Terraform apply* klicken |
| Images aktualisieren | passiert automatisch bei jedem Deploy und sonntags um 03:00 UTC |
| alles neu aufbauen | [Disaster Recovery](hosts/homelab-debian/apps/mkdocs/docs/disaster-recovery.md), vom leeren Server bis zum laufenden Homelab |

## Dokumentation

Die ausführliche Doku liegt als MkDocs-Seite in [`hosts/homelab-debian/apps/mkdocs/docs`](hosts/homelab-debian/apps/mkdocs/docs) und lässt sich auch direkt hier auf GitHub lesen.

| Seite | Inhalt |
| --- | --- |
| [Architektur](hosts/homelab-debian/apps/mkdocs/docs/platform.md) | Aufbau von Proxmox bis zur einzelnen App |
| [Hardware](hosts/homelab-debian/apps/mkdocs/docs/hardware.md) | Server, Platten, Aufteilung |
| [Services](hosts/homelab-debian/apps/mkdocs/docs/services.md) | Alle Apps mit Port, Domain und Zugang |
| [Runbook](hosts/homelab-debian/apps/mkdocs/docs/operations.md) | Updates, neue App, neuer Proxy-Eintrag |
| [Pipeline](hosts/homelab-debian/apps/mkdocs/docs/pipeline.md) | GitHub Actions, Runner, Störungen |
| [Sicherheit](hosts/homelab-debian/apps/mkdocs/docs/security.md) | Secrets und Zugriffsschutz |
| [Disaster Recovery](hosts/homelab-debian/apps/mkdocs/docs/disaster-recovery.md) | Wiederherstellung nach Totalausfall |
