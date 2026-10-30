# CBIRDU Linux 2976.1 — fiche de projet

Mise à jour : 30 octobre 2026

## 1. Ce qu'est le projet

- Une distribution personnalisée **basée sur Debian 13 « trixie »**, construite avec **live-build** (version `20250814+kali3`, installée sur le PC sous Kali).
- Elle reçoit ses mises à jour **uniquement de Debian** (`deb.debian.org`, `security.debian.org`).
- Bureau XFCE, installateur Calamares, ISO nommée `CBIRDU_LINUX-2976.1.iso`.
- Identité : « CBIRDU Linux 2976.1 » (fichier `os-release` protégé contre l'écrasement par `base-files`).
- Tamazight : locales `ber_DZ`, `ber_MA`, `kab_DZ`, polices Tifinagh (Noto), Firefox en kabyle, claviers berbères et kabyles (déjà dans XKB).

## 2. Emplacements importants

| Quoi | Où |
|---|---|
| Dossier de compilation | `/home/amcum/CBIRDU_Build` |
| Configuration live-build (sous git) | `/home/amcum/CBIRDU_Build/config` |
| Collection d'images | `/home/amcum/Images/CBIRDU_collection/` |
| ISO produite | `/home/amcum/CBIRDU_Build/CBIRDU_LINUX-2976.1.iso` |
| Disque virtuel de test (20 Go) | `/home/amcum/CBIRDU_Build/cbirdu_disk.img` |
| Journal de compilation | `/home/amcum/CBIRDU_Build/build.log` |
| Étiquettes git de référence | `v1-fonctionnelle`, `v2-installable` |

Images choisies : fond du bureau `CBIRDU_004.jpeg` ; menu de démarrage `CBIRDU_078.jpeg` ; écran de démarrage `CBIRDU_042.png` ; écran de verrouillage `CBIRDU_008.png` ; les 179 images de la collection sont dans le dossier « cbirdu » des fonds d'écran.

## 3. Les scripts

Retrouver leur emplacement : `find ~ -name "cbirdu-*.sh" 2>/dev/null`

| Script | Rôle | État |
|---|---|---|
| `cbirdu-bureau.sh` | fond d'écran, nom « CBIRDU Live user », lanceur de l'installateur | appliqué |
| `cbirdu-calamares.sh` | diaporama `show.qml` de Calamares, version 2976.1 | appliqué |
| `cbirdu-tout.sh` | menu, écran de démarrage, installateur, collection d'images, verrouillage, GRUB du système installé, titre du menu, puis compilation | appliqué (voir options) |
| `cbirdu-tamazight.sh` | locales, police Tifinagh, Firefox kabyle (`--verifier` après compilation) | appliqué |
| `cbirdu-grub.sh` | paquets GRUB (corrige l'erreur `grub-install` code 127) | appliqué |
| `cbirdu-numlock.sh` | NumLock activé au démarrage | enregistré dans git |
| `cbirdu-apt.sh` | retire la source apt `file:/run/live/medium` du système installé | **à lancer** |
| `cbirdu-masque-install.sh` | masque « Install Debian » du menu Applications | **à lancer** |
| `cbirdu-menu.sh`, `cbirdu-build.sh` | anciennes versions, remplacées par `cbirdu-tout.sh` | inutiles |

Options de `cbirdu-tout.sh` :
- sans option : toutes les étapes de personnalisation, puis compilation ;
- `--sans-build` : personnalise sans compiler ;
- `--titre` : saute les étapes 1 à 6 (déjà enregistrées dans git), puis compile.

## 4. Procédure normale

1. Lancer le ou les scripts de modification (ils enregistrent dans git).
2. Compiler : `bash cbirdu-tout.sh --titre` (cinq minutes environ ; une connexion internet est nécessaire pour le hook d'Ollama).
3. Lire la section « Verification du contenu de l'image » : chaque ligne doit être « OK ».
4. Tester l'ISO en live :
   ```
   qemu-system-x86_64 -enable-kvm -m 4G -cdrom /home/amcum/CBIRDU_Build/CBIRDU_LINUX-2976.1.iso -boot d
   ```
5. Tester l'installation (le disque est effacé) :
   ```
   qemu-system-x86_64 -enable-kvm -m 4G -cdrom /home/amcum/CBIRDU_Build/CBIRDU_LINUX-2976.1.iso -drive file=/home/amcum/CBIRDU_Build/cbirdu_disk.img,format=raw -boot d
   ```
6. Démarrer le système installé (sans l'ISO) :
   ```
   qemu-system-x86_64 -enable-kvm -m 4G -drive file=/home/amcum/CBIRDU_Build/cbirdu_disk.img,format=raw
   ```

## 5. Règles pour ne rien perdre

- **Jamais** `lb clean --purge` ni `rm -rf config` : ils effacent toute la configuration.
- Toujours un commit git avant de compiler. Le script de compilation refuse de démarrer si `config/` n'est pas enregistré.
- Sauvegarder une ISO qui marche sans écraser l'ancienne : `cp -n CBIRDU_LINUX-2976.1.iso ~/CBIRDU_LINUX-2976.1_AAAA-MM-JJ.iso`
- Une seule compilation par lot de changements, puis un seul test.
- Lancer la compilation dans `tmux` : elle continue si le terminal est fermé.
- Ne pas mettre à jour Kali en cours de projet sans vérifier `lb --version` ensuite (doit afficher `20250814+kali3`).
- `lb clean` supprime le marqueur de configuration : il faut refaire `lb config`, puis `git checkout -- config/` (le script le fait).
- Le fichier `config/includes.binary/isolinux/menu.cfg` est une copie figée du menu généré, avec le titre changé. À régénérer si la version de live-build change.

## 6. Problèmes déjà rencontrés et leur solution

| Symptôme | Cause | Solution |
|---|---|---|
| L'installateur ne démarre pas, « show.qml does not exist » | diaporama absent | `show.qml` ajouté (`cbirdu-calamares.sh`) |
| « Calamares Initialization Failed : services@services » | module `services` supprimé de Calamares | remplacé par `services-systemd` |
| « grub-install … code d'erreur 127 » | outils GRUB absents de l'image | paquets GRUB ajoutés (`cbirdu-grub.sh`) |
| Compilation arrêtée sur le hook Ollama (« Could not resolve host ») | pas de connexion pendant la compilation | vérifier la connexion ; le script la teste avant |
| « the following stage is required to be done first: config » | `lb clean` a effacé le marqueur | `lb config` puis `git checkout -- config/` |
| Rien de nouveau dans l'ISO | script de configuration non lancé ou ISO ancienne | vérifier `git log` et l'heure de l'ISO |
| `apt update` en erreur sur `file:/run/live/medium` | ligne ajoutée à `sources.list` pendant l'installation | `cbirdu-apt.sh` ; à la main : `sudo sed -i '\|run/live/medium|d' /etc/apt/sources.list` |
| Miroir Kali « taille incohérente » | miroir désynchronisé, indépendant de CBIRDU | attendre ; ne bloque pas la compilation |
| Pavé numérique inversé dans QEMU | état NumLock non synchronisé entre PC et machine virtuelle | `cbirdu-numlock.sh` |

## 7. Vérifié et fonctionnel

Menu de démarrage avec l'image CBIRDU, écran de démarrage CBIRDU, bureau avec fond, « CBIRDU Live user », icône « Installer CBIRDU », installateur en français, installation complète sur disque, démarrage du système installé, locales tamazight (`LC_ALL=kab_DZ.UTF-8 date` affiche « Sem » et « Tub »), mises à jour depuis les serveurs Debian.

## 8. Reste à faire

- Compiler avec `cbirdu-apt.sh` et `cbirdu-masque-install.sh`, réinstaller, puis vérifier : plus d'erreur `apt update`, plus d'« Install Debian » dans le menu, pavé numérique normal.
- Vérifier sur le système installé : menu GRUB du disque avec l'image CBIRDU, écran de démarrage (abeille et serval), absence de l'icône d'installation sur le bureau.
- Titre « CBIRDU LINUX 2976.1 » du menu de démarrage : vérifier qu'il remplace bien « Boot menu ».
- Retirer du système installé les restes du live (Calamares, `live-boot`).
- Ollama est installé hors d'apt : prévoir comment le mettre à jour.
- Le tamazight n'est pas dans la liste des langues de l'installateur (il faudrait traduire Calamares). Les menus du système ne sont pas traduits en tamazight.
- Choisir la langue ou le format de date : `sudo localectl set-locale LC_TIME=kab_DZ.UTF-8`.

## 9. Pour reprendre dans une nouvelle conversation

Coller ce texte :

> Je construis « CBIRDU Linux 2976.1 », une distribution basée sur Debian 13 (trixie) avec live-build, depuis un PC Kali. Dossier : /home/amcum/CBIRDU_Build, configuration sous git (étiquettes v1-fonctionnelle et v2-installable). Elle s'installe en entier dans QEMU, avec ses menus, ses images et le tamazight (locales ber_DZ, ber_MA, kab_DZ). Je travaille avec des scripts bash (cbirdu-tout.sh --titre compile). Il me reste à lancer cbirdu-apt.sh et cbirdu-masque-install.sh, compiler, réinstaller et vérifier. Voici ma fiche de projet : [coller ce fichier]. Ne me fais jamais lancer `lb clean --purge` ni `rm -rf` sans m'avertir.
