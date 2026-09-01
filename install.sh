#!/bin/sh

set -eu

# ============================================================
#                    PROTON-CLI
#                    Version 0.5.2
# ============================================================

VERSION="0.5.2"

# ============================================================
# Utilisateur réel
# ============================================================

if [ -n "${SUDO_USER:-}" ] && [ "$SUDO_USER" != "root" ]; then
    REAL_USER="$SUDO_USER"
    REAL_HOME="$(getent passwd "$REAL_USER" | cut -d: -f6)"
else
    REAL_USER="$(id -un)"
    REAL_HOME="$HOME"
fi

if [ -z "$REAL_HOME" ]; then
    echo "proton-cli: impossible de déterminer le HOME."
    exit 1
fi

# ============================================================
# Répertoires
# ============================================================

if [ -n "${XDG_DATA_HOME:-}" ] && [ "$REAL_USER" = "$(id -un)" ]; then
    BASE="$XDG_DATA_HOME/proton-cli"
else
    BASE="$REAL_HOME/.local/share/proton-cli"
fi

if [ -n "${XDG_CONFIG_HOME:-}" ] && [ "$REAL_USER" = "$(id -un)" ]; then
    CONFIG="$XDG_CONFIG_HOME/proton-cli"
else
    CONFIG="$REAL_HOME/.config/proton-cli"
fi

RUNTIMES="$BASE/runtimes"
PREFIXES="$BASE/prefixes"
GAMES="$BASE/games"
CACHE="$BASE/cache"
LOGS="$BASE/logs"

# ============================================================
# Création de l'arborescence
# ============================================================

mkdir -p "$RUNTIMES"
mkdir -p "$PREFIXES"
mkdir -p "$GAMES"
mkdir -p "$CACHE"
mkdir -p "$LOGS"
mkdir -p "$CONFIG"

# ============================================================
# Fonctions générales
# ============================================================

die()
{
    echo ""
    echo "proton-cli: $*" >&2
    exit 1
}

require()
{
    if ! command -v "$1" >/dev/null 2>&1
    then
        die "Commande manquante : $1"
    fi
}

usage()
{
    echo "Proton-CLI $VERSION"
    echo ""
    echo "Usage :"
    echo ""
    echo "  proton-cli install"
    echo "      Installe le dernier GE-Proton"
    echo ""
    echo "  proton-cli update"
    echo "      Met à jour GE-Proton"
    echo ""
    echo "  proton-cli list"
    echo "      Liste les runtimes et prefixes"
    echo ""
    echo "  proton-cli remove <runtime>"
    echo "      Supprime un runtime"
    echo ""
    echo "  proton-cli run <jeu.exe> [arguments]"
    echo "      Lance un programme Windows avec Proton"
    echo ""
    echo "  proton-cli prefix <nom>"
    echo "      Crée un prefix"
    echo ""
    echo "  proton-cli doctor"
    echo "      Vérifie le système"
    echo ""
    echo "  proton-cli version"
    echo "      Affiche la version"
    echo ""
    echo "  proton-cli uninstall"
    echo "      Supprime complètement Proton-CLI"
}

# ============================================================
# Trouver un runtime
# ============================================================

