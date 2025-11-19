#!/usr/bin/env bash

# Copyright (c) 2021-2025 community-scripts ORG
# Author: Arian Nasr (arian-nasr)
# License: MIT | https://github.com/community-scripts/ProxmoxVE/raw/main/LICENSE
# Source: https://www.freepbx.org/
# 
# Fixed version to address Debian 13 upgrade issue
# See: https://github.com/FreePBX/sng_freepbx_debian_install/issues/189
# See: https://github.com/FreePBX/issue-tracker/issues/828

source /dev/stdin <<<"$FUNCTIONS_FILE_PATH"
color
verb_ip6
catch_errors
setting_up_container
network_check
update_os

msg_info "Ensuring Debian 12 (Bookworm) Sources"
# Fix any sources that might use "stable" instead of "bookworm"
# This prevents automatic upgrade to Debian 13 (Trixie)
if [ -f /etc/apt/sources.list ]; then
    $STD sed -i 's/stable/bookworm/g' /etc/apt/sources.list
fi

# Fix any sources.list.d files that might use "stable"
if [ -d /etc/apt/sources.list.d ]; then
    $STD find /etc/apt/sources.list.d -type f -name "*.list" -exec sed -i 's/stable/bookworm/g' {} \;
fi

# Ensure we're really on Debian 12
if [ -f /etc/os-release ]; then
    DEBIAN_VERSION=$(grep -oP '(?<=VERSION_CODENAME=).*' /etc/os-release)
    if [ "$DEBIAN_VERSION" != "bookworm" ]; then
        msg_error "This script requires Debian 12 (Bookworm). Detected: $DEBIAN_VERSION"
        exit 1
    fi
fi

msg_ok "Debian 12 (Bookworm) Sources Confirmed"

msg_info "Updating Package Lists"
$STD apt-get update
msg_ok "Updated Package Lists"

msg_info "Downloading FreePBX Installer"
$STD curl -fsSL https://raw.githubusercontent.com/FreePBX/sng_freepbx_debian_install/master/sng_freepbx_debian_install.sh -o /opt/sng_freepbx_debian_install.sh
$STD chmod +x /opt/sng_freepbx_debian_install.sh
msg_ok "Downloaded FreePBX Installer"

msg_info "Installing FreePBX (Patience - This may take 20-30 minutes)"
# Run the FreePBX installer
# Note: The official installer now has built-in fixes for the Debian 13 issue
$STD bash /opt/sng_freepbx_debian_install.sh
msg_ok "Installed FreePBX"

msg_info "Verifying Installation"
# Verify that we're still on Debian 12 after installation
if [ -f /etc/os-release ]; then
    DEBIAN_VERSION=$(grep -oP '(?<=VERSION_CODENAME=).*' /etc/os-release)
    if [ "$DEBIAN_VERSION" != "bookworm" ]; then
        msg_warn "System appears to have been upgraded to $DEBIAN_VERSION"
        msg_warn "This may cause issues. Consider restoring from backup."
    else
        msg_ok "Still on Debian 12 (Bookworm)"
    fi
fi
msg_ok "Installation Verified"

motd_ssh
customize

msg_info "Cleaning up"
rm -f /opt/sng_freepbx_debian_install.sh
$STD apt-get -y autoremove
$STD apt-get -y autoclean
msg_ok "Cleaned"
