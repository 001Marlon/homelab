# Services

Alle Anwendungen laufen als Docker-Compose-Stack unter `/homelab/apps/<name>` auf dem Debian-Host. Quelle: die jeweilige `docker-compose.yml` unter `hosts/homelab-debian/apps/<name>` im Repository. Raspberry Pi und VPS werden von Hand gepflegt, die Stacks des Pi liegen unter `hosts/homelab-pi-5/apps`, siehe [Weitere Hosts](#weitere-hosts).

## Öffentlich erreichbar

Diese Apps haben einen NetBird-Reverse-Proxy-Service mit eigener Domain und automatischem TLS-Zertifikat. Zusätzlich zum Login der Anwendung selbst greift standardmäßig ein gemeinsames Passwort-Gate auf Proxy-Ebene (siehe [Sicherheit](security.md)) - einzelne Apps können davon ausgenommen werden (`password_protected: false`).

| App | Domain | Host-Port | Zusatz-Passwort | Ordner |
| --- | --- | --- | --- | --- |
| Glance | marlonslk.de | 8000 | Nein (dient als öffentliche Startseite) | `/homelab/apps/glance` auf `homelab-pi-5`, Quelle: `hosts/homelab-pi-5/apps/glance` |
| MkDocs | docs.marlonslk.de | 8001 | Ja | `hosts/homelab-debian/apps/mkdocs` |
| Arcane | arcane.marlonslk.de | 8002 | Ja | `/homelab/apps/arcane` auf `homelab-pi-5`, Quelle: `hosts/homelab-pi-5/apps/arcane` |
| Uptime Kuma | uptime.marlonslk.de | 8003 | Ja | `hosts/homelab-debian/apps/uptime-kuma` |
| Pelican Panel | pelican.marlonslk.de | 8005 | Nein (eigener Login, Wings braucht direkten API-Zugriff) | `hosts/homelab-debian/apps/pelican` |
| Paperless-ngx | paperless.marlonslk.de | 8006 | Ja | `hosts/homelab-debian/apps/paperless` |
| Immich | immich.marlonslk.de | 8007 | Ja | `hosts/homelab-debian/apps/immich` |
| Beszel | beszel.marlonslk.de | 8009 | Nein (eigener Login, Agents verbinden sich per WebSocket zum Hub) | `/homelab/apps/beszel` auf `homelab-pi-5`, Quelle: `hosts/homelab-pi-5/apps/beszel` |
| Jellyfin | jellyfin.marlonslk.de | 8100 | Nein (eigener Login, Zusatz-Passwort stört die Jellyfin-Apps) | `hosts/homelab-debian/apps/jellyfin` |
| HolyArrs | arr.marlonslk.de | 8110 | Ja | `hosts/homelab-debian/apps/holyarrs` |
| Matchday | matchday.marlonslk.de | 8200 | Nein (Team-Zugriff ohne Hürde) | `/homelab/apps/matchday` auf `homelab-pi-5`, Quelle: `hosts/homelab-pi-5/apps/matchday` |
| Home Assistant | home.marlonslk.de | 8123 | Ja (Companion-App deshalb nur per VPN/LAN) | `/homelab/apps/homeassistant` auf `homelab-pi-5`, Quelle: `hosts/homelab-pi-5/apps/homeassistant` |

!!! warning
    HolyArrs ist eine bewusste Ausnahme von der Regel, Download-Clients nur per VPN/LAN erreichbar zu machen (siehe [Sicherheit](security.md)). Das Zusatz-Passwort darf hier deshalb nicht abgeschaltet werden.

!!! note
    HolyArrs hat am 2026-12-05 Mediarium abgelöst und verwaltet die bestehende Bibliothek direkt (`/data/movies`, `/data/tv`, `/data/music`). Es teilt sich mit SABnzbd und Jellyfin das `/data`-Volume (Hardlinks), Downloads laufen über die SABnzbd-Kategorie `holyarrs`. Details im Kopf von `apps/holyarrs/docker-compose.yml`. Mediarium-Config und -Reste auf dem Share wurden am 2026-12-05 gelöscht.

Verwaltet über `infrastructure/ansible/playbooks/sync-reverse-proxy.yml`, gesteuert durch die `services`-Liste in `homelab-secrets.yml`. Ohne Angabe zeigt ein Service auf den Debian-Host; Apps auf anderen Geräten (z. B. dem Raspberry Pi) wählen ihr Ziel per `peer:`.

### Gameserver (Layer-4-Passthrough)

Spielserver sprechen kein HTTP. Ihr Service im NetBird-Reverse-Proxy hat deshalb `mode: tcp` bzw. `mode: udp` und eine feste `listen_port` auf dem VPS. Ein Passwort-Gate gibt es hier nicht. Die Gameserver selbst laufen in Pelican.

| Spiel | Domain | Protokoll | Host-Port | Hinweis |
| --- | --- | --- | --- | --- |
| Minecraft | mc.marlonslk.de | TCP | 25565 | Zeigt auf lazymc (Wake-on-Join), der echte Server läuft auf 25567 |
| Factorio | factorio.marlonslk.de | UDP | 34197 | Pelican-Allocation auf `0.0.0.0:34197`, kein Auto-Start |

!!! note
    Für jeden neuen Gameserver auf dem VPS den Port im passenden Protokoll freigeben (Firewall des Hosters, ufw, Port-Zuordnung des Proxy-Containers). Die Pelican-Allocation muss auf `0.0.0.0` lauschen, weil der Proxy über die NetBird-IP des Docker-Hosts reinkommt, nicht über die LAN-IP.

## Nur per VPN/LAN erreichbar

Bewusst nicht öffentlich, da Admin-Oberflächen bzw. Downloadclients ohne eigenes starkes Auth-Konzept:

| App | Host-Port | Ordner |
| --- | --- | --- |
| SABnzbd | 8102 | `hosts/homelab-debian/apps/sabnzbd` |
| Hermes Agent (Webapp) | 9119 (nur NetBird-IP `100.99.157.187`) | `/homelab/apps/hermes` auf `homelab-pi-5`, siehe [Hermes Agent](#hermes-agent) |

## Infrastruktur

| Komponente | Ort | Zweck |
| --- | --- | --- |
| Netbird-Client | `hosts/homelab-debian/apps/netbird` (Debian-Host) | VPN-Mesh-Beitritt des Docker-Hosts |
| Beszel-Agent | `hosts/homelab-debian/apps/beszel-agent` (Debian-Host) | RAM/CPU pro Container für Beszel, siehe [Monitoring mit Beszel](#monitoring-mit-beszel) |
| Arcane-Agent | `hosts/homelab-debian/apps/arcane-agent` (Debian-Host) | Bindet die Debian-VM an den Arcane-Manager auf dem Pi an, siehe [Verwaltung mit Arcane](#verwaltung-mit-arcane) |
| NetBird Server + Dashboard | VPS | Selbstgehostetes Management, `netbird.vps.marlonslk.de` |
| NetBird Reverse Proxy + Traefik | VPS | TLS-Terminierung und Routing für die öffentlichen Domains oben |

## Weitere Hosts

Nicht Teil der Pipeline: Die Stacks liegen ebenfalls unter `/homelab/apps/<name>`, werden aber von Hand gepflegt (`docker compose up -d` im jeweiligen Ordner). Die Compose-Dateien des Pi sind unter `hosts/homelab-pi-5/apps` versioniert, der Stand auf dem Pi wird bei Änderungen von Hand abgeglichen. Daten, `.env` und die Home-Assistant-Konfiguration liegen bewusst nicht im Repository. Der Arcane-Manager läuft auf dem Pi, siehe [Verwaltung mit Arcane](#verwaltung-mit-arcane).

!!! warning
    Jeder Host hat seinen eigenen Ordner unter `hosts/` (Name wie im Ansible-Inventory). Die Pipeline startet für `homelab-debian` nur, was in `hosts/homelab-debian/apps/` liegt. Der Arcane-Agent in `hosts/homelab-debian/apps/arcane-agent` ist der für die Debian-VM selbst. Stacks für Pi oder VPS gehören in den Ordner ihres Hosts, nie in den der Debian-VM.

### Raspberry Pi (`homelab-pi-5`)

LAN `192.168.178.104`, NetBird-Peer `homelab-pi-5`.

| Stack | Host-Port | Zweck |
| --- | --- | --- |
| `matchday` | 8200 | Aufstellungsplaner, öffentlich über `matchday.marlonslk.de` (siehe oben) |
| `glance` | 8000 | Dashboard, öffentlich über `marlonslk.de`. API-Keys für die Widgets in `.env`, Widgets sprechen die Dienste über die LAN-IP des Debian-Hosts an (Dienste auf dem Pi über `192.168.178.104`). Das Widget *Geräte* zeigt alle Systeme aus Beszel, siehe [Monitoring mit Beszel](#monitoring-mit-beszel) |
| `netbird` | - | NetBird-Client (`network_mode: host`), VPN-Mesh-Beitritt des Pi |
| `arcane` | 8002 | Arcane-Manager (Weboberfläche), öffentlich über `arcane.marlonslk.de`. Verwaltet den Pi direkt über den lokalen Docker-Socket, siehe [Verwaltung mit Arcane](#verwaltung-mit-arcane) |
| `beszel` | 8009 | Beszel-Hub (Weboberfläche) und Beszel-Agent für den Pi selbst, siehe [Monitoring mit Beszel](#monitoring-mit-beszel) |
| `homeassistant` | 8123 | Home Assistant, öffentlich über `home.marlonslk.de`. Host-Netzwerk für die Geräte-Erkennung im LAN. `config/configuration.yaml` vertraut dem Proxy aus dem NetBird-Netz (`http.trusted_proxies: 100.99.0.0/16`), ohne den Block antwortet HA über die Domain mit 400 |
| `hermes` | 9119 (NetBird-IP und über den Reverse-Proxy) | Hermes Agent von Nous Research mit eingebauter Weboberfläche (Webapp), öffentlich nur mit Nous-Login (2FA) hinter dem Zusatz-Passwort des Proxys. Siehe [Hermes Agent](#hermes-agent) |

#### Hermes Agent

KI-Agent von Nous Research (`/homelab/apps/hermes`). Es läuft das offizielle Image `nousresearch/hermes-agent`, auf eine stabile Version gepinnt (Tag in der Compose-Datei). Keine Community-WebUI, nur die eingebaute Weboberfläche. Das frühere Dashboard ist abgekündigt und abgelöst, die Webapp wird vom Gateway selbst ausgeliefert (`webapp:` in `~/.hermes/config.yaml`).

| Was | Wo / Wert |
| --- | --- |
| Netzwerk | `network_mode: host`, damit Wake-on-LAN-Broadcasts direkt ins LAN gehen |
| Daten | `~/.hermes` auf dem Pi (= `/opt/data` im Container): Konfiguration, API-Keys (`.env`), Sessions. Mit `HERMES_UID`/`HERMES_GID` = `1000` gehören die Dateien `marlon` |
| Weboberfläche | Intern `http://100.99.157.187:9119` über NetBird, von außen über die Hermes-Domain im NetBird-Reverse-Proxy (Eintrag in `homelab-secrets.yml`, Port 9119, Peer `homelab-pi-5`, mit Zusatz-Passwort). Die Domain und `webapp.public_url` stehen nur in den Secrets bzw. in `~/.hermes/config.yaml`, nicht in diesem Repo. Anmeldung überall per Nous-Konto mit 2FA (`hermes webapp register --public-url ...`): mit gesetzter `public_url` bietet die Login-Seite nur diesen Weg an, das Passwort-Login (`DASHBOARD_USER`/`DASHBOARD_PASSWORD`) greift nicht mehr |
| Gateway-API | Port 8642, lauscht nur auf `127.0.0.1` |
| SSH-Key | `~/.ssh/id_ed25519_hermes` (Kommentar `marlon-pi-hermes`), nur für den Agenten. Nur lesbar nach `/opt/data/home/.ssh/` und `/opt/data/.ssh/` gemountet (das schützt die Key-Datei, nicht die Hosts: der Key erlaubt den Login auf allen Hosts, in deren `authorized_keys` er steht). Eingetragen als `marlon` auf dem Pi und als `root` auf Proxmox-Host und VPS (jeweils von Hand in `authorized_keys`). Auf der Debian-VM als `root` über `docker_host_extra_ssh_keys` in `homelab-secrets.yml`, die Pipeline trägt ihn bei jedem Deploy ein (`roles/common`). Bewusst nicht auf dem Runner (nur GitHub) und nicht auf TrueNAS |
| Wake-on-LAN | Magic Packet per Python-Skript im Container (UDP-Broadcast an Port 9), dank `network_mode: host` |

Ersteinrichtung (API-Keys, Modell) läuft interaktiv im laufenden Container: `docker exec -it hermes hermes setup`, danach im Stack-Ordner `docker compose restart`. Kein `docker compose run` - das startet ein zweites Gateway auf demselben Port. Update: Release Notes lesen, Tag in der Compose-Datei erhöhen, dann `docker compose pull && docker compose up -d`. Vorher `~/.hermes` sichern.

!!! warning "Webapp nur mit Nous-Login öffentlich"
    Laut Hermes-Doku haben Scanner offen erreichbare Dashboards gefunden und den Agenten dazu gebracht, SSH-Keys als Hintertür zu hinterlegen. Hinter der Webapp hängt volle Kontrolle über den Agenten: Terminal, SSH-Key, Mails, Smart Home. Öffentlich ist sie deshalb nur mit diesen Bedingungen erreichbar: Anmeldung per Nous-Konto mit aktivierter 2FA (nicht per Passwort allein), das Zusatz-Passwort des Reverse-Proxys bleibt an (kein `password_protected: false`), die Webapp hört weiter nur auf Loopback und NetBird-IP, und der Agent-Key bekommt nur Zugriff auf Hosts, die er wirklich braucht. Wird die Webapp nicht mehr gebraucht oder ist der Zugang verdächtig, den Eintrag aus `netbird_reverse_proxy.services` löschen, dann entfernt der nächste Lauf die Domain.

### VPS

`vps.marlonslk.de`, Login als `root`. Alle Domains (auch `*.vps.marlonslk.de`) zeigen per DNS auf den VPS.

| Stack | Zweck |
| --- | --- |
| `netbird-reverse-proxy` | NetBird Server, Dashboard, Reverse Proxy, Traefik und CrowdSec (siehe [Infrastruktur](#infrastruktur)) |
| `marlon-salewski.de` | Persönliche Website (nginx), läuft direkt auf dem VPS. Traefik routet `marlon-salewski.de` und `www.` dorthin, ohne NetBird. Quelle: Repository `001Marlon/marlon-salewski.de` |
| `arcane-agent` | Arcane-Agent mit eigenem NetBird-Client (Peer `vps-arcane-agent`) |

Daneben läuft der Beszel-Agent als systemd-Dienst (`beszel-agent.service`), nicht als Container.

### Proxmox-Host (`homelab-pve01`)

LAN `192.168.178.200`, Login als `root`. Außer Proxmox selbst läuft hier nur der Beszel-Agent als systemd-Dienst direkt auf dem Host (`/opt/beszel-agent`, Konfiguration in `/etc/beszel-agent/env`). Er liest auch die SMART-Werte der Platten.

### Monitoring mit Beszel

Der Hub läuft auf dem Pi und ist unter `beszel.marlonslk.de` ohne Zusatz-Passwort erreichbar - Beszel hat einen eigenen Login. Jeder Agent baut die Verbindung selbst per WebSocket zum Hub auf. Die Gesamtauslastung der Hardware liefert der Agent auf dem Proxmox-Host. Der Agent in der Debian-VM zeigt zusätzlich, welcher Docker-Container wie viel RAM und CPU braucht.

| System | Agent | Hub-Adresse des Agents |
| --- | --- | --- |
| `homelab-pi-5` | Container im Stack `beszel` | `http://localhost:8009` |
| `homelab-pve01` | systemd-Dienst auf dem Proxmox-Host | `http://192.168.178.104:8009` (LAN) |
| `vps` | systemd-Dienst auf dem VPS | `https://beszel.marlonslk.de` |
| Debian-VM | Container `hosts/homelab-debian/apps/beszel-agent` (Pipeline) | `http://192.168.178.104:8009` (LAN) |

Alle Agents nutzen denselben dauerhaften Universal-Token und den öffentlichen Schlüssel des Hubs (beides in `/homelab/apps/beszel/.env` auf dem Pi, für die Debian-VM zusätzlich unter `apps.beszel-agent` in `homelab-secrets.yml`). Ein neuer Agent mit diesem Token meldet sich beim ersten Start selbst als neues System an.

**Glance-Widget *Geräte*:** Glance loggt sich als Nur-Lese-Benutzer (Rolle `readonly` in Beszel) ein und zeigt pro System Status, CPU, RAM und Disk. Ein Klick öffnet das System in Beszel. Zugangsdaten stehen als `BESZEL_USER`/`BESZEL_PASSWORD` in `/homelab/apps/glance/.env` auf dem Pi (Passwort ohne `"` und `$`). Damit der Benutzer alle Systeme sieht, läuft der Hub mit `SHARE_ALL_SYSTEMS=true`.

!!! note
    Damit der Pi Container-Speicherwerte liefert, braucht Raspberry Pi OS `cgroup_enable=memory cgroup_memory=1` in `/boot/firmware/cmdline.txt` (Neustart nötig). Ohne meldet der Agent „bad memory stats".

### Verwaltung mit Arcane

Der Manager läuft auf dem Pi (`/homelab/apps/arcane`, Daten in `./data`, `ARCANE_ENCRYPTION_KEY` in `.env`). Der Pi selbst ist die lokale Umgebung, Debian-VM und VPS hängen per Agent dran. Jeder Agent baut die Verbindung selbst zum Manager auf. `arcane.marlonslk.de` liegt hinter dem Passwort-Gate (liefert einem Agent 401), deshalb gehen alle Agents direkt auf Port 8002 des Pi.

| Umgebung | Agent | Manager-Adresse des Agents |
| --- | --- | --- |
| `homelab-pi-5` | keiner, lokaler Docker-Socket des Managers | - |
| `homelab-debian` | Container `hosts/homelab-debian/apps/arcane-agent` (Pipeline), Token unter `apps.arcane-agent` in `homelab-secrets.yml` | `http://192.168.178.104:8002` (LAN) |
| `vps` | Stack `arcane-agent` auf dem VPS mit eigenem NetBird-Client | `http://100.99.157.187:8002` (NetBird-IP des Pi) |

!!! warning
    Der Encryption-Key in `/homelab/apps/arcane/.env` auf dem Pi entschlüsselt die gespeicherten Zugangsdaten in `./data`. Beides zusammen sichern - ohne den Key ist die Datenbank wertlos.

#### Arcane-Agent auf dem VPS

Der VPS-Host selbst ist kein NetBird-Peer. Der Stack bringt deshalb einen eigenen NetBird-Client mit (Peer `vps-arcane-agent`) und erreicht darüber den Pi.

| Container | Aufgabe |
| --- | --- |
| `arcane-agent-netns` | `pause`-Container, hält den gemeinsamen Netzwerk-Namespace |
| `arcane-agent-netbird` | NetBird-Client im Namespace von `netns`. Kein Konflikt mit UDP 51820 des `netbird-proxy` |
| `arcane-agent` | Arcane-Agent im Namespace von `netns` |

!!! note
    Der `pause`-Container ist Absicht: Hängt der Agent direkt am NetBird-Container, verliert er nach dessen Neustart dauerhaft das Netzwerk, bleibt aber *healthy*. Der Healthcheck des Agents prüft nur den Prozess, nicht die Verbindung - maßgeblich ist der Status *Online* in Arcane.

#### Agent neu anbinden

Jeder Agent speichert seinen Schlüssel in `./data` (neben der `docker-compose.yml`). Geht der Ordner verloren:

1. In Arcane bei der Umgebung unter *Connection & Agent* einen neuen Enrollment-Token erzeugen.
2. VPS: Token als `ARCANE_AGENT_TOKEN` in `.env` eintragen (Rechte `600`), dann `docker compose up -d`. Debian-VM: Token unter `apps.arcane-agent` in `homelab-secrets.yml` eintragen und pushen, die Pipeline rendert die `.env` und startet den Agent neu.

Auf dem VPS braucht der NetBird-Client nur dann einen neuen Setup-Key (`NB_SETUP_KEY` in `.env`), wenn auch `./netbird` verloren ist.

## Neue App hinzufügen

Siehe [Runbook](operations.md).
