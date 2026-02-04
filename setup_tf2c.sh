#!/usr/bin/env bash
set -e  # Exit on any error

# Check if script is run as root
check_root() {
    if [ "$EUID" -ne 0 ]; then
        echo "This script must be run as root (or with sudo)." >&2
        exit 1
    fi
}

# Ask for / create a user that will run the TF2 Classic server
setup_server_user() {
    echo "=== TF2 Classic server user setup ==="

    local default_user="srcds"
    local server_user

    read -rp "Enter username to run the TF2 Classic server [${default_user}]: " server_user
    server_user=${server_user:-$default_user}

    if id "${server_user}" >/dev/null 2>&1; then
        echo "User '${server_user}' already exists, using it."
    else
        echo "Creating user '${server_user}'..."
        useradd -s /bin/false -mr "${server_user}"
        echo "User '${server_user}' created."
    fi

    SERVER_USER="${server_user}"
}

# Install / update the live TF2 server via steamcmd (app 232250)
install_live_tf2_server() {
    if [ -z "${SERVER_USER}" ]; then
        echo "Internal error: SERVER_USER is not set." >&2
        exit 1
    fi

    echo "=== Installing / updating live TF2 server via steamcmd (app 232250) ==="

    local steamcmd_bin="steamcmd"
    local install_dir="/home/${SERVER_USER}/tf"

    # Detect steamcmd binary
    if ! command -v steamcmd >/dev/null 2>&1; then
        if [ -x /usr/games/steamcmd ]; then
            steamcmd_bin="/usr/games/steamcmd"
        else
            echo "steamcmd is not installed or not in PATH. Please install steamcmd first." >&2
            exit 1
        fi
    fi

    echo "Using user '${SERVER_USER}' and install directory '${install_dir}'."

    # Run steamcmd as the server user
    runuser -u "${SERVER_USER}" -- /bin/bash <<EOF
set -e
cd ~
. /etc/environment 2>/dev/null || true
"${steamcmd_bin}" +force_install_dir "${install_dir}" +login anonymous +app_update 232250 validate +quit
EOF

    echo "=== Live TF2 server installation / update completed ==="
}

# Install / update the TF2 Classic (Classified) dedicated server via steamcmd (app 3557020)
install_tf2c_server() {
    if [ -z "${SERVER_USER}" ]; then
        echo "Internal error: SERVER_USER is not set." >&2
        exit 1
    fi

    echo "=== Installing / updating TF2 Classic (Classified) server via steamcmd (app 3557020) ==="

    local steamcmd_bin="steamcmd"
    local install_dir="/home/${SERVER_USER}/classified"

    # Detect steamcmd binary
    if ! command -v steamcmd >/dev/null 2>&1; then
        if [ -x /usr/games/steamcmd ]; then
            steamcmd_bin="/usr/games/steamcmd"
        else
            echo "steamcmd is not installed or not in PATH. Please install steamcmd first." >&2
            exit 1
        fi
    fi

    echo "Using user '${SERVER_USER}' and install directory '${install_dir}'."

    # Run steamcmd as the server user
    runuser -u "${SERVER_USER}" -- /bin/bash <<EOF
set -e
cd ~
. /etc/environment 2>/dev/null || true
"${steamcmd_bin}" +force_install_dir "${install_dir}" +login anonymous +app_update 3557020 validate +quit
EOF

    echo "=== TF2 Classic (Classified) server installation / update completed ==="
}

# Fix library symlinks (required for server to run properly)
fix_libraries() {
    if [ -z "${SERVER_USER}" ]; then
        echo "Internal error: SERVER_USER is not set." >&2
        exit 1
    fi

    echo "=== Fixing libraries with symlinks ==="

    local classified_dir="/home/${SERVER_USER}/classified"
    local bin_dir="${classified_dir}/bin/linux64"
    local steam_dir="/home/${SERVER_USER}/.steam/sdk64"

    # Check if classified directory exists
    if [ ! -d "${classified_dir}" ]; then
        echo "Warning: Classified server directory '${classified_dir}' not found. Skipping library fixes." >&2
        return 1
    fi

    # Fix libvstdlib.so symlink
    echo "Fixing libvstdlib.so symlink..."
    runuser -u "${SERVER_USER}" -- /bin/bash <<EOF
set -e
cd ~/classified/bin/linux64
if [ -f libvstdlib.so ]; then
    rm libvstdlib.so
fi
ln -s libvstdlib_srv.so libvstdlib.so
EOF

    # Fix steamclient.so symlink
    echo "Fixing steamclient.so symlink..."
    runuser -u "${SERVER_USER}" -- /bin/bash <<EOF
set -e
mkdir -p ~/.steam/sdk64
if [ -f ~/.steam/sdk64/steamclient.so ]; then
    rm ~/.steam/sdk64/steamclient.so
fi
ln -s ~/classified/linux64/steamclient.so ~/.steam/sdk64/
EOF

    echo "=== Library symlinks fixed successfully ==="
}

