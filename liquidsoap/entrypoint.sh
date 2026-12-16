#!/bin/sh
set -e

PUID="${PUID:-1000}"
PGID="${PGID:-1000}"

# Liquidsoap weigert te draaien als root (UID 0); val terug op de ingebouwde liquidsoap-gebruiker
if [ "$PUID" = "0" ]; then
  echo "WARNING: PUID=0 is not supported by Liquidsoap; falling back to UID 10000 (liquidsoap)." >&2
  PUID=10000
  PGID=10001
fi

export HOME=/tmp

if [ "$(id -u)" = "0" ]; then
  mkdir -p /var/log/liquidsoap
  chown -R "${PUID}:${PGID}" /var/log/liquidsoap 2>/dev/null || true

  if ! setpriv --reuid="${PUID}" --regid="${PGID}" --clear-groups test -w /var/log/liquidsoap; then
    echo "WARNING: /var/log/liquidsoap is not writable by ${PUID}:${PGID}; disabling file logging (stdout logging remains active)." >&2
    export LOG_TO_FILE=false
  fi

  exec setpriv --reuid="${PUID}" --regid="${PGID}" --clear-groups /usr/bin/liquidsoap "$@"
else
  if [ ! -w /var/log/liquidsoap ]; then
    echo "WARNING: /var/log/liquidsoap is not writable by $(id -u):$(id -g); disabling file logging (stdout logging remains active)." >&2
    export LOG_TO_FILE=false
  fi

  exec /usr/bin/liquidsoap "$@"
fi
