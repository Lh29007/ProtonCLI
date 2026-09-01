#!/bin/sh

set -eu

# ============================================================
# PROTON-CLI INSTALLER
# Version 0.5.2
# ============================================================

VERSION="0.5.2"

REPO="Lh29007/ProtonCLI"
RAW_URL="https://raw.githubusercontent.com/Lh29007/ProtonCLI/main/proton-cli"

INSTALL_DIR="/usr/local/bin"
INSTALL_PATH="$INSTALL_DIR/proton-cli"

# ============================================================
# Vérification root
# ============================================================

if [ "$(id -u)" -ne 0 ]; then
  echo ""
  echo "[ERREUR] Cet installateur doit être exécuté avec sudo."
  echo ""
  echo "Utilisez :"
  echo " sudo ./install.sh"
  echo ""
  exit 1
fi

# ============================================================
# Détection de l'utilisateur réel
# ============================================================

if [ -n "${SUDO_USER:-}" ] && [ "$SUDO_USER" != "root" ]; then
  REAL_USER="$SUDO_USER"
else
  REAL_USER="root"
fi

REAL_HOME="$(getent passwd "$REAL_USER" | cut -d: -f6)"

if [ -z "$REAL_HOME" ]; then
  echo "[ERREUR] Impossible de déterminer le HOME de $REAL_USER."
  exit 1
fi

# ============================================================
# Répertoires Proton-CLI
# ============================================================

DATA_DIR="$REAL_HOME/.local/share/proton-cli"
CONFIG_DIR="$REAL_HOME/.config/proton-cli"

RUNTIMES_DIR="$DATA_DIR/runtimes"
PREFIXES_DIR="$DATA_DIR/prefixes"
GAMES_DIR="$DATA_DIR/games"
CACHE_DIR="$DATA_DIR/cache"
LOGS_DIR="$DATA_DIR/logs"

# ============================================================
# Fonctions
# ============================================================

error() {
  echo ""
  echo "[ERREUR] $*"
  echo ""
  exit 1
}

ok() {
  echo "[OK] $*"
}

info() {
  echo "[+] $*"
}

# ============================================================
# En-tête
# ============================================================

echo ""
echo "============================================="
echo " Proton-CLI v$VERSION"
echo " Ultimate Installer"
echo "============================================="
echo ""
echo "Utilisateur : $REAL_USER"
echo "Source : $RAW_URL"
echo "Installation: $INSTALL_PATH"
echo ""

# ============================================================
# Vérification des dépendances
# ============================================================

info "Vérification des dépendances..."

APT_PACKAGES=""

if ! command -v curl >/dev/null 2>&1; then
  APT_PACKAGES="$APT_PACKAGES curl"
fi

if ! command -v tar >/dev/null 2>&1; then
  APT_PACKAGES="$APT_PACKAGES tar"
fi

if ! command -v gzip >/dev/null 2>&1; then
  APT_PACKAGES="$APT_PACKAGES gzip"
fi

if [ -n "$APT_PACKAGES" ]; then
  if ! command -v apt-get >/dev/null 2>&1; then
    error "Des dépendances sont manquantes et apt-get n'est pas disponible."
  fi

  info "Installation des dépendances manquantes..."

  apt-get update

  # shellcheck disable=SC2086
  apt-get install -y $APT_PACKAGES
fi

if ! command -v curl >/dev/null 2>&1; then
  error "curl est introuvable après installation."
fi

if ! command -v tar >/dev/null 2>&1; then
  error "tar est introuvable après installation."
fi

ok "Dépendances disponibles."

# ============================================================
# Création des dossiers
# ============================================================

info "Création de l'arborescence Proton-CLI..."

mkdir -p "$RUNTIMES_DIR"
mkdir -p "$PREFIXES_DIR"
mkdir -p "$GAMES_DIR"
mkdir -p "$CACHE_DIR"
mkdir -p "$LOGS_DIR"
mkdir -p "$CONFIG_DIR"

# ============================================================
# Permissions
# ============================================================

chown -R "$REAL_USER":"$(id -gn "$REAL_USER")" "$DATA_DIR"
chown -R "$REAL_USER":"$(id -gn "$REAL_USER")" "$CONFIG_DIR"

chmod 755 "$DATA_DIR"
chmod 755 "$CONFIG_DIR"

ok "Arborescence créée."

# ============================================================
# Téléchargement
# ============================================================

TMP_FILE="$(mktemp)"

cleanup() {
  rm -f "$TMP_FILE"
}

trap cleanup EXIT INT TERM

echo ""
info "Téléchargement depuis GitHub..."
echo ""
echo "$RAW_URL"
echo ""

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
  error "Impossible de télécharger proton-cli depuis GitHub."
fi

if [ ! -s "$TMP_FILE" ]; then
  error "Le fichier téléchargé est vide."
fi

ok "Téléchargement terminé."

# ============================================================
# Vérification du contenu
# ============================================================

echo ""
info "Vérification du fichier..."

if ! head -n 1 "$TMP_FILE" | grep -q '^#!/bin/sh'; then
  error "proton-cli ne semble pas être un script /bin/sh valide."
fi

if ! grep -q 'usage()' "$TMP_FILE" || ! grep -q 'install_ge()' "$TMP_FILE"; then
  error "proton-cli téléchargé est invalide ou incomplet."
fi

if ! sh -n "$TMP_FILE"; then
  error "proton-cli contient une erreur de syntaxe."
fi

ok "Syntaxe valide."

# ============================================================
# Installation
# ============================================================

echo ""
info "Installation de proton-cli..."

mkdir -p "$INSTALL_DIR"

cp "$TMP_FILE" "$INSTALL_PATH"

chmod 755 "$INSTALL_PATH"

ok "proton-cli installé dans $INSTALL_PATH."

# ============================================================
# Vérification finale
# ============================================================

echo ""
info "Vérification de l'installation..."

if [ ! -x "$INSTALL_PATH" ]; then
  error "Le fichier installé n'est pas exécutable."
fi

if ! sh -n "$INSTALL_PATH"; then
  rm -f "$INSTALL_PATH"
  error "Le fichier installé contient une erreur de syntaxe."
fi

ok "Installation vérifiée."

# ============================================================
# Permissions utilisateur
# ============================================================

chown "$REAL_USER":"$(id -gn "$REAL_USER")" "$DATA_DIR"
chown "$REAL_USER":"$(id -gn "$REAL_USER")" "$CONFIG_DIR"

# ============================================================
# Fin
# ============================================================

echo ""
echo "============================================="
echo " Proton-CLI installé avec succès"
echo "============================================="
echo ""
echo "Commande :"
echo " proton-cli"
echo ""
echo "Version :"
echo " proton-cli version"
echo ""
echo "Diagnostic :"
echo " proton-cli doctor"
echo ""
echo "Installation GE-Proton :"
echo " proton-cli install"
echo ""
echo "Données :"
echo " $DATA_DIR"
echo ""
echo "Configuration :"
echo " $CONFIG_DIR"
echo ""
echo "Désinstallation :"
echo " sudo proton-cli uninstall"
echo ""
echo "Installation terminée."
echo ""
