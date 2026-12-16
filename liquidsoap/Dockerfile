FROM savonet/liquidsoap:v2.2.5

USER root
RUN mkdir -p /etc/liquidsoap
COPY radio.liq /etc/liquidsoap/radio.liq
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod 644 /etc/liquidsoap/radio.liq && chmod +x /usr/local/bin/entrypoint.sh

ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/entrypoint.sh"]
CMD ["/etc/liquidsoap/radio.liq"]
