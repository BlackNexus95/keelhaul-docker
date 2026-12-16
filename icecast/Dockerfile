FROM alpine:3.21

RUN apk add --no-cache icecast gettext su-exec curl

COPY entrypoint.sh /usr/local/bin/entrypoint.sh
COPY icecast.xml.template /etc/icecast/icecast.xml.template
RUN chmod +x /usr/local/bin/entrypoint.sh

EXPOSE 8000

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
