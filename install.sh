#!/usr/bin/env bash
# =====================================================================
#  install.sh : Sway minimal, léger et joli (Catppuccin Mocha)
#  Fonctionne sur Arch (et dérivés) et Fedora.
#  Lance d'abord : ./install.sh --dry-run   (affiche tout, ne change rien)
# =====================================================================
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOT="$HERE/dotfiles"
CONF="${XDG_CONFIG_HOME:-$HOME/.config}"
STAMP="$(date +%Y%m%d-%H%M%S)"

# ---------- Réglages par défaut (modifiables avec les options) ----------
LAYOUT="fr"        # disposition du clavier
WALLPAPER=""       # chemin d'une image de fond (sinon fond uni)
APPS=1             # bureautique, mail, lecteurs, torrents, mots de passe
BROWSER="librewolf" # librewolf | firefox | none
BRAVE=0
GAMING=0
VM=0
EXTRAS=0
ONLY_CONFIG=0
DRY=0
YES=0

usage() {
  cat <<'EOF'
Usage : ./install.sh [options]

  --dry-run          Affiche les commandes sans rien exécuter (à faire en premier)
  -y, --yes          Ne demande pas de confirmation
  --layout CODE      Disposition du clavier (défaut : fr)
  --wallpaper FICHIER  Image de fond d'écran
  --no-apps          Installe seulement le bureau (pas de LibreOffice, Thunderbird...)
  --browser NOM      librewolf (défaut), firefox ou none
  --brave            Ajoute aussi Brave (utile pour les applications web)
  --gaming           Steam, gamemode, mangohud
  --extras           Outils en ligne de commande en plus (ncdu, fd, ripgrep, fastfetch, tree)
  --vm               Dans une machine virtuelle (ajoute spice-vdagent)
  --only-config      Réapplique seulement les configurations (aucun paquet, aucun réglage système)
  -h, --help         Cette aide

Variable utile : DISTRO=arch ou DISTRO=fedora force la distribution détectée.
EOF
}

while (( $# )); do
  case "$1" in
    --dry-run)   DRY=1 ;;
    -y|--yes)    YES=1 ;;
    --layout)    LAYOUT="${2:?--layout demande un code}"; shift ;;
    --wallpaper) WALLPAPER="${2:?--wallpaper demande un fichier}"; shift ;;
    --no-apps)   APPS=0 ;;
    --browser)   BROWSER="${2:?--browser demande un nom}"; shift ;;
    --brave)     BRAVE=1 ;;
    --gaming)    GAMING=1 ;;
    --extras)    EXTRAS=1 ;;
    --vm)        VM=1 ;;
    --only-config) ONLY_CONFIG=1 ;;
    -h|--help)   usage; exit 0 ;;
    *) echo "Option inconnue : $1" >&2; usage; exit 1 ;;
  esac
  shift
done

# ---------- Fonctions utilitaires ----------
log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m !!\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31mERREUR :\033[0m %s\n' "$*" >&2; exit 1; }

# Exécute une commande, ou l'affiche seulement en mode --dry-run.
run() {
  if (( DRY )); then printf '[dry-run] %s\n' "$*"; else "$@"; fi
}

# Écrit un fichier appartenant à root (contenu lu sur l'entrée standard).
write_root() {
  local dest="$1"
  if (( DRY )); then
    printf '[dry-run] écrire %s :\n' "$dest"; sed 's/^/            | /'
  else
    sudo mkdir -p "$(dirname "$dest")"
    sudo tee "$dest" >/dev/null
  fi
}

# Sauvegarde un fichier ou dossier existant avant de le remplacer.
backup() {
  local target="$1"
  if [[ -e "$target" || -L "$target" ]]; then
    run mv "$target" "$target.bak-$STAMP"
  fi
}

# ---------- Détection de la distribution ----------
detect_distro() {
  if [[ -n "${DISTRO:-}" ]]; then echo "$DISTRO"; return; fi
  local id="" like=""
  if [[ -r /etc/os-release ]]; then
    # shellcheck disable=SC1091
    id="$(. /etc/os-release; echo "${ID:-}")"
    like="$(. /etc/os-release; echo "${ID_LIKE:-}")"
  fi
  case " $id $like " in
    *" arch "*)   echo arch ;;
    *" fedora "*) echo fedora ;;
    *) echo unknown ;;
  esac
}
DISTRO="$(detect_distro)"
[[ "$DISTRO" == arch || "$DISTRO" == fedora ]] || die "Distribution non prise en charge (Arch ou Fedora seulement)."
(( EUID != 0 )) || die "Ne lance pas ce script en root : il utilise sudo quand il en a besoin."
[[ -d "$DOT" ]] || die "Dossier dotfiles introuvable à côté du script."

