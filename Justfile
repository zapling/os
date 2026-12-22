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
    podman build -t "{{image}}/workstation:latest" \
            -t "{{image}}/workstation:{{version}}" \
            --label "org.opencontainers.image.revision={{revision}}" \
            -f containers/Containerfile.workspaces \
            --target workspace \
            .

push-container-workspace:
    podman push "{{image}}/workstation:latest"
    podman push "{{image}}/workstation:{{version}}"

container-workspace-ai:
    podman build -t "{{image}}/workstation-ai:latest" \
            -t "{{image}}/workstation-ai:{{version}}" \
            --label "org.opencontainers.image.revision={{revision}}" \
            -f containers/Containerfile.workspaces \
            --target workspace-ai \
            .
push-container-workspace-ai:
    podman push "{{image}}/workstation-ai:latest"
    podman push "{{image}}/workstation-ai:{{version}}"
#
# # os-container:
# #
# # push: push-os
# #
# # push-os:
# #     echo "$GH_TOKEN" | podman login ghcr.io -u "$GITHUB_ACTOR" --password-stdin
# #     podman push {{image}}:latest
# #     podman push {{image}}:{{timestamp}}
