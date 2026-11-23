# CBIRDU Linux 2976.1

Distribution personnalisée **basée sur Debian 13 « trixie »**, construite avec **live-build**.

- Bureau XFCE, installateur Calamares
- Mises à jour reçues uniquement de Debian (deb.debian.org, security.debian.org)
- Tamazight : locales ber_DZ, ber_MA, kab_DZ, polices Tifinagh, Firefox en kabyle

## Contenu du dépôt

- `config/` : configuration live-build (hooks, fichiers inclus, menus, installateur)
- `scripts/` : scripts de personnalisation et de compilation (`cbirdu-tout.sh`)
- `CBIRDU_fiche_projet.md` : fiche de projet détaillée

L'image ISO n'est pas incluse dans ce dépôt (trop volumineuse).

## Compiler l'ISO

Prérequis : un système Debian ou dérivé avec `live-build` installé et une connexion internet.

    bash scripts/cbirdu-tout.sh --titre

## Tester dans QEMU

    qemu-system-x86_64 -enable-kvm -m 4G -cdrom CBIRDU_LINUX-2976.1.iso -boot d

## État du projet

Projet personnel en cours de développement. Testé dans QEMU ; les tests sur matériel réel ne sont pas terminés.
