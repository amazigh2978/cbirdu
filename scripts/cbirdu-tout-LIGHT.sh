#!/bin/bash
# CBIRDU Linux : toutes les personnalisations en attente, puis compilation
# Usage : bash cbirdu-tout.sh                 (tout personnaliser, puis compiler)
#         bash cbirdu-tout.sh --sans-build    (personnalise seulement)
#         bash cbirdu-tout.sh --titre         (titre du menu seulement, puis compile)
set -e
set -o pipefail

BUILD=/home/amcum/CBIRDU_Build
COLL=/home/amcum/Images/CBIRDU_collection
NOM="CBIRDU_LINUX-2976.1"
SANS_BUILD=0
TITRE_SEUL=0
for a in "$@"; do
  case "$a" in
    --sans-build) SANS_BUILD=1 ;;
    --titre) TITRE_SEUL=1 ;;
  esac
done

etape() { echo; echo "=== $1 ==="; }

# Retrouve une image de la collection, meme si l'extension ou la casse different
exiger() {
  local r base
  if [ -f "$1" ]; then echo "$1"; return 0; fi
  base=$(basename "${1%.*}")
  r=$(find "$COLL" -maxdepth 1 -type f -iname "$base.*" -print -quit)
  if [ -z "$r" ]; then echo "Image introuvable : $1" >&2; return 1; fi
  echo "$r"
}

if command -v magick > /dev/null 2>&1; then
  IM=magick
elif command -v convert > /dev/null 2>&1; then
  IM=convert
else
  echo "ImageMagick est absent. Installez-le avec : sudo apt install imagemagick"
  exit 1
fi

cd "$BUILD"
INC=config/includes.chroot

if [ "$TITRE_SEUL" = "0" ]; then

# ---------------------------------------------------------------------------
etape "1/7  Menu de demarrage : image CBIRDU_078 (BIOS et UEFI)"
IMG=$(exiger "$COLL/CBIRDU_078.jpeg")
BIOS=config/includes.binary/isolinux
UEFI=config/includes.binary/boot/grub/live-theme
mkdir -p "$BIOS" "$UEFI"
$IM "$IMG" -resize 640x480^ -gravity east -extent 640x480 -alpha off -strip PNG24:"$BIOS/splash.png"
cp "$BIOS/splash.png" "$UEFI/splash.png"
echo "OK : $IMG -> $BIOS/splash.png"

# ---------------------------------------------------------------------------
etape "2/7  Ecran de demarrage (remplace l'ecran bleu debian13) : CBIRDU_050"
IMG=$(exiger "$COLL/CBIRDU_050.png")
PLY="$INC/usr/share/plymouth/themes/cbirdu"
mkdir -p "$PLY" config/hooks/normal config/package-lists
$IM "$IMG" -background white -alpha remove -alpha off -resize 1920x1080^ -gravity center -extent 1920x1080 -strip PNG24:"$PLY/background.png"

cat > "$PLY/cbirdu.plymouth" << 'PLYEOF'
[Plymouth Theme]
Name=CBIRDU
Description=Ecran de demarrage de CBIRDU Linux
ModuleName=script

[script]
ImageDir=/usr/share/plymouth/themes/cbirdu
ScriptFile=/usr/share/plymouth/themes/cbirdu/cbirdu.script
PLYEOF

cat > "$PLY/cbirdu.script" << 'SCREOF'
Window.SetBackgroundTopColor(232, 217, 176);
Window.SetBackgroundBottomColor(232, 217, 176);

bg = Image("background.png");
sw = Window.GetWidth();
sh = Window.GetHeight();
iw = bg.GetWidth();
ih = bg.GetHeight();

scale = sw / iw;
if (sh / ih > scale) scale = sh / ih;

bg = bg.Scale(iw * scale, ih * scale);
sprite = Sprite(bg);
sprite.SetPosition((sw - bg.GetWidth()) / 2, (sh - bg.GetHeight()) / 2, -100);
SCREOF

echo "plymouth" > config/package-lists/cbirdu-plymouth.list.chroot

cat > config/hooks/normal/70-cbirdu-plymouth.hook.chroot << 'HOOKEOF'
#!/bin/sh
set -e
if command -v plymouth-set-default-theme > /dev/null 2>&1; then
  plymouth-set-default-theme cbirdu
  update-initramfs -u
fi
HOOKEOF
chmod +x config/hooks/normal/70-cbirdu-plymouth.hook.chroot

if [ -x chroot/usr/sbin/plymouth-set-default-theme ]; then
  echo "Plymouth est deja present dans la derniere image : oui"
