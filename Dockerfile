FROM postgres:16

RUN apt-get update \
 && apt-get install -y python3 python3-pip python3-dev gcc \
 && pip3 install --break-system-packages patroni[etcd,etcd3] psycopg[binary] \
 && rm -rf /var/lib/apt/lists/*

USER postgres

COPY patroni.yml /config/patroni.yml
CMD ["patroni", "/config/patroni.yml"]