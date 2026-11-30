# Linux Mint 27 KDE Plasma ISO (não oficial)

[English](README.md) · **Português (Brasil)** · [Español](README.es.md) · [Français](README.fr.md)

> [!WARNING]
> **Este é um projeto feito por fãs. Ele não tem nenhuma afiliação com o Linux Mint, nem é endossado ou
> suportado pelo Linux Mint.**
>
> - **Use por sua conta e risco.** É um experimento, baseado no **Linux Mint 27 beta**, então carrega os
>   bugs da versão beta além dos seus próprios. Não instale em máquinas de produção nem em nenhum computador
>   cujos dados você não pode perder.
> - **Não reporte problemas dele à equipe do Linux Mint**, nem nos fóruns nem nos rastreadores de bugs deles.
>   Qualquer coisa que der errado pode muito bem ser causada por este remaster, e não pelo Mint. Reporte aqui.
> - "Linux Mint" e seus logotipos pertencem ao projeto Linux Mint. Eles são usados aqui apenas para dizer a
>   partir de que esta ISO é construída.

## O que é

O Linux Mint tinha uma edição KDE, até o Linux Mint 18.3. Este projeto remasteriza o **Linux Mint 27 Cinnamon
beta** em uma edição KDE Plasma 6 que mantém tudo o que faz o Mint ser o Mint: Gerenciador de Atualizações,
Gerenciador de Aplicativos, Timeshift, Gerenciador de Drivers, a Tela de Boas-vindas e as outras ferramentas
do Mint, todas ajustadas para funcionar direito no Plasma.