# ---------- Listes de paquets ----------
if [[ "$DISTRO" == arch ]]; then
  PKG_BASE=(
    sway swaylock swayidle swaybg xorg-xwayland qt6-wayland
    foot waybar fuzzel mako grim slurp wl-clipboard brightnessctl playerctl
    pavucontrol network-manager-applet networkmanager polkit mate-polkit
    xdg-desktop-portal-wlr xdg-desktop-portal-gtk xdg-user-dirs
    pipewire pipewire-pulse pipewire-alsa wireplumber
    greetd greetd-tuigreet
    ttf-jetbrains-mono ttf-font-awesome ttf-dejavu ttf-liberation noto-fonts-emoji
    papirus-icon-theme adw-gtk-theme qt6ct kvantum gvfs
    git nano htop unzip p7zip man-db wev
    pciutils zram-generator ufw
  )
  PKG_APPS=(
    thunderbird thunderbird-i18n-fr libreoffice-fresh libreoffice-fresh-fr hunspell-fr
    thunar tumbler zathura zathura-pdf-mupdf imv mpv qbittorrent keepassxc
  )
  PKG_VM=(spice-vdagent)
  PKG_EXTRAS=(ncdu ripgrep fd fastfetch tree)
  PKG_GAMING=(steam gamemode lib32-gamemode mangohud lib32-mangohud)
else
  PKG_BASE=(
    sway swaylock swayidle swaybg xorg-x11-server-Xwayland qt6-qtwayland
    foot waybar fuzzel mako grim slurp wl-clipboard brightnessctl playerctl
    pavucontrol network-manager-applet NetworkManager NetworkManager-wifi polkit mate-polkit
    xdg-desktop-portal-wlr xdg-desktop-portal-gtk xdg-user-dirs
    pipewire pipewire-pulseaudio wireplumber
    greetd tuigreet
    jetbrains-mono-fonts fontawesome-fonts-all dejavu-sans-mono-fonts liberation-fonts google-noto-emoji-fonts
    papirus-icon-theme adw-gtk3-theme qt6ct kvantum gvfs
    git nano htop unzip p7zip p7zip-plugins man-db wev
    pciutils
  )
  PKG_APPS=(
    thunderbird libreoffice-writer libreoffice-calc libreoffice-langpack-fr hunspell-fr
    thunar thunar-volman tumbler zathura zathura-pdf-mupdf imv mpv qbittorrent keepassxc
  )
  PKG_VM=(spice-vdagent)
  PKG_EXTRAS=(ncdu ripgrep fd-find fastfetch tree)
  PKG_GAMING=(gamemode mangohud)
fi

# ---------- Installation de paquets ----------
pkg_update() {
  if [[ "$DISTRO" == arch ]]; then run sudo pacman -Syu --noconfirm
  else run sudo dnf upgrade -y --refresh; fi
}

