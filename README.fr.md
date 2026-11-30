# Linux Mint 27 KDE Plasma ISO (non officielle)

[English](README.md) · [Português (Brasil)](README.pt-BR.md) · [Español](README.es.md) · **Français**

> [!WARNING]
> **Ceci est un projet de fan. Il n'est ni affilié à Linux Mint, ni approuvé, ni soutenu par Linux Mint.**
>
> - **Utilisez-le à vos propres risques.** C'est une expérience, basée sur la **bêta de Linux Mint 27** : elle
>   embarque donc les bogues de la bêta en plus des siens. Ne l'installez pas sur des machines de production ni
>   sur un ordinateur dont vous ne pouvez pas vous permettre de perdre les données.
> - **Ne signalez pas ses problèmes à l'équipe de Linux Mint**, ni sur ses forums ni sur ses outils de suivi
>   des bogues. Ce qui ne fonctionne pas peut très bien venir de ce remaster et non de Mint. Signalez-le ici.
> - « Linux Mint » et ses logos appartiennent au projet Linux Mint. Ils ne sont utilisés ici que pour indiquer
>   à partir de quoi cette ISO est construite.

## Qu'est-ce que c'est

Linux Mint a proposé une édition KDE jusqu'à Linux Mint 18.3. Ce projet remasterise la **bêta de Linux Mint 27
Cinnamon** en une édition KDE Plasma 6 qui garde tout ce qui fait de Mint ce qu'il est : le Gestionnaire de mises
à jour, la Logithèque, Timeshift, le Gestionnaire de pilotes, l'Écran d'accueil et les autres outils de Mint, tous
adaptés pour bien fonctionner dans Plasma.

