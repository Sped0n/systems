FROM ghcr.io/catthehacker/ubuntu:runner-latest@sha256:00c636b4fd461c25ea5073c59b7a3a162996e030b581df2b824fb795a8312291

USER root
RUN apt-get update \
    && apt-get install -y --no-install-recommends sqlite3 uidmap libcap2-bin \
    && chmod u-s /usr/bin/newuidmap /usr/bin/newgidmap \
    && setcap cap_setuid=ep /usr/bin/newuidmap \
    && setcap cap_setgid=ep /usr/bin/newgidmap \
    && rm -rf /var/lib/apt/lists/*
USER runner
