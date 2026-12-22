FROM scratch AS ctx

COPY build.sh /

FROM quay.io/fedora/fedora-sway-atomic:45

RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache \
    --mount=type=cache,dst=/var/log \
    --mount=type=tmpfs,dst=/tmp \
    /ctx/build.sh

COPY . /usr/share/zapling/os

ARG VERSION
RUN test -n "$VERSION" && \
    sed -i '/^IMAGE_VERSION=/d' /usr/lib/os-release && \
    echo "IMAGE_VERSION=\"$VERSION\"" >> /usr/lib/os-release

RUN bootc container lint