pkg_install() {
  (( $# )) || return 0
  if [[ "$DISTRO" == arch ]]; then
    local ok=() miss=() p
    for p in "$@"; do
      if ! command -v pacman >/dev/null 2>&1 || pacman -Si "$p" >/dev/null 2>&1; then
        ok+=("$p")
      else
        miss+=("$p")
      fi
    done
    if (( ${#miss[@]} )); then warn "Paquets introuvables (ignorés) : ${miss[*]}"; fi
    if (( ${#ok[@]} )); then run sudo pacman -S --needed --noconfirm "${ok[@]}"; fi
  else
    run sudo dnf install -y --skip-unavailable --setopt=install_weak_deps=False "$@"
  fi
}

aur_helper() {
  if command -v paru >/dev/null 2>&1; then echo paru; return; fi
  if command -v yay  >/dev/null 2>&1; then echo yay;  return; fi
  echo ""
}

ensure_aur_helper() {
  [[ -n "$(aur_helper)" ]] && return 0
  warn "Les paquets AUR ne sont pas vérifiés par Arch : lis leur PKGBUILD si tu veux être prudent."
  pkg_install base-devel git
  local tmp
  if (( DRY )); then
    echo "[dry-run] cloner https://aur.archlinux.org/paru-bin.git puis makepkg -si"
    return 0
  fi
  tmp="$(mktemp -d)"
  git clone --depth 1 https://aur.archlinux.org/paru-bin.git "$tmp/paru-bin"
  (cd "$tmp/paru-bin" && makepkg -si --noconfirm)
  rm -rf "$tmp"
}

aur_install() {
  ensure_aur_helper
  local h; h="$(aur_helper)"; h="${h:-paru}"
  run "$h" -S --needed --noconfirm "$@"
}

install_browser() {
  case "$BROWSER" in
    none) return 0 ;;
    firefox) pkg_install firefox ;;
    librewolf)
      if [[ "$DISTRO" == arch ]]; then
        aur_install librewolf-bin
      else
        pkg_install dnf-plugins-core
        if (( DRY )); then
          echo "[dry-run] ajouter le dépôt https://repo.librewolf.net/librewolf.repo"
        else
          curl -fsSL https://repo.librewolf.net/librewolf.repo | sudo tee /etc/yum.repos.d/librewolf.repo >/dev/null
        fi
        pkg_install librewolf
      fi ;;
    *) die "Navigateur inconnu : $BROWSER (librewolf, firefox ou none)" ;;
  esac
  if (( BRAVE )); then
    if [[ "$DISTRO" == arch ]]; then
      aur_install brave-bin
    else
      pkg_install dnf-plugins-core
      run sudo dnf config-manager addrepo --from-repofile=https://brave-browser-rpm-release.s3.brave.com/brave-browser.repo
      pkg_install brave-origin
    fi
  fi
}

enable_arch_multilib() {
  if grep -q '^\[multilib\]' /etc/pacman.conf 2>/dev/null; then return 0; fi
  log "Activation du dépôt multilib (nécessaire à Steam)"
  run sudo sed -i '/^#\[multilib\]/,/^#Include/ s/^#//' /etc/pacman.conf
  run sudo pacman -Sy
}

install_gaming() {
  if [[ "$DISTRO" == arch ]]; then
    enable_arch_multilib
    pkg_install "${PKG_GAMING[@]}"
  else
    pkg_install "${PKG_GAMING[@]}"
    local v
    v="$(rpm -E %fedora 2>/dev/null || echo 0)"
    run sudo dnf install -y \
      "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-${v}.noarch.rpm" \
      "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-${v}.noarch.rpm"
    pkg_install steam
  fi
}

install_gpu_drivers() {
  local gpu=""
  if command -v lspci >/dev/null 2>&1; then gpu="$(lspci | grep -Ei 'vga|3d|display' || true)"; fi
  if [[ "$DISTRO" == arch ]]; then
    case "${gpu,,}" in
      *amd*|*radeon*|*ati*) pkg_install mesa vulkan-radeon ;;
      *intel*)              pkg_install mesa vulkan-intel intel-media-driver ;;
      *nvidia*)             warn "Carte Nvidia détectée : pilotes non installés automatiquement (Sway est délicat avec Nvidia). Voir le wiki Arch." ;;
      *)                    pkg_install mesa ;;
    esac
  else
    case "${gpu,,}" in
      *nvidia*) warn "Carte Nvidia détectée : pilotes non installés automatiquement (voir RPM Fusion)." ;;
    esac
  fi
}

has_battery() { compgen -G "/sys/class/power_supply/BAT*" >/dev/null 2>&1; }

# ---------- Fichiers de configuration ----------
copy_dot() {
  local name="$1"
  local src="$DOT/$name" dst="$CONF/$name"
  backup "$dst"
  run mkdir -p "$(dirname "$dst")"
  run cp -R "$src" "$dst"
}

find_polkit_agent() {
  local p
  for p in /usr/libexec/polkit-mate-authentication-agent-1 \
           /usr/lib/mate-polkit/polkit-mate-authentication-agent-1 \
           /usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1; do
    if [[ -x "$p" ]]; then echo "$p"; return; fi
  done
  # Par défaut, chemins attendus selon la distribution
  if [[ "$DISTRO" == arch ]]; then echo /usr/lib/mate-polkit/polkit-mate-authentication-agent-1
  else echo /usr/libexec/polkit-mate-authentication-agent-1; fi
}

