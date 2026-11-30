# Linux Mint 27 KDE Plasma ISO (no oficial)

[English](README.md) · [Português (Brasil)](README.pt-BR.md) · **Español** · [Français](README.fr.md)

> [!WARNING]
> **Este es un proyecto hecho por fans. No está afiliado al Linux Mint, ni respaldado ni soportado por él.**
>
> - **Úsalo bajo tu propio riesgo.** Es un experimento, basado en la **beta de Linux Mint 27**, así que
>   arrastra los errores de la beta además de los suyos. No lo instales en equipos de producción ni en ningún
>   ordenador cuyos datos no puedas permitirte perder.
> - **No reportes sus problemas al equipo de Linux Mint**, ni en sus foros ni en sus gestores de errores. Lo
>   que falle puede deberse perfectamente a este remaster y no a Mint. Repórtalo aquí.
> - "Linux Mint" y sus logotipos pertenecen al proyecto Linux Mint. Aquí solo se usan para indicar a partir de
>   qué se construye esta ISO.

## Qué es

Linux Mint tuvo una edición KDE hasta Linux Mint 18.3. Este proyecto remasteriza la **beta de Linux Mint 27
Cinnamon** en una edición KDE Plasma 6 que conserva todo lo que hace que Mint sea Mint: el Gestor de
actualizaciones, el Gestor de software, Timeshift, el Gestor de controladores, la Pantalla de bienvenida y las
demás herramientas de Mint, todas adaptadas para funcionar bien en Plasma.

