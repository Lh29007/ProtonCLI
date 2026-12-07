#!/bin/sh

set -eu

VERSION="0.5.2"
RAW_URL="https://raw.githubusercontent.com/Lh29007/ProtonCLI/main/proton-cli"

INSTALL_DIR="/usr/local/bin"
INSTALL_PATH="$INSTALL_DIR/proton-cli"

info() {
    printf '[+] %s\n' "$*"
}

ok() {
    printf '[OK] %s\n' "$*"
}

error() {
    printf '[ERROR] %s\n' "$*" >&2
    exit 1
}

# The installer writes to /usr/local/bin and must run as root.
if [ "$(id -u)" -ne 0 ]; then
    printf '\n[ERROR] This installer must be run with sudo.\n\nUsage: sudo sh install.sh\n' >&2
    exit 1
fi

# Keep application data owned by the invoking user when sudo is used.
if [ -n "${SUDO_USER:-}" ] && [ "$SUDO_USER" != "root" ]; then
    REAL_USER="$SUDO_USER"
else
    REAL_USER="root"
fi

if ! command -v getent >/dev/null 2>&1 || ! command -v cut >/dev/null 2>&1; then
    error "Required system tools 'getent' and 'cut' are missing."
fi

REAL_HOME="$(getent passwd "$REAL_USER" | cut -d: -f6)"
[ -n "$REAL_HOME" ] || error "Unable to determine the HOME directory of $REAL_USER."

DATA_DIR="$REAL_HOME/.local/share/proton-cli"
CONFIG_DIR="$REAL_HOME/.config/proton-cli"

printf '\n=============================================\n'
printf ' Proton-CLI v%s installer\n' "$VERSION"
printf '=============================================\n\n'
printf 'User         : %s\n' "$REAL_USER"
printf 'Source       : %s\n' "$RAW_URL"
printf 'Installation : %s\n\n' "$INSTALL_PATH"

# Install missing dependencies on Debian/Ubuntu.
info "Checking dependencies..."
MISSING_PACKAGES=""

for package in curl tar gzip grep coreutils; do
    case "$package" in
        coreutils)
            for command_name in head cut cp mv chmod chown mkdir rm; do
                if ! command -v "$command_name" >/dev/null 2>&1; then
                    MISSING_PACKAGES="$MISSING_PACKAGES coreutils"
                    break
                fi
            done
            ;;
        *)
            if ! command -v "$package" >/dev/null 2>&1; then
                MISSING_PACKAGES="$MISSING_PACKAGES $package"
            fi
            ;;
    esac
done

if [ -n "$MISSING_PACKAGES" ]; then
    if ! command -v apt-get >/dev/null 2>&1; then
        error "Missing dependencies:$MISSING_PACKAGES. Install them manually; this installer currently supports automatic dependency installation through apt-get."
    fi

    info "Installing missing packages:$MISSING_PACKAGES"
    apt-get update
    # Package names are fixed above; intentional word splitting.
    # shellcheck disable=SC2086
    apt-get install -y $MISSING_PACKAGES
fi

for command_name in curl tar gzip grep head sh mktemp cp mv chmod chown mkdir rm id getent cut; do
    command -v "$command_name" >/dev/null 2>&1 || error "Required command is still missing: $command_name"
done
ok "Dependencies available."

# Create application directories and assign them to the real user.
info "Creating Proton-CLI directories..."
mkdir -p \
    "$DATA_DIR/runtimes" \
    "$DATA_DIR/prefixes" \
    "$DATA_DIR/games" \
    "$DATA_DIR/cache" \
    "$DATA_DIR/logs" \
    "$CONFIG_DIR"

REAL_GROUP="$(id -gn "$REAL_USER")"
chown -R "$REAL_USER:$REAL_GROUP" "$DATA_DIR" "$CONFIG_DIR"
chmod 755 "$DATA_DIR" "$CONFIG_DIR"
ok "Directories ready."

# Download to a temporary file, validate it, then replace the installed
# command atomically so a failed update does not destroy a working install.
TMP_FILE="$(mktemp)"
TMP_INSTALL="$INSTALL_DIR/.proton-cli.$$"

cleanup() {
    rm -f "$TMP_FILE" "$TMP_INSTALL"
}
trap cleanup EXIT HUP INT TERM

info "Downloading proton-cli from GitHub..."
if ! curl \
    --fail \
    --location \
    --show-error \
    --silent \
    --retry 3 \
    --connect-timeout 15 \
    --output "$TMP_FILE" \
    "$RAW_URL"
then
    error "Unable to download proton-cli from GitHub."
fi

[ -s "$TMP_FILE" ] || error "The downloaded file is empty."

info "Validating downloaded script..."
if [ "$(head -n 1 "$TMP_FILE")" != '#!/bin/sh' ]; then
    error "Downloaded file does not have the expected /bin/sh shebang."
fi

if ! grep -q 'usage()' "$TMP_FILE" || ! grep -q 'install_ge()' "$TMP_FILE"; then
    error "Downloaded proton-cli is invalid or incomplete."
fi

sh -n "$TMP_FILE" || error "Downloaded proton-cli contains a shell syntax error."
ok "Downloaded script passed validation."

info "Installing proton-cli..."
mkdir -p "$INSTALL_DIR"
cp "$TMP_FILE" "$TMP_INSTALL"
chmod 755 "$TMP_INSTALL"
mv -f "$TMP_INSTALL" "$INSTALL_PATH"

[ -x "$INSTALL_PATH" ] || error "Installed command is not executable."
sh -n "$INSTALL_PATH" || error "Installed command failed its syntax check."
ok "Installed proton-cli to $INSTALL_PATH."

printf '\n=============================================\n'
printf ' Proton-CLI installed successfully\n'
printf '=============================================\n\n'
printf 'Commands:\n'
printf '  proton-cli version\n'
printf '  proton-cli doctor\n'
printf '  proton-cli install       # Install GE-Proton\n'
printf '\nData:          %s\n' "$DATA_DIR"
printf 'Configuration: %s\n' "$CONFIG_DIR"
printf '\nTo uninstall: sudo proton-cli uninstall\n\n'
