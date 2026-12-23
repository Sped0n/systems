FROM ghcr.io/catthehacker/ubuntu:runner-latest@sha256:b0644acb2a7e064b888dd7304c991266a47c9797c3be604d8a42ff6781fffb31

USER root
RUN apt-get update \
    && apt-get install -y --no-install-recommends sqlite3 uidmap libcap2-bin \
    && chmod u-s /usr/bin/newuidmap /usr/bin/newgidmap \
    && setcap cap_setuid=ep /usr/bin/newuidmap \
    && setcap cap_setgid=ep /usr/bin/newgidmap \
    && rm -rf /var/lib/apt/lists/*
USER runner