else
  echo "Plymouth n'etait pas dans la derniere image : il est ajoute"
fi
echo "OK : $IMG -> $PLY/background.png"

# ---------------------------------------------------------------------------
etape "3/7  Installateur Calamares : module 'services'"
S="$INC/etc/calamares/settings.conf"
if [ ! -f "$S" ]; then echo "settings.conf introuvable : $S"; exit 1; fi
sed -i -E 's/^([[:space:]]*-[[:space:]]*)services[[:space:]]*$/\1services-systemd/' "$S"
echo "Lignes 'services' dans settings.conf :"
grep -n "services" "$S" || echo "  (aucune)"

# ---------------------------------------------------------------------------
etape "4/7  Toute la collection d'images -> dossier cbirdu du bureau"
BG="$INC/usr/share/backgrounds/cbirdu"
mkdir -p "$BG"
find "$COLL" -maxdepth 1 -type f \
  \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' -o -iname '*.bmp' \) \
  -print0 | sort -z | while IFS= read -r -d '' f; do
  b=$(basename "${f%.*}")
  if ! $IM "$f" -background white -alpha remove -alpha off -quality 90 -strip "$BG/$b.jpg"; then
    echo "  Echec de conversion : $f"
  fi
done
echo "Images dans le dossier cbirdu : $(ls "$BG"/*.jpg 2>/dev/null | wc -l)"
du -sh "$BG"

# ---------------------------------------------------------------------------
etape "5/7  Ecran de verrouillage et de connexion : CBIRDU_008"
IMG=$(exiger "$COLL/CBIRDU_008.png")
mkdir -p "$INC/usr/share/cbirdu" "$INC/etc/lightdm/lightdm-gtk-greeter.conf.d"
$IM "$IMG" -background white -alpha remove -alpha off -quality 92 -strip "$INC/usr/share/cbirdu/lockscreen.jpg"
cat > "$INC/etc/lightdm/lightdm-gtk-greeter.conf.d/99-cbirdu.conf" << 'LDMEOF'
[greeter]
background=/usr/share/cbirdu/lockscreen.jpg
user-background=false
LDMEOF
echo "OK : $IMG -> $INC/usr/share/cbirdu/lockscreen.jpg"

# ---------------------------------------------------------------------------
etape "6/7  Systeme installe sur disque : GRUB, splash, icone d'installation"
IMG=$(exiger "$COLL/CBIRDU_078.jpeg")
mkdir -p "$INC/etc/default/grub.d" "$INC/usr/share/cbirdu" "$INC/usr/local/bin"

# Image du menu GRUB du disque (le menu de l'ISO live est un autre composant)
$IM "$IMG" -resize 1920x1080^ -gravity east -extent 1920x1080 -alpha off -strip PNG24:"$INC/usr/share/cbirdu/grub-background.png"

# Lu par update-grub dans le systeme installe
cat > "$INC/etc/default/grub.d/99-cbirdu.cfg" << 'GRUBEOF'
GRUB_DISTRIBUTOR="CBIRDU Linux"
GRUB_BACKGROUND="/usr/share/cbirdu/grub-background.png"
GRUB_CMDLINE_LINUX_DEFAULT="quiet splash"
GRUBEOF