generate_sway_config() {
  local base=/etc/sway/config out="$CONF/sway/config" custom="$CONF/sway/custom.conf"
  [[ -f "$base" || $DRY -eq 1 ]] || die "$base introuvable : le paquet sway est-il installé ?"

  local bg polkit vmline
  if [[ -n "$WALLPAPER" ]]; then
    [[ -f "$WALLPAPER" ]] || die "Fond d'écran introuvable : $WALLPAPER"
    local ext="${WALLPAPER##*.}"
    [[ "$WALLPAPER" == *.* ]] || ext="img"
    run mkdir -p "$HOME/Images/fonds"
    run cp "$WALLPAPER" "$HOME/Images/fonds/fond.$ext"
    bg="$HOME/Images/fonds/fond.$ext fill"
  else
    bg="#1e1e2e solid_color"
  fi
  polkit="exec $(find_polkit_agent)"
  if (( VM )); then vmline="exec spice-vdagent"; else vmline="# (pas de machine virtuelle)"; fi

  log "Génération de ~/.config/sway/config (copie de $base + adaptations) et custom.conf"
  if (( DRY )); then
    echo "[dry-run] $base -> $out (menu fuzzel, barre par défaut supprimée, raccourcis en conflit retirés)"
    echo "[dry-run] custom.conf.in -> $custom (clavier=$LAYOUT, fond=$bg)"
    return 0
  fi

  mkdir -p "$CONF/sway"
  backup "$out"
  backup "$custom"

  # 1. Copie du fichier par défaut, avec les retouches :
  #    - lanceur fuzzel ; fond d'écran par défaut retiré ;
  #    - touches son, capture, chiffres : retirées (remplacées par custom.conf) ;
  #    - luminosité : limitée au rétroéclairage de l'écran ;
  #    - barre swaybar par défaut supprimée (on utilise Waybar).
  # shellcheck disable=SC2016
  awk '
    /^bar[[:space:]]*\{/ { skip = 1; depth = 0 }
    skip {
      n = gsub(/\{/, "{"); m = gsub(/\}/, "}")
      depth += n - m
      if (depth <= 0) skip = 0
      next
    }
    { print }
  ' "$base" | sed -E \
    -e 's|^set \$menu .*|set $menu fuzzel|' \
    -e '/^output \* bg /d' \
    -e '/^[[:space:]]*bindsym[[:space:]]+(--locked[[:space:]]+)?XF86Audio(Mute|LowerVolume|RaiseVolume|MicMute)[[:space:]]/d' \
    -e '/^[[:space:]]*bindsym[[:space:]]+Print[[:space:]]/d' \
    -e '/^[[:space:]]*bindsym[[:space:]]+\$mod\+(Shift\+)?[0-9][[:space:]]+(workspace|move container)/d' \
    -e 's|brightnessctl set|brightnessctl -c backlight set|' \
    > "$out"
  printf '\n# Personnalisation (thème, raccourcis, applications)\ninclude %s/sway/custom.conf\n' "$CONF" >> "$out"

  # 2. custom.conf : le modèle avec les valeurs de cette machine
  sed -e "s|@LAYOUT@|$LAYOUT|g" \
      -e "s|@BG@|$bg|g" \
      -e "s|@POLKIT_LINE@|$polkit|g" \
      -e "s|@VM_LINE@|$vmline|g" \
      "$DOT/sway/custom.conf.in" > "$custom"

  if command -v sway >/dev/null 2>&1; then
    # Backend « headless » : la vérification marche même sans session graphique
    if WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman \
         XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/tmp}" \
         sway -C -c "$out" >/dev/null 2>"$HOME/.sway-check.log"; then
      log "Configuration Sway valide."
    else
      warn "sway -C signale un souci : voir ~/.sway-check.log"
    fi
  fi
}

install_dotfiles() {
  log "Copie des configurations dans $CONF (anciennes versions sauvegardées en .bak-$STAMP)"
  copy_dot waybar
  copy_dot foot
  copy_dot fuzzel
  copy_dot mako
  copy_dot gtk-3.0
  copy_dot gtk-4.0
  copy_dot qt6ct
  copy_dot Kvantum
  copy_dot zathura
  generate_sway_config
  run mkdir -p "$HOME/Images/fonds"
  if command -v xdg-user-dirs-update >/dev/null 2>&1; then run xdg-user-dirs-update; fi
}

