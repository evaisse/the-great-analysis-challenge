# syntax=docker/dockerfile:1
FROM ubuntu:24.04 AS base

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    clang \
    gzip \
    lld \
    make \
    tar \
    && rm -rf /var/lib/apt/lists/*

FROM scratch AS blood-download-amd64
ADD --checksum=sha256:48d8559540831112ae35d5699db990eec5176566eee8e3ac29505fd34e62c1e6 \
    https://github.com/anomalyco/blood/releases/download/v0.0.26/blood-0.0.26-linux-x86_64.tar.gz /blood.tar.gz

FROM scratch AS blood-download-arm64
ADD --checksum=sha256:5dfb7513c951b806aa32caf6c2bfedefd07e509571634624f5f27062ad219870 \
    https://github.com/anomalyco/blood/releases/download/v0.0.26/blood-0.0.26-linux-arm64.tar.gz /blood.tar.gz

FROM blood-download-${TARGETARCH} AS blood-download

FROM base
COPY --from=blood-download /blood.tar.gz /tmp/blood.tar.gz
RUN set -eu; \
    mkdir -p /opt/blood; \
    tar -xzf /tmp/blood.tar.gz -C /opt/blood; \
    rm -f /tmp/blood.tar.gz; \
    test -x /opt/blood/blood; \
    test -s /opt/blood/std-store/sysroot.k2

ENV PATH="/opt/blood:${PATH}"
ENV BLOOD_CC="clang"

RUN blood --version

WORKDIR /app
