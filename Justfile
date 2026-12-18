image := "ghcr.io/zapling/os"
timestamp := `date +%Y%m%d`

build: build-os

build-os:
    podman build -t {{image}}:latest -t {{image}}:{{timestamp}} -f Containerfile .
