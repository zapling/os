image := "ghcr.io/zapling/os"
timestamp := `date +%Y%m%d`

build: os-container

os-container:
    podman build -t {{image}}:latest -t {{image}}:{{timestamp}} -f Containerfile .

push: push-os

push-os:
    echo "$GH_TOKEN" | podman login ghcr.io -u "$GITHUB_ACTOR" --password-stdin
    podman push {{image}}:latest
    podman push {{image}}:{{timestamp}}
