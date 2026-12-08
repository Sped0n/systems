FROM ghcr.io/catthehacker/ubuntu:runner-latest@sha256:dafd4e866a92bd72224bbb99643c43a30e2eacdee9535412cd3249aee42186c8

USER root
RUN apt-get update \
    && apt-get install -y --no-install-recommends sqlite3 uidmap libcap2-bin \
    && chmod u-s /usr/bin/newuidmap /usr/bin/newgidmap \
    && setcap cap_setuid=ep /usr/bin/newuidmap \
    && setcap cap_setgid=ep /usr/bin/newgidmap \
    && rm -rf /var/lib/apt/lists/*
USER runner
