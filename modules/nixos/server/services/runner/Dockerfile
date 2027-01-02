FROM ghcr.io/catthehacker/ubuntu:runner-latest@sha256:0e4121b5dae5a4af1919be8ceacdaca0d03f71d337f877eee831c36c80c02d11

USER root
RUN apt-get update \
    && apt-get install -y --no-install-recommends sqlite3 uidmap libcap2-bin \
    && chmod u-s /usr/bin/newuidmap /usr/bin/newgidmap \
    && setcap cap_setuid=ep /usr/bin/newuidmap \
    && setcap cap_setgid=ep /usr/bin/newgidmap \
    && rm -rf /var/lib/apt/lists/*
USER runner