# Lanceurs du bureau : l'icone d'installation n'a de sens qu'en session live
cat > "$INC/usr/local/bin/cbirdu-trust-launchers" << 'TRUSTEOF'
#!/bin/sh
# Marque les lanceurs du bureau comme fiables, retire "Install Debian",
# et retire l'icone d'installation hors session live
sleep 3
DESK="$(xdg-user-dir DESKTOP 2>/dev/null || echo "$HOME/Desktop")"
LIVE=0
[ -e /run/live/medium ] && LIVE=1
for f in "$DESK"/*.desktop; do
  [ -f "$f" ] || continue
  if grep -q '^Name=Install Debian' "$f"; then
    rm -f "$f"
    continue
  fi
  if [ "$LIVE" = "0" ] && [ "$(basename "$f")" = "installer-cbirdu.desktop" ]; then
    rm -f "$f"
    continue
  fi
  chmod +x "$f"
  gio set -t string "$f" metadata::xfce-exe-checksum \
    "$(sha256sum "$f" | cut -d' ' -f1)" 2>/dev/null || true
done
TRUSTEOF
chmod +x "$INC/usr/local/bin/cbirdu-trust-launchers"
echo "OK : GRUB du systeme installe configure (image, nom, splash)"

fi

# ---------------------------------------------------------------------------
etape "6.5/7  Pilote 【entity-NVIDIA¦canonical_name=NVIDIA】 550 + firmwares (corrige le 800x600 en live)"
mkdir -p config/package-lists
for f in config/bootstrap; do [ -f "$f" ] && sed -i -E '/^LB_(PARENT_)?ARCHIVE_AREAS=/ { /contrib/! s/"$/ contrib"/; / non-free"/! s/"$/ non-free"/ }' "$f"; done
echo "Zones depots :"; grep -E "^LB_(PARENT_)?ARCHIVE_AREAS=" config/bootstrap || true
cat > config/package-lists/cbirdu-nvidia.list.chroot << 'NVEPKG'
nvidia-driver
linux-headers-amd64
firmware-nvidia-graphics
firmware-nvidia-gsp
firmware-amd-graphics
NVEPKG
# Le pilote proprietaire ne marche que si nouveau est bloque
mkdir -p "$INC/etc/modprobe.d"
echo "OK : nvidia-driver 550 + firmwares ajoutes"

# ---------------------------------------------------------------------------
etape "6.6/7  Bureau XFCE dossier + image par defaut (corrige le null)"
mkdir -p "$INC/etc/xdg/xfce4/xfconf/xfce-perchannel-xml"
cat > "$INC/etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfce4-desktop.xml" << 'XFCEEOF'
<?xml version='1.0' encoding='UTF-8'?>
<channel name="xfce4-desktop" version="1.0">
  <property name="backdrop" type="empty">
    <property name="screen0" type="empty">
      <property name="monitor0" type="empty">
        <property name="workspace0" type="empty">
          <property name="color-style" type="int" value="0" />
          <property name="image-style" type="int" value="5" />
          <property name="last-image" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
          <property name="image-path" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
        </property>
      </property>
      <property name="monitor1" type="empty">
        <property name="workspace0" type="empty">
          <property name="color-style" type="int" value="0" />
          <property name="image-style" type="int" value="5" />
          <property name="last-image" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
          <property name="image-path" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
          <property name="last-single-image" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
        </property>
      </property>
      <property name="monitorDisplayPort-0" type="empty">
        <property name="workspace0" type="empty">
          <property name="color-style" type="int" value="0" />
          <property name="image-style" type="int" value="5" />
          <property name="last-image" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
          <property name="image-path" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
          <property name="last-single-image" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
        </property>
      </property>
      <property name="monitorDisplayPort-1" type="empty">
        <property name="workspace0" type="empty">
          <property name="color-style" type="int" value="0" />
          <property name="image-style" type="int" value="5" />
          <property name="last-image" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
          <property name="image-path" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
          <property name="last-single-image" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
        </property>
      </property>
      <property name="monitorHDMI-0" type="empty">
        <property name="workspace0" type="empty">
          <property name="color-style" type="int" value="0" />
          <property name="image-style" type="int" value="5" />
          <property name="last-image" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
          <property name="image-path" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
          <property name="last-single-image" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
        </property>
      </property>
      <property name="monitorDP-0" type="empty">
        <property name="workspace0" type="empty">
          <property name="color-style" type="int" value="0" />
          <property name="image-style" type="int" value="5" />
          <property name="last-image" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
          <property name="image-path" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
          <property name="last-single-image" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
        </property>
      </property>
      <property name="monitorDP-2" type="empty">
        <property name="workspace0" type="empty">
          <property name="color-style" type="int" value="0" />
          <property name="image-style" type="int" value="5" />
          <property name="last-image" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
          <property name="image-path" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
          <property name="last-single-image" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
        </property>
      </property>
      <property name="monitorDP-3" type="empty">
        <property name="workspace0" type="empty">
          <property name="color-style" type="int" value="0" />
          <property name="image-style" type="int" value="5" />
          <property name="last-image" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
          <property name="image-path" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
          <property name="last-single-image" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
        </property>
      </property>
      <property name="monitorDP-4" type="empty">
        <property name="workspace0" type="empty">
          <property name="color-style" type="int" value="0" />
          <property name="image-style" type="int" value="5" />
          <property name="last-image" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
          <property name="image-path" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
          <property name="last-single-image" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
        </property>
      </property>
      <property name="monitorDP-5" type="empty">
        <property name="workspace0" type="empty">
          <property name="color-style" type="int" value="0" />
          <property name="image-style" type="int" value="5" />
          <property name="last-image" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
          <property name="image-path" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
          <property name="last-single-image" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
        </property>
      </property>
      <property name="monitorDVI-0" type="empty">
        <property name="workspace0" type="empty">
          <property name="color-style" type="int" value="0" />
          <property name="image-style" type="int" value="5" />
          <property name="last-image" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
          <property name="image-path" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
          <property name="last-single-image" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
        </property>
      </property>
      <property name="monitorDVI-1" type="empty">
        <property name="workspace0" type="empty">
          <property name="color-style" type="int" value="0" />
          <property name="image-style" type="int" value="5" />
          <property name="last-image" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
          <property name="image-path" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
          <property name="last-single-image" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
        </property>
      </property>
      <property name="monitorVirtual-1" type="empty">
        <property name="workspace0" type="empty">
          <property name="color-style" type="int" value="0" />
          <property name="image-style" type="int" value="5" />
          <property name="last-image" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
          <property name="image-path" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
        </property>
      </property>
      <property name="monitorVGA-1" type="empty">
        <property name="workspace0" type="empty">
          <property name="color-style" type="int" value="0" />
          <property name="image-style" type="int" value="5" />
          <property name="last-image" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
          <property name="image-path" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
        </property>
      </property>
      <property name="monitorHDMI-1" type="empty">
        <property name="workspace0" type="empty">
          <property name="color-style" type="int" value="0" />
          <property name="image-style" type="int" value="5" />
          <property name="last-image" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
          <property name="image-path" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
        </property>
      </property>
      <property name="monitorHDMI-A-1" type="empty">
        <property name="workspace0" type="empty">
          <property name="color-style" type="int" value="0" />
          <property name="image-style" type="int" value="5" />
          <property name="last-image" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
          <property name="image-path" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
        </property>
      </property>
      <property name="monitorDP-1" type="empty">
        <property name="workspace0" type="empty">
          <property name="color-style" type="int" value="0" />
          <property name="image-style" type="int" value="5" />
          <property name="last-image" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
          <property name="image-path" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
        </property>
      </property>
      <property name="monitoreDP-1" type="empty">
        <property name="workspace0" type="empty">
          <property name="color-style" type="int" value="0" />
          <property name="image-style" type="int" value="5" />
          <property name="last-image" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
          <property name="image-path" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
        </property>
      </property>
      <property name="monitorLVDS-1" type="empty">
        <property name="workspace0" type="empty">
          <property name="color-style" type="int" value="0" />
          <property name="image-style" type="int" value="5" />
          <property name="last-image" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
          <property name="image-path" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
        </property>
      </property>
      <property name="monitordefault" type="empty">
        <property name="workspace0" type="empty">
          <property name="color-style" type="int" value="0" />
          <property name="image-style" type="int" value="5" />
          <property name="last-image" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
          <property name="image-path" type="string" value="/usr/share/backgrounds/cbirdu/CBIRDU_003.jpg" />
        </property>
      </property>
    </property>
  </property>
</channel>
XFCEEOF
echo "OK Bureau XFCE dossier xfce + image CBIRDU_003"

etape "6.7/7  Nom CBIRDU Linux partout (corrige le Debian qui reste)"
mkdir -p "$INC/etc" "$INC/usr/share/cbirdu"
cat > "$INC/etc/os-release" << 'OSEOF'
PRETTY_NAME="CBIRDU Linux 2976.1"
NAME="CBIRDU Linux"
VERSION_ID="2976.1"
VERSION="2976.1"
ID=cbirdu
ID_LIKE=debian
HOME_URL="https://github.com/amchoume/cbirdu"
OSEOF
cat > "$INC/etc/lsb-release" << 'LSBEOF'
DISTRIB_ID=CBIRDU
DISTRIB_RELEASE=2976.1
DISTRIB_CODENAME=cbirdu
DISTRIB_DESCRIPTION="CBIRDU Linux 2976.1"
LSBEOF
cp "$INC/etc/os-release" "$INC/usr/share/cbirdu/os-release"
echo "OK Nom CBIRDU Linux os-release + lsb-release"

etape "6.8/7  Icone genet pour rEFInd + volume CBIRDU Linux (corrige les pingouins)"
GENET_SRC="/mnt/cbirdu-build/CBIRDU_Build/config/includes.chroot/usr/share/pixmaps/cbirdu-genet.png"
mkdir -p "$INC/usr/share/pixmaps" "$INC/usr/share/cbirdu" config/includes.binary
if [ -f "$GENET_SRC" ]; then
  cp "$GENET_SRC" "$INC/usr/share/pixmaps/cbirdu-genet.png"
  cp "$GENET_SRC" "$INC/usr/share/cbirdu/genet-refind.png"
  cp "$GENET_SRC" config/includes.binary/.VolumeIcon.png
  echo "OK Icone genet copiee pour rEFInd + volume"
else
  echo "ATTENTION genet introuvable : $GENET_SRC"
fi

etape "7/7  Titre du menu de demarrage : CBIRDU LINUX LIGHT 2976.1"
mkdir -p config/hooks/normal
cat > config/hooks/normal/20-cbirdu-menu-title.hook.binary << 'TITLEEOF'
#!/bin/sh
set -e
# Remplace le titre du menu principal ISOLINUX ("Boot menu")
F=binary/isolinux/menu.cfg
if [ -f "$F" ]; then
  sed -i '0,/^[[:space:]]*menu title .*/s//menu title CBIRDU LINUX LIGHT 2976.1/' "$F"
  echo "Titre du menu :"
  grep -n "menu title" "$F" || true
