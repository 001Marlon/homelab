# Hardware

## Proxmox-Host

| Komponente | Wert |
| --- | --- |
| CPU | AMD Ryzen 7 5700G (8C/16T) |
| Mainboard | ASRock B550M-ITX/ac |
| RAM | 16 GB DDR4 (2×8 GB) |
| System-Disk | Samsung 990 PRO NVMe (1 TB) |
| Daten-Disks | 2× 4 TB HDD, ZFS-Mirror `tank` direkt am Host (~3,6 TB nutzbar) |

!!! note
    RAM-Aufteilung: Debian 9 GiB, der Runner-Container 1 GiB, bei 16 GB im Host (davon rund 14 GiB nutzbar). Seit dem Umzug von TrueNAS auf Host-ZFS (Samba/NFS direkt auf Proxmox) sind rund 5 GiB frei. Der Minecraft-Server sollte in Pelican ein eigenes Speicherlimit bekommen, sonst nimmt Java bis zu 95 % des VM-Speichers.

## Raspberry Pi (`homelab-pi-5`)

| Komponente | Wert |
| --- | --- |
| Board | Raspberry Pi 5 Model B, 4 GB RAM |
| System-Disk | SK hynix BC711 NVMe (256 GB) über NVMe-HAT, PCIe Gen 2 ×1 |
| Boot | Von der NVMe, Bootloader-`BOOT_ORDER=0xf416` (NVMe → SD → USB), `PCIE_PROBE=1` |

Seit Dezember 2026 läuft der Pi komplett von der NVMe (vorher SD-Karte). Gemessen mit fio: rund 450 MB/s sequenziell lesen und schreiben (Limit des Gen-2-Links), etwa 110.000 IOPS bei zufälligem 4k-Lesen und gut 100.000 IOPS bei zufälligem Schreiben. Die alte SD-Karte schaffte 92 MB/s lesen, 28 MB/s schreiben und unter 4.000 IOPS. `dtparam=pciex1_gen=3` in `config.txt` würde den Link verdoppeln, ist aber offiziell nicht unterstützt und bisher nicht gesetzt.

## Aufteilung

Die NVMe trägt reaktionskritische Workloads: Datenbanken, Suchindizes, App-Konfiguration. Die HDDs sind für große, weniger latenzkritische Daten reserviert: Medien, Archive, Langzeit-Speicher.

Storage-seitig I/O-intensive Apps: Immich, Paperless (beide viel Metadaten-/Datenbank-Zugriff).

## Ausbau-Reihenfolge bei Bedarf

1. NVMe-Kapazität für Metadaten/Datenbanken erweitern
2. Heiße und kalte Daten konsequenter trennen
3. Vom App-Host unabhängiges Backup-Ziel einrichten
