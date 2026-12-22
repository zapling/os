FROM scratch AS ctx

COPY root /root

FROM quay.io/fedora/fedora-sway-atomic:45

ARG FEDORA_VERSION="45"

# TODO: Is this even needed?
RUN dnf install -y dnf5-plugins

# Non-free codecs etc
RUN dnf install -y install \
    "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm" \
    "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm"
RUN dnf -y swap ffmpeg-free ffmpeg --allowerasing
RUN dnf -y swap mesa-va-drivers mesa-va-drivers-freeworld --allowerasing
RUN dnf -y install mesa-vdpau-drivers-freeworld || true
RUN dnf -y install \
    gstreamer1-plugins-bad-freeworld \
    gstreamer1-plugins-ugly \
    gstreamer1-plugin-libav \
    intel-media-driver \
    pipewire-codec-aptx

# System
RUN dnf -y copr enable duxlabs/dms && \
    dnf -y install dms dux-greeter && \
    dnf -y copr disable duxlabs/dms && \
    sed -i 's/command = ".*"/command = "\/usr\/bin\/dms-greeter --command sway"/' /etc/greetd/config.toml && \
    sed -i 's/user = ".*"/user = "greeter"/' /etc/greetd/config.toml

RUN mkdir -p /usr/lib/systemd/system/greetd.service.d
COPY --from=ctx --chmod=0644 /root/usr/lib/tmpfiles.d/greetd-config.conf /usr/lib/tmpfiles.d/greetd-config.conf
COPY --from=ctx --chmod=0644 /root/usr/lib/systemd/system/greetd.service.d/10-kmscon.conf /usr/lib/systemd/system/greetd.service.d/10-kmscon.conf
RUN systemctl enable greetd.service

# System fonts - Nerd Font LiberationMono aka LiterationMono
RUN font_version="v3.5.1" && \
    curl "https://github.com/ryanoasis/nerd-fonts/releases/download/$font_version/LiberationMono.zip" -L --output "/tmp/LiberationMono.zip" && \
    mkdir -p "/usr/share/fonts/nerd-fonts" && \
    unzip /tmp/LiberationMono.zip -d "/usr/share/fonts/nerd-fonts" && \
    rm -rf /tmp/LiberationMono.zip && \
    fc-cache -fv

# System - Disable fingerprint login
RUN authselect disable-feature with-fingerprint && \
    mkdir -p /usr/share/factory/var/lib/authselect && \
    mv /var/lib/authselect/checksum /usr/share/factory/var/lib/authselect/checksum && \
    printf '%s\n' \
      'd /var/lib/authselect 0755 root root -' \
      'C /var/lib/authselect/checksum - - - -' \
      > /usr/lib/tmpfiles.d/authselect-checksum.conf

# System Packages
RUN dnf -y install \
    sway \
    swaybg \
    kanshi \
    i3blocks \
    alacritty \
    thunar \
    network-manager-applet \
    pipewire pipewire-pulse pipewire-jack-audio-connection-kit pavucontrol \
    wl-clipboard \
    zsh \
    docker docker-buildkit \
    distrobox \
    firefox

# TODO: remove packages we do not want here

# Configure flatpak
RUN mkdir -p /usr/share/flatpak/remotes.d && \
    curl -fsSL -o /usr/share/flatpak/remotes.d/flathub.flatpakrepo \
        https://dl.flathub.org/repo/flathub.flatpakrepo

RUN mkdir -p /usr/share/flatpak/preinstall.d
COPY --from=ctx --chmod=0644 /root/usr/share/flatpak/preinstall.d/my-apps.preinstall /usr/share/flatpak/preinstall.d/my-apps.preinstall
COPY --from=ctx --chmod=0644 /root/usr/lib/systemd/system/flatpak-preinstall.service /usr/lib/systemd/system/flatpak-preinstall.service
RUN systemctl enable flatpak-preinstall.service

COPY --from=ctx --chmod=0644 /root/usr/lib/systemd/user/clone-os.service /usr/lib/systemd/user/clone-os.service
COPY --from=ctx --chmod=0644 /root/usr/lib/systemd/user/home-links.service /usr/lib/systemd/user/home-links.service
COPY --from=ctx --chmod=0644 /root/usr/share/andreas/home-links.conf /usr/share/andreas/home-links.conf
RUN systemctl --global enable clone-os.service home-links.service

# Inject container version into os-release
ARG VERSION
RUN test -n "$VERSION" && \
    sed -i '/^IMAGE_VERSION=/d' /usr/lib/os-release && \
    echo "IMAGE_VERSION=\"$VERSION\"" >> /usr/lib/os-release

# Clean system from runtime build files
RUN dnf clean all && \
    rm -rf \
        /var/log \
        /var/cache \
        /run/dnf \
        /run/selinux-policy \
        /var/lib/dnf/repos

RUN bootc container lint
