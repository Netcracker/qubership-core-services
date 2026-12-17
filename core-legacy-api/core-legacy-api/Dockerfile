# syntax=docker/dockerfile:1

FROM --platform=$BUILDPLATFORM golang:1.27.4@sha256:5f1b98fa02fe396ebce2a0227a0e08309e11792915b9dd2e1f71053d7e7e6666 AS build
ARG TARGETOS
ARG TARGETARCH
ARG SOURCE_DIR=.
# An alternate Go entrypoint is used only when explicitly supplied by the caller.
ARG BOOTSTRAP_DIR=
ARG GOPROXY=https://proxy.golang.org,direct
ARG GOSUMDB=sum.golang.org
ENV CGO_ENABLED=0 GOTOOLCHAIN=local GONOPROXY=none \
    GOMAXPROCS=2 GOMEMLIMIT=1GiB GOFLAGS=-p=2
WORKDIR /src/${SOURCE_DIR}
COPY ${SOURCE_DIR}/ ./
RUN --mount=type=bind,target=/build-context \
    --mount=type=cache,target=/go/pkg/mod \
    --mount=type=cache,id=core-legacy-api-go-build,target=/root/.cache/go-build \
    --mount=type=secret,id=test_docker_config,required=true \
    sh .docker/with-test-docker.sh bash .docker/build.sh

FROM scratch AS artifact
COPY --from=build /reports/ /test-results/

FROM ghcr.io/netcracker/qubership-core-base:alpine-2.6.2@sha256:e8f95ea40d06ac086ab2e378d610ffd1e8df1c79bbd475af299800551de7a766 AS run
WORKDIR /app
COPY --from=build --chown=10001:0 /out/ /app/
USER 10001
CMD ["/app/core-legacy-api"]
