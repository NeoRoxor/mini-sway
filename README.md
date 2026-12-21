# mini-sway : un bureau Sway minimal, léger et joli

Script d'installation et de configuration rapide (Arch et Fedora), thème Catppuccin Mocha, clavier AZERTY.

## Utilisation rapide

```bash
tar xzf mini-sway.tar.gz
cd mini-sway
./install.sh --dry-run          # 1. regarde ce qui serait fait, sans rien modifier
./install.sh --wallpaper ~/fond.jpg    # 2. installe vraiment
```

Puis redémarre. L'écran de connexion (tuigreet) lance Sway.

### Options

| Option | Effet |
|---|---|
| `--dry-run` | Affiche les commandes sans rien exécuter. À faire en premier. |
| `-y` | Ne demande pas de confirmation. |
| `--layout fr` | Disposition du clavier (défaut : `fr`). |
| `--wallpaper FICHIER` | Image de fond (sinon fond uni sombre). |
| `--no-apps` | Pas de LibreOffice, Thunderbird, lecteurs, qBittorrent, KeePassXC. |
| `--browser librewolf\|firefox\|none` | Navigateur (défaut : LibreWolf). |
| `--brave` | Ajoute Brave (utile pour les applications web comme Claude). |
| `--gaming` | Steam, gamemode, mangohud. |
| `--extras` | Outils en ligne de commande en plus : ncdu, fd, ripgrep, fastfetch, tree. |
| `--vm` | Dans une machine virtuelle (ajoute spice-vdagent). |
| `--only-config` | Réapplique seulement les configurations, sans toucher aux paquets ni au système. |

Le script peut être relancé : il sauvegarde chaque configuration remplacée en `.bak-DATE`.

## Ce qu'il fait

1. Met à jour le système.
2. Installe les paquets : Sway, Waybar, fuzzel, foot, mako, son PipeWire, polices, thèmes, outils (htop, git, unzip, p7zip, wev, playerctl...).
3. Installe les applications (sauf `--no-apps`) et le navigateur.
4. Copie les configurations dans `~/.config`.
5. Génère `~/.config/sway/config` à partir du fichier par défaut du système, en retirant ce qui est remplacé (barre par défaut, raccourcis de chiffres par défaut, prévus pour QWERTY, touches son), puis ajoute à la fin `include ~/.config/sway/custom.conf`.
6. Règle le système : greetd + tuigreet, clavier de la console, thème Qt, NetworkManager, TRIM du disque.
7. **Arch seulement** : zram (mémoire compressée), pare-feu ufw (entrant bloqué), power-profiles-daemon sur portable.

## Où modifier quoi

| Je veux changer... | Fichier |
|---|---|
| Raccourcis, applications par espace, démarrage | `~/.config/sway/custom.conf` |
| La barre | `~/.config/waybar/config.jsonc` et `style.css` |
| Le terminal | `~/.config/foot/foot.ini` |
| Le lanceur | `~/.config/fuzzel/fuzzel.ini` |
| Les notifications | `~/.config/mako/config` |

Après une modification de Sway : `Mod+Maj+c`. Pour Waybar : `pkill -SIGUSR2 waybar`.

## Bon à savoir

- **Sur Arch, les paquets introuvables sont ignorés avec un avertissement** (noms qui changent). Relis les messages `!!`.
- **LibreWolf et Brave sur Arch viennent de l'AUR**, dépôt de la communauté non vérifié par Arch. Le script installe `paru` pour cela. Lis les PKGBUILD si tu veux être prudent, ou utilise `--browser firefox`.
- **Syncthing + pare-feu (Arch)** : ufw bloque le trafic entrant. Après avoir installé Syncthing : `sudo ufw allow syncthing`.
- **Nvidia** : les pilotes ne sont pas installés automatiquement (Sway est délicat avec Nvidia).
- **Application web Claude** : ouvre-la, puis `swaymsg -t get_tree | grep app_id`, et ajoute dans `custom.conf` une ligne `assign [app_id="..."] workspace number 7`.
- **Fedora avec GDM** : si GDM est déjà actif, greetd n'est pas configuré. Choisis Sway dans la roue dentée de l'écran de connexion.
- **Sauvegarde de ta configuration** : `cd ~/.config && git init && git add sway waybar foot fuzzel mako gtk-3.0 gtk-4.0 qt6ct Kvantum zathura && git commit -m "config"`.

## État des tests

- Syntaxe vérifiée (bash, shellcheck).
- Mode `--dry-run` essayé pour Arch et Fedora.
- Génération de la configuration Sway testée et validée avec `sway -C` (Sway 1.9, configuration par défaut d'Ubuntu et de Sway en amont).
- **Pas testé sur une vraie installation Arch ni Fedora.** Utilise `--dry-run` d'abord, et garde un instantané de la VM.
