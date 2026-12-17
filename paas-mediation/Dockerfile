# syntax=docker/dockerfile:1

FROM --platform=$BUILDPLATFORM golang:1.27.4@sha256:5f1b98fa02fe396ebce2a0227a0e08309e11792915b9dd2e1f71053d7e7e6666 AS build

SHELL ["/bin/bash", "-o", "pipefail", "-c"]
ARG TARGETOS
ARG TARGETARCH
ARG SOURCE_DIR=.
ARG BOOTSTRAP_DIR=
ARG GOPROXY=https://proxy.golang.org,direct
ARG GOSUMDB=sum.golang.org
ENV CGO_ENABLED=0 GOTOOLCHAIN=local GOFLAGS=-p=2 GOMAXPROCS=2 GOMEMLIMIT=1GiB

WORKDIR /src/${SOURCE_DIR}/paas-mediation-service
COPY ${SOURCE_DIR}/paas-mediation-service/ .
RUN --mount=type=cache,target=/go/pkg/mod \
    --mount=type=cache,id=paas-mediation-go-build,target=/root/.cache/go-build \
    mkdir -p /reports && \
    go test -mod=readonly -v -count=1 -timeout=15m -coverprofile=/reports/coverage.out ./... 2>&1 | tee /reports/unit-tests.log

RUN --mount=type=bind,target=/build-context \
    --mount=type=cache,target=/go/pkg/mod \
    --mount=type=cache,id=paas-mediation-go-build,target=/root/.cache/go-build \
    set -eu; \
    mkdir -p /out; \
    cp application.yaml docs/swagger.json docs/swagger.yaml /out/; \
    if [[ -n "$BOOTSTRAP_DIR" ]]; then \
        cp -a "/build-context/$BOOTSTRAP_DIR" /src/private; \
        cd /src/private; \
        go test -mod=readonly -v -count=1 -timeout=15m ./... 2>&1 | tee /reports/bootstrap-tests.log; \
        cp application.yaml policies.conf /out/; \
    fi; \
    GOOS="$TARGETOS" GOARCH="$TARGETARCH" go build -mod=readonly -o /out/paas-mediation .; \
    go version -m /out/paas-mediation > /reports/build-info.txt; \
    chmod 555 /out/paas-mediation; \
    chmod 444 /out/*.yaml /out/*.json; \
    if [[ -f /out/policies.conf ]]; then chmod 444 /out/policies.conf; fi

FROM scratch AS artifact
COPY --from=build /reports/ /test-results/

FROM ghcr.io/netcracker/qubership-core-base:alpine-2.6.2@sha256:e8f95ea40d06ac086ab2e378d610ffd1e8df1c79bbd475af299800551de7a766 AS run
COPY --chown=10001:0 --from=build /out/ /app/
WORKDIR /app
CMD ["/app/paas-mediation"]