find_runtime()
{
    for runtime in "$RUNTIMES"/*
    do
        if [ -f "$runtime/proton" ]
        then
            printf '%s\n' "$runtime"
            return 0
        fi
    done

    return 1
}

# ============================================================
# Installation GE-Proton
# ============================================================

install_ge()
{
    require wget
    require tar
    require grep
    require sed
    require head
    require basename
    require mkdir
    require rm
    require uname
    require chmod

    ARCH="$(uname -m)"

    case "$ARCH" in
        x86_64|amd64)
            ARCH_NAME="x86_64"
            ;;
        aarch64|arm64)
            ARCH_NAME="aarch64"
            ;;
        *)
            die "Architecture non supportée : $ARCH"
            ;;
    esac

    echo ""
    echo "======================================"
    echo " Proton-CLI Runtime Installer"
    echo "======================================"
    echo ""
    echo "[+] Architecture : $ARCH_NAME"
    echo "[+] Recherche de GE-Proton..."
    echo ""

    API="https://api.github.com/repos/GloriousEggroll/proton-ge-custom/releases/latest"

    JSON="$CACHE/ge-proton.json"

    echo "[+] Récupération des informations GitHub..."

    if ! wget -q -O "$JSON" "$API"
    then
        rm -f "$JSON"
        die "Impossible de contacter GitHub."
    fi

    if [ ! -s "$JSON" ]
    then
        rm -f "$JSON"
        die "GitHub a retourné une réponse vide."
    fi

    TAG="$(
        sed -n \
            's/.*"tag_name":[[:space:]]*"\([^"]*\)".*/\1/p' \
            "$JSON" |
        head -n 1
    )"

    if [ -z "$TAG" ]
    then
        die "Impossible de déterminer la version GE-Proton."
    fi

    echo "[+] Version : $TAG"
    echo ""

    URL="$(
        sed -n \
            's/.*"browser_download_url":[[:space:]]*"\([^"]*\.tar\.gz\)".*/\1/p' \
            "$JSON" |
        grep -E 'GE-Proton.*\.tar\.gz$' |
        grep -E 'x86_64|amd64|aarch64|arm64' |
        head -n 1
    )"

    if [ -z "$URL" ]
    then
        URL="$(
            sed -n \
                's/.*"browser_download_url":[[:space:]]*"\([^"]*\.tar\.gz\)".*/\1/p' \
                "$JSON" |
            head -n 1
        )"
    fi

    if [ -z "$URL" ]
    then
        die "Aucune archive GE-Proton trouvée."
    fi

    FILE="$(basename "$URL")"
    NAME="${FILE%.tar.gz}"

    ARCHIVE="$CACHE/$FILE"
    DEST="$RUNTIMES/$NAME"

    echo "[+] Archive : $FILE"
    echo "[+] Destination : $DEST"
    echo ""

    if [ -f "$ARCHIVE" ] && [ -s "$ARCHIVE" ]
    then
        echo "[+] Archive déjà présente."
    else
        echo "[+] Téléchargement..."
        echo ""

        rm -f "$ARCHIVE"

        if ! wget \
            --show-progress \
            --progress=bar:force \
            -O "$ARCHIVE" \
            "$URL"
        then
            rm -f "$ARCHIVE"
            die "Échec du téléchargement."
        fi
    fi

    if [ ! -s "$ARCHIVE" ]
    then
        rm -f "$ARCHIVE"
        die "L'archive téléchargée est vide."
    fi

    echo ""
    echo "[+] Vérification de l'archive..."

    if ! tar -tzf "$ARCHIVE" >/dev/null 2>&1
    then
        rm -f "$ARCHIVE"
        die "L'archive téléchargée est invalide."
    fi

    echo "[OK] Archive valide."

    echo "[+] Extraction..."

    rm -rf "$DEST"
    mkdir -p "$DEST"

    if ! tar \
        -xzf "$ARCHIVE" \
        -C "$DEST" \
        --strip-components=1
    then
        rm -rf "$DEST"
        die "Échec de l'extraction."
    fi

    if [ ! -f "$DEST/proton" ]
    then
        echo ""
        echo "Contenu extrait :"
        find "$DEST" -maxdepth 2 -type f 2>/dev/null | head -40
        echo ""

        rm -rf "$DEST"

        die "Le fichier proton est introuvable."
    fi

    chmod +x "$DEST/proton"

    echo ""
    echo "======================================"
    echo "       GE-Proton installé !"
    echo "======================================"
    echo ""
    echo "Version : $TAG"
    echo "Runtime : $NAME"
    echo "Path    : $DEST"
    echo ""
}

# ============================================================
# Update
# ============================================================

update_ge()
{
    echo ""
    echo "======================================"
    echo "       Proton-CLI Update"
    echo "======================================"
    echo ""

    install_ge
}

# ============================================================
# Remove runtime
# ============================================================

