#!/usr/bin/env bash

set -eouex pipefail

dnf5 -y install dnf5-plugins

# Dux Modular Shell
dnf5 -y copr enable duxlabs/dms
dnf5 -y install dms dux-greeter
dnf5 -y copr disable duxlabs/dms

authselect disable-feature with-fingerprint
