#!/bin/sh
set -e

envsubst '${ICECAST_SOURCE_PASSWORD} ${ICECAST_RELAY_PASSWORD} ${ICECAST_ADMIN_USER} ${ICECAST_ADMIN_PASSWORD} ${ICECAST_HOSTNAME} ${ICECAST_MAX_CLIENTS}' \
  < /etc/icecast/icecast.xml.template > /tmp/icecast.xml

chown icecast:icecast /tmp/icecast.xml
chmod 600 /tmp/icecast.xml
chown -R icecast:icecast /var/log/icecast

exec su-exec icecast icecast -c /tmp/icecast.xml
