ARG BASE=scratch
FROM ${BASE} AS common
COPY manifest /opt/toolchains/
RUN . /opt/toolchains/manifest && apt-get update && \
    apt-get install -y --no-install-recommends $COMMON && rm -rf /var/lib/apt/lists/*

FROM common AS bootstrap
RUN . /opt/toolchains/manifest && apt-get update && \
    apt-get install -y --no-install-recommends $BOOTSTRAP
RUN --network=none --mount=type=bind,source=go.tar.gz,target=/go.tar.gz \
    --mount=type=tmpfs,target=/tmp \
    . /opt/toolchains/manifest && \
    echo "$GO_SHA256  /go.tar.gz" | sha256sum -c - && \
    tar -C /opt -xzf /go.tar.gz && cd /opt/go/src && \
    GOCACHE=/tmp/cache GOROOT_BOOTSTRAP=/usr/lib/go ./make.bash && \
    ../bin/go version | grep -F " go$GO_VERSION "

FROM common AS tools
ARG TARGETARCH
WORKDIR /app
RUN --mount=type=bind,from=bootstrap,source=/opt/go,target=/go-source \
    cp -a /go-source /opt/go && . /opt/toolchains/manifest && \
    case "$TARGETARCH" in \
        amd64) ;; \
        arm64) TOOLS="$(echo "$TOOLS" | sed 's/crystal=[^ ]*//')" ;; \
        *) exit 1 ;; \
    esac && apt-get update && \
    apt-get install -y --no-install-recommends $TOOLS && rm -rf /var/lib/apt/lists/* && \
    dpkg-query -W > /opt/toolchains/packages
ENV PATH="/opt/go/bin:${PATH}" GOTOOLCHAIN=local GOPROXY=off
