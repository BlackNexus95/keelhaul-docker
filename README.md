# Internetradio Docker Stack (Icecast2 + Liquidsoap)

Lichtgewicht, zelf-gehoste internetradiozender op basis van **Icecast2** en **Liquidsoap 2.2+**, volledig beheerd via Docker Compose.

## Functionaliteiten

- **24/7 AutoDJ** vanuit de lokale `music/`-map met ondersteuning voor **MP3, FLAC en OGG** (automatisch herladen elke 5 minuten).
- **Crossfading** tussen AutoDJ-nummers (5s overlap, 3s fade-in/out).
- **Live DJ-overname** via BUTT, Mixxx of VirtualDJ (poort `8005`, mount `/live`) met **automatische, naadloze fallback** terug naar de AutoDJ zonder dat luisteraars worden losgekoppeld.
- **Multi-bitrate mountpoints:**
  - `/stream` — 320 kbps MP3
  - `/stream-low` — 128 kbps MP3
- **Veilig & Proxy-ready:** Alle wachtwoorden via `.env`, Icecast standaard gebonden aan `127.0.0.1:8000` voor een reverse proxy (Nginx Proxy Manager, Caddy of Traefik) met SSL/HTTPS.

## Snel starten (Deployment)

```bash
# 1. Clone deze repository
git clone https://github.com/BlackNexus95/keelhaul-docker.git
cd keelhaul-docker

# 2. Maak je .env bestand aan en stel sterke wachtwoorden in
cp .env.example .env
chmod 600 .env
nano .env

# 3. Zet bestandsrechten goed (pas aan als PUID/PGID afwijkt van huidige gebruiker)
chown -R $(id -u):$(id -g) music logs/liquidsoap

# 4. Plaats muziek (MP3, FLAC, OGG) in ./music/ en start de stack
docker compose up -d --build
```

## Deployen met Dockhand (Git Stack)

1. Maak op je Docker-host de persistente mappen aan en zet de rechten goed:
   ```bash
   sudo mkdir -p /srv/keelhaul/{music,logs/icecast,logs/liquidsoap}
   sudo chown -R 1000:1000 /srv/keelhaul/music /srv/keelhaul/logs/liquidsoap
   ```
2. Voeg in **Dockhand** onder **Git -> Repositories** deze repository toe:
   - **URL:** `https://github.com/BlackNexus95/keelhaul-docker.git`
   - **Branch:** `main`
3. Maak een nieuwe **Git Stack** aan (bijv. `keelhaul-radio`):
   - **Compose Path:** `docker-compose.yml`
   - **Build images on deploy (`--build`):** **Aanzetten** (nodig om de Icecast- en Liquidsoap-images te bouwen)
4. Voeg onder **Environment Variables** de variabelen uit `.env.example` toe met je eigen sterke wachtwoorden, absolute host-paden én het Docker-netwerk van je reverse proxy:
   - `MUSIC_DIR=/srv/keelhaul/music`
   - `LOGS_DIR=/srv/keelhaul/logs`
   - `PROXY_NETWORK=<naam-van-je-npm-netwerk>` (bijv. `proxy` of `nginx-proxy-manager_default`)
5. Klik op **Deploy**.

## Status controleren & Testen

```bash
# Controleer container-status en healthcheck
docker compose ps

# Volg de logs
docker compose logs -f

# Controleer actieve Icecast-mountpoints
curl -s http://127.0.0.1:8000/status-json.xsl | grep -o '"listenurl":"[^"]*"'
```

Streams testen (lokaal of via SSH-tunnel `ssh -L 8000:127.0.0.1:8000 user@server`):
- **320 kbps:** `http://127.0.0.1:8000/stream`
- **128 kbps:** `http://127.0.0.1:8000/stream-low`

## Live DJ instellingen (BUTT / Mixxx / VirtualDJ)

| Instelling | Waarde |
| :--- | :--- |
| **Protocol / Type** | Icecast (Icecast 2) |
| **Server / Host** | `<IP-adres of domeinnaam van je server>` |
| **Poort** | `8005` |
| **Mountpoint** | `/live` |
| **Gebruikersnaam** | `source` |
| **Wachtwoord** | Waarde van `LIVE_DJ_PASSWORD` uit `.env` |

## Reverse Proxy & SSL

### Nginx Proxy Manager (Docker op dezelfde host)

1. Zorg dat `PROXY_NETWORK` staat op hetzelfde Docker-netwerk als je Nginx Proxy Manager-container.
2. Maak in Nginx Proxy Manager een nieuwe **Proxy Host** aan:
   - **Domain Names:** jouw domeinnaam (gelijk aan `ICECAST_HOSTNAME`)
   - **Scheme:** `http`
   - **Forward Hostname / IP:** `radio-icecast`
   - **Forward Port:** `8000`
   - **SSL:** Let's Encrypt-certificaat aanvragen + **Force SSL**
3. Voeg onder het tabblad **Advanced** dit toe om proxy buffering uit te schakelen en `/admin` af te schermen:

```nginx
proxy_buffering off;
proxy_request_buffering off;
proxy_http_version 1.1;

location /admin {
    deny all;
}
```

### Nginx (handmatige configuratie op dezelfde host)

Schakel **proxy buffering** uit zodat audio realtime wordt doorgestuurd en scherm `/admin` extern af:

```nginx
location / {
    proxy_pass http://127.0.0.1:8000;
    proxy_set_header Host $host;
    proxy_set_header X-Real-IP $remote_addr;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_buffering off;
    proxy_request_buffering off;
    proxy_http_version 1.1;
}

location /admin {
    deny all;
}
```