else
  echo "Attention : $F introuvable, titre non modifie"
fi
TITLEEOF
chmod +x config/hooks/normal/20-cbirdu-menu-title.hook.binary
echo "OK : hook du titre du menu cree"

# ---------------------------------------------------------------------------
etape "Enregistrement dans git"
git add config
git commit -q -m "Menu, ecran de demarrage, installateur, collection d'images, ecran de verrouillage" \
  || echo "(rien de nouveau a enregistrer)"
git log --oneline -3

if [ "$SANS_BUILD" = "1" ]; then
  echo
  echo "Personnalisation terminee (compilation non lancee)."
  exit 0
fi

# ---------------------------------------------------------------------------
etape "Compilation (lb build)"
# Le hook d'Ollama telecharge des fichiers pendant la compilation : on verifie avant
for h in github.com ollama.com; do
  if ! curl -fsSI --max-time 15 "https://$h" > /dev/null 2>&1; then
    echo "Pas d'acces a $h depuis cet ordinateur."
    echo "Le hook d'Ollama en a besoin pendant la compilation."
    echo "Retablissez la connexion, puis relancez : bash $0 --titre"
    exit 1
  fi
done
echo "Connexion OK (github.com, ollama.com)"
sudo lb clean
git checkout -- config/
sed -i 's/qwen2.5:[37]b/qwen2.5:3b/g' config/hooks/normal/99-install-ollama.chroot
lb config --apt-source-archives false --bootappend-live "boot=live components quiet splash nouveau.modeset=0 amdgpu.modeset=1" --bootappend-live-failsafe "boot=live components quiet splash nomodeset"
sudo lb build 2>&1 | tee build.log

