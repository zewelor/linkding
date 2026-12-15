FROM --platform=$BUILDPLATFORM golang:1.27.5-alpine3.24@sha256:73ccbb50bd7aee45389a12248d61e76f144a841429551fd6208201b535b09868 AS build

ARG TARGETOS
ARG TARGETARCH

WORKDIR /src

COPY go.mod go.sum ./
RUN go mod download

COPY main.go cli.go schema.go ./
COPY docs/cli-core.md ./docs/cli-core.md
RUN CGO_ENABLED=0 GOOS=${TARGETOS} GOARCH=${TARGETARCH} \
    go build -trimpath -ldflags="-s -w" -o /out/linkding .

FROM scratch

LABEL org.opencontainers.image.source="https://github.com/zewelor/linkding"

COPY --from=build /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/ca-certificates.crt
COPY --from=build /out/linkding /usr/local/bin/linkding

USER 65532:65532

ENTRYPOINT ["/usr/local/bin/linkding"]
CMD ["mcp"]