# Install MetaMod:Source and SourceMod
install_metamod_sourcemod() {
    if [ -z "${SERVER_USER}" ]; then
        echo "Internal error: SERVER_USER is not set." >&2
        exit 1
    fi

    local classified_dir="/home/${SERVER_USER}/classified"
    local tf2classified_dir="${classified_dir}/tf2classified"

    # Check if classified directory exists
    if [ ! -d "${classified_dir}" ]; then
        echo "Error: Classified server directory '${classified_dir}' not found." >&2
        return 1
    fi

    # Ask if user wants to install MetaMod and SourceMod
    local install_choice
    read -rp "Do you want to install MetaMod:Source and SourceMod? (y/n) [n]: " install_choice
    install_choice=${install_choice:-n}

    case "${install_choice}" in
        [Yy]|[Yy][Ee][Ss])
            echo "=== Installing MetaMod:Source and SourceMod ==="
            ;;
        *)
            echo "Skipping MetaMod:Source and SourceMod installation."
            return 0
            ;;
    esac

    # Create tf2classified directory if it doesn't exist
    runuser -u "${SERVER_USER}" -- mkdir -p "${tf2classified_dir}/addons"
    runuser -u "${SERVER_USER}" -- mkdir -p "${tf2classified_dir}/cfg"

    # Install MetaMod:Source
    echo "Installing MetaMod:Source 1.12.0-git1219..."
    runuser -u "${SERVER_USER}" -- /bin/bash <<EOF
set -e
cd /tmp
wget -q https://mms.alliedmods.net/mmsdrop/1.12/mmsource-1.12.0-git1219-linux.tar.gz
tar -xzf mmsource-1.12.0-git1219-linux.tar.gz
cp -r addons/* "${tf2classified_dir}/addons/"
rm -rf addons mmsource-1.12.0-git1219-linux.tar.gz
EOF

    echo "MetaMod:Source installed successfully."

    # Install SourceMod
    echo "Installing SourceMod 1.12.0-git7221..."
    runuser -u "${SERVER_USER}" -- /bin/bash <<EOF
set -e
cd /tmp
wget -q https://sm.alliedmods.net/smdrop/1.12/sourcemod-1.12.0-git7221-linux.tar.gz
tar -xzf sourcemod-1.12.0-git7221-linux.tar.gz
cp -r addons/* "${tf2classified_dir}/addons/"
cp -r cfg/* "${tf2classified_dir}/cfg/"
rm -rf addons cfg sourcemod-1.12.0-git7221-linux.tar.gz
EOF

    echo "SourceMod installed successfully."
    echo "=== MetaMod:Source and SourceMod installation completed ==="
}

# Install all required dependencies
install_dependencies() {
    echo "=== Installing dependencies for TF2 / TF2 Classic server ==="

    # Add multiverse repository
    add-apt-repository multiverse -y

    # Add 32-bit architecture support
    dpkg --add-architecture i386

    # Update package list
    apt update

    # Install dialog (for interactive menus)
    apt install -y dialog

    # Install steamcmd and required packages
    apt install -y \
        steamcmd p7zip aria2 tilde \
        lib32z1 libbz2-1.0:i386 lib32gcc-s1 lib32stdc++6 \
        libcurl3-gnutls:i386 libsdl2-2.0-0:i386 \
        wget

    # Install nano (for editing configs)
    apt install -y nano

    echo "=== Dependencies installed successfully ==="
}

# Test server functionality
test_server() {
    if [ -z "${SERVER_USER}" ]; then
        echo "Internal error: SERVER_USER is not set." >&2
        exit 1
    fi

    local classified_dir="/home/${SERVER_USER}/classified"
    local tf_dir="/home/${SERVER_USER}/tf"

    # Check if directories exist
    if [ ! -d "${classified_dir}" ]; then
        echo "Error: Classified server directory '${classified_dir}' not found." >&2
        return 1
    fi

    if [ ! -f "${classified_dir}/srcds.sh" ]; then
        echo "Error: srcds.sh not found in '${classified_dir}'." >&2
        return 1
    fi

    if [ ! -d "${tf_dir}" ]; then
        echo "Error: TF2 server directory '${tf_dir}' not found." >&2
        return 1
    fi

    echo "=== Testing server ==="
    echo "Starting TF2 Classic server on map ctf_2fort..."
    echo "You can stop the server by pressing Ctrl+C"
    echo ""

    # Run server as the server user
    runuser -u "${SERVER_USER}" -- /bin/bash <<EOF
cd ~/classified
./srcds.sh -tf_path ~/tf +map ctf_2fort
EOF

    echo ""
    echo "=== Server test completed ==="
}

main() {
    check_root
    install_dependencies
    setup_server_user
    install_live_tf2_server
    install_tf2c_server
    fix_libraries
    install_metamod_sourcemod

    echo ""
    echo "=== Installation completed successfully ==="
    echo ""

    # Ask if user wants to test the server
    local test_choice
    read -rp "Do you want to test the server now? (y/n) [n]: " test_choice
    test_choice=${test_choice:-n}

    case "${test_choice}" in
        [Yy]|[Yy][Ee][Ss])
            test_server
            ;;
        *)
            echo "Skipping server test. You can test it manually later."
            ;;
    esac
}

main "$@"

