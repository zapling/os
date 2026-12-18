image := "ghcr.io/zapling/os"
timestamp := `date +%Y%m%d`

build: os-container rechunk-os-container

os-container:
    sudo podman build --network=host -t {{image}}:build -f Containerfile .

rechunk-os-container:
    sudo podman run --rm --privileged \
        -v /var/lib/containers:/var/lib/containers \
        {{image}}:build \
        rpm-ostree compose build-chunked-oci --bootc --format-version=2 \
            --from={{image}}:build \
            --output=containers-storage:{{image}}:latest
    podman tag {{image}}:latest {{image}}:{{timestamp}}

push: push-os

push-os:
    echo "$GH_TOKEN" | podman login ghcr.io -u "$GITHUB_ACTOR" --password-stdin
    podman push {{image}}:latest
    podman push {{image}}:{{timestamp}}