remove_runtime()
{
    NAME="${1:-}"

    if [ -z "$NAME" ]
    then
        die "Utilisation : proton-cli remove <runtime>"
    fi

    case "$NAME" in
        *..*|/*)
            die "Nom de runtime invalide."
            ;;
    esac

    TARGET="$RUNTIMES/$NAME"

    if [ ! -d "$TARGET" ]
    then
        die "Runtime introuvable : $NAME"
    fi

    echo ""
    echo "[+] Suppression de : $NAME"

    rm -rf "$TARGET"

    echo "[OK] Runtime supprimé."
}

# ============================================================
# Prefix
# ============================================================

create_prefix()
{
    NAME="${1:-}"

    if [ -z "$NAME" ]
    then
        die "Utilisation : proton-cli prefix <nom>"
    fi

    case "$NAME" in
        *..*|/*)
            die "Nom de prefix invalide."
            ;;
    esac

    PREFIX="$PREFIXES/$NAME"

    if [ -d "$PREFIX" ]
    then
        echo "[+] Prefix déjà existant : $NAME"
        echo "    $PREFIX"
        return 0
    fi

    mkdir -p "$PREFIX"
    mkdir -p "$PREFIX/pfx"

    echo ""
    echo "======================================"
    echo " Prefix créé"
    echo "======================================"
    echo ""
    echo "Nom  : $NAME"
    echo "Path : $PREFIX"
    echo ""
}

# ============================================================
# Run
# ============================================================

run_game()
{
    if [ "$#" -lt 1 ]
    then
        die "Utilisation : proton-cli run <jeu.exe> [arguments]"
    fi

    GAME="$1"
    shift

    if [ ! -f "$GAME" ]
    then
        die "Fichier introuvable : $GAME"
    fi

    RUNTIME="$(find_runtime || true)"

    if [ -z "$RUNTIME" ]
    then
        echo ""
        echo "Aucun runtime Proton installé."
        echo ""
        echo "Lance :"
        echo ""
        echo "  proton-cli install"
        echo ""
        exit 1
    fi

    if command -v realpath >/dev/null 2>&1
    then
        GAME="$(realpath "$GAME")"
    else
        GAME="$(cd "$(dirname "$GAME")" && pwd)/$(basename "$GAME")"
    fi

    GAME_NAME="$(basename "$GAME")"
    GAME_NAME="${GAME_NAME%.*}"

    PREFIX="$PREFIXES/$GAME_NAME"

    mkdir -p "$PREFIX"
    mkdir -p "$PREFIX/pfx"
    mkdir -p "$LOGS"

    export STEAM_COMPAT_DATA_PATH="$PREFIX"
    export STEAM_COMPAT_CLIENT_INSTALL_PATH="$BASE"
    export WINEPREFIX="$PREFIX/pfx"

    LOG="$LOGS/$GAME_NAME.log"

    echo ""
    echo "======================================"
    echo " Proton-CLI"
    echo "======================================"
    echo ""
    echo "Runtime : $(basename "$RUNTIME")"
    echo "Game    : $GAME"
    echo "Prefix  : $PREFIX"
    echo "Log     : $LOG"
    echo ""

    cd "$(dirname "$GAME")"

    "$RUNTIME/proton" run "$GAME" "$@" 2>&1 | tee "$LOG"

    echo ""
    echo "[OK] Programme terminé."
}

# ============================================================
# List
# ============================================================

list_all()
{
    echo ""
    echo "======================================"
    echo " Proton-CLI"
    echo "======================================"
    echo ""

    echo "Données :"
    echo "  $BASE"
    echo ""

    echo "Runtimes :"
    echo ""

    FOUND=0

    for runtime in "$RUNTIMES"/*
    do
        if [ -f "$runtime/proton" ]
        then
            echo "  [OK] $(basename "$runtime")"
            FOUND=1
        fi
    done

    if [ "$FOUND" -eq 0 ]
    then
        echo "  Aucun runtime installé"
    fi

    echo ""
    echo "Prefixes :"
    echo ""

    FOUND=0

    for prefix in "$PREFIXES"/*
    do
        if [ -d "$prefix" ]
        then
            echo "  [OK] $(basename "$prefix")"
            FOUND=1
        fi
    done

    if [ "$FOUND" -eq 0 ]
    then
        echo "  Aucun prefix"
    fi

    echo ""
}

# ============================================================
# Doctor
# ============================================================

doctor()
{
    echo ""
    echo "======================================"
    echo " Proton-CLI Doctor"
    echo "======================================"
    echo ""

    echo "Version : $VERSION"
    echo "Utilisateur : $REAL_USER"
    echo "HOME : $REAL_HOME"
    echo ""

    echo "Répertoires :"
    echo ""
    echo "  Data    : $BASE"
    echo "  Config  : $CONFIG"
    echo "  Cache   : $CACHE"
    echo "  Logs    : $LOGS"
    echo "  Prefixes: $PREFIXES"
    echo "  Runtimes: $RUNTIMES"

    echo ""
    echo "Commandes :"
    echo ""

    for command in \
        wget \
        curl \
        git \
        tar \
        vulkaninfo
    do
        if command -v "$command" >/dev/null 2>&1
        then
            echo "  [OK] $command"
        else
            echo "  [ABSENT] $command"
        fi
    done

    echo ""
    echo "Système :"
    echo ""
    echo "  Architecture : $(uname -m)"
    echo "  Kernel       : $(uname -r)"

    echo ""
    echo "Vulkan :"

    if command -v vulkaninfo >/dev/null 2>&1
    then
        if vulkaninfo --summary >/dev/null 2>&1
        then
            echo "  [OK] Vulkan fonctionne"
        else
            echo "  [AVERTISSEMENT] Vulkan est installé mais aucun périphérique n'est détecté"
        fi
    else
        echo "  [ABSENT] vulkaninfo"
    fi

    echo ""
    echo "Runtime :"

    if RUNTIME="$(find_runtime 2>/dev/null)"
    then
        echo "  [OK] $(basename "$RUNTIME")"
    else
        echo "  [ABSENT] Aucun runtime"
    fi

    echo ""
}

# ============================================================
# Version
# ============================================================

version()
{
    echo "proton-cli $VERSION"
}

# ============================================================
# Uninstall
# ============================================================

uninstall()
{
    if [ "$(id -u)" -ne 0 ]
    then
        echo "[+] Droits administrateur nécessaires pour supprimer /usr/local/bin/proton-cli."
        echo "[+] Relancement avec sudo..."
        echo ""

        exec sudo "$0" uninstall
    fi

    echo ""
    echo "======================================"
    echo " Proton-CLI Uninstaller"
    echo "======================================"
    echo ""

    echo "[+] Utilisateur : $REAL_USER"
    echo "[+] Données     : $BASE"
    echo "[+] Configuration : $CONFIG"
    echo ""

    echo "[+] Suppression des données..."

    rm -rf "$BASE"
    rm -rf "$CONFIG"

    echo "[OK] Données supprimées."

    echo "[+] Suppression de la commande..."

    rm -f "/usr/local/bin/proton-cli"

    echo "[OK] /usr/local/bin/proton-cli supprimé."

    echo ""
    echo "======================================"
    echo " Proton-CLI désinstallé"
    echo "======================================"
    echo ""
    echo "GE-Proton installé par Steam n'a pas été supprimé."
    echo "Tes jeux Steam n'ont pas été supprimés."
    echo ""
}

# ============================================================
# Main
# ============================================================

COMMAND="${1:-help}"

case "$COMMAND" in

    install)
        install_ge
        ;;

    update)
        update_ge
        ;;

    remove)
        shift
        remove_runtime "$@"
        ;;

    run)
        shift
        run_game "$@"
        ;;

    prefix)
        shift
        create_prefix "$@"
        ;;

    list)
        list_all
        ;;

    doctor)
        doctor
        ;;

    version|--version|-v)
        version
        ;;

    uninstall)
        uninstall
        ;;

    help|--help|-h)
        usage
        ;;

    *)
        echo "Commande inconnue : $COMMAND"
        echo ""
        usage
        exit 1
        ;;

esac