# ---------- Réglages du système ----------
configure_system() {
  log "Réglages système (connexion, clavier, services)"

  # Clavier de la console
  run sudo localectl set-keymap "$LAYOUT"

  # Thème Qt : variable d'environnement pour toutes les sessions
  if ! grep -qs '^QT_QPA_PLATFORMTHEME=' /etc/environment; then
    if (( DRY )); then echo "[dry-run] ajouter QT_QPA_PLATFORMTHEME=qt6ct à /etc/environment"
    else echo 'QT_QPA_PLATFORMTHEME=qt6ct' | sudo tee -a /etc/environment >/dev/null; fi
  fi

  # Gestionnaire de connexion : greetd + tuigreet (sauf si un autre est déjà actif)
  local dm=""
  for s in gdm sddm lightdm; do
    if systemctl is-enabled "$s" >/dev/null 2>&1; then dm="$s"; fi
  done
  if [[ -n "$dm" ]]; then
    warn "$dm est déjà actif : greetd n'est pas configuré. Choisis « Sway » dans la roue dentée de l'écran de connexion."
  else
    if [[ "$DISTRO" == fedora ]]; then
      # kmscon occupe l'écran sur la console 1 et empêche Sway de démarrer
      run sudo systemctl mask kmsconvt@tty1.service
    fi
    if (( DRY )); then
      echo "[dry-run] /etc/greetd/config.toml : command = \"tuigreet --cmd sway --time --asterisks\""
    else
      [[ -f /etc/greetd/config.toml ]] || die "/etc/greetd/config.toml absent : greetd est-il installé ?"
      sudo cp -n /etc/greetd/config.toml /etc/greetd/config.toml.orig
      sudo sed -i 's|^command = .*|command = "tuigreet --cmd sway --time --asterisks"|' /etc/greetd/config.toml
    fi
    run sudo systemctl enable greetd
    run sudo systemctl set-default graphical.target
  fi

  # Réseau, disque SSD
  run sudo systemctl enable NetworkManager
  run sudo systemctl enable fstrim.timer

  if [[ "$DISTRO" == arch ]]; then
    # Mémoire compressée (zram) : plus de souplesse sans swap sur disque
    write_root /etc/systemd/zram-generator.conf <<'EOF'
[zram0]
zram-size = min(ram / 2, 4096)
compression-algorithm = zstd
EOF
    run sudo systemctl daemon-reload
    run sudo systemctl start systemd-zram-setup@zram0.service

    # Pare-feu : tout le trafic entrant est bloqué, le sortant est permis
    run sudo ufw default deny incoming
    run sudo ufw default allow outgoing
    run sudo ufw --force enable
    run sudo systemctl enable ufw

    if has_battery; then
      pkg_install power-profiles-daemon
      run sudo systemctl enable power-profiles-daemon
    fi
  fi
}

# ---------- Déroulement ----------
log "Distribution : $DISTRO | clavier : $LAYOUT | apps : $APPS | extras : $EXTRAS | navigateur : $BROWSER | jeux : $GAMING | VM : $VM"
(( DRY )) && warn "Mode --dry-run : rien ne sera modifié."

if (( ! YES && ! DRY )); then
  read -r -p "Continuer l'installation ? [o/N] " rep
  [[ "$rep" =~ ^[oOyY]$ ]] || { echo "Annulé."; exit 0; }
fi

if (( ! ONLY_CONFIG )); then
  log "Mise à jour du système"
  pkg_update

  log "Paquets de base (Sway, barre, lanceur, son, polices, thèmes, outils)"
  pkg_install "${PKG_BASE[@]}"
  install_gpu_drivers

  if (( VM )); then pkg_install "${PKG_VM[@]}"; fi
  if (( EXTRAS )); then pkg_install "${PKG_EXTRAS[@]}"; fi
  if (( APPS )); then log "Applications"; pkg_install "${PKG_APPS[@]}"; fi
  if [[ "$BROWSER" != none || $BRAVE -eq 1 ]]; then log "Navigateur"; install_browser; fi
  if (( GAMING )); then log "Jeux"; install_gaming; fi
fi

install_dotfiles
if (( ! ONLY_CONFIG )); then configure_system; fi

cat <<EOF

Terminé. Redémarre (ou déconnecte-toi), puis connecte-toi : Sway se lance via tuigreet.
  - Raccourcis : Mod+d lanceur, Mod+Entrée terminal, Mod+Maj+c recharger Sway.
  - Ta configuration est dans $CONF/sway/custom.conf (le plus simple à modifier).
  - Application web Claude : retrouve son app_id avec « swaymsg -t get_tree | grep app_id »
    puis ajoute une ligne assign dans custom.conf.
EOF
