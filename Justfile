default:
    @just --list

fmt:
    gofmt -w ./*.go

fmt-check:
    #!/bin/sh
    set -eu
    unformatted="$(gofmt -l ./*.go)"
    if test -n "$unformatted"; then
        printf '%s\n' "$unformatted"
        exit 1
    fi

mod-check:
    go mod tidy -diff

vet:
    go vet ./...

lint:
    golangci-lint run ./...

test:
    go test -race -count=1 -timeout=2m ./...

build:
    go build -trimpath -o bin/linkding .

docker-build:
    docker build --progress=plain -t linkding:e2e .

test-docker:
    go test -count=1 -timeout=5m ./... -args -e2e-docker

ci-go: fmt-check mod-check vet lint test build

ci: ci-go show_dockerignore docker-build test-docker

# Use Docker's own context filtering so `!` rules are evaluated correctly.
show_dockerignore:
    #!/bin/sh
    set -eu
    LC_ALL=C
    export LC_ALL

    test_dir="$(mktemp -d)"
    trap 'rm -rf "$test_dir"' 0 1 2 3 15
    mkdir -p "$test_dir/context"

    docker build --file - --progress=quiet --output "type=local,dest=$test_dir/context" . >/dev/null <<-'EOF'
    # syntax=docker/dockerfile:1
    #check=skip=CopyIgnoredFile
    FROM scratch
    COPY . /context
    EOF

    find "$test_dir/context/context" -type f -print |
      sed "s#^$test_dir/context/context/##" |
      sort > "$test_dir/included"

    cat "$test_dir/included"
    printf '\n%s\n' '---'
    printf 'Total files:\t%s\n' "$(wc -l < "$test_dir/included" | awk '{print $1}')"
    printf 'Total size:\t%s\n' "$(du -sh "$test_dir/context/context" | awk '{print $1}')"