Son apparence cherche à retrouver l'ambiance de **l'époque de Linux Mint 17.3** : le logo vert du menu de Mint, le
fond d'écran classique et les icônes des outils de Mint, redessinées dans le style Breeze. Cette apparence vient
du thème associé [Mint Breeze](https://github.com/Broly1/mint-breeze), avec **Mint Breeze Dark** par défaut.

## Captures d'écran

![Le bureau, avec le fond d'écran classique de Mint et le logo vert du menu](docs/screenshots/desktop.png)

| | |
|---|---|
| ![Le menu des applications (Kickoff)](docs/screenshots/menu.png) | ![Les outils de Mint dans le menu, avec leurs icônes Mint Breeze](docs/screenshots/menu-mint-tools.png) |
| Le menu des applications (Kickoff) | Les outils de Mint dans le menu, avec leurs icônes Mint Breeze |
| ![Dolphin et Konsole côte à côte](docs/screenshots/dolphin-konsole.png) | ![Les Premiers pas de l'Écran d'accueil, adaptés à Plasma](docs/screenshots/welcome-first-steps.png) |
| Dolphin et Konsole côte à côte | Les Premiers pas de l'Écran d'accueil, adaptés à Plasma |
| ![La Logithèque, avec Flathub](docs/screenshots/software-manager.png) | ![Le Gestionnaire de mises à jour, seul outil de mise à jour](docs/screenshots/update-manager.png) |
| La Logithèque, avec Flathub | Le Gestionnaire de mises à jour, seul outil de mise à jour |

## Téléchargement

Téléchargez l'ISO et son fichier `.sha256` sur **[SourceForge](https://sourceforge.net/projects/lm27-plasma/files/)**, puis vérifiez le téléchargement avant de
l'utiliser :

```sh
sha256sum -c linuxmint-27-kde-plasma-64bit.iso.sha256    # doit afficher : OK
```

Écrivez-la sur une clé USB avec l'Outil de création de clé USB de Mint, Ventoy, `dd` ou un outil similaire, ou
démarrez-la dans une machine virtuelle. Elle démarre en BIOS et en UEFI, y compris avec Secure Boot.

## Générer l'ISO

Lancez une étape à la fois, sur une machine Linux avec environ 15 Go libres.

**1. Installez les outils**

```sh
sudo pacman -S --needed git libisoburn squashfs-tools curl    # Arch
sudo apt install git xorriso squashfs-tools curl               # Debian, Ubuntu, Mint
```

**2. Récupérez ce projet et le thème, côte à côte dans un même dossier**

```sh
mkdir mint-plasma && cd mint-plasma
git clone https://github.com/Broly1/custom-lm-plasma
git clone https://github.com/Broly1/mint-breeze mint-theme
cd custom-lm-plasma
```

La génération cherche le thème dans `../mint-theme/mint-breeze-green`, là où le second clone le place.

**3. Copiez l'ISO de Linux Mint 27 Cinnamon dans le dossier `lmiso`** (téléchargez-la sur [linuxmint.com](https://www.linuxmint.com/download.php)).

**4. Lancez le script**

```sh
sudo ./build-iso.sh
```

Le script trouve tout seul l'ISO Cinnamon dans `lmiso/`. N'en gardez qu'une (git ignore les fichiers ISO de ce
dossier). N'utilisez jamais une `linuxmint-27-kde-plasma-64bit.iso` comme entrée : c'est ce que produit ce projet.

Autres options, seulement si nécessaire :

```sh
-i /chemin/cinnamon.iso          # une ISO d'entrée hors de lmiso/
-o /chemin/sortie.iso            # où écrire l'ISO (par défaut : out/linuxmint-27-kde-plasma-64bit.iso)
-w /chemin/du/workdir            # dossier de travail, sur un système de fichiers Linux (par défaut : work/)
-t /chemin/de/mint-breeze-green  # le thème, s'il est ailleurs (ou THEME=...)
```

La génération copie ce qui se trouve dans le dossier du thème, commité ou non.

Résultat : `out/linuxmint-27-kde-plasma-64bit.iso` (+ `.sha256`). Elle démarre en BIOS et en UEFI, y compris avec
Secure Boot, car le shim et le GRUB signés de Mint sont conservés. Il faut les droits root, `xorriso`,
`squashfs-tools`, `curl`, un accès à internet pour apt et le téléchargement de grub-btrfs, et environ 15 Go libres
dans le dossier de travail (`work/` par défaut, qui doit se trouver sur un système de fichiers Linux).

| Étape | Ce qu'elle fait |
|---|---|
| `chroot/10-packages.sh` | Installe un Plasma minimal (Wayland), SDDM, une sélection d'applications KDE et l'intégration de LibreOffice à KDE. Supprime Cinnamon, LightDM et les applications GTK que des applications KDE/Qt remplacent (xed→Kate, Xreader→Okular, Pix→Gwenview, Celluloid→Haruna, Rhythmbox→Elisa, Transmission→qBittorrent, gufw→pare-feu de Plasma, Moniteur système/Terminal/Gestionnaire d'archives de Mint 27→Moniteur système de Plasma/Konsole/Ark, KWrite→Kate, Lecteur de livres→Okular, KFind→recherche de Dolphin…). Disques de GNOME reste. Supprime aussi ce que l'ISO de Mint laisse de Cinnamon (cjs, muffin, la bibliothèque de Nemo, la bibliothèque de LightDM, le portail XApp) ainsi qu'un tableau de bord MATE avec le menu MATE de Mint et Metacity. Supprime Discover, Plasma Welcome et unattended-upgrades, et les bloque dans apt, pour que le **Gestionnaire de mises à jour soit le seul outil de mise à jour** (il met déjà à jour Plasma et les Flatpaks) et la Logithèque la seule boutique. Garde tous les outils de Mint. |
| `chroot/20-theme.sh` | Installe Mint Breeze dans `/usr/share`. Inscrit Mint Breeze Dark dans `/etc/xdg` et dans les réglages GTK par défaut (`/etc/skel`, GSettings), pour que les applications GTK comme l'Écran d'accueil s'ouvrent aussi en sombre au lieu de clignoter en clair. Applique le thème global une fois, à la première connexion de chaque utilisateur. Met le fond d'écran sur l'écran de connexion de SDDM. |
| `chroot/30-mint-tray.sh` | Installe `xapp-sni-bridge` (depuis `files/`), qui affiche les icônes de zone de notification XApp de Mint (Gestionnaire de mises à jour, Rapports système…) comme des éléments natifs de la zone de notification de Plasma. Sans lui, elles se rabattent sur des icônes X11 qu'une session Wayland ne peut pas afficher. |
| `chroot/35-root-apps-wayland.sh` | Sources de logiciels, Administration du système, Timeshift et l'outil de mise à niveau tournent en root via pkexec. Des wrappers les font s'ouvrir comme fenêtres Wayland, root utilisant les couleurs GTK Mint Breeze Dark de Plasma (`files/gtk/`). |
| `chroot/40-session.sh` | Plasma (Wayland) est la session par défaut. L'ISO live s'y connecte automatiquement (casper le configure pour SDDM). Désactive le verrouillage de l'écran dans la session live uniquement. |
| `chroot/50-branding.sh` | Nom d'édition « KDE Plasma » dans l'Écran d'accueil, GRUB et `/etc/linuxmint/info`. Les boutons Paramètres, Thèmes et Pare-feu de l'Écran d'accueil ouvrent les équivalents de Plasma. |
| `chroot/55-mint-apps.sh` | Affiche chaque application une seule fois dans le menu de Plasma : le Gestionnaire de pilotes, l'Outil de sauvegarde, les Rapports système et l'Accueil utilisent les entrées KDE de Mint lui-même (`applications/kde4/`) tandis que leurs entrées génériques restent cachées, GParted (gardé pour l'installateur live) et les Préférences d'IBus sont cachés, et la génération échoue si deux entrées du menu portent le même nom. Publie l'entrée de chaque outil de Mint sous l'app id Wayland de sa fenêtre (par exemple `mintdrivers.py.desktop`, mesuré sous KWin), pour que la barre de titre, le gestionnaire de tâches et le sélecteur de fenêtres affichent son icône au lieu de l'icône Wayland générique (KWin ignore `StartupWMClass` pour les fenêtres Wayland). Définit les applications par défaut (`/etc/xdg/kde-mimeapps.list`) : la liste de Mint avec les applications KDE qui remplacent les applications GTK supprimées (Okular, Gwenview, Haruna, Elisa, Ark, Kate, Dolphin), et Captain pour les fichiers `.deb` et les liens `apt://`. |
| `chroot/60-installer.sh` | Fait configurer SDDM au lieu de LightDM par l'option « se connecter automatiquement » et le mode OEM de live-installer. |
| `chroot/70-btrfs-install.sh` | « Effacer le disque et installer » reprend la disposition de la machine où l'ISO est générée : EFI de 1 Gio (`/boot/efi`) et une partition Btrfs de type « Linux root (x86-64) » contenant les sous-volumes `@` `@home` `@log` `@pkg` (`/var/cache/apt`), montés avec `compress=zstd:3`. Aussi : swap en zram de la taille de la RAM, Timeshift en mode Btrfs avec un instantané avant chaque changement de paquets (apt ou Gestionnaire de mises à jour, les 5 plus récents sont gardés, une fois Timeshift configuré), et grub-btrfs (figé en 4.14, sha256 vérifié) pour démarrer sur des instantanés depuis le menu de GRUB, affiché pendant 5 secondes. |
| `chroot/90-cleanup.sh` | Vide les caches d'apt, les journaux, le machine id et les clés SSH de l'hôte. |

Le menu de démarrage et le nom de volume de l'ISO sont renommés en « Linux Mint 27 KDE Plasma ».

Les fichiers que la génération modifie (`/etc/linuxmint/info`, l'Écran d'accueil, live-installer, les wrappers des
applications root) sont protégés par `dpkg-divert`, pour que les mises à jour de paquets n'annulent pas les
modifications.

Plasma Login Manager n'est pas empaqueté pour Ubuntu 26.04 (la base de Mint 27), donc l'ISO utilise SDDM.
