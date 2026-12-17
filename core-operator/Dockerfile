FROM --platform=$BUILDPLATFORM maven:3.10.3-eclipse-temurin-21@sha256:f730a52ec8fe6a7d1de467e7e06f5dc002691ef6c631ef6b7fb166f56b6e1ba2 AS build
ARG TESTCONTAINERS_KUBERNETES_IMAGE_REGISTRY
WORKDIR /src
COPY . .
# shortcut: without the test_docker_config secret the tests are skipped, because the monorepo image build
# (platform-ci-toolkit docker-buildx.yml) cannot pass build secrets; make the secret required again once it can.
RUN --mount=type=secret,id=test_docker_config \
    --mount=type=secret,id=maven_settings,target=/root/.m2/settings.xml \
    --mount=type=cache,target=/root/.m2/repository,sharing=locked \
    set -eu; \
    umask 077; \
    mkdir -p /reports; \
    if [ ! -f /run/secrets/test_docker_config ]; then \
        mvn --batch-mode --no-transfer-progress --update-snapshots -DskipTests clean verify; \
        exit 0; \
    fi; \
    docker_certificates=$(mktemp -d); \
    trap 'rm -rf "$docker_certificates"' EXIT HUP INT TERM; \
    tar -xf /run/secrets/test_docker_config -C "$docker_certificates"; \
    . "$docker_certificates/environment.sh"; \
    export DOCKER_CERT_PATH="$docker_certificates"; \
    mvn --batch-mode --no-transfer-progress --update-snapshots clean verify; \
    find . -path '*/target/surefire-reports/*' -type f -exec cp --parents '{}' /reports/ \;

FROM scratch AS artifact
COPY --from=build /reports/ /test-results/

FROM ghcr.io/netcracker/qubership-java-base:21-alpine-2.5.15@sha256:1686136b058ba54c38dfb9537eb0ac2d0d4ba8b29ccd96af5c25fa2c7c68d320 AS runtime
LABEL maintainer="qubership"
COPY --from=build --chown=10001:0 /src/service/target/quarkus-app/ /app/
EXPOSE 8080
WORKDIR /app
CMD ["/usr/bin/java", "-Xmx512m", "-jar", "/app/quarkus-run.jar"]
