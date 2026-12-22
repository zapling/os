#!/usr/bin/env bash

set -eouex pipefail

FEDORA_VERSION="$(rpm -E %fedora)"

# enable copr usage
dnf -y install dnf5-plugins

# non-free codecs etc
dnf -y install \
    "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-${FEDORA_VERSION}.noarch.rpm" \
    "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-${FEDORA_VERSION}.noarch.rpm"

dnf -y swap ffmpeg-free ffmpeg --allowerasing

dnf -y swap mesa-va-drivers mesa-va-drivers-freeworld --allowerasing
dnf -y install mesa-vdpau-drivers-freeworld || true

dnf -y install \
    gstreamer1-plugins-bad-freeworld \
    gstreamer1-plugins-ugly \
    gstreamer1-plugin-libav \
    intel-media-driver \
    pipewire-codec-aptx

# system
dnf -y copr enable duxlabs/dms
dnf -y install dms dux-greeter
dnf -y copr disable duxlabs/dms

sed -i 's/command = ".*"/command = "\/usr\/bin\/dms-greeter --command sway"/' /etc/greetd/config.toml
sed -i 's/user = ".*"/user = "greeter"/' /etc/greetd/config.toml

dnf -y install \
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

dnf -y remove \
    foot

font_version=v3.5.1
curl "https://github.com/ryanoasis/nerd-fonts/releases/download/$font_version/LiberationMono.zip" -L --output "/tmp/LiberationMono.zip" && \
    mkdir -p "/usr/local/share/fonts/nerd-fonts" && \
    unzip /tmp/LiberationMono.zip -d "/usr/local/share/fonts/nerd-fonts" && \
    fc-cache -fv

authselect disable-feature with-fingerprint

mkdir -p /usr/share/flatpak/remotes.d
curl -fsSL -o /usr/share/flatpak/remotes.d/flathub.flatpakrepo \
    https://dl.flathub.org/repo/flathub.flatpakrepo

# Flatpaks that should always be installed. `flatpak preinstall` installs
# anything listed here that's missing, and removes apps it installed earlier
# if you later delete them from this list.
mkdir -p /usr/share/flatpak/preinstall.d
cat > /usr/share/flatpak/preinstall.d/my-apps.preinstall <<'EOF'
[Flatpak Preinstall io.github.kolunmi.Bazaar]
Branch=stable

[Flatpak Preinstall com.github.tchx84.Flatseal]
Branch=stable

[Flatpak Preinstall com.slack.Slack]
Branch=stable

[Flatpak Preinstall com.spotify.Client]
Branch=stable
EOF

# Sync that list on every boot, once the network is up
cat > /usr/lib/systemd/system/flatpak-preinstall.service <<'EOF'
[Unit]
Description=Install Flatpaks listed in preinstall.d
Wants=network-online.target
After=network-online.target

[Service]
Type=oneshot
ExecStart=/usr/bin/flatpak preinstall -y --noninteractive
Restart=on-failure
RestartSec=60

[Install]
WantedBy=multi-user.target
EOF
systemctl enable flatpak-preinstall.service

cat > /usr/lib/tmpfiles.d/greetd-config.conf <<'EOF'
d /var/lib/greetd/.config 0755 greetd greetd - -
d /var/lib/greetd/.config/systemd 0755 greetd greetd - -
d /var/lib/greetd/.config/systemd/user 0755 greetd greetd
L /var/lib/greetd/.config/systemd/user/xdg-desktop-portal.service - - - - /dev/null
EOF

# Fedora 45 runs kmscon on the virtual consoles and kmscon holds the GPU.
# Make greetd take over tty1 from kmscon instead of fighting over it for the GPU.
mkdir -p /usr/lib/systemd/system/greetd.service.d
cat > /usr/lib/systemd/system/greetd.service.d/10-kmscon.conf <<'EOF'
[Unit]
Conflicts=kmsconvt@tty1.service
After=kmsconvt@tty1.service
EOF
systemctl enable greetd.service

# cleanup
dnf clean all
rm -rf /run/dnf /run/selinux-policy /var/lib/dnf/repos
