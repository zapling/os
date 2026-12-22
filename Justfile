image := "ghcr.io/zapling/os"

version := env_var_or_default("VERSION", `date -u +%Y.%-m.%-d-%H%M`)
revision := `git rev-parse HEAD`

get-version:
    echo "version={{version}}"

login:
    echo "$GH_TOKEN" | podman login ghcr.io -u "$GITHUB_ACTOR" --password-stdin

build: container-os

container-os:
    podman build -t "{{image}}:latest" \
            -t "{{image}}:{{version}}" \
            --label "org.opencontainers.image.revision={{revision}}" \
            --build-arg="VERSION={{version}}" \
            -f containers/Containerfile.os \
            .

push-container-os:
    podman push "{{image}}:latest"
    podman push "{{image}}:{{version}}"

container-workspace:
    podman build -t "{{image}}/workspace:latest" \
            -t "{{image}}/workspace:{{version}}" \
            --label "org.opencontainers.image.revision={{revision}}" \
            -f containers/Containerfile.workspaces \
            --target workspace \
            .

push-container-workspace:
    podman push "{{image}}/workspace:latest"
    podman push "{{image}}/workspace:{{version}}"

container-workspace-ai:
    podman build -t "{{image}}/workspace-ai:latest" \
            -t "{{image}}/workspace-ai:{{version}}" \
            --label "org.opencontainers.image.revision={{revision}}" \
            -f containers/Containerfile.workspaces \
            --target workspace-ai \
            .
push-container-workspace-ai:
    podman push "{{image}}/workspace-ai:latest"
    podman push "{{image}}/workspace-ai:{{version}}"