if [ ! -f live-image-amd64.hybrid.iso ]; then
  echo "ISO introuvable : la compilation a echoue, voir build.log"
  exit 1
fi
sudo mv live-image-amd64.hybrid.iso "$NOM.iso"
sudo chown "$(id -un):$(id -gn)" "$NOM.iso"

etape "Verification du contenu de l'image"
verif() {
  if [ -e "$2" ]; then echo "  OK        $1"; else echo "  MANQUANT  $1"; fi
}
if cmp -s binary/isolinux/splash.png config/includes.binary/isolinux/splash.png; then
  echo "  OK        menu de demarrage (splash.png)"
else
  echo "  MANQUANT  menu de demarrage (splash.png different ou absent)"
fi
verif "fond d'ecran par defaut"        chroot/usr/share/backgrounds/cbirdu/wallpaper.jpg
verif "nom d'utilisateur live"         chroot/etc/live/config.conf.d/cbirdu.conf
verif "diaporama Calamares"            chroot/etc/calamares/branding/cbirdu/show.qml
verif "identite os-release"            chroot/usr/share/cbirdu/os-release
verif "theme Plymouth cbirdu"          chroot/usr/share/plymouth/themes/cbirdu/cbirdu.plymouth
verif "image de verrouillage"          chroot/usr/share/cbirdu/lockscreen.jpg
verif "configuration LightDM"          chroot/etc/lightdm/lightdm-gtk-greeter.conf.d/99-cbirdu.conf
verif "GRUB du systeme installe"       chroot/etc/default/grub.d/99-cbirdu.cfg
verif "image GRUB du systeme installe" chroot/usr/share/cbirdu/grub-background.png
echo "  Theme Plymouth actif : $(grep '^Theme=' chroot/etc/plymouth/plymouthd.conf 2>/dev/null || echo 'non defini')"
echo "  Titre du menu ISOLINUX :"
{ grep -n "menu title" binary/isolinux/menu.cfg || true; } | sed 's/^/    /'
echo "  Images du dossier cbirdu : $(ls chroot/usr/share/backgrounds/cbirdu/*.jpg 2>/dev/null | wc -l)"
echo "  Lignes services de Calamares :"
{ grep -n "services" chroot/etc/calamares/settings.conf || true; } | sed 's/^/    /'

echo
ls -lh "$NOM.iso"
echo "ISO prete : $BUILD/$NOM.iso"