O visual tenta trazer de volta o clima da **época do Linux Mint 17.3**: o logotipo verde do menu do Mint, o
papel de parede clássico e os ícones das ferramentas do Mint, redesenhados no estilo Breeze. Esse visual vem
do tema companheiro [Mint Breeze](https://github.com/Broly1/mint-breeze), com o **Mint Breeze Dark** como
padrão.

## Capturas de tela

![A área de trabalho, com o papel de parede clássico do Mint e o logotipo verde do menu](docs/screenshots/desktop.png)

| | |
|---|---|
| ![O menu de aplicativos (Kickoff)](docs/screenshots/menu.png) | ![As ferramentas do Mint no menu, com os ícones do Mint Breeze](docs/screenshots/menu-mint-tools.png) |
| O menu de aplicativos (Kickoff) | As ferramentas do Mint no menu, com os ícones do Mint Breeze |
| ![Dolphin e Konsole lado a lado](docs/screenshots/dolphin-konsole.png) | ![Os Primeiros Passos da Tela de Boas-vindas, adaptados para o Plasma](docs/screenshots/welcome-first-steps.png) |
| Dolphin e Konsole lado a lado | Os Primeiros Passos da Tela de Boas-vindas, adaptados para o Plasma |
| ![O Gerenciador de Aplicativos, com o Flathub](docs/screenshots/software-manager.png) | ![O Gerenciador de Atualizações, o único atualizador](docs/screenshots/update-manager.png) |
| O Gerenciador de Aplicativos, com o Flathub | O Gerenciador de Atualizações, o único atualizador |

## Download

Baixe a ISO e o arquivo `.sha256` no **[SourceForge](https://sourceforge.net/projects/lm27-plasma/files/)** e confira o download antes de usar:

```sh
sha256sum -c linuxmint-27-kde-plasma-64bit.iso.sha256    # tem que dizer: OK
```

Grave num pendrive com o Gravador de Imagem USB do Mint, o Ventoy, o `dd` ou similar, ou dê boot numa máquina
virtual. Ela dá boot em BIOS e UEFI, inclusive com Secure Boot.

## Como gerar a ISO

Rode um passo de cada vez, numa máquina Linux com uns 15 GB livres.

**1. Instale as ferramentas**

```sh
sudo pacman -S --needed git libisoburn squashfs-tools curl    # Arch
sudo apt install git xorriso squashfs-tools curl               # Debian, Ubuntu, Mint
```

**2. Baixe este projeto e o tema, lado a lado na mesma pasta**

```sh
mkdir mint-plasma && cd mint-plasma
git clone https://github.com/Broly1/custom-lm-plasma
git clone https://github.com/Broly1/mint-breeze mint-theme
cd custom-lm-plasma
```

A geração procura o tema em `../mint-theme/mint-breeze-green`, que é onde o segundo clone o coloca.

**3. Copie a ISO do Linux Mint 27 Cinnamon para a pasta `lmiso`** (baixe em [linuxmint.com](https://www.linuxmint.com/download.php)).

**4. Rode o script**

```sh
sudo ./build-iso.sh
```

O script encontra sozinho a ISO do Cinnamon em `lmiso/`. Deixe só uma ISO ali (arquivos ISO nessa pasta são
ignorados pelo git). Nunca use uma `linuxmint-27-kde-plasma-64bit.iso` como entrada: é ela que este projeto produz.

Outras opções, só se precisar:

```sh
-i /caminho/cinnamon.iso          # uma ISO de entrada fora de lmiso/
-o /caminho/saida.iso             # onde gravar a ISO (padrão: out/linuxmint-27-kde-plasma-64bit.iso)
-w /caminho/do/workdir            # pasta de trabalho, num sistema de arquivos Linux (padrão: work/)
-t /caminho/do/mint-breeze-green  # o tema, se estiver em outro lugar (ou THEME=...)
```

A geração copia o que estiver na pasta do tema, com commit ou não.

Saída: `out/linuxmint-27-kde-plasma-64bit.iso` (+ `.sha256`). Ela dá boot em BIOS e UEFI, inclusive com Secure
Boot, porque o shim e o GRUB assinados do Mint são mantidos. Precisa de root, `xorriso`, `squashfs-tools`,
`curl`, acesso à internet para o apt e para baixar o grub-btrfs, e uns 15 GB livres no diretório de trabalho
(`work/` por padrão, que precisa estar num sistema de arquivos Linux).

| Etapa | O que faz |
|---|---|
| `chroot/10-packages.sh` | Instala o Plasma mínimo (Wayland), o SDDM, uma seleção de apps do KDE e a integração do LibreOffice com o KDE. Remove o Cinnamon, o LightDM e os apps GTK que apps KDE/Qt substituem (xed→Kate, Xreader→Okular, Pix→Gwenview, Celluloid→Haruna, Rhythmbox→Elisa, Transmission→qBittorrent, gufw→firewall do Plasma, Monitor do Sistema/Terminal/Gerenciador de Arquivos Compactados do Mint 27→Monitor do Sistema do Plasma/Konsole/Ark, KWrite→Kate, Leitor de Livros→Okular, KFind→busca do Dolphin…). O Discos do GNOME fica. Também remove o que a ISO do Mint deixa do Cinnamon (cjs, muffin, a biblioteca do Nemo, a biblioteca do LightDM, o portal XApp) e um painel MATE com o menu MATE do Mint e o Metacity. Remove o Discover, o Plasma Welcome e o unattended-upgrades, e os bloqueia no apt, para que o **Gerenciador de Atualizações seja o único atualizador** (ele já atualiza o Plasma e os Flatpaks) e o Gerenciador de Aplicativos a única loja. Mantém todas as ferramentas do Mint. |
| `chroot/20-theme.sh` | Instala o Mint Breeze em `/usr/share`. Define o Mint Breeze Dark em `/etc/xdg` e nos padrões do GTK (`/etc/skel`, GSettings), para que apps GTK como a Tela de Boas-vindas também abram escuros em vez de piscar em claro. Aplica o tema global uma vez no primeiro login de cada usuário. Coloca o papel de parede na tela de login do SDDM. |
| `chroot/30-mint-tray.sh` | Instala o `xapp-sni-bridge` (de `files/`), que mostra os ícones de bandeja XApp do Mint (Gerenciador de Atualizações, Relatórios do Sistema…) como itens nativos da bandeja do Plasma. Sem ele, eles caem em ícones X11 que uma sessão Wayland não consegue mostrar. |
| `chroot/35-root-apps-wayland.sh` | Fontes de Software, Administração do Sistema, Timeshift e o atualizador de versão rodam como root via pkexec. Wrappers fazem eles abrirem como janelas Wayland, com o root usando as cores GTK do Mint Breeze Dark do Plasma (`files/gtk/`). |
| `chroot/40-session.sh` | O Plasma (Wayland) é a sessão padrão. A ISO live faz login automático nela (o casper configura isso no SDDM). Desativa o bloqueio de tela só na sessão live. |
| `chroot/50-branding.sh` | Nome da edição "KDE Plasma" na Tela de Boas-vindas, no GRUB e em `/etc/linuxmint/info`. Os botões Configurações, Temas e Firewall da Tela de Boas-vindas abrem os equivalentes do Plasma. |
| `chroot/55-mint-apps.sh` | Mostra cada app uma vez só no menu do Plasma: Gerenciador de Drivers, Ferramenta de Backup, Relatórios do Sistema e Boas-vindas usam as entradas KDE do próprio Mint (`applications/kde4/`) e as entradas genéricas ficam ocultas, o GParted (mantido para o instalador live) e as Preferências do IBus ficam ocultos, e a geração falha se duas entradas do menu tiverem o mesmo nome. Publica a entrada de cada ferramenta do Mint com o app id Wayland da janela (por exemplo `mintdrivers.py.desktop`, medido no KWin), para que a barra de título, o gerenciador de tarefas e o alternador de janelas mostrem o ícone dela em vez do ícone genérico do Wayland (o KWin ignora `StartupWMClass` em janelas Wayland). Define os apps padrão (`/etc/xdg/kde-mimeapps.list`): a lista do Mint com os apps KDE que substituem os apps GTK removidos (Okular, Gwenview, Haruna, Elisa, Ark, Kate, Dolphin), e o Captain para arquivos `.deb` e links `apt://`. |
| `chroot/60-installer.sh` | Faz o "entrar automaticamente" e o modo OEM do live-installer configurarem o SDDM em vez do LightDM. |
| `chroot/70-btrfs-install.sh` | "Apagar o disco e instalar" usa o layout da máquina onde a ISO foi gerada: EFI de 1 GiB (`/boot/efi`) e uma partição Btrfs do tipo "Linux root (x86-64)" com os subvolumes `@` `@home` `@log` `@pkg` (`/var/cache/apt`), montados com `compress=zstd:3`. Também: swap em zram do tamanho da RAM, Timeshift em modo Btrfs com um snapshot antes de cada mudança de pacotes (apt ou Gerenciador de Atualizações, os 5 mais recentes são mantidos, depois que o Timeshift for configurado), e grub-btrfs (fixado na 4.14, com sha256 verificado) para dar boot em snapshots pelo menu do GRUB, que aparece por 5 segundos. |
| `chroot/90-cleanup.sh` | Limpa os caches do apt, os logs, o machine id e as chaves SSH do host. |

O menu de boot e o rótulo da ISO são renomeados para "Linux Mint 27 KDE Plasma".

Os arquivos que a geração modifica (`/etc/linuxmint/info`, a Tela de Boas-vindas, o live-installer, os wrappers
dos apps de root) são protegidos com `dpkg-divert`, para que atualizações de pacotes não desfaçam as mudanças.

O Plasma Login Manager não tem pacote no Ubuntu 26.04 (a base do Mint 27), então a ISO usa o SDDM.
