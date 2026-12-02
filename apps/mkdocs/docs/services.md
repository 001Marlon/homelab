# Services

Alle Anwendungen laufen als Docker-Compose-Stack unter `/homelab/apps/<name>` auf dem Debian-Host. Quelle: die jeweilige `docker-compose.yml` im Repository.

## Öffentlich erreichbar

Diese Apps haben einen NetBird-Reverse-Proxy-Service mit eigener Domain und automatischem TLS-Zertifikat. Zusätzlich zum Login der Anwendung selbst greift standardmäßig ein gemeinsames Passwort-Gate auf Proxy-Ebene (siehe [Sicherheit](security.md)) - einzelne Apps können davon ausgenommen werden (`password_protected: false`).

| App | Domain | Host-Port | Zusatz-Passwort | Ordner |
| --- | --- | --- | --- | --- |
| Glance | marlonslk.de | 8000 | Nein (dient als öffentliche Startseite) | `apps/glance` |
| MkDocs | docs.marlonslk.de | 8001 | Ja | `apps/mkdocs` |
| Arcane | arcane.marlonslk.de | 8002 | Ja | `apps/arcane` |
| Uptime Kuma | uptime.marlonslk.de | 8003 | Ja | `apps/uptime-kuma` |
| Pelican Panel | pelican.marlonslk.de | 8005 | Nein (eigener Login, Wings braucht direkten API-Zugriff) | `apps/pelican` |
| Paperless-ngx | paperless.marlonslk.de | 8006 | Ja | `apps/paperless` |
| Immich | immich.marlonslk.de | 8007 | Ja | `apps/immich` |
| Beszel | beszel.marlonslk.de | 8009 | Ja | `apps/beszel` |
| Jellyfin | jellyfin.marlonslk.de | 8100 | Nein (eigener Login, Zusatz-Passwort stört die Jellyfin-Apps) | `apps/jellyfin` |
| Mediarium | mediarium.marlonslk.de | 8109 | Ja | `apps/mediarium` |
| Matchday | matchday.marlonslk.de | 8200 | Nein (Team-Zugriff ohne Hürde) | `/homelab/apps/matchday` auf `homelab-pi-5`, nicht in diesem Repo |

!!! warning
    Mediarium ist eine bewusste Ausnahme von der Regel, Download-Clients nur per VPN/LAN erreichbar zu machen (siehe [Sicherheit](security.md)). Das Zusatz-Passwort darf hier deshalb nicht abgeschaltet werden.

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
| SABnzbd | 8102 | `apps/sabnzbd` |

## Infrastruktur

| Komponente | Ort | Zweck |
| --- | --- | --- |
| Netbird-Client | `apps/netbird` (Debian-Host) | VPN-Mesh-Beitritt des Docker-Hosts |
| NetBird Server + Dashboard | VPS | Selbstgehostetes Management, `netbird.vps.marlonslk.de` |
| NetBird Reverse Proxy + Traefik | VPS | TLS-Terminierung und Routing für die öffentlichen Domains oben |

## Neue App hinzufügen

Siehe [Runbook](operations.md).
