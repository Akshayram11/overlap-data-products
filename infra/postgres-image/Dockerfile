FROM postgres:16-bookworm
RUN apt-get update && apt-get install -y --no-install-recommends libnss-wrapper && rm -rf /var/lib/apt/lists/*
RUN mkdir -p /var/lib/postgresql/data /var/run/postgresql && chmod 0777 /var/lib/postgresql/data /var/run/postgresql
COPY arbitrary-uid-entrypoint.sh /usr/local/bin/arbitrary-uid-entrypoint.sh
RUN chmod 0755 /usr/local/bin/arbitrary-uid-entrypoint.sh
ENTRYPOINT ["/usr/local/bin/arbitrary-uid-entrypoint.sh"]
CMD ["postgres"]
