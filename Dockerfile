FROM alpine:3.19

ENV PGBOUNCER_HOME=/etc/pgbouncer
ENV PGBOUNCER_LOG=/var/log/pgbouncer
ENV PGBOUNCER_RUN=/var/run/pgbouncer

RUN apk add --no-cache \
    pgbouncer~=1.22 \
    postgresql-client \
    && rm -rf /var/cache/apk/*

RUN mkdir -p $PGBOUNCER_HOME $PGBOUNCER_LOG $PGBOUNCER_RUN \
    && chown -R pgbouncer:pgbouncer $PGBOUNCER_HOME $PGBOUNCER_LOG $PGBOUNCER_RUN

WORKDIR $PGBOUNCER_HOME

COPY pgbouncer.ini.template $PGBOUNCER_HOME/
COPY userlist.txt $PGBOUNCER_HOME/
COPY entrypoint.sh /entrypoint.sh
COPY healthcheck.sh /healthcheck.sh

RUN chmod +x /entrypoint.sh /healthcheck.sh \
    && chown -R pgbouncer:pgbouncer $PGBOUNCER_HOME $PGBOUNCER_LOG $PGBOUNCER_RUN

EXPOSE 6432

HEALTHCHECK --interval=10s --timeout=3s --start-period=15s --retries=3 \
    CMD /healthcheck.sh

USER pgbouncer

ENTRYPOINT ["/entrypoint.sh"]
CMD ["pgbouncer", "/etc/pgbouncer/pgbouncer.ini"]