FROM ghcr.io/catthehacker/ubuntu:runner-latest@sha256:5d3fe75a317690e4f24122aa245a31e40ec97acb3f46e55d53e8ba22ef0d31bf

USER root
RUN apt-get update \
    && apt-get install -y --no-install-recommends sqlite3 uidmap libcap2-bin \
    && chmod u-s /usr/bin/newuidmap /usr/bin/newgidmap \
    && setcap cap_setuid=ep /usr/bin/newuidmap \
    && setcap cap_setgid=ep /usr/bin/newgidmap \
    && rm -rf /var/lib/apt/lists/*
USER runner