Su aspecto intenta recuperar el ambiente de la **época de Linux Mint 17.3**: el logotipo verde del menú de Mint,
el fondo de pantalla clásico y los iconos de las herramientas de Mint, redibujados en el estilo Breeze. Ese
aspecto viene del tema complementario [Mint Breeze](https://github.com/Broly1/mint-breeze), con **Mint Breeze
Dark** por defecto.

## Capturas de pantalla

![El escritorio, con el fondo clásico de Mint y el logotipo verde del menú](docs/screenshots/desktop.png)

| | |
|---|---|
| ![El menú de aplicaciones (Kickoff)](docs/screenshots/menu.png) | ![Las herramientas de Mint en el menú, con sus iconos de Mint Breeze](docs/screenshots/menu-mint-tools.png) |
| El menú de aplicaciones (Kickoff) | Las herramientas de Mint en el menú, con sus iconos de Mint Breeze |
| ![Dolphin y Konsole lado a lado](docs/screenshots/dolphin-konsole.png) | ![Los Primeros pasos de la Pantalla de bienvenida, adaptados a Plasma](docs/screenshots/welcome-first-steps.png) |
| Dolphin y Konsole lado a lado | Los Primeros pasos de la Pantalla de bienvenida, adaptados a Plasma |
| ![El Gestor de software, con Flathub](docs/screenshots/software-manager.png) | ![El Gestor de actualizaciones, el único actualizador](docs/screenshots/update-manager.png) |
| El Gestor de software, con Flathub | El Gestor de actualizaciones, el único actualizador |

## Descarga

Descarga la ISO y su archivo `.sha256` desde **[SourceForge](https://sourceforge.net/projects/lm27-plasma/files/)** y comprueba la descarga antes de usarla:

```sh
sha256sum -c linuxmint-27-kde-plasma-64bit.iso.sha256    # debe decir: OK
```

Grábala en un USB con el Grabador de imágenes USB de Mint, Ventoy, `dd` o similar, o arráncala en una máquina
virtual. Arranca en BIOS y UEFI, también con Secure Boot.

## Cómo generar la ISO

Ejecuta un paso cada vez, en un equipo Linux con unos 15 GB libres.

**1. Instala las herramientas**

```sh
sudo pacman -S --needed git libisoburn squashfs-tools curl    # Arch
sudo apt install git xorriso squashfs-tools curl               # Debian, Ubuntu, Mint
```

**2. Descarga este proyecto y el tema, uno junto al otro en la misma carpeta**

```sh
mkdir mint-plasma && cd mint-plasma
git clone https://github.com/Broly1/custom-lm-plasma
git clone https://github.com/Broly1/mint-breeze mint-theme
cd custom-lm-plasma
```

La generación busca el tema en `../mint-theme/mint-breeze-green`, que es donde lo deja el segundo clon.

**3. Copia la ISO de Linux Mint 27 Cinnamon en la carpeta `lmiso`** (descárgala de [linuxmint.com](https://www.linuxmint.com/download.php)).

**4. Ejecuta el script**

```sh
sudo ./build-iso.sh
```

El script encuentra solo la ISO de Cinnamon en `lmiso/`. Deja una sola ISO ahí (git ignora los archivos ISO de esa
carpeta). Nunca uses una `linuxmint-27-kde-plasma-64bit.iso` como entrada: es lo que produce este proyecto.

Otras opciones, solo si las necesitas:

```sh
-i /ruta/cinnamon.iso         # una ISO de entrada fuera de lmiso/
-o /ruta/salida.iso           # dónde escribir la ISO (por defecto: out/linuxmint-27-kde-plasma-64bit.iso)
-w /ruta/al/workdir           # carpeta de trabajo, en un sistema de archivos Linux (por defecto: work/)
-t /ruta/a/mint-breeze-green  # el tema, si está en otro sitio (o THEME=...)
```

La generación copia lo que haya en la carpeta del tema, con commit o sin él.

Resultado: `out/linuxmint-27-kde-plasma-64bit.iso` (+ `.sha256`). Arranca en BIOS y UEFI, también con Secure
Boot, porque se conservan el shim y el GRUB firmados de Mint. Necesita root, `xorriso`, `squashfs-tools`, `curl`,
acceso a internet para apt y para descargar grub-btrfs, y unos 15 GB libres en el directorio de trabajo
(`work/` por defecto, que debe estar en un sistema de archivos Linux).

| Paso | Qué hace |
|---|---|
| `chroot/10-packages.sh` | Instala Plasma mínimo (Wayland), SDDM, una selección de apps de KDE y la integración de LibreOffice con KDE. Elimina Cinnamon, LightDM y las apps GTK que las apps KDE/Qt sustituyen (xed→Kate, Xreader→Okular, Pix→Gwenview, Celluloid→Haruna, Rhythmbox→Elisa, Transmission→qBittorrent, gufw→cortafuegos de Plasma, Monitor del sistema/Terminal/Gestor de archivadores de Mint 27→Monitor del sistema de Plasma/Konsole/Ark, KWrite→Kate, Lector de libros→Okular, KFind→búsqueda de Dolphin…). Discos de GNOME se queda. También elimina lo que la ISO de Mint deja de Cinnamon (cjs, muffin, la biblioteca de Nemo, la biblioteca de LightDM, el portal XApp) y un panel MATE con el menú MATE de Mint y Metacity. Elimina Discover, Plasma Welcome y unattended-upgrades, y los bloquea en apt, para que el **Gestor de actualizaciones sea el único actualizador** (ya actualiza Plasma y los Flatpaks) y el Gestor de software la única tienda. Conserva todas las herramientas de Mint. |
| `chroot/20-theme.sh` | Instala Mint Breeze en `/usr/share`. Fija Mint Breeze Dark en `/etc/xdg` y en los valores por defecto de GTK (`/etc/skel`, GSettings), para que las apps GTK como la Pantalla de bienvenida también arranquen oscuras en lugar de destellar en claro. Aplica el tema global una vez en el primer inicio de sesión de cada usuario. Pone el fondo de pantalla en la pantalla de inicio de sesión de SDDM. |
| `chroot/30-mint-tray.sh` | Instala `xapp-sni-bridge` (de `files/`), que muestra los iconos de bandeja XApp de Mint (Gestor de actualizaciones, Informes del sistema…) como elementos nativos de la bandeja de Plasma. Sin él, recurren a iconos X11 que una sesión Wayland no puede mostrar. |
| `chroot/35-root-apps-wayland.sh` | Orígenes del software, Administración del sistema, Timeshift y el actualizador de versión se ejecutan como root mediante pkexec. Unos wrappers hacen que se abran como ventanas Wayland, con root usando los colores GTK de Mint Breeze Dark de Plasma (`files/gtk/`). |
| `chroot/40-session.sh` | Plasma (Wayland) es la sesión por defecto. La ISO live inicia sesión automáticamente en ella (casper lo configura para SDDM). Desactiva el bloqueo de pantalla solo en la sesión live. |
| `chroot/50-branding.sh` | Nombre de edición "KDE Plasma" en la Pantalla de bienvenida, en GRUB y en `/etc/linuxmint/info`. Los botones Configuración, Temas y Cortafuegos de la Pantalla de bienvenida abren los equivalentes de Plasma. |
| `chroot/55-mint-apps.sh` | Muestra cada app una sola vez en el menú de Plasma: el Gestor de controladores, la Herramienta de copias de seguridad, los Informes del sistema y la Bienvenida usan las entradas KDE del propio Mint (`applications/kde4/`) mientras sus entradas genéricas quedan ocultas, GParted (que se conserva para el instalador live) y las Preferencias de IBus se ocultan, y la generación falla si dos entradas del menú comparten nombre. Publica la entrada de cada herramienta de Mint con el app id Wayland de su ventana (por ejemplo `mintdrivers.py.desktop`, medido en KWin), para que la barra de título, el gestor de tareas y el selector de ventanas muestren su icono en lugar del icono genérico de Wayland (KWin ignora `StartupWMClass` en las ventanas Wayland). Define las apps por defecto (`/etc/xdg/kde-mimeapps.list`): la lista de Mint con las apps KDE que sustituyen a las apps GTK eliminadas (Okular, Gwenview, Haruna, Elisa, Ark, Kate, Dolphin), y Captain para los archivos `.deb` y los enlaces `apt://`. |
| `chroot/60-installer.sh` | Hace que "iniciar sesión automáticamente" y el modo OEM de live-installer configuren SDDM en lugar de LightDM. |
| `chroot/70-btrfs-install.sh` | "Borrar el disco e instalar" usa la distribución del equipo donde se genera la ISO: EFI de 1 GiB (`/boot/efi`) y una partición Btrfs de tipo "Linux root (x86-64)" con los subvolúmenes `@` `@home` `@log` `@pkg` (`/var/cache/apt`), montados con `compress=zstd:3`. Además: swap en zram del tamaño de la RAM, Timeshift en modo Btrfs con una instantánea antes de cada cambio de paquetes (apt o Gestor de actualizaciones, se conservan las 5 más recientes, una vez configurado Timeshift), y grub-btrfs (fijado en 4.14, con sha256 verificado) para arrancar instantáneas desde el menú de GRUB, que se muestra durante 5 segundos. |
| `chroot/90-cleanup.sh` | Vacía las cachés de apt, los registros, el machine id y las claves SSH del host. |

El menú de arranque y la etiqueta de la ISO se renombran a "Linux Mint 27 KDE Plasma".

Los archivos que modifica la generación (`/etc/linuxmint/info`, la Pantalla de bienvenida, live-installer, los
wrappers de las apps de root) se protegen con `dpkg-divert`, para que las actualizaciones de paquetes no deshagan
los cambios.

Plasma Login Manager no está empaquetado para Ubuntu 26.04 (la base de Mint 27), así que la ISO usa SDDM.
