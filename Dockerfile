ARG IMG_TAG="alpine@sha256:116c17d8c68fa18fe4d06e6701246279c4640780f2b45d91282fa33b3bc8e3b1"
ARG CHK_TAG="v1.11.0" # govulncheck version

# == Build Stage ===============================================================

FROM golang:${IMG_TAG} AS build

ARG CHK_TAG

RUN apk update --no-cache && apk upgrade --no-cache
RUN apk add --no-cache ca-certificates git
RUN go install golang.org/x/vuln/cmd/govulncheck@${CHK_TAG}

COPY . /app

WORKDIR /app

RUN \
  # Run tests
  go test ./... && \
  # Build static binary
  CGO_ENABLED=0 go build -ldflags "-s -w" -o bin/qiita-client . && \
  # Smoke test
  ./bin/qiita-client --help && \
  # Run govulncheck
  govulncheck -mode=binary ./bin/qiita-client

# == Final Stage ===============================================================

FROM scratch

COPY --from=build \
  "/etc/ssl/certs/ca-certificates.crt" "/etc/ssl/certs/ca-certificates.crt"
COPY --from=build \
  "/app/bin/qiita-client" "/qiita-client"

WORKDIR /workspace

ENTRYPOINT ["/qiita-client"]
