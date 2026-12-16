# =============================================================================
# Liquidsoap 2.2+ configuratie: 24/7 AutoDJ + Live DJ fallback + Multi-bitrate
# =============================================================================

# Logging naar stdout (voor 'docker compose logs') én logbestand
log_to_file = environment.get(default="true", "LOG_TO_FILE") == "true"
settings.log.stdout.set(true)
settings.log.file.set(log_to_file)
if log_to_file then
  settings.log.file.path.set("/var/log/liquidsoap/radio.log")
end
settings.log.level.set(3)

# Harbor (live DJ-ingang) luistert op alle container-interfaces
settings.harbor.bind_addrs.set(["0.0.0.0"])

# Instellingen uitlezen uit environment variables (.env)
icecast_host     = environment.get(default="icecast", "ICECAST_HOST")
icecast_port     = int_of_string(environment.get(default="8000", "ICECAST_PORT"))
icecast_password = environment.get(default="changeme", "ICECAST_SOURCE_PASSWORD")
dj_password      = environment.get(default="changeme_dj", "LIVE_DJ_PASSWORD")
dj_port          = int_of_string(environment.get(default="8005", "LIVE_DJ_PORT"))

station_name     = environment.get(default="Mijn Internetradio", "STATION_NAME")
station_desc     = environment.get(default="24/7 Non-stop muziek & Live DJs", "STATION_DESCRIPTION")
station_genre    = environment.get(default="Various", "STATION_GENRE")
station_url      = environment.get(default="https://radio.jouwdomein.nl", "STATION_URL")

# -----------------------------------------------------------------------------
# 1. AutoDJ: lokale /music map (ondersteunt MP3, FLAC, OGG)
# -----------------------------------------------------------------------------
autodj = playlist(
  id="autodj_playlist",
  mode="randomize",
  reload_mode="seconds",
  reload=300,
  "/music"
)

# Crossfade tussen AutoDJ-nummers (5s overlap, 3s fade-in/out)
autodj = crossfade(
  duration=5.0,
  fade_in=3.0,
  fade_out=3.0,
  autodj
)

# -----------------------------------------------------------------------------
# 2. Live DJ-ingang (BUTT, Mixxx, VirtualDJ via Icecast2-protocol)
# -----------------------------------------------------------------------------
live = input.harbor(
  id="live_dj",
  "/live",
  port=dj_port,
  user="source",
  password=dj_password,
  buffer=2.0,
  max=10.0
)

# -----------------------------------------------------------------------------
# 3. Automatische fallback: Live DJ heeft voorrang op AutoDJ
# -----------------------------------------------------------------------------
radio = fallback(
  id="live_fallback",
  track_sensitive=false,
  [live, autodj]
)

# Garandeer 24/7 ononderbroken stream (voorkomt mount-uitval bij lege map)
radio = mksafe(radio)

# -----------------------------------------------------------------------------
# 4. Outputs naar Icecast2 (320 kbps & 128 kbps MP3)
# -----------------------------------------------------------------------------

# Hoofdstream: /stream (320 kbps MP3)
output.icecast(
  %mp3(bitrate=320, samplerate=44100, stereo=true),
  id="icecast_high",
  host=icecast_host,
  port=icecast_port,
  password=icecast_password,
  mount="/stream",
  name="#{station_name}",
  description=station_desc,
  genre=station_genre,
  url=station_url,
  public=false,
  radio
)

# Mobiele / lagere bandbreedte stream: /stream-low (128 kbps MP3)
output.icecast(
  %mp3(bitrate=128, samplerate=44100, stereo=true),
  id="icecast_low",
  host=icecast_host,
  port=icecast_port,
  password=icecast_password,
  mount="/stream-low",
  name="#{station_name} (128k)",
  description=station_desc,
  genre=station_genre,
  url=station_url,
  public=false,
  radio
)
