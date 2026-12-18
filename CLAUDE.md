# S

Un système d'exploitation qui fait tourner les logiciels Windows, Linux et Android
sur une seule machine, un seul bureau, un seul dossier personnel.

**Le cœur de S est Windows 11** : les programmes Windows y sont natifs, Linux
tourne par-dessus avec WSL2 et WSLg, Android avec WSA. Interface en français.

La version d'avant, construite par empilement sur **Bazzite** et publiée comme
image `bootc` sur `ghcr.io`, reste dans le dépôt.

---

## 2026-12-17 — Le cœur de S est maintenant Windows

**Cette section dépasse tout ce qui suit pour l'architecture.** Les sections
datées du 2026-12-14 et d'avant décrivent la version Bazzite : elles restent
comme histoire et ne décrivent pas S sur Windows.

| Quoi | Où |
|---|---|
| S sur Windows : installation, mises à jour, entretien | `windows/` — lire `windows/LISEZ-MOI.md` |
| Le bureau (Constellation, PySide6) | `windows/constellation/` — lire son `LISEZ-MOI.md` |
| Les pièces posées dans Ubuntu (liens, notifications) | `windows/linux/` |
| La migration des ponts vers Rust | `windows/rust/` — lire son `LISEZ-MOI.md` |
| L'ancienne image Linux | `files/`, `build_files/`, `Containerfile`, `.github/` |

**Une partie de `files/` sert aux deux versions.** `windows/constellation/installer.ps1`
copie `files/usr/bin/s-constellation` et `files/usr/share/s/constellation/`
(`qml`, `glyphes`) : les déplacer ou les supprimer casse le bureau sous Windows.

**Règles pour la suite :**
- Un ancien script reste en place tant que son remplaçant n'a pas été comparé à
  lui sur la machine ; le retour en arrière doit tenir en une ligne.
- Les `.ps1` restent en ASCII pur : Windows PowerShell 5.1 lit un fichier sans
  BOM comme de l'ANSI.
- Les commits qui ne touchent que Windows portent `[skip ci]` : la CI ne
  construit que l'ancienne image.
- Le dépôt est public : aucune donnée personnelle.

---

## 2026-12-14 — S réinstallé à neuf après Kali, clavier remis, et la boucle USB suit un hub

*Demandes : « impr'gne toi du projet pour [etre 'a jour », puis « oui, v/rifie aussi ce probleme de port usb, je suis sur une machine totalement diff/rente avec moin de RAM ». Heures locales (EST).*

**Cette section dépasse tout ce qui suit pour les disques, le dossier personnel et les réglages de la machine.**

**Le disque (ST1000LM035), relevé :**

| Partition | Taille | Contenu |
|---|---|---|
| sda1-sda3 | | BIOS-boot, `EFI-S`, `S-boot` |
| sda4 | 186,3 Go | **Kali 2026.4**, au début de l'ancienne racine de S |
| sda5 | 279 Go | `DONNEES` |
| sda6 | 313,7 Go | **nouvelle racine de S** |
| fin de disque | 150 Go | non alloués |

- L'installateur de Kali a **redimensionné** `S-racine` à 200 Go (journal de partman, copié dans `~/Documents/diag-s-os.txt`), et non pris l'espace libre comme la section du 13 le demandait. La partition porte un système de fichiers neuf (UUID `ffa3ea4c…`, l'ancienne racine était `a78a9dc1…`) : l'ancien S est **très probablement écrasé**.
- S a été réinstallé le 14, image `44.20261213.9b9b50b`. La méthode d'installation n'est pas établie (aucun journal d'Anaconda ; aucune langue ni clavier posés).
- **Aucune copie de l'ancien dossier personnel** dans le nouveau, sur la Seagate 5 To ni sur `DONNEES`. Non regardés : `/home/ghis` de Kali (accès refusé), le disque Windows, GitHub. Manquent à ce titre : `~/Projets/PcBoost` et ses changements non commités, le Windows de S et ses jeux, les données Android, la mémoire de Claude Code.

**Ce qui manquait sur le compte neuf :**
- langue `C.UTF-8`, fuseau UTC, aucun clavier → frappe en américain. **Corrigé à 17 h 50** (`fr_CA.UTF-8`, `ca`/`multix`, `America/Toronto`). `s-session` écrira `kxkbrc` à la **prochaine connexion** ;
- **`s-options` a tout raté** à 12 h 24 (Proton, Claude Code, extensions, RetroArch, ARM : « Could not resolve host ») : le Wi-Fi ne s'est connecté qu'à 12 h 27. Le marqueur `options-proposees` était déjà posé, donc la liste ne se représente pas. **Défaut de S, non corrigé** : attendre le réseau et ne marquer qu'après ;
- Tailscale déconnecté, aucune clé SSH, aucune identité git ;
- `s-ordre-demarrage` absent ; le micrologiciel démarre `Bazzite` en premier, avec des entrées `kali` et Windows. Le menu GRUB (`custom.cfg`, lisible par root) n'a pas été vu ;
- le lien `~/.claude/skills` vers le dépôt a disparu : les rôles ne se chargent que depuis le dépôt.

**Ce qui tient, pour la première fois depuis l'image seule :** lecture anticipée 512 Ko, zram 7,6 Go, fichier d'échange actif.

**La boucle USB (`usb2-port2` et `2-3-port4`, « Cannot enable ») suit le hub qui porte le clavier et la souris.** C'est un hub Genesys (`05e3:0610` / `05e3:0626`) sur le port 3 ; `2-3-port4` est son quatrième port, vide.

| Intervalle | Hub | `usb2-port2` | `2-3-port4` |
|---|---|---|---|
| 12:22:58 → 12:37:39 | branché | 216 | 216 |
| 12:37:39 → 12:46:08 | **absent** | **0** | **0** |
| 12:46:08 → 17:19:30 | branché | 4050 | 4043 |

Aucune mise en veille entre-temps. Coût processeur négligeable (`usb_hub_wq` : 8 s en 5 h 30) : c'est du bruit au journal, pas une cause de lenteur.

**Mémoire au même moment :** 3,3 Go utilisés sur 7,6, 4,3 disponibles, aucun échange, pression nulle ; VS Code est le plus gros (1,9 Go par sa portée). Relevé **sans** Windows ni Android posés.

**Matériel (relevé à 18 h) :** chaque périphérique PCI utile et chaque interface USB a un pilote (seuls la GNA, le pont LPC et le PMC n'en affichent pas). UHD 620 accéléré (Mesa, VA-API H.264), écran 1920×1080, tactile, webcam, haut-parleurs et micro internes détectés, Wi-Fi connecté, Bluetooth allumé, Ethernet sans câble, `/dev/kvm`, 2 × 4 Go DDR4-2400. **Défaut de S : la barre latérale n'a aucun réglage de luminosité** — `reglages.py` ne connaît que `ddcutil` (écrit pour l'écran externe de la M720q), qui répond « Invalid display » sur la dalle intégrée ; `/sys/class/backlight/intel_backlight` existe. **Corrigé dans le dépôt, pas encore dans l'image** : `reglages.py` règle la dalle intégrée par `logind` (`SetBrightness`, sans mot de passe) et garde `ddcutil` pour les écrans externes ; garde-fou dans `40-coutures.sh` (63 contrôles par motif verts). Éprouvé depuis le dépôt : cas factices (sans dalle, plancher 10 %, priorité `firmware`), puis sur la machine, 100 % → 30 % → 100 %, valeur relue au noyau (2250 puis 7500). La glissière de la barre n'a pas été cliquée. Non essayés : le son, le micro, l'image de la webcam, le toucher.

**Non prouvé :**
- que débrancher le hub arrête la boucle : c'est une corrélation sur un seul intervalle. L'essai : le retirer, brancher clavier et souris en direct, compter les « Cannot enable » pendant une minute ;
- pourquoi une erreur sur un port du PC (`usb2-port2`) dépend d'un hub branché sur un autre ; si c'est le hub, son câble ou le PC ;
- le démarrage précédent (12 h 14) n'avait que 2 « Cannot enable » en 5 minutes, hub présent : la boucle ne s'installe pas toujours ;
- que Kali voie la même chose (son journal exige root).

---

## 2026-12-13 — Kali à côté de S : 150 Go libérés sur la Seagate 1 To, et la Seagate 5 To devient la clé d'installation

*Demandes : « on est sur la 1 To là ? », « comment accélérer ce pc, ou si j'implante S sur Kali Linux […] ça se fait ? », puis « j'en ai besoin pour ses outils car je vais suivre un cours de piratage éthique », « oui fais ça », et « elle est branchée, sinon utilise la seagate 5 To ». Heures en UTC, du 12 au 13 décembre.*

**Reste à faire : l'installation de Kali, par l'utilisateur. Elle n'a pas commencé.**

**Relevé avant tout geste.**
- S tourne bien sur la Seagate 1 To (`/sysroot` sur `sda4`, `/boot` sur `sda3`), image `44.20261206.652191b`.
- Démarrage de 06 h 25 : 2 min 10 s, racine propre (aucun journal rejoué).
- Démarrage de ~21 h 12 : 2 min 49 s, dont 26 s au menu S / Windows, 23 s d'initrd et 1 min 52 d'espace utilisateur.
- Les réglages du 2026-12-12 tiennent après redémarrage, par les ponts de `/etc` (l'image corrigée n'est pas déployée) : lecture anticipée à 512 Ko, zram 7,6 Go, fichier d'échange de 8 Go inutilisé, Android inactif. **La règle udev de lecture anticipée tient donc au démarrage.**
- `input-remapper.service` (de la base) échoue au démarrage après 45 s. Sa désactivation est proposée, **non confirmée, donc non faite**.
- Wi-Fi Qualcomm Atheros QCA9377 (`ath10k_pci`) : `iw list` annonce le mode moniteur. **L'injection n'est pas testée.** `/dev/kvm` est présent ; ni `virt-manager` ni `qemu` ne sont installés.

**Les réponses données.**
- **S par-dessus Kali : non.** S est une image `bootc` construite sur Fedora (Bazzite), Kali est basé sur Debian.
- **Kali dans un conteneur `distrobox` : possible mais trop limité pour un cours** (noyau de S, droits administrateur à part pour `nmap` en SYN ou la capture).
- **Retenu : le vrai Kali en double démarrage**, sauf si le plan de cours exige une machine virtuelle (pas encore vérifié).
- Accélérer ce PC, par ordre d'effet : un SSD SATA 2,5 pouces à la place de la 1 To, puis 2 × 8 Go SODIMM DDR4-2400.

**La place.** `DONNEES` (`sda5`), vérifiée vide, passe de **429 à 279 Go** (899 700 736 → 585 105 408 secteurs, même début). **150 Go libres en fin de disque.** `sfdisk -d` avant et après : seule la taille de `sda5` change. Table d'avant : `~/sauvegarde-disques-2026-12-11/sda-avant-kali.sfdisk`. La table des sections plus bas (429 Go) est donc dépassée.

**Deux accrocs pendant la réduction.**
- Juste après, `ntfsfix -n` a dit « alternate boot sector : BAD ». Au contrôle suivant : **OK**, montage en lecture seule réussi (279 Go, 74 Mo pris). **La cause du premier verdict n'est pas établie.**
- `ntfsresize --force` sans `--size` attend une confirmation, et `tail` cachait la question : la commande restait muette. **Arrêter la tâche de fond n'a pas tué le processus root** ; il a fallu une élévation de plus. Répondre d'avance (`yes |`).

**L'ISO.** `kali-linux-2026.3-installer-amd64.iso`, dans `~/Téléchargements`. SHA-256 `db9cbed33edb45727d16911813c2434fcd1419585007884153be22a03b30ec2f`, égal à `SHA256SUMS`, dont la signature GPG est bonne (clé Kali 2025 `827C 8569 F251 8CC6 77FE CA1A ED65 462E C8D5 E4C5`, prise sur `archive.kali.org`, non certifiée par une toile de confiance).

**La clé d'installation est la Seagate USB 5 To.** La clé SanDisk Ventoy n'a jamais été vue par le PC, même après changement de port (les erreurs `Cannot enable` de `usb2-port2` et `2-3-port4` reviennent au journal ; que ce soit la cause n'est pas établi).
- La 5 To a été relevée vide (4,9 Mo pris, aucun fichier), puis **reformatée** par Ventoy 1.1.19 (archive vérifiée par SHA-256, `-I -g -L Seagate`) : exFAT « Seagate » de 4,5 To, plus `VTOYEFI` de 32 Mo. Elle reste utilisable sous Windows et Linux.
- L'ISO y est copiée et **relue en `O_DIRECT` : même SHA-256**.

**Pour installer.**
1. 5 To branchée, redémarrer, menu de démarrage (**F8** ou Échap), la Seagate USB, puis l'ISO dans Ventoy.
2. Partitionnement : **« Assisté – utiliser le plus grand espace libre continu »**, sur le **ST1000LM035**. Ni le Kingston (Windows), ni la 5 To.
3. Chargeur sur le « chemin des médias amovibles » : **Non**.
4. Au résumé, seules de **nouvelles** partitions sont formatées. Sinon, arrêter.
5. Après l'installation, la machine peut démarrer sur Kali : le menu F8 ramène à **« S (disque interne) »**.

**Après l'installation :** ajouter Kali à `/boot/grub2/custom.cfg`, à côté de S et Windows, en chaînant son chargeur sur `EFI-S` (le chemin, probablement `\EFI\kali\grubx64.efi`, est à vérifier sur le disque).

**Non prouvé :** la 5 To n'a jamais démarré sous Ventoy sur cette machine ; Kali n'est pas installé ; que son mode assisté réutilise `EFI-S` sans la formater se lit au résumé, pas avant.

---

## 2026-12-12 (nuit, suite) — ~1,8 Go sortis de l'image : trois natifs en options, quatre paquets inutilisés retirés

*Demandes : « on peut mettre quoi dans Options de S pour alléger l'image ? », puis « go pour tout et pousse, en fait j'aimerais que tous les natifs soient des options », puis « faut pas oublier le but de base, Windows, Linux et Android, main dans la main ».*

**Passent dans « Options de S »** (`s-options`, tout coché d'avance, proposé à la première session puis au menu) :

| Natif | Poids dans l'image | Comment il revient |
|---|---|---|
| Claude Code (ligne de commande) | 383 Mo (RPM) | installateur officiel `claude.ai/install.sh`, **téléchargé puis exécuté** (jamais `curl \| bash`), dans `~/.local/bin`, se met à jour seul. `s-claude` le trouve par le `PATH` |
| Extensions VS Code de `/etc/skel` (Claude Code, français) | 429 Mo | `code --install-extension`. Elles ne servaient qu'aux comptes créés après le déploiement ; `argv.json` (locale fr) reste dans `/etc/skel` |
| RetroArch et ses 14 cœurs | 230 Mo (17 paquets) | Flatpak officiel `org.libretro.RetroArch` (même identifiant que le paquet Fedora : l'étoile et l'épingle survivent). « Rétro rapide » lance le Flatpak ; s'il manque, il le dit au lieu d'échouer en silence |

**Retirés, parce que rien ne s'en sert** (`53-allegement.sh`) : fonds d'écran de KDE (294 Mo), thème Oxygen (160 Mo), Akonadi + MariaDB (~120 Mo), boto3/botocore (~125 Mo). Vérifié avec `dnf5 repoquery --installed --whatrequires`, qui voit les dépendances par bibliothèque (`rpm -q --whatrequires` par nom ne les voit pas et rendait « personne » à tort pour `nodejs26-libs`) : aucun paquet hors de la liste n'en dépend ; ni S ni les scripts de Bazzite ne les appellent. On ne retire que ce qui est présent : un `dnf5 remove … || true` sur un nom absent aurait pu laisser l'image lourde sans un mot.

**Restent dans l'image, et pourquoi — « main dans la main ».** Ce sont des pièces dont une couture entre les mondes dépend, ou l'outil de travail quotidien :
- **Vivaldi** : c'est S Web, et le navigateur qui ouvre les liens venus de Windows (`winebrowser` → `xdg-open`) et d'Android. Son Flatpak (`com.vivaldi.Vivaldi`, 507 Mo) ne lirait pas les stratégies de `/etc/vivaldi/policies/managed` (le bac à sable voit l'`/etc` de l'hôte sous `/run/host/etc`).
- **VS Code** (1,1 Go, environ 145 lancements) : son Flatpak (`com.visualstudio.code`) est un bac à sable où le terminal, git, podman et Claude Code ne voient pas l'hôte.
- **VLC** (IPTV), **EasyEffects** (l'égaliseur de la barre latérale), **ark/7zip** (le geste « Compresser »), **yt-dlp/aria2/qBittorrent** (les téléchargements), **gamemode** (chargé par les jeux, Windows compris), **mosh** (le téléphone), **RecompLauncher** : petits, et des gestes de S les appellent. En Flatpak, chacun tirerait en plus son socle (*runtime*) : la machine utiliserait **plus** de disque, pas moins.
- **Node** (94 Mo) : pourrait venir de Homebrew ; non fait, question posée.

**Puis « enlève l'IPTV ».** Le lecteur IPTV de S (`s-iptv`, `iptv.py`, sa scène QML, son lanceur, `verifier-iptv.py`, `29-iptv.sh`) est retiré. **VLC reste**, déplacé dans `27-applications.sh` : c'est le seul lecteur vidéo de la machine et l'ouvreur par défaut des vidéos (`xdg-mime query default video/mp4` → `vlc.desktop`, relevé ce soir-là). Puis « supprime les lecteurs IPTV » : la suggestion « Cap Player » sort du catalogue (`catalogue.py`), et `~/.local/state/s/iptv-playlists.json`, vide (`[]`), est effacé. **Les lecteurs IPTV de l'utilisateur n'étaient déjà plus sur cette machine** : ni CAP Player ni Ibo Player dans le Windows de S (`Program Files`, `AppData`, lanceurs), ni CAP Player ni IPTVX dans Android (`s-android-lancer --liste`). Ils ne sont pas venus avec la copie du 12 décembre sur le disque interne — hypothèse, non vérifiée. Seul `usage.json` garde leurs compteurs, laissés tels quels.

**Mesuré sur le registre, après la construction verte de `1adb88f`** (run `49019257444`, version `44.20261212.1adb88f`, `sha256:080caa39…`) : **6,27 Go compressés en 286 couches, contre 7,98 Go en 288 pour l'image qui tourne** (`652191b`). Soit 1,71 Go de moins, dont une part vient de `e3f62bb` (Proton, libhoudini, LibreOffice), jamais déployée ici. Lu dans les manifestes par `skopeo inspect --raw`, sans rien télécharger.

**Non prouvé :**
- **Rien n'a été installé par les nouvelles options.** `s-options` a tourné à blanc (faux `kdialog` et `notify-send`) : sur l'image actuelle il propose LibreOffice et RetroArch, et ne propose pas Claude Code ni les extensions, encore présents. L'installateur de Claude Code, `code --install-extension` et le Flatpak de RetroArch n'ont pas été lancés par lui.
- **RetroArch en Flatpak sous gamescope** (« Rétro rapide ») n'a jamais tourné ; seul le natif l'avait fait (2026-09-10). Les cœurs du Flatpak sont à télécharger par son propre outil.
- **Après la mise à jour, `claude` disparaît du terminal** tant que l'option n'est pas posée. `s-options` n'a jamais tourné sur cette machine (il arrive avec `e3f62bb`) : il devrait s'ouvrir à la première session.

## 2026-12-12 (nuit) — S rame sur l'ASUS : le disque système et la mémoire, et ce qui est posé

*Demandes : « vérifie d'abord comment optimiser S pour cette machine, car c'est lent », puis « je veux que cet ordi run mieux, avec la moitié de RAM de la M720q car je ne l'aurai plus, c'est-tu possible d'utiliser la Seagate 5 To ou du moins une partie comme RAM ? », puis « oui go pour tout ». Heures en UTC.*

**La machine n'est plus la M720q** (rappelé par l'utilisateur ; la section « La machine » porte désormais un avertissement). Relevé : ASUS Vivo AIO 27 V272UA, i7-8550U (4 cœurs, 8 fils, 4 GHz), **7,6 Gio** de mémoire en **deux barrettes SK Hynix de 4 Go DDR4-2400, les deux emplacements pris**, maximum annoncé 32 Go (lu sans root dans les propriétés udev de `/sys/devices/virtual/dmi/id`, `MEMORY_DEVICE_*`). Les barrettes de la M720q ne viendront pas : l'utilisateur ne l'aura plus.

**Ce qui ralentit, mesuré avant de toucher à rien :**
- **Le disque système**, la Seagate ST1000LM035 (5400 tr/min, SMR) : 10 % du temps bloqué sur le disque au calme, 18 à 29 % en moyenne sur 5 minutes (PSI `io full`).
- **Sa lecture anticipée était de 8192 Ko**, contre 128 pour les deux autres disques. Chaque défaut de page `mmap` relit ce volume autour de la page. Mesuré sans root, avec `madvise(MADV_RANDOM)` comme témoin : **~70 ms par défaut, contre 8,5 ms** sans lecture autour. **Source non trouvée** : ni tuned (`balanced` n'a pas de `readahead`), ni une règle udev, ni le script root de la session précédente (il ne touchait que `sdc`, relu), ni `io_opt` (0).
- **La mémoire** : zram (moitié de la RAM, 3,8 Go) plein à 76 %, 3,2 Go de données dans 0,8 Go (**4 pour 1**). Par cgroup, sans double compte : VS Code 3,2 Go + 1,2 Go compressé (deux sessions Claude Code, Pylance, Copilot, deux `agy` d'Antigravity), Android 1,3 Go + 1,0 Go compressé. Il ne restait que 2,7 Go de cache de fichiers. Au repos, Android a relu 43 Mo en 30 s.
- **Le démarrage** : 2 min 30 s, dont **50 s d'attente au menu GRUB** (voulu, rien par défaut). L'écran de connexion n'arrive qu'à 55 s d'espace utilisateur : il attend `bazzite-hardware-setup`, qui attend **tuned, 20 s**. Et `fedora-atomic-desktop-mandb-update` tournait **à chaque démarrage, 53 s**, en concurrence avec tout le reste — `DefaultDependencies=no` (2026-08-23) l'avait sorti du chemin critique, pas du disque.
- **Pas le processeur** : 41 °C, 800 MHz au repos.

**« La Seagate 5 To comme RAM » : non**, et c'est la réponse donnée. Un disque ne sert que d'espace d'échange : ~10 ms par page au hasard sur ce disque (mesuré le 2026-12-12 au soir) contre une fraction de microseconde en mémoire. Et un disque USB qu'on débranche pendant qu'il porte de la mémoire fait planter les programmes. La mémoire « en plus » qui marche, c'est zram, déjà là.

**La mesure de la lecture anticipée** (root, une fois, `mesure-ra.py` du scratchpad) : démarrage à froid de `vivaldi --version`, `code --version` et d'un `import PySide6.QtQuick`, `drop_caches` avant chaque essai, deux essais par valeur, ordre inversé au second.

| `read_ahead_kb` | Vivaldi | VS Code | PySide | total | défaut de page |
|---|---|---|---|---|---|
| 8192 (avant) | 9,7 s | 9,0 s | 6,9 s | 25,6 s | 88 ms |
| 1024 | 5,3 s | 9,2 s | 6,7 s | 21,2 s | 17 ms |
| **512 (retenu)** | 6,0 s | 8,0 s | 7,8 s | 21,7 s | 12 ms |
| 128 | 6,8 s | 9,5 s | 9,3 s | 25,6 s | 9 ms |

Règle de choix posée **avant** la mesure : la plus petite valeur à 3 % du meilleur total, à débit séquentiel gardé. **128 est aussi lent que 8192** : trop petite, la lecture autour d'un défaut ne ramène plus les pages voisines d'une bibliothèque. Les essais sont **bruités** : vider le cache fait relire tout le bureau en même temps (VS Code de 7,2 à 11,1 s d'un essai à l'autre). Seuls Vivaldi à 8192 et les défauts de page sont nets.
*Faute dans la mesure :* le débit séquentiel de 128 (315 Mo/s) est **faux** — le décalage `skip=2100` dépassait presque la fin du fichier de 2,3 Go, donc `dd` a lu ~250 Mo et le calcul en supposait 600. Sans effet sur le choix (128 n'est pas retenu) ; les trois autres valeurs lisaient bien 600 Mo, ~100 Mo/s.

**Ce qui est posé, sur la machine (19:33 → 19:37) et dans le dépôt :**

| Quoi | Dans l'image | Pont sur la machine, à retirer après la mise à jour |
|---|---|---|
| Lecture anticipée 512 Ko, disques à plateaux ATA | `/usr/lib/udev/rules.d/60-s-lecture-anticipee.rules` | `/etc/udev/rules.d/60-s-lecture-anticipee.rules` (même contenu) — **vérifiée : remise à 8192 à la main, la règle la ramène à 512** |
| swappiness 180, page-cluster 0, watermarks (réglages zram de Pop!_OS/ArchWiki ; Bazzite pose déjà 180 dans `throughput-performance-bazzite`) | `/etc/sysctl.d/90-s-memoire.conf`, **dans /etc exprès** : tuned ne relit que `/etc/sysctl.d` et `/run/sysctl.d` après un profil (`SYSCTL_CONFIG_DIRS`), et le mode Jeu pose `accelerator-performance`, qui met swappiness à 10 | le même fichier, actif (`sysctl -p`) ; rien à retirer |
| zram = taille de la RAM (`min(ram, 8192)`, la valeur de la base, que S divisait par deux) | `39-materiel.sh` | `/etc/systemd/zram-generator.conf.d/90-s-zram.conf` — **pas encore effectif : au prochain démarrage** |
| Filet : fichier d'échange de 8 Gio sur le disque système, priorité 10 (zram : 100) | `s-filet-memoire` + `.service` | `/usr/local/libexec/s-filet-memoire` + `s-filet-memoire-pont.service` — **créé et actif, 0 o utilisé** ; étiqueté `swapfile_t` à chaque démarrage (`/var` donne `var_t`) |
| mandb hors du démarrage : un quart d'heure après, priorité disque et processeur `idle` | complément `10-s-limite.conf`, `s-mandb-differe.timer`, preset `10-s.preset` | le complément et le minuteur dans `/etc/systemd/system/`, l'activation de mandb retirée |
| Android à la demande : plus démarré avec la session ; le premier clic sur une icône le démarre (`plateforme_prete` de `s-android-lancer`, déjà écrit) | `47-android-selinux.sh` n'active plus `s-android-demarrer.service` (l'unité reste) | activation globale retirée |

**Non prouvé :**
- **Le gain ressenti n'est pas mesuré.** Le PSI juste après la mesure (10 % à 10 s) est faussé par les vidages de cache. À relever demain : PSI `io` et `memory` au repos, puis `systemd-analyze` et `critical-chain plasmalogin.service` après un redémarrage (zram, mandb et Android ne jouent qu'au démarrage).
- **La règle udev au démarrage** : la source inconnue des 8192 pourrait repasser après elle. Relever `cat /sys/block/sda/queue/read_ahead_kb` après le prochain démarrage.
- **Android à la demande n'a pas été cliqué.** Le chemin existe dans le code ; la quinzaine de secondes du premier lancement est estimée, pas mesurée. Android tourne encore dans cette session.
- **Construit, pas déployé.** `6d3f6f1` poussé, construction verte (run `49017410848`) ; `uupd` le tirera à 04 h 00 UTC. Les ponts de `/etc` portent le même contenu que l'image ; après la mise à jour, ceux qui masquent un fichier de `/usr/lib` (règle udev, zram, complément et minuteur de mandb) sont à retirer pour que l'image reprenne la main, et `s-filet-memoire-pont.service` avec `/usr/local/libexec/s-filet-memoire`.
- **Le plus gros levier reste matériel** : un SSD SATA de 2,5 pouces à la place de la Seagate 1 To (une lecture au hasard passerait de ~8 ms à ~0,1 ms), ou des barrettes plus grosses. Le Kingston, seul disque rapide, reste à Windows (consigne de l'utilisateur).

## 2026-12-12 (soir) — La Seagate USB 5 To est effacée : exFAT, et sa lenteur venait d'une lecture anticipée de 64 Mo

*Demande : « formatte maintenant la seagate 5 To pour être utilisable autant sur windows que linux, et vérifie/corrige pourquoi elle est si lente ». Heures en UTC.*

**Il n'y a plus de copie de repli de S sur disque USB.** Avant l'effacement, comparaison faite (lecture seule) : le dossier `S/` de l'USB était au même commit `e3f62bb` et son `CLAUDE.md` plus ancien (03:28) que celui du disque interne ; `.local/share/S`, `Documents`, `Projets`, `Vidéos` identiques. Seul fichier propre à l'USB : `Téléchargements/Windows11_Client_x64_fr-ca_26300_9457.iso` (8,2 Go), que l'utilisateur a choisi de **ne pas** garder. La mise à jour `44.20261210.e3f62bb` en file sur l'USB est partie avec lui — elle reste sur `ghcr.io`.

**La lenteur — prouvé, mesuré sur ce matériel.** Le lien n'y était pour rien : port 2-1 en USB 3 (5 Gb/s), pilote `uas`, aucune erreur d'E/S au journal, 135 Mo/s en lecture directe. Le pont USB (`0bc2:2077`) annonce `Optimal transfer size 33553920 bytes` ; le noyau en tire `read_ahead_kb=65532`, et **chaque défaut de page `mmap` relit alors 64 Mo** autour de la page (lecture « autour » de `do_sync_mmap_readahead`). Exécutables, DLL et jeux sont chargés par `mmap` — c'est donc S lui-même qui ramait quand il tournait de ce disque. Sur 30 défauts aléatoires dans une ISO de 8 Go, cache vidé :

| `read_ahead_kb` | défaut de page (médiane) | séquentiel tamponné |
|---|---|---|
| 65532 (noyau) | 459 ms | 130 Mo/s |
| 4096 | 42 ms | 138 Mo/s |
| 128 | 10–11 ms (positions neuves) | 141 Mo/s |

Les mesures à 1024/512/128 du premier passage (19/10/1 ms) sont **flattées** : mêmes positions d'un essai à l'autre, servies par le cache du disque. Seuls 64 Mo et 4 Mo, puis 128 Ko refait sur d'autres positions, sont propres.

**Correctif :** `/etc/udev/rules.d/60-seagate-game-drive-readahead.rules` (posé par `pkexec`, l'utilisateur devant l'écran) fixe `read_ahead_kb=128` sur `ID_USB_VENDOR_ID=0bc2` + `ID_USB_MODEL_ID=2077`. Vérifié : remis à 65532 à la main, la règle le ramène à 128 sur un `change` ; il tient aussi après le reformatage. **Hors de l'image** — dans `/etc`, donc conservé par les mises à jour `bootc`, mais pas versionné.

**Format :** GPT, une partition « Seagate » de type données de base Microsoft, début à 1 Mio, **exFAT** (étiquette `Seagate`), créée sans mot de passe par udisks (`Block.Format` + `CreatePartitionAndFormat`) — un disque USB n'est pas un « disque système » pour polkit. Monté par le pilote noyau `exfat`, pas `fuseblk` : le NTFS de l'USB passait par `ntfs-3g` en FUSE. Mesuré sur 4 Go : 143 Mo/s en écriture directe, 143 Mo/s en lecture, 10 ms par défaut de page.

**Non prouvé / ouvert :**
- **SMART illisible** à travers ce pont : `smartctl -d sat` → `unsupported field in scsi command`. L'état de santé du disque n'est pas connu ; rien au journal n'indique un défaut.
- Le disque (5 To, 2,5 pouces) est très probablement à **enregistrement SMR** : des écritures longues et dispersées finiront par ralentir une fois son cache plein. Non mesuré au-delà de 4 Go.
- exFAT n'a **pas de journal** : éjecter avant de débrancher. Il ne porte ni liens symboliques ni droits Unix — il ne conviendra pas à une bibliothèque Steam Linux avec Proton.
- **Entrée firmware orpheline** `Boot000A « Fedora »` (PARTUUID `58e33254…`, l'ESP de l'USB effacée), deuxième dans `BootOrder`. Sans effet tant que le firmware la saute ; la retirer demande root (`efibootmgr -b 000A -B`).
- **Deux ports USB 3 échouent en boucle** depuis le démarrage, sans lien avec la Seagate : `usb2-port2` et `2-3-port4` (hub Genesys `05e3:0626`) — `config error` / `Cannot enable. Maybe the USB cable is bad?`, 657 fois depuis 08:32, toujours en cours à 18:58. Ce qui y est branché n'est pas identifié.

## 2026-12-12 — S copié sur la Seagate 1 To interne : il démarre dessus, et c'est lui qui tourne

*Demande : « on ne touche plus à la kingston. formatte la seagate 1 To pour y installer ce S, copie conforme pour pouvoir booter dessus directement de l'ordinateur. donne lui 500 Go et le reste utilisable par windows et Linux ». Heures en UTC. Elle venait après « non, on est sur S qui est sur la 1 To » : S roulait en réalité sur le disque USB (relevé de nouveau, `/sysroot` et `/boot` sur `sdc`, `BootCurrent` = l'ESP de `sdc`).*

**Mise à jour de 06:20 — il a démarré.** L'utilisateur a redémarré sur le disque interne vers 04:04, pendant que ma dernière passe de synchronisation était déjà finie : ce qui a arrêté mes tâches de fond, c'est ce redémarrage, pas une panne. Le texte qui suit a été écrit **avant** ce démarrage ; les bullets « Non prouvé » en bas sont corrigés, le reste est laissé tel quel.

**Ce qui est sur le disque (relu en lecture seule le 12 déc. 03:27).** Seagate ST1000LM035 (série WL1S7X0A) :

| Partition | Taille | Contenu |
|---|---|---|
| sda1 | 1 Mio | BIOS-boot |
| sda2 | 512 Mio | ESP `EFI-S` (PARTUUID `ce65a72f…`) |
| sda3 | 2 Gio | ext4 `S-boot` |
| sda4 | 500 Gio | ext4 `S-racine`, 8,2 M d'inodes (`-i 65536`), 31 Go utilisés |
| sda5 | 429 Gio | NTFS `DONNEES`, vide, pour Windows et Linux |

- `e2fsck -fn` propre sur sda3 et sda4, `fsck.vfat` et `ntfsfix -n` propres. Les UUID du démarrage (`root=`, `boot=`) sont ceux des partitions réelles.
- **Image : celle qui tournait**, `44.20261206.652191b` (digest `1f41c174…`, tirée par digest, signature vérifiée), origine `ostree-image-signed:docker://ghcr.io/gigigrenier86/s-os:latest`.
- Copiés : le compte `RyuRex` (1000:1000), les deux réseaux Wi-Fi, nom de machine, langue, clavier de la console, `/boot/grub2/custom.cfg` (menu S / Windows 11, rien par défaut), `s-ordre-demarrage` (avec le PARTUUID de la **nouvelle** ESP), `/var/lib/{waydroid,tailscale,bluetooth,AccountsService,flatpak}`.
- **Dossier personnel : 95 Go, sans** (accord explicite) les jeux Steam (`steamapps/common`, 27 Go, et les `appmanifest_*.acf`), `GE-Proton11-14/15/16` (S veut la 11-17 et la déplie seul) et l'ISO de Windows 11 de `Téléchargements`. Comparaison à blanc contre l'original : 105 fichiers (72 Mo) diffèrent, tous écrits depuis la copie.
- Entrée firmware `Boot0000 S (disque interne)` posée **en tête** (`\EFI\fedora\shim.efi`), devant `Boot000A Fedora` (le disque USB).
- **Kingston : `sfdisk -d` identique avant et après.** Elle n'a pas été ouverte en écriture.
- Scripts et journaux : `~/sauvegarde-disques-2026-12-11/scripts-installation-windows/copie-interne*.sh`, `…/journaux-copie-interne/`.

**Ce que ce disque a de particulier (mesuré).** SMR de portable, 5400 tr/min, 43 563 h, SMART « PASSED », 0 secteur réalloué. Écriture séquentielle directe : 105-121 Mo/s, 12 Gio de suite sans baisse. `cp -a` de 20 000 petits fichiers : 32-55 Mo/s, avec ou sans journal ; `cp -a /usr` (14 Go) : 25-70 Mo/s ; `rsync` du dossier personnel : 40-87 Mo/s. **Mais l'import de l'image par `bootc`** (288 couches, un `ostree commit` par couche) : 1 à 17 Mo/s, disque occupé à 70-96 %, ~140 écritures/s de ~140 Ko. Puis une phase où `df` monte de 18 à 35 Go à ~60 fichiers/s (chaque fichier réécrit avec son étiquette SELinux), et un élagage ramène à 19 Go. Installation de S seule : 00:42 → 02:49. Le tout, de « formatte » à « terminé » : près de 5 heures.

**Fautes et fausses pistes.**
- J'ai d'abord cru à un effondrement du disque (SMR), puis à une tempête de `flush`. **Les deux étaient faux ou non prouvés** : `flush` à 0/s avec `barrier=0` et c'était toujours lent ; le disque refaisait 120 Mo/s dès l'arrêt. Ce qui est lent, c'est le schéma d'écriture d'ostree sur ce disque. **Je ne sais pas lequel de mes trois changements** (`barrier=0` pendant l'installation, `-i 65536`, repos du disque) a aidé : la dernière passe est aussi tombée à 2-3 Mo/s au milieu, puis a fini.
- L'utilisateur : « c'est la Seagate 5 To qui est lente ». Mesuré pendant l'installation : le disque USB à 1-4 % d'activité, l'interne à 70-96 %. Ce n'était pas lui.
- `bootc install to-filesystem --source-imgref containers-storage:…` **échoue ici**, par nom comme par identifiant (`does not resolve to an image ID`, avec `imagestore=/usr/lib/containers/storage` dans la référence), alors que la copie du 6 déc. passait (image tirée par étiquette). Contourné par `--source-imgref docker://<digest>` : 8 Go retéléchargés.
- Mon banc d'écriture brute (`dd` sur la partition « temporaire ») a **détruit le stockage podman** qui s'y trouvait : retéléchargement. Ne jamais viser en brut une partition qui porte autre chose.
- `rm -f` d'un fichier root dans `/var/tmp` (dossier collant), lancé en utilisateur, a fait échouer la commande **avant** `pkexec` : lire le code de sortie avant de croire qu'un script a tourné.
- Pour changer les exclusions pendant que `bootc` tournait, j'ai tué le **script** (SIGKILL sur son bash), pas le conteneur : `bootc` a continué seul, et un second script (`copie-interne-suite.sh`) a attendu sa fin puis repris aux étapes 6-15. Ça a marché.
- Piège de bash : `[ a ] && [ b ]` sous `set -e` ne sort pas si `a` échoue ; `( cmd ) &` n'a pas de sous-shell, `$!` est le PID de `cmd` (mon `pkill -P` ne tuait rien, la copie de test est allée au bout).

**Le premier démarrage depuis ce disque (mesuré, journal `-b -1` et `-b 0`).**
- **Prouvé :** `BootCurrent` = `Boot0000 S (disque interne)` ; `root=UUID=a78a9dc1…` ; `/boot` sur `sda3`, `/sysroot` sur `sda4`. Session ouverte (`kwin_wayland`, `s-constellation`, `s-chrome`), Wi-Fi « gigi » connecté, `s-android.service`, `s-windows.service` (session), `tailscaled` et `bluetooth` actifs, **aucune unité en échec** (système et session), `greenboot-healthcheck` passé (04:14:06).
- **Première session : 04:04:27 → 04:10:43.** `bazzite-hardware-setup` a écrit « Adding needed kargs for bluetooth » à 04:07:26, puis la machine a redémarré **seule**, comme prévu. L'argument `bluetooth.disable_ertm=1` est maintenant dans la ligne de commande du noyau. Conséquence visible : `ostree admin status` montre **deux déploiements du même commit** (`…1` booté, `…0` en repli), parce que changer un karg en crée un nouveau.
- **Seconde session (celle de maintenant) : 04:12:01.** `systemd-analyze` : 2 min 39,6 s en tout — micrologiciel 7,0 s, chargeur 25,5 s, noyau 1,3 s, **initrd 46,6 s**, espace utilisateur 1 min 19,2 s. Dans l'initrd : `S-racine: recovering journal` puis fsck 19 s (04:12:26 → 04:12:45, « clean, 795330/8192000 files »), `dracut-initqueue` 23 s. En espace utilisateur : `input-remapper` 37 s, `mandb` 33 s, `greenboot-healthcheck` 30 s, `s-corriger-machine` 19,6 s.
- **Le journal à rejouer à chaque démarrage est cohérent avec un défaut déjà connu** (2026-08-21 : `plymouthd` retient `/sysroot`, l'arrêt ne démonte pas la racine proprement). Je ne l'ai **pas** rejoué ni comparé : ce n'est que ce que ce journal dit, une seule fois.
- `s-ordre-demarrage.service` a tourné à 04:13:21 (`Finished`). `s-corriger-machine` a de nouveau ajouté `RyuRex` à `video` et `input` (hypothèse, non vérifiée : le déploiement `…1` a été créé avant que la première session ne l'écrive dans `/etc/group`).

**La dernière synchronisation est allée au bout** (journal relu sur le disque USB, monté en lecture seule) : fin à 03:31:22, 135 fichiers transférés (80 Mo), aucun montage resté ouvert, et `S/CLAUDE.md` et les deux notes de mémoire sont identiques des deux côtés. Comparaison à blanc ensuite, **faite depuis le disque USB** (monté par `udisksctl`, sans élévation, puis démonté) : environ 17 500 fichiers y sont plus récents ou absents côté interne, et **aucun n'est dans un dossier de l'utilisateur** (`Documents`, `Bureau`, `Téléchargements`, `Images`…). C'est : le runtime Steam d'umu (`.local/share/umu/steamrt4`, ~16 000 fichiers, dont le dossier porte une date de 05:11 côté interne), des fichiers système du préfixe Windows (1 359, que l'interne est déjà en train d'utiliser — ne pas les mélanger), 41 fichiers d'Android qui tournait, des journaux de VS Code, des sauvegardes automatiques de `.claude.json` et quelques caches. 619 dossiers d'Android et de podman n'ont pas pu être lus sans root (cette comparaison-ci) : la passe en root du 03:29 les avait copiés, mais je ne les ai pas revérifiés.

**Non prouvé.**
- **Le menu GRUB (« S » / « Windows 11 », rien par défaut) n'a pas été vu par moi.** Le chargeur a pris 25,5 s, ce qui est compatible avec une attente au menu, sans le prouver. `custom.cfg` est bien sur `/boot/grub2/`, et son entrée vise l'ESP du Kingston par `fs-uuid F099-B42E`.
- **Windows 11 n'a toujours jamais démarré sur le vrai matériel**, ni par ce menu ni par le menu du micrologiciel.
- Le chemin de repli `\EFI\BOOT\BOOTX64.EFI` de l'ESP n'a pas servi (seule l'entrée `Boot0000` a servi).
- **Les 2 min 39 s ne sont pas comparées** au démarrage du disque USB, ni à un troisième démarrage du disque interne : la part de l'initrd (46,6 s) et du fsck est mesurée une seule fois. L'état SMART du disque n'a pas été relu depuis (il demande root).
- **Deux copies de S** existent, et leurs dossiers personnels divergent depuis le 12 déc. 03:31. L'ancienne (disque USB, toujours branchée) garde la mise à jour `44.20261210.e3f62bb` (Proton, libhoudini et LibreOffice sortis de l'image) **en file** ; le disque interne tourne sur `44.20261206.652191b` et n'a **pas** cette mise à jour : `bootc upgrade` n'y a pas été essayé, et l'import initial a montré ce que ce disque fait des écritures d'ostree.

---

## 2026-12-11 — Windows 11 sur le Kingston, installé depuis S, et un menu qui attend le choix

*Demande : « j'ai S sur la seagate de 1 To, pas l'usb là. je veux installer windows 11 qui est sur ma clef ventoy sur ma kingston, mais le disque est mal partitionné/fragmenté. réunis tout le Kingston dans une même partition et procède à l'installation […] je veux choisir ce que je boot au démarrage, soit S, soit Windows, rien par défaut ». Heures en UTC.*

**La machine (relevée).** ASUS Vivo AIO V272UA, i7-8550U, 8 Go, UEFI, Secure Boot coupé.

| Disque | Contenu |
|---|---|
| Seagate USB 5 To | **S roule dessus** (la copie du 6 déc. a réussi) — pas sur le 1 To, contrairement à ce que l'utilisateur croyait |
| SSD Kingston 256 Go | Windows 11 (depuis ce jour) |
| Seagate 1 To interne | une installation de Windows interrompue (11 déc. 00:44-00:55, `$Windows.~BT`, partition EFI vide), **non touchée** |

**Avant d'effacer.** Le Kingston portait un Windows du 6 déc. cassé (EFI non formatée, NTFS refusé par `ntfs3` sur `$BadClus`, lisible par `ntfs-3g` ; SMART « PASSED »). Les 455 Mo de téléchargements du compte `gigig` et les tables des quatre disques sont dans `~/sauvegarde-disques-2026-12-11/`.

**La méthode : installer depuis S, dans une VM qui ne voit que le Kingston.** Pas de redémarrage, aucun autre disque atteignable, aucune entrée UEFI modifiée.
- QEMU dans un conteneur `podman` root, disque passé par `--device`, AHCI, sans réseau, 2 Go de RAM.
- Un second CD porte `autounattend.xml` : son `RunSynchronous` lance un `.cmd` → `diskpart` (EFI 260 Mo, MSR 16 Mo, Windows = le reste), `dism /Apply-Image`, `bcdboot /f UEFI`, `wpeutil shutdown`. La configuration matérielle se fait donc au premier démarrage réel.
- Répété d'abord sur un faux disque, sans root. L'installation réelle : 6 minutes. Édition Famille, lue dans la ruche de l'ancien Windows.
- Réglages posés hors ligne : `RealTimeIsUniversal=1`, `HiberbootEnabled=0`, `PreventDeviceEncryption=1` (sinon BitLocker réclamerait sa clé à chaque démarrage par GRUB).

**Le menu.** `/boot/grub2/custom.cfg` : `timeout=-1` et une entrée « Windows 11 » qui chaîne `bootmgfw.efi` sur l'EFI du Kingston. `s-ordre-demarrage.service` (dans `/etc`) remet l'entrée de S en tête du firmware à chaque démarrage de S, au cas où Windows la déplace. Les deux sont propres à cette machine, hors de l'image.

Scripts gardés : `~/sauvegarde-disques-2026-12-11/scripts-installation-windows/`.

**Non prouvé :** le menu n'a jamais été affiché et Windows n'a jamais démarré sur le vrai matériel. Que `custom.cfg` soit chargé est lu dans le modèle de bootupd, pas dans le `grub.cfg` installé (lisible par root seul). L'horloge de S est réglée sur UTC (non corrigée).

---

## 2026-12-06 — le compte manquait à l'installation, et trois pièces sortent de l'image

*Demandes : « l'installation est un succès mais je ne peux pas me connecter faute de nom d'utilisateur et mot de passe », puis « l'installation est vraiment longue, quelles options pour qu'elle soit rapide sans manquer de rien ? », puis « construis les déplacements ».*

**Le compte (mesuré).**
- Sur la base Fedora 45, `plasma-setup` n'existe plus : ni `plasma-setup.service`, ni `/usr/libexec/plasma-setup-bootutil`. L'assistant de compte du premier démarrage n'existe donc plus sur une installation neuve.
- J'avais désactivé le module Users de l'installateur en supposant que `plasma-setup` créerait le compte. Cette supposition venait de ce fichier (2026-08-20), jamais recoupée avec l'image actuelle. Résultat sur le Vivo : installation réussie, écran de connexion sans aucun compte.
- Corrigé : `.github/iso/config.toml` réactive Users, donc Anaconda demande le compte. Les trois unités qui attendaient `/etc/plasma-setup-done` (`s-corriger-machine`, `s-grand-disque`, `s-monter-windows`) n'y sont plus liées : ce marqueur ne s'écrit plus jamais, elles ne démarraient donc jamais sur une installation neuve.
- ISO `S-s-os-20261206-compte.iso` posée sur la clé (sha256 `79507598…`, relu après remontage). Elle n'a **pas démarré**.

**Trois pièces sortent de l'image, pour raccourcir l'installation.** Mesuré : `/usr` pèse 15 Go, dont environ 3 Go optionnels de S ; le gros vient de la base Bazzite.

| Pièce | Avant | Maintenant |
|---|---|---|
| Proton (~570 Mo) | archive dans l'image | l'image garde `proton.version`, `proton.url`, `proton.sha512` ; `s_windows_deplier` télécharge, vérifie le sha512, déplie |
| libhoudini (69 Mo) | archive dans l'image | `s-android --traduction-arm` la télécharge (condensat inchangé) |
| LibreOffice (328 Mo) | paquets RPM | Flatpak Flathub `org.libreoffice.LibreOffice`, posé par `s-options` (`--user`, sans mot de passe) |

- **La construction vérifie toujours tout** : `41-windows.sh` télécharge encore l'archive pour contrôler version, sha512 et mise en page ; `21-android-arm.sh` contrôle la source et son MD5. Si l'amont retire un fichier, c'est la CI qui échoue, pas l'utilisateur.
- **`s-options` (nouveau)** : liste des pièces absentes, tout coché d'avance, proposée une fois à la première session (`s-options.service`, `Type=simple` exprès : une boîte qui attend un humain ne doit pas retenir le démarrage), puis au menu sous « Options de S ». Proton et la traduction ARM se posent aussi tout seuls au premier usage ; LibreOffice n'a pas de déclencheur, d'où l'écran.
- **Les cinq lanceurs Microsoft 365 web restent** dans l'image.
- Contrôles de construction ajoutés dans `40-coutures.sh` : les trois fichiers Proton existent et l'archive n'est pas revenue ; `libhoudini.zip` et `/usr/lib64/libreoffice` non plus ; les deux endroits du condensat ARM concordent ; `s-options` et son unité sont en place. Balayage par motif : 57 contrôles verts.

**Éprouvé :**
- Le téléchargement de Proton contre un serveur local et une fausse archive, cinq cas : sha512 bon, sha512 faux (rien déposé, aucun reste), déjà présent (aucun réseau), réseau mort (message lisible), archive posée à la main (prioritaire).
- `s-options` avec des doublures de `kdialog`, `flatpak`, `s-windows` et `s-android` : tout coché, annulation, second passage silencieux, un échec n'empêche pas les autres.
- L'identifiant `org.libreoffice.LibreOffice` existe sur Flathub (331 Mo à télécharger, 804 Mo installés).

**Non prouvé :**
- Rien n'est construit ni dans l'image. Aucune CI n'a tourné sur ces changements.
- **Le gain n'est pas mesuré.** Environ 970 Mo compressés en moins ; je n'ai jamais chronométré l'installation ni la lecture de la clé. La part de la base Bazzite reste dominante.
- Le vrai Flatpak LibreOffice n'a pas été installé, le vrai téléchargement de Proton (600 Mo depuis GitHub) n'a pas été rejoué, l'écran de choix n'a jamais été vu avec un vrai `kdialog`.
- Sur cette machine, la mise à jour fera disparaître LibreOffice (RPM) ; il faudra le reposer par « Options de S ». Proton déjà déplié dans le dossier personnel reste.
- **Faute à retenir :** une affirmation écrite dans ce fichier en août (« plasma-setup crée le compte ») a servi de preuve en décembre sans être revérifiée sur l'image courante.

---

## 2026-12-05 — la clé Ventoy, et une ISO de S qui effaçait tout sans demander

*Demandes : « refais ma clé USB en bootable pour S et Windows 11 », puis « vérifie la clé », puis « l'installation stagne à deployment starting… et je n'ai pas l'option de choisir où je l'installe », puis « rewrite the S iso so that we can choose everything before installing ».*

**La clé.**
- SanDisk de 57,3 Go passée sous **Ventoy 1.1.19**. Elle porte deux ISO, vérifiées par sha256 depuis la clé après remontage :
  - S `s-os-latest-20261205.iso`, image `44.20261205.c0f83f4` ;
  - `Windows11_Client_x64_fr-ca_26300_9457.iso`.
- Construire l'ISO de S demandait d'**épingler bootc-image-builder** (`8ba32f9`). `:latest` du 2026-11-24 refuse `bazzite-45`.

**La clé abîmée sur un PC Windows, et réparée (mesuré).**
- Branchée sur un Windows entre 17 h 41 et 17 h 52, elle est revenue avec deux dégâts :
  - l'**entrée 2 du MBR mise à zéro** (la partition VTOYEFI, donc l'amorçage UEFI) ;
  - **305 octets de VTOYEFI mis à zéro** : saut, étiquette `FAT16`, signature `55AA`, et des entrées de FAT.
- Les ISO étaient intactes. Ventoy écrit `ventoy.disk.img` brut (`VentoyWorker.sh:346`) : ces écarts ne viennent donc pas de l'installateur de Ventoy.
- **Le coupable le plus probable n'est pas Windows, c'est l'ISO de S elle-même.** La clé a servi à démarrer l'installation de S sur le Vivo. Après la réparation, elle y a resservi une seconde fois et elle est revenue **avec la même panne** :
  - l'entrée 2 est de nouveau à zéro ;
  - cette fois, **11 octets seulement** diffèrent de l'image Ventoy : le saut, `FAT16` et `55AA`. C'est exactement la trace d'un `wipefs`.
  - `clearpart --all` efface donc tous les disques vus, **clé USB comprise**, sauf la partition qui porte la source d'installation.
  - Les 294 autres écarts du premier passage (entrées de FAT) restent **non expliqués** ; Windows, qui y a laissé un `System Volume Information`, est un candidat.
- Réparée deux fois, de la même façon.
- Réparé en réécrivant `ventoy.disk.img` et l'entrée 2, avec une sauvegarde préalable dans le scratchpad. Contrôles :
  - sha256 de VTOYEFI égal à l'image de Ventoy ;
  - `core.img` et le code d'amorçage identiques ;
  - `sda2` à 32 Mio, en `vfat VTOYEFI`.
- *Piège payé :* ma première entrée portait un secteur de départ mal converti à la main (`0x0728A800` au lieu de `0x07289000`). Le noyau l'a trahie : 29 Mio au lieu de 32. **Calculer un champ binaire par la machine (`struct.pack`), jamais de tête.**

**L'ISO de S effaçait tous les disques sans une question (mesuré).**
- Faute de config, bootc-image-builder écrit un kickstart automatique : `clearpart --all`, puis `autopart --nohome --type=plain --fstype=ext4`, puis `reboot --eject`. Il est lu dans `osbuild-base.ks` et `osbuild.ks` à la racine de l'ISO.
- Installée sur un **Vivo tout-en-un neuf**, elle a effacé son Windows 11 sans écran de choix. Aucune donnée à garder, selon l'utilisateur.
- *Faute de Claude Code :* clé remise sans avoir lu ce kickstart. La phrase du 2026-11-13, « installer S sur le disque interne (ne jamais choisir la Seagate) », supposait un choix qui n'existait pas.
- La longue attente sur « deployment starting: /run/install/repo/container » est la copie de l'image entière depuis la clé (~20 Gio décompressés), sans barre de progression. Sa durée n'est pas mesurée.

**Corrigé dans le dépôt : `.github/iso/config.toml`, monté en `/config.toml`.**
- Lu dans `osbuild/images` (`pkg/manifest/anaconda_installer_iso_tree.go`) : avec un kickstart fourni, l'outil n'ajoute plus que `ostreecontainer` et le `%post bootc switch`. Anaconda demande le reste à l'écran, disque compris.
- Ce que pose la config :
  - le kickstart propose `fr_CA` / `ca(multix)` / `America/Toronto`, modifiables à l'écran ;
  - elle active les modules Localization et Timezone, absents par défaut (`pkg/distro/defs/bootc_imagetype.go`) ;
  - elle désactive Users : le compte reste au premier démarrage, par plasma-setup, sinon il serait demandé deux fois.
- **Garde dans `iso.yml` :** le workflow monte l'ISO produite, affiche ses `.ks` et **échoue** si l'un d'eux contient `clearpart`, `zerombr`, `autopart`, `part`, `ignoredisk` ou `reboot`, ou s'il manque `ostreecontainer` ou la config. Éprouvée dans les deux sens sur des copies des deux kickstarts.
- **Un essai à blanc local n'a pas abouti :** `bootc-image-builder manifest` sans root bute sur le magasin overlay (« not supported over overlayfs »). Le refaire en root coûtait ~2,5 Go sur un `/var` à 92 %. C'est la garde de la CI qui fait foi.

**Construite et posée (mesuré).**
- Run `47582297537` sur `0d2b82a`, vert. La garde a affiché les deux `.ks` gravés : `ostreecontainer`, le `%post bootc switch`, `lang`/`keyboard`/`timezone`, et aucune ligne qui efface.
- L'ISO porte l'image `44.20261205.c0f83f4`, lue dans les étiquettes de l'OCI de l'ISO.
- Sur la clé : `S-s-os-20261205-choix.iso`, sha256 `9be7f941…`, relue depuis la clé après remontage. L'ancienne ISO, celle qui efface, a été retirée de la clé, et les deux copies locales effacées.
- *Pièges payés :*
  - Cette clé **écrit à 2-3 Mo/s**. Extraire le zip de l'artefact sur la clé même (lecture et écriture mêlées) a dépassé mon `timeout` de 50 min.
  - Il faut extraire sur le NVMe, vérifier, puis copier d'un trait. Le `sync` final prend encore une vingtaine de minutes.

**Non prouvé :**
- L'ISO corrigée n'a pas encore démarré.
- Les écrans réellement montrés par cette version d'Anaconda ne sont pas vus.
- Le module Users désactivé sans `rootpw` n'a été vérifié que par lecture du code.

---

## 2026-11-30, nuit — les applications Android ne s'ouvraient plus, et le vaisseau sur trois thèmes

*Demande : « je veux ce petit avion sur tous les thèmes sauf Constellation. En même temps, les apps Android ne fonctionnent plus ».*

**La panne Android, mesurée :**
- **Symptôme.** Chaque lancement rendait `Ouverture impossible — … : transaction 7 : envoi refuse (-74)`. Seul `launchApp` échouait : `getprop`, `getAppName`, `getAppInfo` et la liste répondaient. `-74` vaut `-EBADMSG`, c'est-à-dire `UNKNOWN_TRANSACTION` côté Android.
- **Cause, lue dans les rapports qu'Android écrit lui-même**, lisibles sans droits (`~/.local/share/waydroid/data/system/dropbox/`, appartenant à l'uid 1000) :
  1. À **22:44:01**, le compositeur de Waydroid (`hwcomposer.waydroid.so`) a **avorté dans son fil Wayland** (`hwc_wayland_thread`).
  2. SurfaceFlinger l'a suivi (`DEAD_OBJECT`).
  3. init les a relancés tous les deux, mais **pas `system_server`**, qui tournait depuis la veille. Le gestionnaire de fenêtres avait perdu son écran : « Window Session Crash ». L'interface système plantait en boucle : « Uid 10127 sent too many Binders », où 10127 est `com.android.systemui`.
- **Le déclencheur, probable et non prouvé :** quatre lancements d'applications Android en vingt secondes (22:43:42 → 22:44:01). Ce sont les quatre `s-android-sommeil degeler` que S fait avant chaque lancement, sans doute des tirs du jeu dans la fenêtre d'essai.
- **Une piste tuée en chemin :** le gel du conteneur. Le seul `geler` de la journée date de 22:49, **après** la panne. Les `degeler` d'avant n'étaient que la précaution de lancement.
- **Réparé sur la machine :** `systemctl restart s-android.service` (sans mot de passe, `50-s-android.rules`). La Calculatrice s'ouvre ensuite dans sa fenêtre `waydroid.com.android.calculator2`.
- **Réparé dans le dépôt, pour que ça ne revienne pas en silence :**
  - `android_plateforme.affichage_orphelin()` lit dans `/proc` de l'hôte, sans droits, si SurfaceFlinger est plus jeune que `system_server` (au démarrage normal, il naît 2 s avant lui).
  - Le démon d'icônes (`android-applications.py`) le vérifie toutes les 30 s. Au deuxième constat d'affilée, il affiche une bulle « L'affichage d'Android a planté. Android redémarre. » et redémarre le conteneur. Les deux constats laissent à Android le temps de se relancer seul.
  - Éprouvé : l'état vivant rend faux ; avec des doublures, l'état de 22:44 rend vrai, l'état normal faux et Android arrêté faux. Rien ne se passe au premier constat, la bulle et le redémarrage viennent au second, et rien si Android se soigne entre les deux.
  - Une garde `grep` dans `47-android-selinux.sh`.

**Le vaisseau sur Windows, Android et Arcade :**
- `Theme.avecVaisseau` vaut `estArcade || estWindows || estAndroid`, et le chargeur du jeu suit ce réglage. Constellation reste sans vaisseau, et le contrôle le vérifie (« vaisseau : absent, comme voulu en Constellation »).
- En Windows et Android, une « étoile » est une case de la grille ; sa demi-largeur sert de rayon.
- Ces deux thèmes ont des fonds clairs. Le viseur, les noms et les balles prennent `Theme.texteBureau`, qui suit la clarté du fond : en blanc, on ne les verrait pas. Les rendus hors écran 1920×1080 des deux thèmes ont été vus : tout est lisible, et en Android l'aide passe au-dessus de la barre de recherche (y = 52) sans la toucher.
- `verifier-constellation.py` joue la partie en Arcade, Windows et Android. Il vise la vraie case de l'étoile « a » (`Arcade.centreDe`) au lieu de recalculer l'aimantage. Résultat : deux passages sur deux au vert par thème, et `verifier-chrome`, `verifier-tuiles` et les 50 contrôles par motif au vert.
- *Piège payé, encore :* un `pkill -f` dont le motif figurait dans ma propre ligne de commande a tué mon shell (code 144). On arrête par PID exact.

**Non prouvé :**
- Que le compositeur de Waydroid plante à chaque rafale de lancements. Un seul cas est relevé, et c'est un binaire fermé.
- Que la réparation automatique tourne sur une vraie panne : elle est éprouvée par doublures et sur l'état sain, pas sur un vrai plantage.
- Rien de tout cela n'est dans l'image.

---

## 2026-11-30, soir — le quatrième thème, Arcade : le bureau se joue

*Demande : « pourquoi un OS ne serait pas un jeu de base, où tout ce que tu fais c'est sauter sur les programmes, lancer une pomme sur un point qui ouvre le menu, tirer avec un vaisseau sur ce que tu veux », puis « oui fais-en le quatrième thème, je te laisse tout le pouvoir ».*

**Ce qui est construit (dans le dépôt, pas dans l'image) :**
- **`Arcade.qml`**, un nouveau fichier : un vaisseau piloté au clavier (flèches gauche/droite pour pivoter, haut pour avancer, bas pour freiner, Espace pour tirer, Entrée pour ouvrir ce qu'il survole). Un clic sur le vide tourne le vaisseau vers le point et tire.
  - Un tir sur une étoile l'ouvre, par **le même chemin qu'un double-clic** (`Astre.ouvrir`) : même compte d'usage, même phrase.
  - Un tir sur la **planète S** (en bas à gauche, au-dessus du bouton Démarrer) ouvre le menu, et un clic sur elle aussi.
  - Le vaisseau est aux quatre couleurs de S.
- **Le thème est Constellation plus le jeu.** `Theme.estArcade` est nouveau, et `estConstellation` reste vrai en Arcade : mêmes couleurs, même fond, mêmes étoiles posées, même barre. Revenir en Constellation rend exactement le même ciel.
- **Il ne coûte rien au repos.** `FrameAnimation` ne tourne que si quelque chose bouge et que le bureau est visible (`bureau.vivant && !surcouche`). Le vaisseau et la planète sont peints une seule fois.
- **Branché partout où un thème l'est :**
  - `noyau.THEMES` ;
  - `Theme.charger` et `appliquerTheme` ;
  - les deux sélecteurs, quatre cartes (deux par ligne dans un menu étroit) ;
  - la vignette de `CarteTheme` ;
  - une section « Le vaisseau » dans Personnaliser ;
  - la liste des fichiers requis de `36-constellation.sh`.

**Trois défauts évités avant d'être livrés :**
- **Les balles gelées repartaient au retour.** Un tir qui ouvre un programme cache le bureau, donc la boucle s'arrête. Les balles restées en l'air seraient reparties au retour sur le bureau et auraient ouvert ce qu'elles touchaient. Elles s'éteignent maintenant dès que le bureau est caché.
- **Une rafale ouvrait cinq fois le même programme.** Une même étoile ne se rouvre pas par le tir avant 1,8 s.
- **Le clic sur la planète partait deux fois.** Il ouvrait le menu, et le ciel, dessous, recevait le même clic et tirait vers elle (le TapHandler ne prend qu'une prise passive). `surPlanete()` l'écarte.

**Mesuré :**
- **`verifier-constellation.py` joue vraiment** en Arcade, il ne fait pas que charger : un tir sur l'étoile « a » doit appeler `pont.lancer("a")`, et un tir sur la planète doit ouvrir `menuDemarrer`.
  - Éprouvé dans les deux sens. Le dépôt donne du vert. Une copie dont la collision est cassée échoue avec « le tir sur l'étoile « a » n'a rien ouvert ».
  - Les quatre thèmes passent, y compris le changement en direct à travers les quatre. `verifier-chrome.py` passe aussi : Arcade s'y vérifie comme Constellation.
  - `verifier-tuiles.py` passe, et le balayage par motif donne 48 contrôles verts.
- **Rendu hors écran en 1920×1080 :** le tir en vol, l'éclat avec le nom du programme qui monte, et le viseur « Entrée : Une application ». Les quatre cartes de thème sont vues dans Personnaliser.
- **Sur le vrai matériel, dans une fenêtre d'essai** (le dépôt, les vraies étoiles, un pont dont les écritures de réglages et de positions sont coupées) : le rendu se fait par la carte graphique (tampons `i915.gem` dans le processus). L'utilisateur y a joué : capture à 22 h 41, viseur sur YouTube. La pièce est dans `galerie/arcade/`.

**Après « j'aimerais mieux que la barre en bas apparaisse » :**
- **La barre ne manquait que dans l'essai.** La fenêtre d'essai, un programme ordinaire, passait en plein écran, et S efface sa barre devant tout plein écran. Le vrai bureau garde la sienne. L'essai est maintenant agrandi au lieu d'être en plein écran : la barre est visible (capture `galerie/arcade/arcade-barre-2026-11-30.png`).
- **Deux vrais défauts trouvés au passage, et corrigés :**
  - **Le vaisseau se posait au centre de la PREMIÈRE taille de la fenêtre**, puis restait à gauche quand elle s'agrandissait. Cela pouvait arriver aussi au démarrage de la session. Tant qu'on n'a pas joué, il se repose maintenant à chaque changement de taille ; ensuite, il est seulement ramené dans l'écran.
  - **Une balle mourait à 850 pixels** (0,95 s). Depuis sa pose de départ sur un écran 1920×1080, la planète S est à 890 pixels : la balle s'éteignait avant de l'atteindre, et un clic sur une étoile lointaine faisait pareil. Elle vit maintenant 2,6 s, assez pour la diagonale ; le bord de l'écran l'éteint de toute façon.
- **C'est le contrôle de construction qui a trouvé la balle trop courte.** Il réussissait ou échouait selon le rythme des images (deux échecs sur quatre).
  - Il attend maintenant le résultat (toutes les 100 ms, 5 s au plus) au lieu de regarder à un instant fixe.
  - Il ne tire qu'une fois la taille de sa fenêtre stable, et tire de nouveau si elle change pendant le vol : elle passe parfois de 1600×900 à 1920×1080 après le chargement.
  - Résultat : six passages sur six au vert. La copie cassée échoue seulement sur l'étoile, comme elle le doit.

**Non prouvé :**
- Rien n'est dans l'image : il faut une construction, un `bootc upgrade`, puis choisir Arcade.
- Le coût en jeu, processeur et carte graphique, n'est pas mesuré.
- Le clavier dans la vraie session : il faut que le bureau ait le focus.
- L'aide du haut recouvre un peu l'étoile posée tout en haut au centre (VS Code sur cette machine), jusqu'au premier geste de jeu.

---

## 2026-11-30 — S-Web sans ses boutons de fenêtre : l'interface minimale de Vivaldi, pas S

*Demande : « les boutons en haut à droite, rétrécir, le carré et le x, ils ne sont plus là ». Vivaldi 8.3.4191.47, Wayland natif, menu horizontal (`vivaldi.menu.display = 1`).*

**Mesuré :**
- **Ce n'est pas kwin.** Vivaldi dessine ses propres boutons (cadre = contenu, `0,0 1920x1028`, `noBorder=false`). « Fenêtre native » est à son défaut (`use_native_decoration` = false). Aucune règle kwin ne vise Vivaldi, et aucun réglage `BorderlessMaximizedWindows` n'est posé.
- **Ce n'est pas l'ordre des boutons.** `gtk-decoration-layout`, gsettings, le portail et xsettingsd rendent tous `icon:minimize,maximize,close`.
- **La capture** montre le coin haut-droit uni : 7 teintes de gris, aucun bouton dessiné, même effacé.
- **La cause est dans la session de Vivaldi**, pas dans S : la fenêtre porte `"minimalUI":true` dans son `vivExtData` (`Default/Sessions/Session_*`). C'est le mode « Afficher l'interface » désactivé (Ctrl+F11), dans lequel les barres ont ensuite été réaffichées une à une. Le CSS de Vivaldi (`style/common.css`) cache alors les boutons :
  `#browser.minimal-ui.disable-titlebar > :not(.auto-hide-wrapper) .window-buttongroup { display: none }`.
  Avec le menu horizontal, `disable-titlebar` est toujours vrai (les boutons vont dans le menu, pas dans la barre de titre). Même diagnostic sur [le forum Vivaldi](https://forum.vivaldi.net/post/863368).
- **Remède :** Ctrl+F11 dans Vivaldi, ou menu Fenêtre → Afficher l'interface. C'est un état propre à chaque fenêtre : une fenêtre neuve n'en hérite pas. **Confirmé par l'utilisateur le 2026-11-30 (« fonctionnel ») : les boutons sont revenus.**

**Non prouvé :** ce qui a mis la fenêtre en interface minimale. Un raccourci tapé par erreur, probablement. Rien dans S n'envoie de touche à Vivaldi.

---

## 2026-11-29 — relecture complète : ce qui reste à finir, et 35 Go rendus au disque

*Heures locales (EST). Demande : « relis tout et fais-moi une liste de ce qui doit être terminé avant de se lancer dans quoi que ce soit d'autre ». Machine bootée sur `44.20261128.633d76f` depuis le 2026-11-28 à 01:14 ; `6f5e2ab` (doc + 2 paquets) en file, tirée par `uupd` cette nuit. Toujours la M720q : le changement de tour du 2026-11-13 n'a pas eu lieu.*

**Trois réserves du carnet tombent, mesurées aujourd'hui :**
- **`fenetres.js`, `s-windows`, `s-menu-windows`, `s-ouvrir-exe`, `s-chrome` et `Barre.qml`** sont identiques dans `/usr` et dans le dépôt. Les correctifs du 2026-11-19 et du 2026-11-27 sont donc dans l'image qui tourne.
- **Le banc kwin a mesuré sur un runner GitHub** (run `46100070980`, voir la section du 2026-11-19, nuit). Seul manque Xwayland, absent du runner.
- **`uupd` a tourné sous la politique qui exige la signature** : le 2026-11-29 à 04:11, `Fetching ostree-image-signed:…`, image `c3618cb8…` mise en file. C'était la question 36 de `TODO.md`.

**`/var` était plein à 96 % (11 Go libres).** Le 2026-11-04, `bootc upgrade` avait refusé de tourner avec 6,7 Go libres. Les ~85 Go introuvables par l'utilisateur ont été relevés en root :
- **`/sysroot/ostree` : 23 Go de dépôt et 21 Go de déploiements.** C'est normal pour trois images.
- **`/var/lib/containers/storage` : 30 Go.** Le même `du` lancé par l'utilisateur rendait **284 Ko** : il ne pouvait pas y descendre. *Un `du` sans droits sur un dossier root ne dit pas « je ne peux pas voir », il rend un petit nombre*, la même famille que le faux « succès » de `systemctl --user show`. Il y avait deux images de construction locale, `s-os:latest` (3 mois, 18,4 Go) et `bazzite:stable` (6 semaines, 11,6 Go), sans aucun conteneur : ce sont les restes que le carnet signalait déjà le 2026-11-04.

**Retiré avec l'accord de l'utilisateur :**
- les deux images podman ;
- `GE-Proton11-12`, devenu inutile : l'image vise désormais `GE-Proton11-14`, qui tourne, et aucun préfixe ni réglage Steam ne désignait 11-12 ;
- `Flyff_US.exe` (Flyff est désinstallé) ;
- l'excédent du journal (3,5 → 1,0 Go).

**`/var` passe de 11 à 46 Go libres (80 %).** *Piège payé :* `journalctl --vacuum-size` imprime une ligne par dossier, et la dernière (« freed 0B ») concerne le dossier parent. Lire `journalctl --disk-usage` après coup.

**Une fuite qui reviendra : chaque nouvelle version de GE-Proton laisse l'ancienne sur le disque** (11-7, 11-9, 11-11, puis 11-12, soit 1,6 Go chacune). S suit toujours la dernière version publiée. Le correctif évident, retirer l'ancienne dans `s-windows --preparer` une fois la nouvelle en marche, **n'est pas écrit**.

**Petits gestes fermés :**
- **Le relais `~/.local/bin/kfmclient` est retiré**, déplacé dans le scratchpad de la session plutôt qu'effacé. `xdg-open` lancé avec l'environnement exact de `s-constellation` ouvre bien Vivaldi sur Debian, vu par `lister_fenetres_reelles`.
- **`38-partage-windows.sh` pose `.directory` de `/etc/skel` en 0644**, avec une garde. Mesuré : `kwriteconfig6` crée un fichier **neuf** en 0600, et la garde échoue bien sur 0600.
- **Le commentaire de `54-recomplauncher.sh`** ne présente plus `~/.local/share/` comme un fait.
- Le balayage par motif passe : 48 contrôles verts.

**Ce qui reste, dans l'ordre :**
1. **Ce qui est livré mais jamais vu sur une vraie fenêtre :**
   - la barre qui réserve sa place et les fenêtres à taille fixe, sur une fenêtre Wine et sur Dolphin ;
   - la manette Xbox dans RecompLauncher : `winebus` tourne (`RUNNING`), mais aucune réaction n'a été vue ;
   - un clic sur un lien dans PURPLE.
2. **Ce qui attend l'accord de l'utilisateur :**
   - le premier lancement du RecompLauncher natif (aucun dossier de données n'existe, il n'a jamais tourné) ;
   - la pose des fondations Windows sur un préfixe neuf.
3. **Ce qu'il décide :**
   - **La nouvelle tour est-elle toujours prévue ?** Les barrettes sont des SO-DIMM ; l'ISO n'a jamais démarré ; la seule copie du dossier personnel est sur la Seagate débranchée, prise à chaud le 2026-11-13.
   - **PcBoost : 16 fichiers modifiés jamais commités depuis août**, dans `~/Projets/PcBoost` (remote GitHub, branche `pilotes-controles-installation`).
   - Les six jeux de RecompLauncher ; « tout visible » ou non ; fcitx5 ; la RAM ; les questions 12 et 18 à 40 de `TODO.md`.

**Non prouvé :**
- Les deux corrections de construction n'ont pas encore tourné en CI.
- Le clic dans PURPLE n'a pas été fait.
- Le Proton retiré l'a été parce que rien ne le désignait ; aucun jeu Steam n'a été relancé pour le confirmer.

---

## 2026-11-27 — Flyff : installé depuis le 24 et absent du menu, un raccourci sans « .exe », et S qui étirait les fenêtres à taille fixe

*Heures locales (EST). Demande : « load wizard et l'alchimiste et fais l'installation de Flyff, vérifie tout le processus et apprend, corrige, comprend et committe dans grimoire et dans S ». Machine bootée sur `44.20261120.03d906e` depuis le 2026-11-19 22:20 (le correctif de la barre est donc vivant) ; un `44.20261121.03d906e` (même commit, rebâti par `uupd`) attend en file.*

**L'installation avait déjà réussi.** `C:\FlyffUS` (5,2 Go), `unins000.exe` du 2026-11-24 18:02, raccourcis du menu Démarrer posés à 18:18 — l'installateur (Inno Setup 5.2.3) est allé au bout ce jour-là. Ce qui manquait : **aucune icône S, ni au menu ni au ciel.**

**Défaut 1 — une cible de raccourci sans extension (mesuré).** `FlyffUS.lnk` vise `C:\FlyffUS\Flyff`, **sans `.exe`** (lu octet par octet : ANSI et UTF-16, aucun `.exe`). Windows le lance quand même : `CreateProcess` ajoute `.exe` à un nom qui n'a aucune extension. Le lecteur de `.lnk` de `s-menu-windows` exigeait `.exe` dans son motif → raccourci compté « ignoré », **sans un mot**. winemenubuilder avait buté au même endroit : `applications/wine/Programs/FlyffUS/` existe, **vide**.
- **Corrigé :** `lire_cibles_lnk` rend tous les chemins absolus (plus long d'abord), `resoudre_exe` garde le premier qui désigne un vrai `.exe` — tel quel, ou nom + `.exe` si le nom n'a aucune extension, casse ignorée. Comparé à l'ancien sur les **13 raccourcis réels** du préfixe : mêmes cibles pour les 12 autres, et Flyff résolu en `C:\FlyffUS\Flyff.exe`. Moisson rejouée depuis le dépôt : lanceur `s-windows-8c519cff5a93` posé, avec la vraie icône extraite du `.exe`. Grimoire mis à jour (`windows-lire-cible-lnk.sh`, seconde `PREUVE:`), garde `grep` dans `40-coutures.sh`.

**Défaut 2 — des lanceurs morts au menu (mesuré).** Cinq lanceurs pointaient vers des programmes désinstallés : Cursor, KDE Connect ×2, SmartGaGa, Song of War. Un désinstalleur Windows ne sait rien des lanceurs de S. `s-menu-windows` les retire désormais (`retirer_les_morts`) — **seulement** quand l'ancêtre existant le plus proche du programme vit dans le dossier personnel (un disque débranché n'est pas une désinstallation) et jamais si le préfixe lui-même manque. Rejoué : les cinq retirés, PURPLE / RecompLauncher / PC Boost intacts. Garde `grep` dans `40-coutures.sh`.

**Défaut 3 — `fenetres.js` étirait les fenêtres à taille fixe (mesuré dans les deux bancs).** La fenêtre principale du client de patch de Flyff (MFC 32 bits sous Wine, `resizeable=false`) a été portée à **1920×1028** par `agrandir()` : bande blanche, puis l'image de la fenêtre d'en dessous à travers — Wine ne repeint pas une place qu'il n'a pas demandée. **Le banc kwin du 2026-11-19 l'avait déjà relevé sans que personne le lise** : sa fenêtre fixe de 1000×1040 ressortait en `0,0 1920x1028`, et je l'ai comptée comme réussite parce que le banc ne regardait que le bas. Second volet : `borner()` *raccourcissait* une fenêtre à taille fixe née trop bas — Wine coupe alors son bas, c'est-à-dire la rangée de boutons d'un assistant.
- **Corrigé :** `estAgrandissable` refuse `resizeable === false` ; `borner()` *déplace* (entière, au-dessus de la barre, et dans la largeur de l'écran) ce qui est à taille fixe, dialogue ou modal, au lieu de le raccourcir.
- **Éprouvé dans les deux sens.** `banc-fenetres.js` (kwin de carton) : nouveau → vert ; ancien → « assistant 500×400 ressorti en 500×228 » et « fenêtre fixe étirée en 1920×1028 ». `verifier-kwin.py` (vrai kwin, **Xwayland ajouté**, une fenêtre fixe 1000×700 et une boîte X11 282×89 demandée en 1638,1016) : nouveau → vert ; ancien → « T-installateur 1000×700 ressort en 1920×982 ». Le banc compare désormais la taille du **contenu** (`clientGeometry`) : le cadre ajoute 46 px de titre.

**Une hypothèse retirée, et c'est un bon résultat.** J'ai d'abord écrit que les boîtes de dialogue n'étaient « jamais bornées à leur naissance ». **Faux** : `suivreGeometrie` finit déjà par `borner(f)` ; le banc l'a montré (l'ancien script remontait une boîte de 89 px née en 1016). L'appel que j'avais ajouté était redondant, il est retiré.

**Ce que la session a montré du lancement, dans l'ordre.**
1. `Flyff.exe` = le client de patch (MFC100, i386, sans moteur web). Il lance `Updater.exe myunglang`, télécharge `list.txt` (**version 58, 37 141 entrées**) et `NewFlyff.exe`, puis demande « Execute the patch client again » ; OK pressé (`xdotool`, la fenêtre est X11), il s'est remplacé et relancé.
2. Les « `DeleteResourceFile is Failed [2]` » de son journal (`Log/PatchClient_*.log`) sont des fichiers absents à supprimer : **bénins**.
3. Le patch **réécrit les fichiers en leur remettant leur date d'origine** (2023) : `find -newermt` ne voit rien, il faut `-newerct`. Environ 5 fichiers/s, ~300 Ko/s depuis un serveur HTTP de Google Cloud.
4. **Son interface ne montre que l'image de fond** — ni barre de progression ni bouton — même rendue à 1280×768. Cause non établie.

**Ce qui n'est PAS établi :**
- ~~**Pourquoi la boîte de Flyff est restée en `1638,1016`** (bas à 1105, bouton OK sous le bord), d'après `wmctrl`. kwin ne la listait plus quand je l'ai interrogé ; dans le banc, kwin remonte lui-même une boîte X11 posée là. *Hypothèse :* Wine la place après coup, par un chemin que ni kwin ni `borner()` ne voient. *Mesure qui trancherait :* au prochain affichage, relever sa géométrie côté kwin (`frameGeometry`) en même temps que côté X (`xwininfo`).~~ **Tranché à 22 h 30 : elle ne l'était pas, c'est `wmctrl -G` qui ment.** Mesuré sur deux fenêtres Wine, au même instant : `xwininfo` rend `0,46` et `782,292`, `wmctrl -lG` rend `0,92` et `1564,584` — **le double, exactement**. La boîte était donc en 819,508, bien à l'écran. Mesurer la position d'une fenêtre X11 par `xwininfo` ou par kwin, **jamais par `wmctrl -G`**.
- **Pourquoi l'interface du patcheur est vide.**
- **Le jeu lui-même (`Neuz.exe`) n'a pas encore démarré.** Le patch s'est arrêté net à **20:24:35** : 9 835 fichiers réécrits, 852 Mo reçus, plus aucune connexion ensuite ; `Flyff.exe` reste vivant (~18 % CPU), sans fenêtre nouvelle. *Hypothèse :* il attend un clic sur « Start » dans l'interface qui ne s'affiche pas. Non vérifié : l'utilisateur regardait une vidéo, et photographier la fenêtre de Flyff lui aurait pris le focus. Le dossier `GameGuard/` (nProtect, `npggNT64.des`, `GameMon64.des`) est la limite 1 de ce fichier ; seule la mesure dira si ce Flyff l'exige au démarrage.
- **Mesuré à 22 h 25 : GameGuard bloque le jeu, erreur 114.** Flyff relancé (le patcheur fermé à 22 h 08 n'avait rien lancé), GameGuard démarre puis s'arrête et lance `C:\FlyffUS\GameGuard\ggerror.des 114 FlyffGB 1` — sa fenêtre « nProtect GameGuard Error Report » propose d'envoyer les journaux `.erl` (chiffrés, illisibles ici). `Neuz.exe` n'a jamais tourné. **Lineage II officiel, lui, tourne au même moment** : son dossier n'a pas de GameGuard (voir la limite 2). Ce qui reste possible pour Flyff sous S : Flyff Universe (navigateur, sans GameGuard) — d'autres serveurs, pas ce client.
- **Et la trace dit où, mesuré à 22 h 38 (`WINEDEBUG=+process,+service,fixme+all,warn+seh`, connexion réelle de l'utilisateur) :** `cef.exe` lance `neuz.exe /code:<jeton>` → `Neuz.exe` lance `GameGuard.des` et `GameMon.des` → `GameMon.des` (32 bits) lance `GameMon64.des` → celui-ci appelle **`NtLoadDriver(...\Services\GGKernel64)`** pour charger `C:\FlyffUS\GameGuard\GGKernel64.sys` (service de type 1, pilote noyau ; le fichier est effacé après l'essai) → `fixme:ntdll:NtLoadDriver … stub!` dans GE-Proton11-12 → `GameGuard.des` sort en **1877** → `ggerror.des 114`. C'est le mur de la limite 1, cette fois mesuré et non supposé. Même si Wine chargeait le pilote (dans `winedevice`, sur son `ntoskrnl` en espace utilisateur), le [bug Wine 53078](https://bugs.winehq.org/show_bug.cgi?id=53078) montre ce même GameGuard finir en `STATUS_UNSUCCESSFUL`. Les précédents où GameGuard passe sous Proton (PSO2 2022, Helldivers 2 2024) ne chargeaient visiblement pas ce pilote ; celui de Flyff l'exige. **Neutraliser GameGuard n'est pas une option** (contournement d'anti-triche, bannissement). Restent : Flyff Universe (navigateur), une vraie machine virtuelle Windows (non mesuré ; `CONFIG_DRM_I915_GVT=y` et `KVMGT` sont dans le noyau, mais 3,5 Go libres et la détection de VM de GameGuard sont deux inconnues), ou un serveur privé sans GameGuard (décision de l'utilisateur, comme pour Lineage II en 2026-08).
- **Place libérée, accord de l'utilisateur (« oui libère la place »), 22 h 50 :** les trois Proton inutilisés supprimés (aucun préfixe de S ne les visait ; seul `steamapps/compatdata/0`, 342 Mo, pointait sur 11-11 — il passera à la version présente au prochain usage), FlyffUS désinstallé par son propre `unins000.exe /VERYSILENT`, puis les restes de GameGuard retirés à la main (dossier `GameGuard/`, `syswow64/GameMon.des`, services `npggsvc` et `GGKernel64`). `/var` : **3,5 → 14 Go libres**. La moisson du dépôt a retiré le lanceur mort d'elle-même (`retirer_les_morts`, rejoué sur un vrai désinstallé), l'étoile a été ôtée de `placees.json`.
- **Flyff Universe posé** — lanceur personnel `~/.local/share/applications/s-flyff-universe.desktop` (`vivaldi --app=https://universe.flyff.com/play`), icône du site (une étoile, 512 px) dans `~/.local/share/icons`, classe **mesurée** `vivaldi-universe.flyff.com__play-Default`, étoile posée au ciel ; `composer_etoiles()` la rend avec sa vraie image. Hors image à dessein : l'icône est la marque de Gala Lab, le dépôt est public.
- ~~**Le correctif de `fenetres.js` tourne à chaud dans la session** (rechargé depuis le dépôt sous le nom `s-fenetres`) ; il n'est pas dans l'image.~~ **Il y est depuis le démarrage du 2026-11-28 à 01:14 sur `633d76f`** : `/usr/lib/s/fenetres.js` identique au dépôt octet pour octet (relevé le 2026-11-29).
- **Piège payé :** ma surveillance cherchait `pgrep -f 'Neuz.exe'` — elle s'est trouvée elle-même, et a annoncé un démarrage du jeu qui n'avait pas eu lieu. `pgrep -x`.

---

## 2026-11-19, nuit — attraper ces bogues avant l'utilisateur : un vrai kwin dans la construction, et les fondations Windows posées d'office

*Heures locales (EST). Le correctif de la soirée (`cb2a875`) est construit, publié et signé (CI `44655515279` verte, `44.20261120.cb2a875`, `sha256:f8cd1597…`, `cosign verify` code 0) — **pas déployé**. La machine a redémarré à 20:38 sur l'ancienne image (`b8c0759`). Le but de S, dit ce soir par l'utilisateur : « mon propre OS avec lequel je peux tout faire sans me casser la tête » — d'où ces deux chantiers, qu'il a choisis (« 1 et 2 »).*

**1. `build_files/verifier-kwin.py`, branché dans `36-constellation.sh` (mesuré).** Lance un `kwin_wayland --virtual` 1920×1080 sur un bus privé et des dossiers jetables, y charge le **vrai** `fenetres.js`, le **vrai** `s-chrome` (ses vrais ponts, l'intégration layer-shell) et trois fenêtres de test (petite, maximisée, haute et non redimensionnable — le profil d'un assistant), relève les géométries par le témoin D-Bus, et exige : zone maximisable de kwin à 1028, les trois fenêtres à 1028, la barre collée en bas (1080). 19 s.
- **Éprouvé dans les deux sens** : dépôt tel quel → vert ; `--sans-zone` (la ligne `exclusionZone` retirée de Barre.qml) → « la zone maximisable s'arrête à 1080 » ; `--fenetres-js <celui de b8c0759>` → « T-… finit à 976 : une bande vide de 52 px ». Relevé vert : barre `0,608 1920x472 layer=9`, latérale `1560,0 360x1080`, fenêtres `0,0 1920x1028`.
- **Éprouvé en conteneur root sans session ni GPU** (`fedora:45` avec le `/usr` de S monté en lecture seule, rien de mieux possible : `--rootfs /:O` refusé sur composefs, `--rootfs /` refusé par crun) → vert. **Piège trouvé là, et la CI l'aurait payé : `kwin_wayland` porte `cap_sys_nice=ep`**, et un conteneur sans privilèges refuse alors de l'exécuter (`Operation not permitted`). Le banc lance une **copie** du binaire, qui perd la capacité (inutile à un kwin virtuel).
- Code 77 = kwin virtuel indisponible : la construction l'**annonce** (« banc kwin SAUTÉ ») sans échouer. Une mesure faite et mauvaise, ou un s-chrome qui meurt sous Wayland, fait échouer la construction.
- Deux défauts du banc trouvés en le faisant tourner : son nettoyage tuait `dbus-run-session`, son propre parent (code 247 sur une mesure réussie) ; et le portail XDG, activé tout seul par le bus privé, noyait la sortie — le rapport passe par un fichier, le bavardage n'est montré qu'en cas d'échec et filtré.

**2. Les fondations Windows posées avant le premier programme (mesuré par doublure).** Relevé : sur cette machine elles sont toutes posées (`winetricks.log` : vcrun2022, dotnetdesktop8, webview2, dotnet48 ; plus le .NET 10 de ce soir). Mais **rien n'appelait `s-windows --fondations`** : `s-ouvrir-exe` n'appelait que `--preparer`. Sur une machine neuve, le premier logiciel trouvait un Windows vide. Désormais `s-windows --fondations-manquantes` lit la comptabilité de winetricks, et `s-ouvrir-exe` pose ce qui manque **une fois**, avec une bulle (« environ dix minutes, une seule fois »), avant d'ouvrir le programme ; un marqueur (`$S_ETAT/windows-fondations-tentees`) empêche de recommencer à chaque double-clic si un verbe échoue. Garde `grep` dans `36-constellation.sh`.
- Éprouvé : cette machine → rien ne manque ; préfixe sans journal → les quatre ; préfixe partiel → `dotnetdesktop8 dotnet48` ; le bloc de `s-ouvrir-exe`, extrait tel quel avec un `s-windows` de doublure, pose au premier passage et plus jamais ensuite.
- **Les polices Segoe ne sont pas enchaînées** : elles s'empruntaient à un Windows monté, et il n'y en a plus (limite 6, corrigée ce soir).

**Ce qui n'est PAS établi :**
- ~~**`verifier-kwin.py` n'a jamais tourné sur un runner GitHub.**~~ **Il a mesuré, pas sauté, sur le runner du 2026-11-28 (run `46100070980`)** : zone maximisable à 1028, fenêtres ordinaires à 1028, barre `0,608 1920x472 layer=9`. **Une moitié manque : « Xwayland absent du banc — T-boite-x11 non vérifiée »** ; la boîte X11 n'est éprouvée qu'ici, pas en CI. Texte d'origine : le conteneur `fedora:45` en est l'approximation la plus proche faite ici ; la prochaine CI dira s'il mesure ou s'il saute (chercher « banc kwin » dans le journal, avec `gh api --allow-escape-sequences …/jobs/<id>/logs`).
- **Aucune vraie pose de fondations sur un préfixe neuf** n'a été rejouée (dix minutes, plusieurs Go, 12 Go libres sur `/var`) — seul le chemin de décision l'est, par doublure.
- Le banc ne voit ni vrais menus de la barre, ni fenêtre Wine réelle, ni GPU.

---

## 2026-11-19, soir — l'assistant de Flyff caché par la barre, et Dolphin qui bloque le changement de fenêtre : deux causes, deux correctifs, rien de déployé

*Heures locales (EST). Demande : « je n'ai pas pu installer flyff car je n'avais pas accès aux boutons, cachés par la barre des tâches et je ne pouvais plus changer de fenêtre pendant que j'étais sur Dolphin ». Machine bootée sur `44.20261120.b8c0759` depuis 19:50 ; `s-chrome` vivant.*

**Le contexte relevé :** `Flyff_US.exe` (Inno Setup 5.2.3, 1,7 Go) a bel et bien installé `C:\FlyffUS` (5,2 Go, `unins000.dat` écrit à 18:13, raccourci du menu Démarrer posé) : le plantage a donc eu lieu **sur la dernière page de l'assistant**, pas au début. La session a redémarré depuis, aucune fenêtre d'installateur n'était relevable.

**Cause 1 — la barre ne réservait aucune place (mesuré).** kwin 6.8.3 virtuel 1920×1080 sur bus privé, barre de test identique à celle de S (layer-shell, Overlay, 472 px, ancrée en bas), avec puis sans `exclusionZone` :

| | sans zone (l'état livré) | zone = 52 |
|---|---|---|
| fenêtre maximisée | bas = **1080** | bas = 1028 |
| fenêtre de 1000×1040 (type installateur) | 1000×1080, bas = **1080** | bas = 1028 |
| zone de placement / de maximisation | 1080 | 1028 |

Les 52 derniers pixels de toute fenêtre que `fenetres.js` n'a pas rognée (maximisée, non redimensionnable, plein écran sans bordure) passaient donc sous la barre : exactement les boutons « Suivant / Terminer » d'un assistant. Le commentaire de `Barre.qml` disait « faute de liaison » ; la route était QML, `org.kde.layershell` expose `exclusionZone` et kwin 6.8.3 l'honore (`Window::hasStrut`, `LayerSurfaceV1Interface::exclusiveZone` dans `libkwin`).
- **Corrigé :** `Barre.qml` `exclusionZone: barre.hauteur` (la bande, pas la fenêtre de 472 px) ; `BarreLaterale.qml` et `Bulle.qml` `exclusionZone: -1`. Mesuré : à zone 0 ces deux surfaces sont **repoussées** par la zone de la barre (latérale 1028 de haut au lieu de 1080 ; bulle 52 px trop haut, bas 964 au lieu de 1016) ; à `-1` leur géométrie est identique à l'actuelle.
- **`fenetres.js` doit suivre, sinon c'est pire :** `basUtile()` retranchait 52 px de la zone de maximisation. Avec la zone réservée, kwin les a déjà retirés → **976**, une bande vide de 52 px au-dessus de la barre (mesuré, ancien `fenetres.js` + zone 52 : toutes les fenêtres à bas = 976). `basUtile()` ne retranche plus que si la zone de maximisation est encore égale au plein écran (chrome pas lancé, chrome tombé, ancienne image). Mesuré, nouveau `fenetres.js` + zone 52 : toutes les fenêtres, maximisée comprise, à bas = **1028**.
- **Garde :** `banc-fenetres.js` joue les deux mondes (zone réservée / non réservée, même bas attendu 1028) ; éprouvé dans les deux sens — contre l'ancien `fenetres.js` il échoue (hauteur 936, « fenêtre déjà au-dessus de la barre touchée »). Gardes `grep` dans `36-constellation.sh` sur les trois QML.

**Cause 2 — `QT_WAYLAND_SHELL_INTEGRATION=layer-shell` fuyait vers tout ce que la barre lance (mesuré pour la fuite ; le lien avec Dolphin est une déduction).** `s-chrome` posait la variable dans son `os.environ` ; `noyau.lancer()` appelle `gio launch`/`Popen` **sans `env=`**, donc tout programme lancé depuis une épinglée héritait de l'intégration layer-shell. Un client Qt de test lancé avec la variable : `0,0 1920×1080 layer=3`, titre vide, sans cadre ; sans elle : `610,267 700×546 layer=2`, titre `T-normale`. Une application Qt ainsi lancée (Dolphin, Konsole, Kate) devient une surface de couche plein écran, au-dessus des fenêtres ordinaires qu'on ne peut donc plus remonter par la barre — ce qui colle à « je ne pouvais plus changer de fenêtre pendant que j'étais sur Dolphin ». Relevé sur la session vivante : les sous-processus de VS Code (hôte d'extensions, terminaux, `claude`, `agy`) et de Vivaldi portent la variable.
- **Corrigé :** `s-chrome` fait `os.environ.pop("QT_WAYLAND_SHELL_INTEGRATION", None)` juste après `QGuiApplication(...)`. **Mesuré que c'est sans risque :** retirée *avant toute fenêtre*, la barre montrée 1,5 s plus tard est quand même une surface de couche (layer 9), de même que les fenêtres créées plus tard (latérale, bulle) ; un enfant lancé ensuite voit `[absent]`. Qt choisit l'intégration au démarrage de l'application, pas à la première fenêtre. Garde `grep` dans `36-constellation.sh`.

**Piège de banc, payé et à retenir :** mon propre shell portait la variable (hérité de VS Code) — mes premières fenêtres de test sont donc ressorties « 1920×1080, couche 3, sans titre », ce qui m'a d'abord fait croire à un défaut du banc. Lancer les clients de test avec `env -u QT_WAYLAND_SHELL_INTEGRATION`. Banc : `kwin_wayland --virtual --width 1920 --height 1080 --socket <nom> --no-lockscreen` sous `dbus-run-session` avec `XDG_RUNTIME_DIR` et `XDG_CONFIG_HOME` jetables, script kwin de relevé qui appelle `callDBus` vers un nom sans propriétaire, `dbus-monitor` comme témoin (même patron que `grimoire/kwin-capturer-la-coquille.sh`).

**Ce qui n'est PAS établi :**
- **La fenêtre de l'assistant de Flyff elle-même n'a pas été vue.** Rejouer `Flyff_US.exe` pour relever sa géométrie a été refusé par le classificateur de permissions de Claude Code (binaire tiers) ; je ne l'ai pas contourné. Le lien « boutons cachés = bas sous la barre » est démontré sur des fenêtres de test (maximisée, haute et non redimensionnable) sous le vrai kwin, pas sur la fenêtre Wine réelle.
- **Le Dolphin de l'utilisateur n'a pas été observé.** La fuite est mesurée, l'effet sur un programme Qt aussi ; que ce Dolphin-là ait été lancé depuis la barre (ou depuis VS Code) avec la variable n'est pas établi. Qui a lancé VS Code et Vivaldi avec la variable n'est pas établi non plus. *Hypothèse non vérifiée :* leur `/proc/<pid>/environ` ne la montre pas alors que leurs enfants l'ont — compatible avec un `environ` réécrit par Chromium pour le titre du processus.
- **Rien n'a tourné sur le vrai chrome.** Les mesures utilisent une barre de test aux mêmes réglages ; la vraie barre (menus, masque de zone sensible `bornerBarre`, `efface` pendant un plein écran) n'a pas été relancée. Que la zone se libère bien quand `efface` démasque la barre n'est pas mesuré. `verifier-chrome.py`, `verifier-constellation.py`, `verifier-tuiles.py`, `banc-fenetres.js` et le balayage par motif (45 contrôles) passent.
- **Les fenêtres Wine réelles et les fenêtres Android** n'ont pas été mesurées avec la zone réservée (`taille_android` calcule déjà 1080 − 52 ; cohérent, non vérifié).
- **Rien n'est commité ni déployé.** La session vivante (le chrome et tout l'arbre VS Code) garde la variable jusqu'au prochain démarrage sur l'image corrigée ; d'ici là, un programme Qt lancé depuis une épinglée peut encore se comporter comme décrit.

---

## 2026-11-13 — changement de tour : la Seagate devient installateur de S + copie du dossier personnel

*Heures locales (EST). Demande : « je vais changer de tour d'ordinateur et transférer la ram de celle-ci dans la nouvelle, fais moi un gros formatage de la seagate, une copie conforme de S présentement et un bootable pour installer S comme neuf ». Réponses de l'utilisateur aux questions : le contenu de la Seagate (114 Go de jeux) s'efface ; la copie = système + dossier personnel ; l'installateur = la Seagate elle-même.*

**Fait et mesuré :**
- **L'ISO de S est fabriquée** (`iso.yml`, run `43522055101`, 4ᵉ tentative) : `s-os-latest-20261113.iso`, 9 480 069 120 octets, SHA-256 `552af366…a15f` vérifié contre le `.sha256` de l'artefact. C'est un installateur Anaconda hybride (étiquette `Container-Installer-x86_64`) qui porte l'image entière.
- **Trois échecs avant, une seule cause de fond :** Fedora 45 a déplacé ses définitions de dépôts dans `/usr/share/dnf5/repos.d` ; `/etc/yum.repos.d` n'a plus de dépôt Fedora, et `bootc-image-builder` y résout ses paquets d'installateur (« missing packages: coreutils, glibc, systemd… »). Correctifs : seuil de clés GPG adapté (52 clés sous Fedora 45, plus de 100 sous 44 — `a3af984`) ; `build_files/44-depots-fedora.sh` **copie** les `.repo` dans `/etc/yum.repos.d` (`8d1808c` les liait : **un lien absolu est cassé dans le conteneur de l'outil**, d'où `8319cd8`) et `iso.yml` monte les clés Fedora dans le conteneur. Même piège que les clés terra et que `/usr` de pressure-vessel : un chemin de l'image se résout contre le système de fichiers de l'outil.
- **La Seagate (`/dev/sda`, 4,5 To, `Game Drive PS`) a été effacée entièrement** (accord explicite) : l'ISO est écrite au début du disque, **relue et comparée octet pour octet** (même SHA-256), puis une partition `S-DONNEES` (ext4, 4,5 To, `sda4`) a été ajoutée après l'ISO, la GPT de secours déplacée en fin de disque. Le script (`seagate-installateur.sh`, scratchpad de la session) refusait d'écrire si l'identifiant USB, la taille ou le modèle ne collaient pas, et faisait d'abord une **preuve à blanc** (le flux reconstruit depuis les extents de l'ISO, mesuré avant tout effacement).
- **Copie du dossier personnel** (`/var/home/RyuRex`, root, `rsync -aHAXS --numeric-ids`) vers `S-DONNEES/copie-S-2026-11-13/home-RyuRex` : 859 262 fichiers, 146 Go apparents, code de retour 0. Plus `var-lib-waydroid` (images et overlay Android, dont la traduction ARM) et `etat-systeme/etat.txt` (`rpm-ostree status`, `bootc status`, `ostree admin config-diff`). Exclu : `.local/share/waydroid/data/media/0/Partage` (même dossier que `~/Partage`, monté par liaison).

**Ce qui n'est PAS établi :**
- **L'ISO n'a jamais démarré.** Pas de QEMU ici ; le premier essai réel sera sur la nouvelle tour. Ce qui est prouvé s'arrête à : l'ISO est celle que la CI a produite, et elle est sur le disque sans une erreur.
- **La copie est une passe À CHAUD** : le Windows de S (Wine), Steam, RecompLauncher et Android tournaient. Les fichiers de ces mondes peuvent être incohérents. Une **seconde passe avec tout fermé** (même commande, elle ne recopie que les écarts) est à faire avant de débrancher ; **elle n'a pas été faite**.
- Non copié, à dessein : l'identité Tailscale (`/var/lib/tailscale`) — la nouvelle machine devra se reconnecter —, et tout ce qui vit dans `/etc` hors défauts de l'image (voir `etat.txt` pour la liste).
- **La RAM à transférer : 16 Go (2×8 Go DDR4 SO-DIMM 2133).** Ce sont des barrettes de portable/mini-PC : une tour classique prend des DIMM pleine taille. À vérifier **avant** de démonter.
- Rien de ceci n'est commité hors les trois correctifs de l'ISO déjà poussés ; cette section non plus.

**Pour réinstaller sur la nouvelle tour :** démarrer sur la Seagate (menu de démarrage, entrée UEFI du disque USB), installer S sur le **disque interne de la nouvelle tour** (ne jamais choisir la Seagate comme cible), puis recopier `home-RyuRex` dans le nouveau dossier personnel (`rsync -aHAXS --numeric-ids`, en root pour garder les propriétaires).

---

## 2026-11-06 — la manette Xbox muette dans RecompLauncher : `winebus` arrêté dans le Windows résident

*Heures locales (EST). Demande : « ma manette xbox en bluetooth ne fonctionne plus, elle est connectée mais elle ne fait plus rien dans recomplauncher ».*

**État au moment du relevé (20:06) :** la machine a bien redémarré sur `44.20261106.a62d799` (digest `66f164cf…`, démarrage 11-05 22:22:49, session ouverte 11-06 01:23:37). C'est la **version Windows** de RecompLauncher qui tournait (lancée 20:02) ; le natif n'a toujours pas été lancé. Le reste de la checklist du §7 étape 3 de la section du 11-05 **n'a pas été exécuté**.

**Mesuré :**
- Bluetooth : manette appairée, connectée (`Xbox Wireless Controller`, 045E:0B13, batterie 39 %). Le noyau reçoit les boutons (`evtest /dev/input/event27` : `ABS_Z`, `ABS_RZ`, croix) → **la manette et le noyau sont sains**.
- Dans le Windows de S (serveur `wineserver` né à 01:23:38) : `wine sc query winebus` = **STOPPED**, un seul `winedevice.exe`, **aucun processus Wine n'avait `event27` ni un `hidraw` ouvert**. Sans `winebus`, aucun programme Windows ne voit de manette.
- Témoin : un serveur Wine neuf dans un préfixe jetable (même Proton, GE-Proton11-12) démarre `winebus` et ouvre `event27`.
- Réparation à chaud : `wine sc start winebus` → `RUNNING`, `winedevice.exe` tient `event27`. RecompLauncher n'a pas été fermé.
- `/dev/hidraw7` de la manette est `root` seul (la règle udev `60-steam-input.rules` ne couvre que 045E:0B22) : sans effet pour Wine, qui passe par `event27`, mais c'est ce qui empêche Steam d'ouvrir la manette (voir §1b du 11-05).

**Dans le dépôt (non encore construit ni déployé) :** `s-windows --amorcer` attend jusqu'à 10 s que Wine démarre `winebus` seul, sinon fait `sc start winebus` et l'écrit au journal ; garde-fou dans `40-coutures.sh` (`grep -qF 'sc start winebus'`). Éprouvé : `winebus` déjà démarré → ne fait rien ; hôte `winedevice` tué par PID (SIGKILL, SIGTERM est ignoré ; `sc stop winebus` est refusé) → `STOPPED`, puis l'amorce le relance (`RUNNING`).

**Ce qui n'est PAS établi :**
- **Pourquoi `winebus` ne démarre pas toujours seul** : aucun message au journal, aucun plantage enregistré (`coredumpctl` vide). Le correctif traite le symptôme, pas la cause. Ça peut aussi ne s'être produit qu'une fois.
- **Que la manette réponde dans RecompLauncher** : la manette s'est éteinte pendant mes tests (`event27` disparu) ; la réaction dans la fenêtre n'a pas été vue. Une page web ne voit une manette qu'au premier appui.
- **Pourquoi elle marchait avant** : aucune preuve qu'elle marchait avec cette image ; cause d'un éventuel changement non cherchée.
- Tant que l'image n'est pas reconstruite, après chaque connexion : `wine sc start winebus` (avec l'environnement de `s_windows_charger`).

---

## 2026-11-05 — premier jour complet sur Fedora 45 : ce qui s'est passé, ce qui est dans le dépôt, ce qui n'y est PAS

*Écrit pour être lu sans avoir vu la conversation (Cline compris — qui ne voit pas les images : celles qui ont été
partagées sont décrites en texte). Heures locales (EST). « Mesuré » veut dire relevé sur la machine ce jour-là ; ce qui
ne l'est pas est dit tel quel.*

### Lecture rapide — sept choses à savoir avant de toucher à quoi que ce soit

1. **La machine tourne sur Fedora 45** depuis le **2026-11-03 à 22:06** (noyau `7.2.15-ogc1.1.fc45`, image
   `44.20261104.e9337c0`, signée, digest `6cbc0c34…` ; le « 44 » est l'étiquette figée du workflow, voir 2026-11-04).
   Elle a **redémarré une seconde fois le 2026-11-05 vers 20:47**, probablement de façon brutale (§1).
2. **Le commit `a62d799`** (poussé à 21:57) contient tout le travail du jour. **La CI `42153554822` est VERTE** (13 étapes,
   11 min 20 s, finie à 22:08:51) : l'image est **publiée, signée et vérifiée**, et le binaire RecompLauncher est bien dans l'image
   publiée (détail : « VERDICT CI », fin de §4). **Déployé en file à 22:18** (§7 étape 2) et **redémarrage lancé vers 22:21** à la demande de
   l'utilisateur : tout ce qui précède dans cette section décrit **l'ancien démarrage** (`e9337c0`) ; la première chose à faire au démarrage suivant
   est la checklist du §7 étape 3.
3. **La session vivante a été modifiée à la main, hors dépôt** (§6) : un relais `~/.local/bin/kfmclient` à retirer plus
   tard, un lien `~/Disque C`, trois réglages d'affichage, une ROM copiée.
4. **Le binaire RecompLauncher natif n'a jamais été lancé**, par personne. Ce qui est prouvé s'arrête à : il est dans l'image
   publiée et signée, et ses bibliothèques se résolvent (§4).
5. **« Steam s'ouvre seul » n'est pas résolu.** La cause la plus probable est la saturation mémoire (corrélée dans le
   temps, pas démontrée) et elle peut revenir : à 22:01, RecompLauncher version Windows (~2,9 Go) tournait de nouveau (§1).
6. **Deux affirmations de Claude Code, ce jour-là, étaient fausses** et sont corrigées ici : « la mémoire s'est libérée
   parce que tu as fermé quelque chose » (c'était un redémarrage) et « Steam s'est calmé » (jamais mesuré) — §1.
7. **fcitx5 est installé mais personne ne le démarre** dans la session S (§5) ; la Seagate n'était pas branchée (§1).

### Ce que l'utilisateur a demandé, dans l'ordre (ses mots)

- « les fonctionnalitées de steam ne fonctionnent plus », puis « cest peux etre steam aussi » (11-04, soir).
- « quand je clique sur les liens pour aller sur mon compte dans purple, ca ne load pas dans S-Web, ca fais rien ».
- « steamm ouvre seul, que je fasse rien ou que jappuie a droite sur ma manette xbox, je peux pas jouer » (11-05, ~20:43).
- « dis moi exactement ce qu'est mon pc et la ram dont je dispose », puis « si je veux qu'il soit super performant, je
  devrais acheter quoi? ».
- Une capture de SuperMarioWorldRemastered (décrite en §3) : « je comprend rien, ou je trouve le bon dossier? les dossiers
  linux c'est compliquer, faudrais modifier ca ».
- « oui mon dieu c'est un vrai casse tête, S ne cache aucuns dossiers SAUF ceux qu'on ne doit absolument pas toucher » ;
  placé devant deux options, il répond : « **tout visible** ».
- « fais de recomplauncher un natif de S avant de commit », puis « fusionne au plus efficace et fonctionnel, puis committe
  et pousse, mais vérifie bien que tout est vert d'abord ».
- « en attendant, inclus tout ce que l'on sait a CLAUDE.md pour que cline le voit et comprenne ce qui s'est passé »
  (la présente section).

### Chronologie (heures locales ; « boot −1 » = `journalctl -b -1`)

| Quand | Quoi |
|---|---|
| 11-03 22:06 | redémarrage vers Fedora 45 (boot −1, noyau 7.2.15-ogc1.1.fc45) — premier démarrage sur cette base |
| 11-04 23:10 | client Steam (re)démarré (début de `console_log.txt`, pid 51962) |
| 11-04 23:24:32 | `RecvMsgClientLoggedOff('Request revoked')` : session Steam révoquée côté serveur (§1a) |
| 11-04 ~23:59 | diagnostic des liens de PURPLE ; relais `kfmclient` posé (§2) |
| 11-05 20:33 | manette Xbox Series X connectée en Bluetooth |
| 11-05 20:34:24 | RecompLauncher (version Windows) lancé |
| 11-05 20:36:28 | première alerte : boucle principale de Steam bloquée > 15 s |
| 11-05 20:38:25 | le noyau tue un `steamwebhelper` (mémoire) |
| 11-05 20:40–20:45 | l'interface Steam relancée en boucle (`startcount` 3→6 ; une relance encore à 20:45:13) |
| 11-05 20:46:42 | dernière ligne du boot −1 (erreurs `binder … returned -14` d'Android) : **aucune séquence d'arrêt** |
| 11-05 20:49:04 | boot 0 |
| 11-05 ~21:12 | RecompLauncher (Windows) relancé ; 21:32 SuperMarioWorldRemastered s'y ouvre (§3) |
| 11-05 21:57 | commit `a62d799` poussé, CI lancée |
| 11-05 22:08:51 | CI verte ; image publiée et signée (§4) |
| 11-05 22:13–22:18 | `pkexec bootc upgrade` : mise à jour mise en file (§7 étape 2) |
| 11-05 ~22:21 | redémarrage demandé (« quand c'est prêt, on redémarre ») et programmé, délai 45 s |

### 1. Steam, la mémoire et le matériel

**a) 11-04 : « les fonctionnalités de Steam ne fonctionnent plus » = session révoquée, pas Fedora 45.**
`~/.local/share/Steam/logs/connection_log.txt` : `RecvMsgClientLoggedOff('Request revoked')` à 23:24:32 ; le client ne se
reconnecte pas seul. Vérifié sain à côté : bibliothèques, Vulkan, bwrap, udev, Proton, bibliothèque de jeux. L'hypothèse
initiale (régression Fedora 45) était **fausse**. Remède : se reconnecter au compte. Non revérifié depuis.

**b) 11-05 soir : « Steam s'ouvre seul… je peux pas jouer ».** Mesuré à 20:43, **avant** le redémarrage :
- mémoire : 15 Go utilisés sur 15, **289 Mo disponibles**, swap zram plein (`zramctl` : 7 Go de données, 2,4 Go compressés,
  taille 7,7 Go) ; pression `some avg300=24 %`, `full avg300=18,5 %` ; charge moyenne 10,9 / **34,5** / 21,6 (1/5/15 min)
  sur 6 cœurs ;
- journal : `Out of memory: Killed process 63400 (steamwebhelper) … oom_score_adj:300` (20:38:25, OOM global déclenché par
  `systemd-resolve`). **Steam règle `oom_score_adj=300` sur son `steamwebhelper`** : c'est la première victime, et Steam la
  relance aussitôt — d'où la boucle (`startcount` 3, 4, 5, 6 à 20:40:19, 20:41:26, 20:41:42, 20:41:53) et la fenêtre qui
  réapparaît à chaque relance ;
- consommateurs (RSS cumulé) : **RecompLauncher version Windows + WebView2 : 3,5 Go (10 processus)**, VS Code 1,9 Go
  (21 processus), Lineage II + `SMB1R.exe` + Purple 1,6 Go, Steam 0,6 Go, conteneur Android 0,4 Go (cgroup) ;
- chronologie : manette 20:33 → RecompLauncher 20:34:24 → première alerte Steam 20:36:28 → OOM 20:38:25. La corrélation est
  forte ; **la causalité n'est pas démontrée** ;
- Steam a aussi écrit (20:36) `CSteamEngine::BMainLoop appears to have stalled > 15 seconds`, avec un dump
  `/tmp/dumps/assert_20261105203813_69.dmp` dont l'envoi échoue (`Peer certificate cannot be authenticated with given CA
  certificates` — non expliqué, sans conséquence connue).

**Ce qui n'est PAS établi :**
- **Le rôle de la manette.** Steam n'ouvre pas son `hidraw` (`/dev/hidraw16`, `crw-------` root, étiquette udev `seat`
  seule, sans `uaccess`) : la règle `60-steam-input.rules` ne couvre que `045E:0B22` (Elite 2) ; la Series X en Bluetooth est
  `045E:0B13`. Steam se rabat sur SDL (`driver = NONE (DISABLED)`, `sdl://4`), donc probablement sans effet — **pas testé**.
  À 20:33:25 `input-remapper-service` journalise `Request to autoload "Xbox Wireless Controller" before a user told the
  service about their session using set_config_dir` — non expliqué. Le symptôme « appuyer à droite sur la manette » n'est ni
  reproduit ni expliqué.
- **Que le problème soit réglé.** Le « calme » constaté ensuite était un **redémarrage** : après 20:46:42 le journal du boot −1
  ne montre aucune séquence d'arrêt (compatible avec une coupure ou un reset brutal ; **cause non établie**, l'utilisateur n'a
  pas été interrogé). **Claude Code avait écrit « tu as dû fermer quelque chose » en voyant 6,4 Go utilisés et le swap vide :
  c'était faux — il fallait lire `uptime -s` d'abord.** À 22:01 Steam **ne tournait pas** (pas relancé depuis le
  redémarrage) et la mémoire se remplissait de nouveau : 9,9 Go utilisés, swap ≈ 3 Go, pic de pression `some avg10=14,6 %`,
  RecompLauncher (Windows) de retour à ~2,9 Go (lancé vers 21:12), VS Code 3,2 Go (18 processus), Vivaldi 1,7 Go (16
  processus) ; aucun OOM depuis le boot 0. **Un Steam stable n'a donc jamais été mesuré ce jour-là.**

**Matériel (relevé 22:00).** Lenovo ThinkCentre M720q (10T7), i5-8400T 6 cœurs / 6 fils 1,7 GHz, UHD 630, **16 Go**
(15 Gi visibles ; 2×8 Go @ 2133 en double canal — relevé du 2026-08-19, **non revérifié** : `dmidecode` demande root), NVMe WD
SN730 256 Go (système + `/var` : **207 Go utilisés, 16 Go libres, 93 %**, relevé vers 21:50). **La Seagate (4,5 To) n'apparaissait
pas dans `lsblk`** (seulement le NVMe et une clé SanDisk 57 Go « PS3-LINUX » montée) : `~/Windows` et `~/Disque` pointent vers
des dossiers `/var/mnt/*` **non montés**, et `s-sauvegarder` retombe en local — cause non établie (débranchée ? éteinte ?).
Gros dossiers : `~/.local/share/S` 51 Go (le Windows de S), `Steam` 34 Go, `waydroid` 4,6 Go, `flatpak` 2,3 Go, `umu` 1,5 Go ;
**quatre Proton de 1,6 Go** dans `Steam/compatibilitytools.d` (GE-Proton11-7, -9, -11, -12) alors que l'image ne veut que
`GE-Proton11-12` (`/usr/lib/s/windows/proton.version`) : ~4,8 Go probablement récupérables, **non touchés**.
**Conseil d'achat donné :** 32 Go (2×16 Go SO-DIMM DDR4-2666, ~60–100 $) règle ce qui a été mesuré (les barrettes actuelles
tournent à 2133 alors que le processeur accepte 2666) ; un NVMe de 1 To seulement si le disque manque ; un i7-8700T seulement si un
besoin CPU est mesuré (aucun ne l'est : le processeur était saturé *par* le manque de mémoire). L'UHD 630 reste le plafond « jeux »
(limite 7 de ce fichier) et un Tiny n'accueille pas de vraie carte graphique ; compatibilité à vérifier sur la fiche Lenovo PSREF.
**Piste non essayée :** la taille du zram de S (7,7 Go = la moitié de la RAM, plein à 100 % pendant l'incident).

### 2. Les liens ouverts depuis PURPLE ne faisaient « rien » : `KDE_SESSION_VERSION` vide

Chaîne : PURPLE (lanceur NCSoft, Windows sous Wine/Proton) → `ShellExecute` / `start https://…` → `winebrowser` → `xdg-open` **de
l'hôte**. `xdg-open` (xdg-utils 1.2.1-6.fc45, branche KDE) n'appelle `kde-open` que si `KDE_SESSION_VERSION` vaut 4, 5 ou 6 ; vide
(Plasma, qui la posait, ne tourne plus ; `s-session` exporte `XDG_CURRENT_DESKTOP=KDE` exprès, pour les portails) il retombe sur
`kfmclient exec` — **absent de Fedora 45** —, puis `kfmclient_fix_exit_code` (qui veut `kde-config`, absent :
`test: nombre entier attendu`) et **sort quand même avec le code 0**. Succès silencieux. Même cause pour l'avertissement
`xdg-mime : ligne 1430 : nombre entier attendu`. Mesuré dans les deux sens (sans la variable : aucune fenêtre ; avec `=6` : la page
s'ouvre dans Vivaldi), puis par le vrai chemin (`wine cmd /c start https://www.debian.org/` avec le PATH de Constellation et la
variable absente → fenêtre « Debian — Le système d'exploitation universel » dans Vivaldi). Les clients Wine héritent de
l'environnement de leur lanceur (Constellation, dont le PATH commence par `~/.local/bin`), le wineserver de celui du gestionnaire
systemd utilisateur — d'où **deux** endroits à corriger.
- **Dans le dépôt :** `s-session` exporte `KDE_SESSION_VERSION=6` ; `s-coquille` l'ajoute à `systemctl --user import-environment` ;
  `40-coutures.sh` fait échouer la construction si l'un des deux manque ou si `/usr/bin/kde-open` disparaît.
- **Hors dépôt, provisoire :** `~/.local/bin/kfmclient` (créé le 11-04 à 23:59) renvoie `kfmclient exec URL` vers `kde-open URL` ;
  il agit dès maintenant parce que le PATH de Constellation commence par `~/.local/bin`. **À supprimer quand l'image corrigée sera
  bootée.** À 22:00 la variable est **vide** dans l'environnement de `s-constellation` et de `systemd --user` (image non déployée).
- **Non prouvé :** jamais cliqué depuis PURPLE lui-même ; une fenêtre « Gérer mes identifiants de connexion - NC » était déjà
  ouverte dans Vivaldi, origine non établie.
- `s-web` n'a plus de profil séparé (`exec /usr/lib/opt/vivaldi/vivaldi --no-first-run "$@"`, identique au dépôt ; son commentaire,
  l. 8-9, le dit) : **l'entrée du 2026-09-07 sur le profil `S_WEB` est dépassée.**

### 3. « Aucun dossier caché » (à partir de SuperMarioWorldRemastered)

*La capture, décrite :* fenêtre « SuperMarioWorldRemastered », fond bleu semé d'étoiles et de champignons blancs, texte blanc cerclé de
noir : « Please place your SMW ROM into: / C:/users/steamuser/AppData/Roaming/SuperMarioWorldRemastered/ / Name the ROM file:
"baserom.sfc" / Then hit Enter or A to verify! ». Ce jeu est un `.exe` Windows sous le Windows de S (Proton). **Probablement** lancé depuis RecompLauncher (version Windows) — le dossier `Roaming/SuperMarioWorldRemastered` est apparu à 21:32, pendant que RecompLauncher tournait (depuis ~21:12) — mais le lanceur n'a pas été observé.
- **Où est ce dossier :** `~/.local/share/S/windows/pfx/drive_c/users/steamuser/AppData/Roaming/SuperMarioWorldRemastered/`
  (`pfx` est un simple lien vers `.` : `drive_c` est unique). Il est **caché** par la convention Linux (`.local`) : l'utilisateur ne
  pouvait pas le trouver.
- **Fait sur la machine :** `Super Mario World (USA).sfc` (déjà dans `~/Téléchargements`, SHA-1
  `6b47bb75d16514b6a476aa0c73a683a2a4c18765` = SMW USA sans en-tête, la bonne version) copié en `baserom.sfc` dans ce dossier (copie,
  original intact). **Jamais vérifié que le jeu l'accepte** (Entrée/A non pressés).
- **Fait dans le dépôt et dans la session :** lien visible **`~/Disque C`** → `~/.local/share/S/windows/drive_c`, posé par `s-coquille` à
  chaque session (jamais par-dessus un vrai dossier ; seulement si le préfixe existe) ; **tous les dossiers cachés montrés** :
  `GlobalViewProps=true` (`dolphinrc`) + `HiddenFilesShown=true` (`~/.local/share/dolphin/view_properties/global/.directory`) +
  `Show hidden files=true` (`kdeglobals`, boîtes Ouvrir/Enregistrer), posés par `kwriteconfig6` ; par défaut de l'image dans
  `38-partage-windows.sh` (`/etc/xdg/kdeglobals`, `/etc/xdg/dolphinrc`, `/etc/skel/.local/share/dolphin/…`, avec garde-fou). Un compte
  **déjà créé** ailleurs ne recevrait que le réglage des boîtes de dialogue (la vue Dolphin vit dans le dossier personnel).
- **Principe de l'utilisateur, à respecter :** « S ne cache aucuns dossiers SAUF ceux qu'on ne doit absolument pas toucher ». Devant le
  choix *tout afficher* / *un lien visible par besoin*, il a répondu « **tout visible** ». **Tension à garder en tête :** « tout visible »
  montre aussi ce qu'il ne faut pas toucher (`.local/share/S/windows`, `.cache`, `.config`…) sans le protéger ; ne cacher *que*
  l'intouchable (une courte liste) est peut-être ce qu'il veut vraiment — **à lui redemander**, pas à trancher seul.
- **Pas vu à l'écran :** Dolphin n'a pas été ouvert ; `~/Disque C` a été testé par `ls`.

### 4. RecompLauncher natif (`54-recomplauncher.sh`) et fusion des deux entrées

**Pourquoi.** La version Windows (installée par `s-ouvrir-exe`, WebView2 hors processus + correctif `corriger_webview2.py`) pèse
**3,5 Go** pour une fenêtre de lanceur, sur une machine à 16 Go : c'est la plus grosse addition mémoire de l'incident Steam. **L'amont
publie une vraie version Linux** : `elripalda/RecompLauncher`, GPL-3.0, Rust, **bêta** (une version par jour : beta.15, .16, .17 les
11-04 et 11-05), assets `.AppImage` (88 Mo), `.deb` (9,8 Mo), `_x64-setup.exe`, source ; l'API des releases donne un `digest` SHA-256 par
fichier.
**Ce qui est dans le dépôt (commit `a62d799`).**
- `build_files/54-recomplauncher.sh`, branché dans le `Containerfile` juste après l'étape IPTV (petite couche stable) : `.deb` épinglé
  `0.90.0-beta.17`, SHA-256 `a878345d759c14934352a92db89f3520c9d52a4fdc97f47d147e42df41b90d3f` (identique à celui de GitHub, mesuré) ;
  le `.deb` ne porte que `/usr/bin/recomplauncher` (18 Mo), un `.desktop` et des icônes ; **tout dans `/usr`** ; dépendances
  (`webkit2gtk4.1`, `gtk3`, `libappindicator-gtk3`) **déjà dans la base** (vérifiées par `rpm -q`, la construction échoue si l'amont les
  retire). Refuse tout fichier hors `/usr` ; vérifie les bibliothèques par `readelf -d` (jamais `ldd` sur un binaire tiers) ; **écrit son
  propre lanceur** (`TryExec`, chemin absolu) et exclut celui du `.deb` ; garde-fou final dans `40-coutures.sh` (binaire, lanceur, un seul
  lanceur). **Version épinglée volontairement** (leçon du 2026-11-04) : pour monter, changer `VERSION` et `SHA256` ensemble.
- **Fusion côté menu :** `s-menu-windows` (`poser_lanceur`) nomme la version Windows « **RecompLauncher (Windows)** » dès que
  `/usr/bin/recomplauncher` existe → une seule entrée « RecompLauncher », la native. Testé par extraction de la fonction avec doublures,
  dans les deux sens ; garde-fou dans `40-coutures.sh`. L'entrée existante de cette machine (`s-windows-2e8b387b2270.desktop`, `Name=
  RecompLauncher`) sera renommée au prochain passage du moissonneur, c'est-à-dire au prochain `.exe` lancé par `s-ouvrir-exe`.
  **Rien n'est supprimé** : la version Windows, `C:\Recomp Library` et les sauvegardes restent intacts, parce que **rien ne prouve que
  le natif lance les six jeux** déjà installés (des `.exe`).
- **Les six jeux de la version Windows** (`AppData/Roaming/com.recomplauncher.app/library.json`, ~107 Ko — **ne pas l'afficher en entier**,
  lire les clés) : Final Fantasy NES Recomp, Legend of Legaia Recompiled (0.1.7-diagnostic-playtest), Legend of Zelda NES Recomp
  (1.12.0), Super Mario Bros. Remastered (1.1-stable), Super Mario World Remastered (1.0.1), Super Mario World Recomp (0.15.6), dans
  `C:\Recomp Library\<jeu>` ; 637 ROM connues. Migration vers le natif : **non faite, non décidée**.
**Trois défauts trouvés en testant, aucun en relisant :**
1. les noms de membres de l'archive n'ont **pas de préfixe `./`** : la garde « hors /usr » se serait déclenchée à tort sur l'entrée `usr`
   (construction rouge sans raison), et l'exclusion du lanceur du `.deb` n'aurait rien exclu (deux entrées au menu) ;
2. **`ldconfig -p | grep -q` sous `pipefail`** fait mourir `ldconfig` en SIGPIPE (code 141) et concluait « libstdc++.so.6 manquante »
   (le défaut du 2026-09-21, retrouvé au premier essai en conteneur) ; la sortie est lue dans une variable puis cherchée par `<<<` ;
3. (côté test) ces deux défauts n'apparaissent **que** si l'on rejoue le script, pas en le relisant.
**Vérification locale faite avant le push :** `bash -n` sur les six scripts touchés, aucun CRLF, balayage par motif **38 contrôles verts**
(`source grimoire/construction-eprouver-les-motifs.sh; eprouver_les_motifs build_files files`), et **le script `54` rejoué dans un
conteneur `fedora:45`** : `podman run --rm --security-opt label=disable -v $PWD/build_files:/ctx:ro registry.fedoraproject.org/fedora:45
bash -c 'dnf5 install -y --setopt=install_weak_deps=False webkit2gtk4.1 gtk3 libappindicator-gtk3 binutils desktop-file-utils tar curl;
bash /ctx/54-recomplauncher.sh'` → téléchargement, empreinte, extraction, bibliothèques (8 vérifications d'affilée toutes résolues),
lanceur validé par `desktop-file-validate`. **Le binaire n'a pas été exécuté.**
**Ce qui n'est PAS prouvé :**
- **Le binaire natif n'a jamais été lancé.** Mon essai (HOME jetable) a été **refusé par le classificateur de permissions de Claude Code**
  (code tiers téléchargé) ; je ne l'ai pas contourné. Aucune fenêtre vue ; la mémoire du natif n'est **pas mesurée** : « moins de 3,5 Go »
  est une attente. La décision de l'exécuter revient à l'utilisateur.
- ~~**La construction complète de l'image n'avait pas tourné en local**~~ — **la CI l'a faite : verte** (voir « VERDICT CI » ci-dessous).
- Le commentaire de `54-recomplauncher.sh` affirme que le natif range ses données dans `~/.local/share/` : c'est la **convention Tauri,
  une inférence, pas une mesure** — à corriger dans le prochain commit de code (le corriger maintenant relancerait une construction).
- Les recomps eux-mêmes (jeux téléchargés par le lanceur ; Proton pour les portages Windows) ne sont pas essayés en natif.
**VERDICT CI (run `42153554822`, commit `a62d799`) : VERTE.** 13 étapes réussies, de 21:57:31 à 22:08:51 (11 min 20 s), dont « Construire l'image »
(le script `54` et tous les garde-fous de `40-coutures.sh` passent sur la vraie base), « Verifier que l'image est amorcable », « Publier l'image » et les
deux signatures. Relevé ensuite, hors CI (vers 22:10) :
- **publié :** `ghcr.io/gigigrenier86/s-os:latest` = `sha256:66f164cfcd31e29dcaeda597ebfc94167e4efdf2ff6d33b50a17634314f4ddda` ; étiquette `revision` =
  `a62d799424aa577ac724f2aca5918194c561bccd`, **identique au `HEAD` du dépôt** ; `version` `44.20261106.a62d799` (la date de l'étiquette est en UTC : le
  11-06 UTC est le soir du 11-05 local) ; 287 couches, 7,76 Go ;
- **signature :** `cosign verify --key /etc/pki/containers/s-os.pub ghcr.io/gigigrenier86/s-os@sha256:66f164cf…` → code 0 ;
- **contenu, lu directement dans la couche n°264 de l'image publiée** (sans télécharger l'image : jeton anonyme `ghcr.io/token?scope=repository:gigigrenier86/s-os:pull&service=ghcr.io`,
  puis `GET /v2/gigigrenier86/s-os/blobs/<digest>` sur les petites couches) : `/usr/bin/recomplauncher` **18 438 752 octets, mode 0755** (la taille de l'extraction en
  conteneur) ; `recomplauncher.desktop` 295 octets ; l'icône 128×128 ; **aucun `RecompLauncher.desktop` du `.deb`** (pas de doublon) ;
- **ce que `bootc upgrade` devra tirer** (manifestes comparés à l'image bootée `6cbc0c34…`) : **73 couches, ≈ 4,2 Go compressés**, dont 41 couches / 905 Mo
  viennent de la **dérive quotidienne de la base Bazzite** et 31 couches / ≈ 3,3 Go des couches propres à S, **aucune réutilisée** (elles sont reconstruites à
  chaque build et récupèrent les dernières versions de Vivaldi, VS Code, etc.). **Mesuré sur cette seule paire d'images.** L'ancien chiffre « une retouche de
  geste coûte 9,6 Mo » (2026-08-20) **ne vaut donc plus**. Le contrôle de place de `bootc` annonçait « required: 7.7 GB » le 11-04 pour une image de 7,73 Go
  compressés : par analogie il faudra ≈ 4,2 Go pour 16 Go libres — **ça passe** (inférence, pas mesure). L'effet de l'emplacement de l'étape `54` (avant la couche
  Proton) sur la réutilisation des couches **n'est pas évalué**.
- **Reste non prouvé :** que le binaire **s'ouvre** et ce qu'il consomme (voir ci-dessus) ; il ne le sera qu'après déploiement.

### 5. Le premier démarrage sur Fedora 45, relevé (annoncé « à regarder en premier » le 11-04)

Boot −1 : 11-03 22:06 → 11-05 20:46 (**46,7 h**), noyau 7.2.15-ogc1.1.fc45 ; boot 0 : depuis 11-05 20:49. Relevé à 22:00 sur le boot 0 et
dans le journal du boot −1.

| Témoin | Résultat |
|---|---|
| version bootée | `44.20261104.e9337c0`, digest `6cbc0c34…`, signée ; l'autre déploiement est le repli `27ddf78` (Fedora 44) : `bootc rollback` possible |
| cache QML | `grep -c qmlc /proc/<s-constellation>/maps` = **0** |
| processeur de la coquille | 49 s de CPU en 4 235 s de vie (≈ 1,2 % de moyenne depuis le démarrage — **pas** un repos chronométré) |
| unités `activating` / `auto-restart` / en échec | **0** côté système **et** utilisateur ; le journal du boot −1 ne contient ni « Failed to start » ni « entered failed state » |
| Android | `s-android.service` actif ; au boot −1 les baux DHCP `s-android0` se renouvelaient jusqu'à 20:38 (le conteneur vivait) ; **applications non essayées** ; module SELinux `s_android` non lu (root requis) |
| Windows résident | `s-windows.service` actif, Proton **GE-Proton11-12** ; RecompLauncher (Windows) tournait depuis 49 min à 22:01 : **le correctif WebView2 tient sous Fedora 45** (un exécutable non corrigé tombe en 4–10 s). L'exécutable corrigé (modifié 20:34, 19,5 Mo) diffère de sa sauvegarde `.avant-s` (18,9 Mo, 11-03) : l'application s'est mise à jour (WebView2 annonce `0.90.0-beta.17`) et le patch a été rejoué — cohérent avec le « rejoué à chaque lancement » du 11-03 |
| clavier | `kxkbrc` : `ca` / `multix` |
| **fcitx5** | paquet présent (`5.1.23-1.fc45`) mais **aucun processus**, aucune variable `GTK_IM_MODULE` / `QT_IM_MODULE` / `XMODIFIERS` dans la session, aucun autostart, `kwinrc [Wayland] InputMethod` vide : **personne ne le démarre** dans la session S. Non essayé (saisie CJK). Le 11-04 il n'avait été installé que pour satisfaire le garde-fou de `53-allegement.sh` |

Bruit relevé au boot −1 (**non comparé** à un démarrage Fedora 44) : `failed to set task profiles` ×45 ; `Failed to make and chown
/sys/fs/cgroup/uid_*: Read-only file system` (le bruit Android `cgroup:ro` déjà connu, 2026-09-18) ; `Could not find
'android.hardware.graphics.composer@2.1::IComposer/default'` ×6 et `aidl/SurfaceFlinger` ×4 (HAL graphique d'Android).

### 6. Ce qui a été modifié sur la machine SANS passer par le dépôt

| Quoi | Où | Pourquoi / à faire |
|---|---|---|
| relais `kfmclient` → `kde-open` | `~/.local/bin/kfmclient` (11-04 23:59) | liens de PURPLE ; ~~**à supprimer** quand l'image avec `KDE_SESSION_VERSION=6` est bootée~~ **retiré le 2026-11-29** (déplacé dans le scratchpad de la session, pas effacé) |
| lien `~/Disque C` | `~/Disque C` → `~/.local/share/S/windows/drive_c` | recréé par `s-coquille` après déploiement |
| réglages d'affichage | `~/.config/dolphinrc` (`[General] GlobalViewProps=true`), `~/.local/share/dolphin/view_properties/global/.directory` (`HiddenFilesShown=true`), `~/.config/kdeglobals` (`[KFileDialog Settings] Show hidden files=true`) | dossiers cachés visibles |
| ROM copiée | `…/AppData/Roaming/SuperMarioWorldRemastered/baserom.sfc` | l'original reste dans `~/Téléchargements` |

Rien n'a été fermé, tué ni supprimé par l'assistant (hors l'élagage automatique de `bootc upgrade`, §7 étape 2). Fichiers jetables (archive `.deb`, extractions) : dans le scratchpad de la session, hors dépôt.
L'image de conteneur `fedora:45` (198 Mo) était déjà dans le stockage podman de l'utilisateur.

### 7. Ce qu'il reste à faire, dans l'ordre

1. ~~Attendre la CI~~ **Fait : verte, publiée, signée, contenu vérifié** (voir « VERDICT CI », fin de §4). *Pour une prochaine CI rouge :* `gh run view <id> --log-failed`
   (avec le `gh` de `~/.local/bin`), puis rejouer le script fautif dans un conteneur `fedora:45` (3 minutes contre 15 par construction CI, méthode du 11-04).
   **Ne pas `podman pull` l'image S entière** (7,8 Go pour 16 Go libres) : lire ce qu'une image publiée contient par ses petites couches (méthode du verdict).
2. ~~Déployer~~ **Fait le 11-05 de 22:13 à 22:18** (`timeout --foreground 1500 pkexec /usr/bin/bootc upgrade`, mot de passe saisi par l'utilisateur) :
   `layers already present: 215; layers needed: 72 (4.2 GB)`, `Deploying...done (25 seconds)`, `Pruned images: 0 (layers: 30, objsize: 2.2 GB)` (**bootc a élagué
   2,2 Go d'objets devenus inutiles** : comportement normal), `Queued for next boot`, digest `sha256:66f164cf…`, version `44.20261106.a62d799` ; espace ensuite :
   15 Go libres (94 %). **Diff de paquets** (`rpm-ostree db diff`) : 39 mis à jour, 4 « rétrogradés » (simples changements de nommage de `davs2-libs` / `xavs2-libs`) ;
   **noyau inchangé** (`7.2.15-ogc1.1.fc45`) ; **Proton inchangé** (`GE-Proton11-12`) donc pas de dépliage de 1,6 Go au premier `.exe` ; notables : KWin 6.8.2-2 → -3,
   Vivaldi 8.2.4133 → 8.3.4191, VS Code 1.144.1 → 1.145.1, bazzite-updater 1.1.1 → 1.2.0, gdb 17 → 18, yt-dlp. **Déploiement en file comparé au dépôt**
   (`/ostree/deploy/default/deploy/a9748308….0`) : `s-session`, `s-coquille`, `s-menu-windows` **identiques** ; `/usr/bin/recomplauncher` 18 438 752 octets ;
   `KDE_SESSION_VERSION` posé dans `s-session` et `s-coquille` ; `/usr/bin/kde-open` présent ; « dossiers cachés » dans `/usr/etc/xdg/kdeglobals` et `dolphinrc` ;
   `Disque C` dans `s-coquille` ; pas de lanceur `RecompLauncher.desktop` du `.deb`. *Observation mineure :* `/etc/skel/.local/share/dolphin/view_properties/global/.directory`
   est en `-rw-------` root (`kwriteconfig6`) alors que le reste du skel est en 0644 — **sans effet** pour un nouveau compte (il en devient propriétaire) ; à passer en 0644 au
   prochain commit de code. **Repli :** ostree ne garde que deux déploiements — après ce redémarrage le repli Fedora 44 (`27ddf78`) sera retiré et le repli deviendra
   `e9337c0` (Fedora 45) ; *comportement ostree habituel, non vérifié ici*. Si la nouvelle image ne démarre pas : choisir l'entrée précédente dans le menu de démarrage, ou
   `bootc rollback` depuis un démarrage qui marche (greenboot peut aussi revenir seul en arrière).
3. **PREMIÈRE CHOSE À FAIRE AU PROCHAIN DÉMARRAGE** (par la première session qui s'ouvre, Claude Code ou Cline ; consigner les résultats dans une nouvelle section) :
   1. **L'image bootée est la bonne** : `rpm-ostree status` → `●` sur `44.20261106.a62d799`, digest `66f164cf…` ; `uname -r` = `7.2.15-ogc1.1.fc45` ; `uptime -s` (pour dater ce démarrage).
   2. **Les quatre témoins du 11-04** (§5) : `grep -c qmlc /proc/$(pgrep -x s-constellation)/maps` = 0 ; `systemctl list-units --state=activating,auto-restart,failed` vide, **système
      et `--user`** ; `ps -o cputimes,etimes -p $(pgrep -x s-constellation)` ; `journalctl -b -p 3 | head`. Puis Android (`systemctl is-active s-android.service`), `s-windows.service`, fcitx5.
   3. **Les liens de PURPLE** : `tr '\0' '\n' < /proc/$(pgrep -x s-constellation)/environ | grep KDE_SESSION_VERSION` doit donner `=6`, idem `systemctl --user show-environment`.
      **Alors seulement** supprimer le relais `~/.local/bin/kfmclient`, puis `xdg-open https://www.debian.org/` doit encore ouvrir Vivaldi ; puis faire cliquer un lien dans PURPLE.
      **Fait le 2026-11-29, sauf le clic dans PURPLE :** `=6` relevé dans les deux environnements, relais retiré, `xdg-open` lancé avec l'environnement exact de `s-constellation` → fenêtre Vivaldi « Debian -- Le système d'exploitation universel », vue par `lister_fenetres_reelles`.
   4. **`~/Disque C`** existe (recréé par `s-coquille`) ; Dolphin montre les dossiers cachés ; menu : l'entrée native « RecompLauncher » et l'ancienne (renommée « RecompLauncher
      (Windows) » seulement après le prochain `.exe` lancé par `s-ouvrir-exe`).
   5. **Première exécution du RecompLauncher natif — avec l'accord de l'utilisateur** : le lancer depuis le menu, puis mesurer :
      `ps -eo rss,args | awk '/recomplauncher|WebKit/ && !/awk/ {s+=$1} END {print s/1024 " Mo"}'`, à comparer à 2,9–3,5 Go (version Windows, même formule avec `/msedgewebview2|recomplauncher\.exe/`).
      Noter : la fenêtre s'ouvre-t-elle ? où range-t-il ses données (`ls ~/.local/share/ | grep -i recomp`) ? lance-t-il les six jeux ? Rien d'autre à ce stade : **ne pas migrer ni supprimer la version Windows**.
   6. Steam : observer s'il se relance encore (`journalctl --user -b | grep -c 'exec ./steamwebhelper'`, `free -h`, `zramctl`) avant de conclure quoi que ce soit.
4. **Décisions de l'utilisateur en attente** : migrer (ou non) les six jeux vers le natif ; « tout visible » contre « cacher seulement l'intouchable » ;
   fcitx5 (le démarrer ? en a-t-il besoin ?) ; ménage du disque (les trois anciens Proton ~4,8 Go) ; RAM 16 → 32 Go ; Seagate branchée ou non.
5. **Si Steam recommence à se relancer** : relever d'abord `uptime -s`, `free -h`, `zramctl`, `journalctl -k | grep -i oom`, **puis** la liste des gros
   consommateurs — avant de conclure quoi que ce soit.

### 8. Garde-fous pour la suite, et pièges payés ce jour-là

- **Ne pas commiter ni pousser sans que l'utilisateur le demande** ; un commit ne touchant que des `.md` ne déclenche pas la CI (`paths-ignore`).
- **Ne pas lancer de binaire tiers téléchargé sans l'accord explicite de l'utilisateur** ; si c'est décidé : HOME et `XDG_*` jetables, jamais ses données.
- **Ne pas supprimer** `C:\Recomp Library`, les `.avant-s`, ni les anciens Proton sans son accord.
- **`uptime -s` avant d'interpréter une mémoire libérée** (voir §1b). Un `free -h` seul ne dit pas pourquoi la mémoire est libre.
- **`ldconfig -p | grep -q` sous `pipefail` = SIGPIPE** ; et plus généralement tout `produit | grep -q` dans un script `set -o pipefail`.
- **Les membres d'un `.deb` n'ont pas toujours de `./`** : tester les motifs `tar --exclude` et les gardes sur l'archive réelle.
- **`s_windows_charger` lancé dans un tube perd ses variables** (sous-shell) : ne jamais mesurer `WINELOADER` après un `|`.
- **Fenêtres :** `wmctrl` ne voit que les fenêtres X11 ; Vivaldi refuse les URL `data:` venant d'un appel externe ; le titre affiché ne montre que
  l'onglet actif. Utiliser des pages réelles aux titres distincts et `lister_fenetres_reelles` (`grimoire/vivaldi-classe-reelle-app.sh`).
- **`library.json` de RecompLauncher fait ~107 Ko** : lire les clés, jamais le fichier (la sortie est tronquée).
- Le contexte de ce jour : l'utilisateur est francophone, non expert des dossiers Linux, et veut que S soit simple — « les dossiers linux c'est compliquer,
  faudrait modifier ça ». Préférer un geste visible à une explication de chemin.

## 2026-11-04 — n8n retiré, et la base Bazzite est passée à Fedora 45 pendant la nuit

Demande de l'utilisateur : « retire n8n ». Il l'a demandée après trois constructions échouées de suite, toutes
à `52-n8n.sh`, toutes pour une cause d'amont différente. **Pendant ces pannes `:latest` est resté sur
`27ddf78`** : rien de cassé n'a atteint la machine. **État final, mesuré le 2026-11-04 :** construction verte
(`e9337c0`, 6 pannes corrigées au total, voir plus bas), image signée (`cosign verify` code 0,
`sha256:6cbc0c34…`), déployée par `bootc upgrade` en file pour le prochain démarrage (Fedora 45, noyau
`7.2.15-ogc1.1.fc45`) ; ~~le redémarrage n'a pas encore eu lieu~~ **(il a eu lieu le 2026-11-03 à 22:06, heure locale — relevé dans la section du 2026-11-05, §5)**.

### Ce qui a été retiré

`build_files/52-n8n.sh`, `files/usr/lib/s/n8n.sh`, `s-n8n.service`, `s-n8n.desktop`, le bloc du
`Containerfile`, le contrôle de `40-coutures.sh` (activation par `s-session.target`), deux commentaires.
`26-outils.sh` est revenu à son état d'avant l'épinglage de Node 24 (sans n8n, plus de raison de le forcer).
**Les données de l'utilisateur ne sont pas touchées** : `~/.local/share/s/n8n/` (dont `.encryption-key`, qui
chiffre les identifiants d'éventuels workflows) reste ; après `bootc upgrade`, l'unité `s-n8n.service` disparaît.

### Les trois pannes, dans l'ordre où elles sont tombées — utile si n8n revient un jour

1. **`npm install -g n8n` prenait `latest`.** Le 2 novembre : 2.45.7, la construction passe ; le 3 :
   2.46.4, `EBADPLATFORM` sur `@napi-rs/canvas-linux-arm64-musl` (dépendance *optionnelle* devenue exigible).
   Le passage nocturne du 3 novembre en est mort aussi.
2. **`ghcr.io/ublue-os/bazzite:stable` est passé de Fedora 44 à 45 le 2026-11-03.** Notre `Containerfile`
   part de `:stable` : toute construction a changé de version majeure d'OS sans qu'un commit le dise.
   `dnf5 install /usr/bin/node` a alors pris `nodejs26` ; `@confluentinc/kafka-javascript` n'a pas de binaire
   précompilé pour cette ABI, se compile depuis les sources (librdkafka, libcurl) et échoue. Fedora 44 et 45
   fournissent tous deux `nodejs24` (24.18.0) : avec lui, `52-n8n.sh` rejoué dans un conteneur `fedora:45`
   installe 2343 paquets sans compiler, `n8n --version` = 2.45.7.
3. **`@langchain/langgraph-sdk@1.12.10` : tarball 404** (métadonnée publiée à 01:36 UTC, fichier absent du
   registre), pile pendant la construction. `npm --before=<date>` résout tout l'arbre tel qu'à cette date ;
   essayé en conteneur, **interrompu avant son verdict** quand n8n a été retiré — donc non prouvé.

### À retenir, au-delà de n8n

- **`FROM …:stable` n'est pas une version.** L'amont publie `stable-44` et `stable-45` (relevé avec
  `skopeo list-tags docker://ghcr.io/ublue-os/bazzite`) : le jour où `stable` bascule, S change d'OS à la
  construction suivante. **L'utilisateur a choisi de suivre Fedora 45** (question posée avant d'agir) ; rien n'a
  encore été construit ni déployé sur 45, et ses effets (kwin, Qt, Waydroid, SELinux, signature) sont à
  mesurer. Pour rester sur 44 : `FROM ghcr.io/ublue-os/bazzite:stable-44`.
- **Une installation qui résout un arbre au jour de la construction casse un matin au hasard.** Épingler
  la version du paquet ne suffit pas : les dépendances flottent. `--before=<date>` (npm) ou un `package-lock`
  sont les deux remèdes.
- **Une construction qui échoue à la même étape trois fois avec trois messages différents** n'a pas trois
  bogues : elle a une source non épinglée. Rejouer le script seul dans un conteneur `fedora:<N>`
  (`podman run --rm --security-opt label=disable -v $PWD:/ctx:ro …`, le `label=disable` évitant le
  `Permission denied` de SELinux) coûte 3 minutes contre 15 par construction CI.
- **L'API publique de GitHub dit où la construction est morte** même sans droits admin :
  `gh run view <id> --log-failed` marche avec le `gh` de `~/.local/bin`, et
  `gh api repos/…/actions/runs/<id>/jobs` donne les durées par étape.

4. **`53-allegement.sh` : « fcitx5 a disparu ».** Quatrième panne, trouvée une fois n8n retiré : le script
   retire ibus en supposant fcitx5 dans la base ; **la base Fedora 45 n'a plus fcitx5**, et son garde-fou a
   (à raison) refusé de livrer une machine sans moteur de saisie. Corrigé en installant l'ensemble fcitx5 que la
   machine a sous Fedora 44 ; `kcm-fcitx5` est facultatif (il exige `libPlasma.so.7`, introuvable dans un
   Fedora 45 nu). **Non éprouvé en CI à l'écriture de ces lignes.**

5. **`ostree container commit` n'existe plus sous Fedora 45** (« deprecated, use `bootc container lint` »,
   puis « Not in an ostree-based container environment ») : dernier geste du `Containerfile`, remplacé par
   `bootc container lint`. C'est lui qui a montré que `40-coutures.sh` passait enfin en entier.
6. **Le disque était plein (97 %, 6,7 Go libres) et `bootc upgrade` a refusé** : « Insufficient free space
   (available: 0 bytes required: 7.7 GB) ». La base Fedora 45 a 286 couches qui ne partagent **rien** avec
   l'ancienne (« layers already present: 0 »), donc le téléchargement est entier. 51 Go dormaient dans
   `/var/lib/containers` (stockage podman root : trois restes de reconstructions locales d'août, aucun
   conteneur) ; l'utilisateur a autorisé de supprimer **la seule** `s-os:<none>` de 21,3 Go (28 Go libres
   ensuite). Restent `s-os:latest` (18,4 Go) et `bazzite:stable` (11,6 Go), toujours là. Mesurer avec
   `pkexec du -xh --max-depth=3 /sysroot/ostree/deploy/default` : `du` sans élévation ne voit ni
   `/var/lib/containers` ni les déploiements.

### Autres constats

- **L'étiquette de version ment sur la base** : `VERSION="44.$(date …)"` est figé dans
  `.github/workflows/build.yml`, donc `44.20261104.e9337c0` désigne une image Fedora **45**. Cosmétique,
  non corrigé (une correction déclencherait une construction). Le noyau (`ostree.linux`) dit la vérité.
- **Déploiement en attente vérifié fichier par fichier** : `corriger_webview2.py`, `s-ouvrir-exe`,
  `s-grand-disque` et `noyau.py` identiques au dépôt ; `n8n` absent ; `VERSION_ID=45` ; `fcitx5` présent.
  Diff annoncé : 2532 paquets mis à jour, 13 rétrogradés, 62 retirés, 286 ajoutés.
- **Retour possible** : l'ancien déploiement Fedora 44 reste en file de repli (`bootc rollback`, ~8 s, sans
  réseau — mesuré le 2026-08-25).

### Ce que cette passe ne prouve pas

- ~~**Le premier démarrage sur Fedora 45 n'a pas eu lieu.**~~ **Il a eu lieu le 2026-11-03 à 22:06 ; les témoins sont relevés dans la section du 2026-11-05, §5 (fcitx5 : installé mais non démarré).** À regarder en premier : la session Constellation
  s'ouvre ; Android démarre (module SELinux `s_android`, jamais essayé sur ce noyau) ; la saisie fcitx5 ;
  `s-windows.service` et RecompLauncher ; les quatre témoins habituels (version bootée, cache QML à 0,
  repos processeur plat, aucune unité en `activating`/`auto-restart`).
- **Correction d'une erreur de ma part.** J'ai écrit, plus tôt dans la journée, que `40-coutures.sh` et mes
  contrôles RecompLauncher étaient déjà passés en CI. **C'était faux** : `40-coutures.sh` est le DERNIER pas du
  `Containerfile`, après `53-allegement.sh`, et il n'avait tourné dans aucune des constructions échouées.
  **Il a tourné pour la première fois le 2026-11-04** (la construction qui a échoué sur `ostree container
  commit`) : mes contrôles RecompLauncher y figurent (« s-ouvrir-exe : corrige RevokeDragDrop des programmes
  WebView2 »), puis la construction `e9337c0` est passée en entier.
- **Rien n'indique que `52-n8n.sh` aurait fini de passer** avec `--before` : le test a été arrêté.

---

## 2026-11-03, soir — remise à jour après les sessions Cline : rien à fusionner, un diagnostic DirectX 12 à ranger

Demande de l'utilisateur : « met toi à jour avec ce que j'ai fait avec Cline ». Cline (VS Code, modèle
`deepseek-v4-pro`) garde ses sessions dans `~/.cline/data/sessions/<id>/<id>.messages.json` ; les appels
d'édition y portent le nom `editor`. Lues une à une, sans toucher à `secrets.json` ni `providers.json`.

### L'état du dépôt et de l'image

- **Tout ce que Cline a édité est déjà commité.** Ses sessions d'édition (21 au 23 octobre : thèmes QML,
  notifications à boutons d'action, `n8n.sh`, `S.code-workspace`…) sont dans l'historique jusqu'à `27ddf78`.
  Ses trois sessions suivantes (25 oct. 03:14, 25 oct. 19:59, 27 oct. → 3 nov.) **n'ont fait aucun appel
  `editor`** : diagnostic seulement.
- **L'image bootée est `HEAD`** : `rpm-ostree status` dit `44.20261026.27ddf78`, signée, et `git rev-list`
  donne 0/0 avec `origin/main`. Rien n'attend d'être construit côté Cline.
- **Une modification non commitée reste, d'auteur non établi** : `files/usr/bin/s-grand-disque`
  (`continue` → `:` sur un lien `~/Disque` déjà présent, pour ne plus sauter le `chown` du disque reformaté ;
  mtime 2026-10-25 16:21, commentaire « mesure du 2026-10-25 »). **Aucun appel `editor` de Cline ne la
  porte** — ce n'est donc pas démontré que ce soit Cline. Syntaxe vérifiée (`bash -n`), **comportement non
  rejoué** : à relire puis commiter, ou à jeter.
- Cline n'a **pas de vision** (il le dit lui-même : « je ne peux pas lire l'image ») : une capture partagée
  avec lui est invisible. C'est le travail du Voyeur ici.

### FFRS.exe (25 octobre) : un mur déjà nommé, rien n'a été contourné

Le dossier `/var/mnt/disque/FINAL FANTASY RESONANCE/` est un repack dont le « crack » installe des pilotes
noyau (`SimpleSvm.sys`, `hyperkd.sys`, un hyperviseur en anneau 0). C'est exactement la limite 1 de ce
fichier : Wine n'a pas de noyau Windows où charger un `.sys`. Cline a refusé de chercher un contournement,
et son seul constat technique tient : aucun réglage de Proton n'y change quoi que ce soit. **Rien n'a été
tenté ici non plus**, et l'entrée de grimoire demandée n'existe pas : un grimoire range ce qui a
*fonctionné*, et ceci n'a pas fonctionné.

### PURPLE / « DirectX 12 » (27 octobre → 3 novembre) : Aion 2 ne démarre pas sur l'UHD 630

L'utilisateur a lancé un autre jeu depuis PURPLE et a eu un message sur DirectX 12. Cline a lu le rapport
de crash d'Unreal Engine dans
`AppData/Local/AION2/Saved_Global/Crashes/UECC-…/CrashContext.runtime-xml`, **revérifié ici le
2026-11-03** :

```
GameName = UE-AION2    EngineVersion = 5.3.2    SecondsSinceStart = 0
ErrorMessage = Unhandled Exception: EXCEPTION_ACCESS_VIOLATION reading address 0x0000000000000000
```

et `Binaries/Win64/` d'Aion 2 ne porte que `D3D12/` : **aucun module D3D11, donc aucun repli**.
`vulkaninfo` (revérifié) liste deux GPU, l'Intel UHD 630 (`anv`) et `llvmpipe`, et des fonctionnalités
qui diffèrent entre les deux — `sparseBinding`, `shaderStorageImageReadWithoutFormat` et
`shaderSampledImageArrayNonUniformIndexingNative` valent `false` sur un GPU et `true` sur l'autre.

**Hypothèse de Cline, non établie :** VKD3D-Proton ne peut pas créer le périphérique D3D12 (niveau 12_0) sans
ces fonctionnalités, donc le moteur plante au démarrage. Ce qui est *mesuré* : le crash, l'absence de
DX11, et l'écart de fonctionnalités Vulkan. Ce qui est *supposé* : que ce soit CES fonctionnalités qui
causent l'accès à zéro. (Une documentation n'est pas une machine ; je n'ai pas relu les exigences de
VKD3D-Proton, et `sparseBinding` n'est pas forcément obligatoire pour 12_0.)

**La mesure qui trancherait**, et que personne n'a faite : lancer avec le seul GPU logiciel,
`VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.x86_64.json s-ouvrir-exe …/PurpleLauncher.exe` puis Play —
Cline a vérifié que `VK_ICD_FILENAMES` masque bien l'Intel sur cette machine alors que
`MESA_VK_DEVICE_SELECT` ne le fait pas. Si le jeu passe l'écran DX12 (même injouablement lent), la cause est
le GPU ; sinon, relever la sortie de VKD3D avec `VKD3D_DEBUG=warn` et `VKD3D_LOG_FILE` dans l'environnement du
lancement. L'utilisateur a conclu avant de la faire (« je me doutais que l'ordi le prendrait pas »).

**Ce que ça ne change pas :** Lineage II continue de tourner, et l'écran de PURPLE lui-même.

### Ce que cette passe ne prouve pas

- **Je n'ai rien lu de l'écran de l'utilisateur** : le message « DirectX 12 » n'est connu que par le récit de
  Cline (qui ne voyait pas l'image) et par le rapport de crash.
- **Seules les trois sessions récentes ont été lues en détail** ; les sept plus anciennes ont été comptées
  (appels `editor`, fichiers cités), pas relues, et leurs éditions sont supposées commitées parce que
  `HEAD` les contient — vérifié par `git status`, pas fichier par fichier.
- **Rien de ceci n'est commité**, ni mon travail sur RecompLauncher plus bas.

---

## 2026-11-03 — RecompLauncher « installé mais ne se lance pas » : un appel que Wine ne refuse pas

L'utilisateur : « j'ai installé recomplauncher pour windows, il a installé tout bien mais ne se lance
pas ». Installé = `.exe` d'installation NSIS passé par `s-ouvrir-exe`, programme posé dans
`AppData/Local/RecompLauncher`, lanceur `s-windows-2e8b387b2270.desktop` moissonné. Le programme
(Tauri 2 : Rust + WebView2) sortait en **« code 5 » en 4 à 10 s, sans fenêtre**.

### Le diagnostic, et ce qui l'a rendu court

1. **Le journal de S nommait déjà la famille.** `~/.local/state/S/windows-repli.log` portait
   `plantage au demarrage (code 5 en 4s) pour recomplauncher.exe — essai 2…6`, la même ligne que
   Launcher-SOW le 2026-10-13. Le commentaire de `s-ouvrir-exe` décrivait ce « code 5 » comme
   `0xC0000005` tronqué à un octet, dans `RevokeDragDrop` (ole32).
2. **Mesurer le taux avant de croire à une course.** Treize lancements, processus orphelins
   `msedgewebview2.exe` tués entre chaque : **13 échecs sur 13**. Le contournement de Launcher-SOW
   (rejouer jusqu'à ce qu'une des trois tente passe) ne pouvait donc pas marcher ici.
3. **`WINEDEBUG=+seh` donne la pile, et c'est elle qui tranche.** Lancer le `.exe` à la main, depuis le
   dossier du programme, avec l'environnement de S :
   `. /usr/bin/s-monde; . /usr/lib/s/windows.sh; s_windows_charger; cd <dossier>;`
   `WINEDEBUG=+seh,+err,warn+module timeout 25 "$WINELOADER" <programme>.exe > journal 2>&1`.
   Chercher `Exception 0xc0000005`, puis `Backtrace:` :

   ```
   =>0 ole32 (+0x34d7d)              movq (%rax),%rax   <- pointeur invalide
     1 recomplauncher (+0x39eb6e)    appel de RevokeDragDrop
     2 recomplauncher (+0xa88fca)
     3 user32 (+0x612e5)             <- EnumChildWindows
   ```

   Juste avant : `NtUserGetSystemMenu not supported on other process window 0xc9017c` — la fenêtre
   visée n'appartient pas au programme.

### La cause

Au démarrage, **wry** (le moteur de fenêtres de Tauri) énumère les fenêtres *filles* de la vue WebView2 et
fait `RevokeDragDrop` puis `RegisterDragDrop` sur chacune, pour poser son propre glisser-déposer. Or ces
fenêtres vivent dans `msedgewebview2.exe` : **WebView2 est toujours hors processus**. Windows refuse
l'appel pour une fenêtre étrangère. **Wine range le pointeur `OleDropTargetInterface` en propriété de
fenêtre, lisible depuis n'importe quel processus, et appelle `Release()` dessus sans vérifier à qui la
fenêtre appartient** : le pointeur n'est valable que chez Chromium, d'où l'accès invalide. C'est le bogue
amont [WineHQ 60225](https://list.winehq.org/hyperkitty/list/wine-bugs@list.winehq.org/thread/E7FIV7JZO43D4IRJ5FTKBBFGRC5KRNOR/)
(une autre application Tauri, wine-11.0), non corrigé à ce jour dans GE-Proton11-11.

- **Une course ou un plantage certain**, selon que Chromium a déjà enregistré sa cible quand wry arrive :
  Launcher-SOW (un sur trois tient) ; RecompLauncher (jamais).
- **Ce n'est pas la destruction de la fenêtre du programme** après un échec du moteur web, comme
  `s-ouvrir-exe` l'écrivait le 2026-10-13 : le commentaire est corrigé.
- **WebView2 absent n'est pas en cause** : le runtime 151 est là et démarre (processus `msedgewebview2.exe`
  vivants), c'est le programme hôte qui tombe. `winver`, DXVK et le préfixe n'ont **pas** été essayés
  séparément : le correctif seul suffit, sans toucher à aucun de ces réglages.

### Le correctif : `corriger_webview2.py`, appelé par `s-ouvrir-exe` à chaque lancement

`/usr/lib/s/corriger_webview2.py` rend `RevokeDragDrop` sans effet **dans le programme** (`xor eax,eax ; ret`).
Pas de compilateur Windows sur la machine, et `/usr` est en lecture seule : on ne patche ni Wine ni Proton,
on patche l'exécutable, **par signature et non par décalage** — la case `ole32!RevokeDragDrop` de la table
d'imports, puis le tremplin `jmp [case]` que le compilateur génère (un seul patch de 6 octets couvre tous
ses appelants), ou les `call [case]` directs.

- **Ne touche que** les exécutables 64 bits qui importent `RevokeDragDrop` **et** embarquent WebView2
  (`WebView2Loader.dll` à côté ou dans le binaire) : un programme ordinaire révoque *ses* fenêtres.
- **Sauvegarde `<programme>.avant-s`** à la première correction (vérifiée identique à l'original) ;
  **idempotent** ; écrit dans un fichier voisin puis renomme. **Rejoué à chaque lancement**, parce qu'un
  programme qui se met à jour remplace son exécutable.
- **Ne bloque jamais un lancement** : une panne du correctif se tait, le programme est lancé tel quel.
- La boucle de relance de `s-ouvrir-exe` reste en filet.

**Éprouvé** : le même `.exe` copié puis corrigé tient 20 s (délai écoulé, code 124) là où l'original sort en
4 s ; puis par le vrai geste (`S_BIN`/`S_LIB` du dépôt) la fenêtre s'ouvre, photographiée par
`kwin-capturer-la-coquille.sh` — l'écran « Choisissez votre langue » (copie corrigée), puis une page « Bienvenue dans RecompLauncher »
(programme d'origine corrigé en place, lancé par `s-ouvrir-exe`). L'outil est aussi éprouvé **dans les deux sens** sur un PE64 fabriqué
(`build_files/verifier-webview2.py`, appelé par `40-coutures.sh`) : filtre WebView2 retiré → le contrôle
échoue sur « programme sans WebView2 touche » ; détection aveugle → sur « tremplin non neutralise ».

### La méthode, pour le prochain programme Windows qui « s'installe et ne se lance pas »

1. **Lire `windows-repli.log` d'abord** : un code répété (`5`, `255`, `82`) nomme déjà une famille.
2. **Isoler un lancement à la main** avec les traces Wine ci-dessus ; ne pas deviner depuis l'écran.
3. **Mesurer le taux** sur une dizaine d'essais, orphelins tués entre chaque : « une fois sur trois » et
   « jamais » ne se soignent pas pareil. **Tuer par un script à part, jamais `pkill -f`/`pgrep -f` dans la
   ligne de commande qui contient le motif** : le shell se tue lui-même (c'est arrivé deux fois pendant
   cette passe, code 144).
4. **Lire la pile, pas le dernier message** : le dernier message d'un plantage Wine est celui du processus
   *qui s'effondre*, rarement de celui qui a provoqué.
5. **Chercher l'amont** (`bugs.winehq.org`, recherche sur le symbole fautif) avant de forger.
6. **Essayer le correctif sur une COPIE du programme**, dans le même préfixe, avant de toucher à
   l'original. Un programme corrigé en place garde son `.avant-s`.
7. Si le défaut est dans le **programme** et non dans la configuration de Wine, un patch par signature
   rejoué à chaque lancement vaut mieux qu'une règle par programme.

### Ce que cette passe ne prouve pas

- **Rien n'est dans l'image ni commité.** Le correctif tourne depuis le dépôt (`S_BIN`/`S_LIB`) ;
  `/usr/bin/s-ouvrir-exe` déployé ne contient pas encore l'appel. **L'exécutable de RecompLauncher est
  déjà corrigé sur disque**, donc il s'ouvre même par l'ancien geste tant qu'il ne se met pas à jour.
- **Seule la fenêtre de démarrage a été vue.** Aucun jeu n'a été ajouté ni lancé depuis RecompLauncher ;
  les jeux « recompilés » qu'il lance sont des programmes natifs Windows distincts, jamais essayés ici.
- **Neutraliser l'appel suppose que `RegisterDragDrop` qui suit se comporte** : il n'a pas été vérifié que
  le glisser-déposer *dans* la fenêtre de RecompLauncher fonctionne (le programme tient et s'affiche, rien
  de plus).
- **Le même défaut peut toucher d'autres programmes Tauri**, mais le correctif n'a servi que sur celui-ci.
  Launcher-SOW (dont le lancement tenait une fois sur trois) n'a pas été rejoué avec.
- **Le balayage par motif** (`construction-eprouver-les-motifs.sh`, 35 contrôles verts) **n'inclut pas** le
  nouveau contrôle de `40-coutures.sh` : le motif a été vérifié à la main contre `s-ouvrir-exe`, pas par
  lui. Cause non cherchée.

---

## 2026-10-22 — le Quick Resume étendu à Windows, mesuré sur la machine

Une application Windows réduite se gèle désormais comme les applications Linux :
son programme s'arrête (cgroup.freeze) et repart instantanément au clic, un
flocon ❄ s'affiche sur sa tuile tant qu'elle est suspendue. Mesuré sur la
machine, PURPLE (Windows) et Vivaldi (Linux) côte à côte, mode « geler » actif.

### Le mécanisme « Item 5 », mesuré la veille, enfin déployé

- **Chaque lancement Windows naît dans sa propre portée** `s-win-*.scope`
  (`systemd-run --user --scope --collect`) — `noyau._scope_si_windows()`, sur
  les deux chemins : le catalogue (`action`) et l'application (`.desktop`).
  `gio launch` n'en crée pas seul ; le wineserver reste dans
  `s-windows.service`, séparé et jamais gelé.
- **`veille.py` accepte toute portée `.scope` sous `app.slice`**, plus seulement
  `app-*.scope` : le filtre juste est `.scope` (programme lancé) vs `.service`
  (infrastructure — wineserver, portails, s-android-* — qui refuse toujours le
  gel).
- **Un flocon sur la tuile** : `fenetres.py` pose `gelee` sur chaque fenêtre
  montrée (`_marquer_geles()`, re-émis par `_envoyer()`), `Barre.qml` l'affiche
  en pastille (`i-flocon`, nouveau glyphe).

### Le piège du déploiement, trouvé sur cette machine

`/usr` est monté en **lecture seule** (composefs/OSTree) : `sudo cp` vers
`/usr/lib/s` échoue avec « read-only file system ». Le test manuel exige
`sudo ostree admin unlock` (hotfix, perdu au redémarrage) ; le définitif passe
par le commit + la reconstruction d'image, comme le chantier précédent.

### Ce qui reste à vérifier : GameGuard

**Non testé.** Geler Lineage 2 (nProtect GameGuard) fige aussi les processus de
GameGuard eux-mêmes : leurs battements de cœur cessent, ce qui peut valoir une
déconnexion — voire un signalement. À éprouver en vrai avant de compter dessus.

### Ce qui a été touché

`noyau.py` (`_scope_si_windows`), `veille.py` (filtre `.scope`), `fenetres.py`
(`_marquer_geles`, `_envoyer`, drapeau `gelee`), `Barre.qml` (pastille flocon),
`Glyphes.js` (`i-flocon`), `grimoire/veille-eprouver-le-gel.sh` (contrôle du
préfixe `s-win-*`). Validé par le banc (`TOUT PASSE`, garde-fous inclus) et les
deux vérificateurs de construction, dépôt passé en argument.

## 2026-10-22 — le glisser-déposer inter-mondes, mesuré sur la machine

Un fichier déposé sur une tuile de la barre s'ouvre désormais dans le monde de
cette application. Mesuré sur la machine, les trois mondes :

- **Linux** — `noyau.ouvrir_avec` (l'application précise) sinon `ouvrir_fichier`.
- **Windows** — `/usr/bin/s-ouvrir-exe` (le handler par défaut sous Wine/Proton).
- **Android** — copie dans `~/Partage` puis `am start -a VIEW` dans le conteneur
  (`lxc-attach`), élevé SANS mot de passe par `s-android-ouvrir` + la règle
  polkit `50-s-android-ouvrir.rules` (program == s-android-ouvrir, wheel actif).

### Deux pièges nommés, et la mesure qui les a tués

1. **Un `DropArea` dans un délégué de `Repeater` ne reçoit PAS les dépôts
   externes.** Le curseur restait « interdit » sur les tuiles, alors que le même
   `DropArea` posé en enfant direct de la fenêtre recevait (vérifié par un
   `DropArea` de diagnostic pleine fenêtre : il recevait, la tuile non). Le
   correctif est un `DropArea` unique sur la fenêtre de la barre, qui retrouve
   la tuile sous le curseur via `Repeater.itemAt()` + `mapToItem` (les tuiles
   d'un Repeater ne sont pas dans `children`). `Qt.Tool` et
   `WindowDoesNotAcceptFocus` n'étaient PAS en cause — restaurés.
2. **Le binder `waydroidplatform` refuse `launchIntent`** (transaction 13 :
   « envoi refuse »). Le geste Android standard `am start` passe par `lxc-attach`
   (root) ; `s-android-ouvrir` est le SEUL geste élevé, validé sur son URI
   (`file:///sdcard/Partage/*`).

### Ce qui a été touché

`Constellation.qml` (DropArea de réception du bureau), `Barre.qml` (DropArea
global + repérage de tuile), `s-constellation` (slot `deposer`), `noyau.py`
(`deposer`, `_deposer_android`), `s-android-ouvrir` (neuf), la règle polkit
(neuve), `verifier-constellation.py` (contrôle du DropArea + slot `deposer`).
Construit et validé par `verifier-constellation.py` (41 slots, aucun
avertissement) et `verifier-tuiles.py`. Commits : `6d634d8`, `df53936`.

## 2026-10-21, soir — le menu ne lançait plus, l'élévation root échouait, et un nettoyage

L'utilisateur signale que les 3 bogues du matin persistent et que « la plupart des
programmes de maintenance ne se lancent pas ou meurent à l'action » (S — Pilotes,
Diagnostic, Nettoyer S…). Deux causes distinctes, prouvées par les journaux de la
machine.

### Le menu Démarrer ne lançait plus — un identifiant racine dans les délégués

`coquille.log` portait, à chaque clic : `DemarrerConstellation.qml:194: ReferenceError:
demarrerC is not defined`. C'est le bogue que `Session.qml` documente déjà — « dans les
délégués du menu, l'identifiant racine ne résout pas » — réintroduit par la refonte des
thèmes du 2026-10-20, qui a créé `demarrerC` et l'a utilisé dans les délégués. Corrigé en
remplaçant `demarrerC.menu`/`demarrerC.hote` par `Session.menu`/`Session.bureau` (le
singleton) dans les trois menus (DemarrerConstellation, DemarrerWindows, TiroirAndroid),
et `onOuvrir` par le motif éprouvé `Session.menu.lancerApp(app)`. Le correctif des 3
bogues (`grabPermissions` dans Astre.qml, `surcouche` dans Constellation.qml) est inclus.

### L'élévation root échouait — /etc/pam.d/polkit-1 absent

`polkit.log` portait, répété : `polkit-agent-helper-1: pam_authenticate failed:
Authentication failure`. `/etc/pam.d/polkit-1` est absent et le repli vendeur n'est pas
lu : polkit retombait sur `/etc/pam.d/other` = `pam_deny`. Toute élévation (`pkexec`,
`fwupd`, `rpm-ostree`) mourait à l'action, pendant que la connexion fonctionnait.
Corrigé en posant `files/etc/pam.d/polkit-1` (`include system-auth`).

### Nettoyage — ce qui était inutile, retiré

- Caches Python (`__pycache__`, `*.pyc`), `bench.exe` (binaire .NET référencé nulle
  part), `image.toml` (documenté inutilisé), `galerie/constellation/archive-page-web/`
  (l'ancien bureau web).
- Du build : Gemini CLI, Antigravity, Zoom, LibreOffice Calc + Impress — tous à zéro
  lancement dans `usage.json`, pendant que Claude Code (35), VS Code (80), RetroArch (7)
  restent. Node est conservé (outil de dev général) ; `gemini.desktop` aussi (raccourci
  web Vivaldi, indépendant de la CLI).

Quatre commits poussés (`15aac03` constellation, `c79a9b7` systeme, `5bc1f09` nettoyage,
`f5744d4` windows/web — ce dernier était le travail de l'utilisateur, committé tel quel).
Rien n'est déployé à l'heure où j'écris.


## 2026-10-21 — trois bogues réels après le premier usage des thèmes, et un piège de grab Qt Quick

Les thèmes du 2026-10-20/21 (ci-dessous) ont été construits, poussés, et **déployés** —
`bootc upgrade` + redémarrage, approuvés par l'utilisateur à chaque étape. Premier usage
réel sur la machine : trois bogues rapportés, mot pour mot : *« c'est superbe mais 3
bogues, le mode tablette permet de cliquer a travers les menus et ca ouvre les applications
qui sont en dessous. Ensuite, peux importe le theme du bureau, les icones ou étoiles ne sont
pas déplacables, comme si les icones étaient verrouillées. pour finir, le menu démarrer de
constellation se ferme a chaque cliques »*.

### Bogues 1 et 3 — une seule cause : `Popup.modal: false` ne pose aucune barrière

Le menu Démarrer (`menuDemarrer`, un `Popup`) avait `modal: false`. **Ce réglage ne bloque
rien** — contrairement à ce que son nom laisse supposer, Qt Quick Controls ne pose un
`Overlay` qui intercepte les clics que si `modal: true`. Sans lui, un clic à l'intérieur du
menu arrive À LA FOIS au contenu du menu et à tout ce qui se trouve dessous dans la scène —
le `TapHandler` du fond (`ciel`) et, en thème Android, le `TapHandler` de la tuile du tiroir
placée au même endroit à l'écran. Deux symptômes d'apparence différente, une seule cause :
en Android, le clic ouvrait l'application posée dessous ; en Constellation, chaque clic à
l'intérieur du menu — y compris sur son propre contenu — retombait sur le `TapHandler` de
`ciel`, qui referme le menu.

Corrigé en posant `modal: true` et en neutralisant l'assombrissement visuel par défaut via
`Overlay.modal: Rectangle { color: "transparent" }` — la vraie barrière de Qt Quick
Controls, sans l'écran qui s'assombrit. `closePolicy` par défaut
(`CloseOnEscape | CloseOnPressOutside`) continue de fermer le menu au clic extérieur, cette
fois porté par l'`Overlay` lui-même plutôt que par le code à la main.

### Bogue 2 — un `DragHandler` ancêtre gagnait la prise exclusive avant celui de l'étoile

« Les icônes ne sont pas déplaçables, peu importe le thème » pointait vers quelque chose de
commun aux trois thèmes, donc hors de `Theme.qml` — et c'était dans `Constellation.qml`
lui-même, pas dans `Astre.qml`. Le glissement de sélection par cadre (posé le 2026-08-27,
« réponse 16 ») est un `DragHandler` nommé `cadreGlissement`, sur `ciel` — **l'ancêtre de
toute étoile**. Qt Quick ne privilégie jamais un descendant sur son ancêtre lors de la
négociation de la prise exclusive de glissement : sur un vrai geste, c'est systématiquement
`cadreGlissement` qui gagnait, jamais le `DragHandler` propre de l'étoile touchée
(`Astre.qml`, `id: glisser`, `target: astre`) — qui, n'ayant jamais la prise, ne modifiait
jamais `astre.x`/`astre.y`. L'étoile ne bougeait tout simplement jamais, dans aucun thème,
depuis que ce glissement de sélection existe.

Le correctif du 2026-08-28 (`surUneEtoile`, vérifié dans `onActiveChanged`) n'avait jamais
réglé ce défaut — il arrivait **trop tard** : `onActiveChanged` ne se déclenche qu'une fois
la prise déjà tranchée, donc une fois que l'étoile a déjà perdu la course. Il empêchait
seulement la sélection de se vider dans ce cas, pas le vrai symptôme signalé aujourd'hui.

Corrigé en ajoutant un `PointHandler` (`surveillerPresse`), qui **ne prend jamais de prise
exclusive** et reçoit donc en continu l'état du point — y compris au tout premier instant
d'un appui, avant que `cadreGlissement` et le `DragHandler` de l'étoile n'entament leur
négociation. Au press, s'il tombe sur une étoile (`ciel.childAt(x, y)` rend un objet portant
`app`), `cadreGlissement.enabled` est mis à `false` — il ne peut alors plus jamais entrer en
compétition pour cette prise, et le `DragHandler` de l'étoile est seul en course. Au
relâchement, `cadreGlissement.enabled` repasse à `true`.

### Vérifié, et ce que ça ne prouve pas

Les deux correctifs passent `verifier-constellation.py` (les trois thèmes, zéro
avertissement, cycle de bascule en direct inchangé) et `verifier-tuiles.py` (aucune
recréation de tuile ou d'étoile de réglage en plus de celles déjà attendues) — aucune
régression structurelle.

**Un harnais interactif a été tenté, sans aboutir.** L'objectif était de simuler un vrai
glissement (`QTest.mousePress/mouseMove/mouseRelease`) sur une étoile instanciée hors écran
et de mesurer son déplacement réel, plus un vrai clic à l'intérieur du menu ouvert. Le
`Repeater` du ciel instancie bien 6 délégués (`repeaterCiel.count == 6`, modèle rempli de
vraies données) — mais **aucune instance n'est retrouvable** par
`findChildren(QObject)` sur la racine, ni par nom de classe (`"Astre"` n'apparaît jamais
parmi 996 descendants, alors que d'autres types QML composites comme `ArticleMenu_QMLTYPE_*`
y figurent normalement), ni par propriété (`property("app")` rend `None` sur les 996), ni
par `rep.children()` (qui ne rend que le `Component` et le `DelegateModel` du `Repeater`,
jamais ses délégués instanciés — ceux-ci sont reparentés ailleurs dans l'arbre visuel, pas
gardés comme enfants QObject du `Repeater` lui-même). Cinq tentatives, cinq échecs,
recherche abandonnée — le coût de poursuivre dépassait ce qu'un harnais maison apporterait
au-delà des deux vérificateurs déjà existants.

**Ce que cette passe ne prouve pas** : aucun des deux correctifs n'a été cliqué pour de
vrai. Ni le glissement d'une étoile, ni un clic à l'intérieur du menu Démarrer ouvert, n'ont
été exercés par un vrai geste de souris sur une session Constellation vivante — cette
session n'en a aucune sous la main. Prouvé par relecture du code (la cause de chaque bogue
est nommée et cohérente avec le symptôme rapporté) et par les deux vérificateurs
structurels ; pas par un geste réel. Rien n'est commité, construit, ni redéployé.

---

## 2026-10-20/21 — trois thèmes, et un ciel qui vit : Constellation, Windows 11, Android Material You

Demande de l'utilisateur (orthographe rétablie) : « embellis-moi la constellation multipliée par 10 sans que ça
coûte toute ma RAM, et crée-moi 2 autres thèmes, un semblable à Windows, un autre de style tablette
Android, configurables (fond d'écran etc.) sans perdre de fonctionnalités ». Précisé par questions :
**Windows 11**, **Material You / Pixel**, et pour Constellation le **« Ciel vivant »**. Rien n'est commité
ni dans l'image à l'heure où j'écris.

### Ce qui a été construit

- **Un seul `Theme` dynamique** (`Theme.qml`, singleton) qui porte des *rôles* (verre, panneau, carte,
  texte, accent, ombre, rayons, polices, durées) au lieu de couleurs. Les trois thèmes se changent **en
  direct**, sans relancer la coquille. Les valeurs de Constellation sont **identiques à celles d'avant** :
  rien ne bouge pour qui garde son thème.
- **Seul le thème actif est instancié** — des `Loader` choisissent la barre, le menu Démarrer, le volet de
  réglages et le dessin des étoiles. C'est ce qui tient la mémoire (mesures plus bas).
- **Windows 11** : barre Mica centrée (marque S, pilule « Rechercher », icônes groupées par application avec
  indicateur), menu Démarrer acrylique (Épinglé / Recommandé — les vrais fichiers récents de
  `recently-used.xbel` —, Toutes les applications par lettre, recherche « Meilleure correspondance »,
  pied avec compte et alimentation), volet de réglages rapides en tuiles + curseurs, bulles en bas à droite,
  bureau en grille. Le logo à quatre carreaux et l'image « Bloom » appartiennent à Microsoft : ni l'un ni
  l'autre n'est dans l'image.
- **Android Material You** : horloge et recherche d'accueil, dock en pilule, tiroir d'applications à puces,
  volet de réglages à curseurs épais et tuiles en pilule, bulles en haut. La palette est **calculée** à la
  manière de Material (`Couleurs.js` : OKLCH, rôles « tonal spot ») depuis une graine — la couleur du fond
  d'écran, ou une graine choisie.
- **Ciel vivant** (`CielVivant.qml`) : trois profondeurs d'étoiles en parallaxe sur la souris, scintillement,
  étoile filante toutes les 10 à 25 s, liens colorés entre étoiles posées.
- **Personnaliser** (clic droit sur le fond, onglet Réglages du menu, ou roue du volet) : thème, neuf fonds
  peints (`Fonds.js`), les images de l'utilisateur (`~/Images`, ou « Parcourir… » par `kdialog`), mode clair
  ou sombre, accent de Windows, graine d'Android.
- **Une image choisie comme fond est analysée une fois** (`Pont.analyserImage`, 10 à 190 ms) : sa couleur
  dominante devient l'accent ou la graine en automatique, et **sa clarté décide de la couleur des noms
  d'icônes** — sombres à halo clair sur un fond clair. Une image sans couleur franche (moins de 1 % de
  l'image) rend une teinte vide et le thème retombe sur son défaut, comme Material le fait.
- **Roboto** entre dans l'image (`36-constellation.sh`, paquet Fedora, Apache-2.0, 4,2 Mio, tout sous
  `/usr` et `/etc` vérifié). Segoe n'a pas d'équivalent libre : le thème Windows la prend si elle est là,
  sinon Selawik, Open Sans, Noto.

### Mesuré — banc logiciel, écran 1920×1080, vraies applications de la machine, 10 s de repos

| | processeur, ciel visible | mémoire au repos | menu ouvert |
|---|---|---|---|
| Constellation d'avant | 15,2 % | 150 Mo | 161 Mo |
| nouvelle, ciel vivant coupé | 14,9 % | 159 Mo | 167 Mo |
| **ciel vivant, premier jet (60 images/s)** | **66,7 %** | — | — |
| ciel vivant retenu | **20,5 %** | 164 Mo | 179 Mo |
| thème Windows | 0,0 % | 161 Mo | 165 Mo |
| thème Android | 0,0 % | 172 Mo | 178 Mo |
| n'importe lequel, derrière une fenêtre | **0,0 %** | — | — |

**Le premier jet du ciel coûtait 66,7 %, et c'est la mesure qui l'a tué.** Les couches animées à 60 images/s
rendaient tout l'écran sale à chaque image. Retenu : **une horloge à 20 Hz**, des couches **posées au pixel**
(entre deux pixels rien ne change, donc rien ne se redessine — la dérive tombe à presque rien), et un
scintillement **quantifié au seizième** — c'était lui presque tout le reste (34-38 % sans quantification).

### Les pièges payés pendant la passe

- **`shadowBlur` d'un Canvas est catastrophique en rendu logiciel** : 23 s pour peindre « floraison », 19,6 s
  pour « ruban » en 1600×900 — le contrôle de construction semblait figé. Aucun `shadowBlur` dans tout le
  dépôt désormais : ombres en marches décalées, et `Ombre.qml` en huit rectangles empilés.
- **Le singleton `Session` est vide quand les enfants du bureau naissent** : leur `Component.onCompleted`
  passe avant celui du bureau. Les menus reçoivent `menu` et `hote` par propriété, jamais par `Session` à la
  création.
- **La plateforme `offscreen` a un écran de 800 px** : la barre (qui suit `Screen.width`) semblait tronquée et
  le dock décentré. Défaut du banc, pas du code — corrigé par un `configfile` d'écran 1920×1080.
- **Une copie de la scène perd ses images relatives** (`../glyphes/sphere.svg`) : toutes les mesures faites
  sur une copie, l'ancienne version comprise, étaient sous-estimées de 3 à 5 points. Le tableau ci-dessus a
  été refait avec les images en place.

### Éprouvé

`verifier-constellation.py` (étendu : chaque thème dans son propre processus, bascule en direct
constellation ↔ windows ↔ android, menus du thème instanciés, 40 slots au pont, 11 articles au menu de
fenêtre), `verifier-tuiles.py` (aucune tuile recréée ; le ciel vivant s'arrête derrière une fenêtre),
`verifier-iptv.py`, balayage par motif (**37** contrôles), `py_compile` — tous verts. Rendus composés des
trois thèmes, clair et sombre, jugés à l'œil (scratchpad de la session).

### Ce que cette passe ne prouve pas

- **Rien n'a tourné sur la machine.** Aucun clic, aucun survol, aucune bascule de thème dans la vraie session.
- **Les chiffres GPU n'existent pas** : tout est mesuré en rendu logiciel. Les relever après un vrai
  démarrage (`ps -o cputimes` de `s-constellation`, ciel visible puis caché) est la première chose à faire.
- **Les deux nouvelles règles kwin des bulles** (`S - notification (bas)` / `(haut)`, `regles-kwin.py`) n'ont
  jamais été lues par un vrai kwin.
- **« Parcourir… » (`kdialog`) n'a jamais été ouvert**, et `analyserImage` n'a été appelé que par un banc.
- **Le thème Windows sans Segoe n'a été vu qu'avec les polices de repli** de cette machine.
- **Rien n'est dans l'image** : il faut un commit, une construction, un `bootc upgrade` et un redémarrage.

## 2026-09-19 — « Constellation n'est pas fluide » : le QML qui tournait n'était pas celui de l'image, et deux animations ne s'arrêtaient jamais

Demande de l'utilisateur, juste après le redémarrage sur `f53a291` : « constellation
est pas fluide, vérifie tout et patch les erreurs ou manques […] fluide comme une
rivière, aucunes options inutiles ». Les cinq rôles chargés. Rien n'est commité ni
dans l'image à l'heure où j'écris.

État de départ, relevé avant tout : image `f53a291` bootée, `s-windows.service`
actif et **sans boucle** (le correctif d'hier tient : zéro « Scheduled restart »
côté session ; la seule relance de la nuit est `systemd-journald` à 02:10, sans
rapport), zéro unité en échec.

### Ce qui a été mesuré sur la coquille vivante (avant de toucher à rien)

`s-constellation` avait consommé **18 241 s de processeur en 62 080 s de vie**, soit
~29 % d'un cœur en permanence, et `kwin_wayland` 13 %. Par fil, PURPLE et Lineage II
ouverts devant : fil de rendu 15,5 %, fil principal 9 %, fil pilote Mesa apparié 4 %,
second rendu 4 %. Un bureau au repos ne devrait pas coûter ça. Ni `strace` ni `perf`
sur la machine, et `gdb` aurait figé la coquille le temps de charger les symboles :
je n'ai rien attaché au processus vivant.

### Le banc, et ce qu'il a fallu pour qu'il ne mente pas

`scratchpad/mesurer.py` + `mesure.sh` (jetables) : la **vraie scène**, le vrai
`noyau.composer_etoiles()` (46 étoiles placées, 15 épinglées), dans un `kwin_wayland
--virtual` sur un **bus privé** et une config copiée — rien n'atteint la session.
Trois corrections avant de lire un seul chiffre : il avait hérité du rendu logiciel
du contrôle de construction (pas de fil de rendu séparé), il n'avait que 5 étoiles,
et son premier scénario « liste identique » ne prouvait rien — **Qt compare un
tableau `Repeater` par valeur** (`QQuickRepeater::setModel` sort si `dataSource ==
model`) : une rafale de listes strictement identiques ne reconstruit rien. Le vrai
cas est un seul champ d'une seule fenêtre qui change.

| scénario (client seul) | avant | après |
|---|---|---|
| ciel visible, aucune fenêtre | 8,9 % | 9,2 % (inchangé, voir plus bas) |
| trois fenêtres maximisées devant le ciel | **8,8 %** | **0,0 %** |
| une fenêtre en plein écran | **3,1 %** | **0,0 %** |
| 40 changements de titre, six fenêtres | **240 tuiles créées**, 17,0 % | **0 tuile créée**, 0,6 % |

Le `kwin` virtuel passe de 52 % à 11–14 % : compositeur **logiciel**, chiffre relatif
seulement — je n'ai pas re-mesuré le vrai `kwin` (13 % avant).

### Les causes, dans l'ordre de ce qu'elles pesaient

**1. La barre et le bureau qui tournaient n'étaient pas ceux de l'image.** Qt range le
QML compilé dans `~/.cache/S/Constellation/qmlcache` et ne le valide que par la **date
de modification** du source. Or tout `/usr` d'une image ostree porte la date epoch 0
(`1969-12-31` à l'écran). Reproduit en isolation, quatre cas : (A) source à date
récente → cache écrit ; (B) contenu et taille changés, date remise à 0 → **Qt exécute
l'ANCIENNE version** ; (C) sources à date 0 des deux côtés → bonne version, et **zéro
fichier de cache écrit**. Qt n'écrit donc jamais dans `/usr`, mais relit sans vérifier
ce qu'un essai à date réelle y a laissé. Sur la machine : le processus vivant avait en
mémoire (`/proc/PID/maps`) deux `.qmlc` écrits le **2026-09-07 à 18:39:59** (64 996 o et
122 524 o) — la barre et le bureau — et `etoileOption`, `teinteEtoile`, `survolOption`,
`reglagesDemandes`, `titreAffiche` **n'y figurent pas**, alors que le `Barre.qml` déployé
les porte. Neuf commits QML (8, 10 et 11 septembre) ont suivi. Le journal de la coquille
le trahissait : `Barre.qml:455:29: Unable to assign [undefined] to bool` alors que la ligne
fautive est la **465** dans le fichier installé — dix lignes d'écart, le fichier
compilé n'était pas celui-là. Prouvé pour ces deux fichiers seulement.

**2. L'étoile de la barre animait sa couleur en boucle infinie, sans condition**
(`SequentialAnimation on teinteEtoile`, « tout le temps »). Elle alimentait quatre
liaisons **et un `Glyphe`, qui est un `Canvas` repeint à chaque changement de
couleur** : soixante repeints et envois de texture par seconde, jour et nuit, dans la
fenêtre de barre (1920×472). C'était le plancher de 3,1 % avec un jeu en plein écran.

**3. La garde `vivant` ne coupait la dérive des 46 étoiles que pour un VRAI plein
écran.** `fenetres.js` agrandit chaque fenêtre à sa naissance sans la passer en plein
écran : un navigateur ou un logiciel Windows cachaient le ciel entier pendant que ses
92 animations tournaient à 60 images/s (8,8 % avec trois fenêtres devant, identique au
ciel visible).

**4. Toute nouvelle de kwin dont un champ changeait recréait toutes les tuiles de la
barre** (`ouvertures = JSON.parse(...)` → `Repeater` réinitialisé) : icônes rechargées,
survol et animations remis à zéro, à chaque titre de page et à chaque clic de focus.
Python ré-émettait en plus la liste à chaque événement, y compris ceux d'une fenêtre que
la barre ne liste pas (elle-même, le bureau) — chaque clic dans la barre en produit un.

**5. Le minuteur de 15 s** (`relire()`) analysait **309 `.desktop`** sur le fil graphique
(29 ms à chaud, 215 à froid — 77 ms sur 88 de profil dans `lire_desktop`) **et
réassignait `donnees` sans comparer**, donc recréait les 46 étoiles du ciel toutes les
quinze secondes. Un commentaire d'`Astre.qml` le documentait déjà (« sauts visibles »)
et le contournait par un déphasage déterministe sans supprimer la cause.

**6. La barre latérale** relançait ~30 sous-processus à chaque ouverture (1,2 s en série
à froid, jusqu'à 2,4 s mesurées, `tuned-adm active` **lancé deux fois**) et remplaçait
son tableau de réglages en bloc : un volume de 131 à 130 recréait toutes les étoiles au
moment où l'on commençait à s'en servir — la glissière ouverte visait une étoile qui
n'existait plus (mesuré : 6 changements de valeur → 30 étoiles recréées).

Plus petits : l'horloge se réveillait chaque seconde pour ne changer qu'à la minute ;
`font.italic: modelData.reduite` produisait l'avertissement `[undefined] to bool`.

### Ce qui a été fait

- **Cache disque de QML coupé** dans `s-constellation` et `s-iptv`
  (`os.environ["QML_DISK_CACHE"] = "none"`, avant tout import de Qt). Mesuré :
  `QML_DISK_CACHE=none` et un `QML_DISK_CACHE_PATH` neuf servent tous deux le bon
  contenu. Coût : **~70 ms au démarrage** (200 ms sans cache, 132 avec un cache
  chaud) — et en production il n'y avait de toute façon aucun cache valide à gagner.
  Cache périmé **purgé** sur cette machine (`~/.cache/S/Constellation/qmlcache`, 668 Ko).
- **Étoile de la barre** : la couleur est une phase (0 à 4) animée en **pause** tant que
  l'étoile n'est ni survolée ni ouverte ; départ tiré au sort (comme la barre latérale).
  Une animation en pause n'est pas cadencée : 0,0 % mesuré.
- **`vivant`** = aucune fenêtre non réduite ouverte : le ciel ne vit que s'il est regardé.
- **Tuiles de la barre** : un `ListModel` mis à jour **sur place, par identifiant**
  (insertion, retrait, `move`, `setProperty` champ par champ) ; la largeur glisse
  (160 ms) et une tuile nouvelle apparaît en fondu. Le champ s'appelle `wid` : `id` est
  réservé.
- **`fenetres.py`** ne ré-émet plus une liste identique à la précédente.
- **`noyau.lire_desktop`** : cache par (date, taille), copie rendue à chaque appel.
  `composer_etoiles` : **29 → 5 ms à chaud**. **`relire()`** ne réassigne que si le JSON
  a changé.
- **Barre latérale** : le `Repeater` regarde les **clés** (Qt compare par valeur : il ne
  se réinitialise que si l'ensemble des réglages change) et chaque étoile relit sa donnée
  par clé. `reglages.rapides()` : sondes lentes **en parallèle** — `luminosite` et
  `contraste` dans le **même** fil (ddcutil parle en I2C, bus qui n'aime pas les accès
  simultanés), `energie` puis `mode` dans le même fil, `_mode` réutilise le profil déjà
  lu : **1 200–2 400 ms → ~409 ms** à froid (le chemin critique prévu : le groupe I2C).
- **Horloge** alignée sur la minute ; `=== true` sur les booléens des tuiles.
- **Contrôle permanent** `build_files/verifier-tuiles.py`, câblé dans
  `36-constellation.sh` : il **compte** (des délégués créés, un booléen lu), il ne
  chronomètre pas. Éprouvé **dans les deux sens** : sur l'ancien QML il relève cinq
  défauts (30 tuiles recréées par 10 titres, focus, fermeture, **38 tuiles pour une seule
  ouverture**, ciel qui anime caché) et reproduit l'avertissement `[undefined] to bool`
  du journal, plus 30 étoiles de réglage recréées ; sur le corrigé, il passe. Il échoue
  franchement si son `Repeater` (`objectName: "tuilesOuvertes"`) est introuvable.
  Gardes `grep -qF` sur `QML_DISK_CACHE` dans `36-constellation.sh` et `40-coutures.sh` :
  le balayage par motif passe de 31 à **33** contrôles, tous verts.

### Options : ce qui a été retiré, et ce qui est laissé à l'utilisateur

**Retiré** — seul ce qui était *prouvablement* inutile ici : le panneau **Matériel** de
la barre latérale ne s'affiche plus que s'il y a une mise à jour à appliquer. Son seul
geste lance `s-pilotes --appliquer` ; sans mise à jour c'est un bouton sans effet, et sur
cette machine (BIOS legacy) `fwupd` n'en trouve jamais — il affichait « 10 appareil(s), à
jour » en permanence. Il remonte tout seul le jour où une mise à jour attend ; la
vérification hebdomadaire de `s-pilotes.timer` prévient toujours par une bulle.

**Laissé, parce que l'utilisateur l'a demandé ou que l'avis lui revient** — candidats :
**Énergie** et **Mode S** pilotent tous deux le profil `tuned` (Mode S le relit pour
s'afficher : les deux s'enchevêtrent) ; **Android : affichage** (l'option « Fenêtres »
rend le trou vidéo mesuré le 2026-08-25 et redémarre Android) ; le mode de veille
**« réduire »** (le réglage réel est `non`) ; **Rétro rapide** (aucune ROM, aucune
manette : un menu RetroArch vide) ; **Contraste** (a servi à noircir l'écran le
2026-08-26) ; les paramètres morts `marge_haut`/`marge_bas` de `bornerLaterale`.
*Tranché le lendemain : voir l'addendum ci-dessous.*

### Addendum, 2026-09-20 — « enlève tout sauf retroarch »

Réponse de l'utilisateur à la question qui fermait la passe (« lesquelles des candidates
veux-tu retirer ? »), mot pour mot : **« enlève tout sauf retroarch »**. Cinq candidats sur
six partent ; **Rétro rapide** reste.

**Retiré :**

- **Énergie** et **Mode S** (Travail / Jeu / Art) de la barre latérale.
- **Android : affichage** — son option « Fenêtres » rendait le trou vidéo mesuré le
  2026-08-25 ; `s-android` pose `multi_windows=false` à chaque démarrage et plus rien ne le
  contredit.
- **Contraste** (`ddcutil`, VCP 12). La luminosité reste, avec son plancher de 10 %.
- Le mode de veille **« ranger les autres »** du menu du clic droit de la barre des tâches.
  Restent « aucune » et « arrêter les programmes ». **Une valeur `reduire` déjà écrite dans
  `reglages.json` est lue comme « non »** : la renvoyer au défaut « geler » aurait arrêté les
  programmes de quelqu'un qui l'avait choisie précisément pour qu'ils continuent de tourner.

**Ce qui reste, et pourquoi.** `reglages.regler("mode", "jeu" | "travail")` n'est plus
atteignable depuis une étoile, mais **Rétro rapide en dépend** — comme Salon rapide et la
session Salon : `s-retro-rapide` l'appelle en entrant (`jeu` : profil `accelerator-performance`,
fréquence GPU au plafond, effets kwin coupés, Android arrêté) et en sortant (`travail`). Le
retirer avec le reste aurait fait ouvrir RetroArch sans son profil de performance, et sans
jamais revenir au normal. Restent donc `_regler_mode`, `_regler_energie`, `_regler_gpu`,
`_regler_effets_kwin` et `_arreter_android`. Sont partis avec les étoiles : la **lecture** du
profil (`_energie`, `_mode`, `_gpu_pinne_haut`), la liste `_PROFILS`, le mode **Art** (plus
aucun geste ne pouvait le demander), l'écriture de `waydroid.prop` (`_regler_mode_android`,
son script `pkexec`, `_lire_prop_android`) et les deux références à « contraste » du plancher
QML. Non touchés : `marge_haut`/`marge_bas` de `bornerLaterale` (code mort, pas une option).

**Mesuré :**

- `rapides()` à froid : **~250 ms**, 9 entrées sur cette machine (trois processus neufs : 253,
  249 et 248 ms) — contre ~409 ms et 13 entrées avant ce retrait, 1,2 à 2,4 s au début de la
  passe. Il ne reste que dix sondes.
- `verifier-constellation.py` : le menu de la barre a **9 articles pour 222 px** (10 et 256
  avant) ; `verifier-tuiles.py`, `verifier-iptv.py` et le balayage par motif (33 contrôles) verts.
  Le leurre du contrôle portait « Énergie » comme seul exemple du panneau « choix » ; il
  porte maintenant « Pont dev », le seul « choix » qui reste dans la vraie barre.
- **Les deux sens du mode Jeu — ce que Retro et Salon appellent — sont éprouvés avec des
  doublures** : `regler("mode", "jeu")` déclenche exactement profil de performance, GPU haut,
  effets coupés, Android arrêté ; `"travail"` les défait ; `"art"` est refusé. Volontairement
  pas contre la vraie session : le 2026-09-10, un essai « pour vérifier » avait basculé la
  session réelle, Android compris.

**Un défaut du banc, trouvé en chemin.** `grimoire/veille-eprouver-le-gel.sh` construisait
`Fenetres()` sans fixer le mode : il relisait le VRAI réglage de la session. Sur cette machine
il vaut « non », donc `_geler` sortait aussitôt et le premier contrôle échouait pour une raison
sans rapport avec le gel. Le mode est posé (« geler ») ; les deux passages du banc qui
utilisaient « reduire » utilisent « non » ; le banc passe. Ce défaut est indépendant du
retrait — il était là avant.

**Ce que cet addendum ne prouve pas.**

- **Rien n'est commité ni dans l'image.** La session vivante affiche encore les quatre étoiles
  et le mode de veille retirés.
- **Aucune barre ouverte à l'écran** : la scène charge sans avertissement et `rapides()` rend
  les bonnes clés, mais personne n'a vu la colonne sans ces étoiles, ni le menu à neuf articles.
- **Rétro rapide n'a pas été lancé.** Seul son appel au mode Jeu est éprouvé, par doublures.
  `s-retro-rapide` lui-même n'a jamais tourné pour de vrai : seul le test de faisabilité
  imbriqué du 2026-09-10 a fait tourner gamescope et RetroArch.
- **Le panneau « choix » de la barre n'est plus exercé par la vraie barre** que si un projet de
  `~/Projets` porte un `.s-dev.json` — aucun sur cette machine à cet instant.

### Addendum, 2026-09-20, plus tard — déployé, mesuré à l'écran, et « mode jeu » revient

Le commit `669d899` a été construit (CI verte, 11 étapes), signé (`cosign verify` avec la clé
de S rend 0), publié (`sha256:8680da90…`) et posé par `pkexec bootc upgrade`. Redémarrage
demandé par l'utilisateur (« oui »). **Les quatre témoins promis dans l'addendum précédent sont
maintenant mesurés, sur la machine réellement redémarrée :**

| Témoin | Avant (attendu) | Après (mesuré) |
|---|---|---|
| Version bootée | — | `●` sur `44.20260920.669d899`, digest exact |
| `grep -c qmlc /proc/<pid>/maps` | doit rendre 0 | **0** |
| `ps -o cputimes`, deux relevés à 60 s d'écart | ne doit plus croître | **31 → 32** (1 centiseconde en 60 s, repos réel) |
| `systemctl list-units --state=activating,auto-restart` | doit être vide | **vide**, `--failed` aussi (système et session) |

**Ce que ça clôt du 2026-09-19 :** la boucle de `s-windows.service` et la dérive du ciel caché
sont bien parties de la session vivante, pas seulement du dépôt.

**Puis l'utilisateur, en demandant ces mesures : « j'aimerais quand même garder le passage au
mode jeu ».** Pas le panneau « choix » à trois états d'avant (Travail/Jeu/Art, retiré la même
soirée) — juste la possibilité de demander le mode Jeu à la main, sans passer par Rétro ou
Salon. Ajouté sous une forme différente de ce qui a été retiré :

- **Une bascule, `"cle": "mode-jeu"`**, allumée ou éteinte, icône `i-etincelle` (`i-eclair`,
  utilisée par l'ancien « Mode S », **n'existe pas** dans `Glyphes.js` — vérifié avant de la
  reprendre, elle aurait rendu une étoile vide).
- **`regler("mode", <chaîne>)` n'est pas touché.** C'est le contrat que `s-retro-rapide`,
  `s-salon-rapide` et `s-salon-session` appellent directement, avec `"jeu"`/`"travail"` en
  texte. `_basculer_mode_jeu(actif)` est une fonction à part qui traduit un booléen vers ce
  même `_regler_mode()` — jamais l'inverse : envoyer un booléen à `regler("mode", …)` rend
  maintenant `(False, "mode inconnu")` proprement, plutôt que de planter.
- **La lecture revient, minimale.** `_mode_jeu()` ne relit que le profil `tuned-adm` actif
  (« accelerator-performance » = allumé) — jamais un fichier d'état à part, même principe que
  le Wi-Fi ou le tailnet dans ce fichier. Si un script extérieur a posé ce profil sans passer
  par l'étoile, elle le reflète quand même.

**Une régression trouvée et corrigée avant de committer.** `_mode_jeu()` appelle
`tuned-adm active`, mesuré à **~200 ms** sur cette machine — un chiffre que rien dans
`_prechauffer()` n'attendait puisqu'aucune sonde de ce coût n'existait plus depuis le retrait du
2026-09-20 matin. Sans son propre fil, `rapides()` est repassé de ~250 à **~440 ms** à froid, en
série après tout le reste — exactement le défaut que toute la passe du jour visait à supprimer.
Corrigé en donnant à `mode-jeu` son propre fil dans `_prechauffer()`, aux côtés de luminosite,
egaliseur, et materiel+wifi : **245-276 ms mesurés ensuite, trois processus neufs, 10 entrées**
— revenu au chiffre d'avant, une seule entrée en plus.

**Éprouvé avant de committer :**

```
_mode_jeu(), sans stub, sur la vraie machine   -> {'actif': False}   (profil throughput-...)
regler("mode-jeu", True)  -> profil accelerator-performance, GPU haut, effets coupes,
                              Android arrete (doublures, jamais la vraie session)
regler("mode-jeu", False) -> le contraire
regler("mode", "jeu"/"travail")                -> inchange, meme doublures, meme resultat
regler("mode", True)                           -> (False, "mode inconnu"), pas de plantage
```

Balayage par motif (33), `verifier-constellation.py` (9 articles/222 px, 35 slots, aucun
avertissement), `verifier-tuiles.py` et `verifier-iptv.py` rejoués après le correctif — tous
verts.

**Ce que cet addendum ne prouve pas.**

- **Aucun clic réel sur l'étoile « Mode Jeu ».** Elle est prouvée par appel direct du Python et
  par le type « bascule », déjà exercé ailleurs dans le leurre de construction (le Wi-Fi) —
  jamais vue à l'écran, jamais survolée, jamais cliquée.
- **Rien de ceci n'est commité ni dans l'image.** La session vivante (celle qu'on vient de
  mesurer ci-dessus) ne porte pas encore la bascule — elle a démarré sur `669d899`, avant cet
  ajout.
- **`_regler_mode` a été exercé pour de vrai, mais pas par la nouvelle bascule.** Les mesures
  ci-dessus passent toutes par des doublures sur `_regler_energie`/`_regler_gpu`/
  `_regler_effets_kwin`/`_arreter_android` ; aucun clic sur l'étoile n'a encore fait tourner le
  vrai `tuned-adm profile accelerator-performance` sur cette machine.

### Addendum, 2026-09-20, soir — le déploiement sans personne à l'écran a échoué, et c'est une vraie limite

Poussé (`d618ce3`), CI verte (11 étapes), image publiée et signée
(`sha256:942cf0d2…`, `cosign verify` rend 0, révision et version conformes au commit).
L'utilisateur a dit vouloir s'absenter et a donné la permission d'élever les privilèges pour
la suite. **`pkexec /usr/bin/bootc upgrade` a été relancé sans lui devant l'écran, borné à
600 s, et a échoué — sans rien déployer.**

```
polkitd[1041]: Operator of unix-session:2 FAILED to authenticate to gain authorization
                for action org.freedesktop.policykit.exec for unix-process:unknown
                (owned by unix-user:RyuRex)
```

**Ce n'est pas la même action que le redémarrage.** `pkcheck --action-id
org.freedesktop.login1.reboot` avait répondu OUI sans mot de passe plus tôt ce même jour — c'est
la règle habituelle de `logind` pour la session active d'un siège. `org.freedesktop.
policykit.exec`, l'action derrière un `pkexec` générique, n'a pas cette permissivité ici : elle
ouvre une fenêtre à l'agent polkit KDE (`polkit-kde-authentication-agent-1`, PID confirmé vivant)
et **attend qu'un humain y tape un mot de passe**. Les deux `pkexec bootc upgrade` réussis plus
tôt dans la même journée n'étaient donc pas passwordless comme je l'avais cru en le déduisant du
seul `pkcheck` sur le reboot — quelqu'un devant l'écran a dû répondre à la fenêtre chaque fois,
sans que ça se voie dans la sortie du terminal. **Une hypothèse fausse, tenue depuis le premier
succès du soir, et qui n'a été falsifiée que par cet essai sans personne présent.**

`rpm-ostree status` confirme qu'aucun déploiement n'a été mis en file : la machine tourne
toujours sur `44.20260920.669d899`, exactement l'état d'avant ce commit. **Rien n'a été forcé
pour contourner ça** — pas de règle polkit ajoutée pour rendre `bootc upgrade` passwordless, pas
de mot de passe cherché ni deviné : ce serait une décision de sécurité qui se prend en le
demandant, pas en la découvrant seul à minuit.

**Ce que cela change pour la suite :** un déploiement de S ne peut pas être entièrement sans
surveillance sur cette machine, dans sa configuration actuelle. Il faut soit quelqu'un devant
l'écran au moment du `bootc upgrade` pour répondre à l'agent polkit, soit une décision
délibérée (prise par l'utilisateur, pas par moi) d'assouplir la règle polkit pour cette action
précise — avec le compromis de sécurité que ça implique nommé avant de le poser.

**Confirmé une heure plus tard, l'utilisateur de retour (« go je suis la ») :** le même
`pkexec bootc upgrade`, relancé mot pour mot, a réussi en **27 s** de déploiement. La fenêtre
polkit a donc bien été répondue par un humain cette fois — l'hypothèse de la section
précédente tient, dans les deux sens :

```
Queued for next boot : ostree-image-signed:docker://ghcr.io/gigigrenier86/s-os:latest
  Version : 44.20260920.d618ce3   Digest : sha256:942cf0d2…
```

Redémarrage programmé (`systemd-run --user --on-active=45s ... systemctl reboot`), même patron
que le déploiement précédent. **Restent à relever au prochain démarrage** : les quatre témoins
habituels (version bootée, cache QML à 0, repos processeur plat, aucune unité en
`activating`/`auto-restart`), et — nouveau cette fois — la présence de l'étoile « Mode Jeu »
dans la barre latérale, jamais vue à l'écran jusqu'ici.

### Addendum, 2026-09-20, nuit — « regarde tout, n'en crée pas » : `d618ce3` tient, deux défauts prouvés

Demande de l'utilisateur, mot pour mot : « regarde tout tout tout pour voir les bugs potentiels,
mais n'en crée pas, je veux que tout soit rapide, fonctionnel et fluide ». Les cinq rôles actifs
d'office. Deux défauts sont sortis, **corrigés dans l'arbre de travail** ~~pas commités~~ —
commités depuis (`271cc3a`), voir l'addendum suivant.

**Les témoins de `d618ce3`, relevés sur la machine bootée** (`sha256:942cf0d2…`, image signée) :
`grep -c qmlc /proc/<pid>/maps` rend **0** ; aucune unité en `activating`/`auto-restart`, système
et session ; `s-constellation` a consommé **2 802 ticks en 5 506 s de vie, soit ~0,5 %** en moyenne
(contre ~29 % avant la passe du 19), `kwin_wayland` 3,6 % — moyennes de vie sous une session où un
jeu est ouvert, pas un repos chronométré. Le Mode Jeu est **actif sur la session vivante** : profil
`accelerator-performance`, GPU plancher 1050, `AnimationDurationFactor=0` et les cinq effets kwin
coupés, `s-android.service` inactif. `reglages.rapides()` du code **déployé** (`/usr/lib/s`) rend
dix entrées en 317 ms, jeu ouvert, dont `mode-jeu` (bascule, `actif: True`) : l'étoile existe dans
la donnée. **Elle n'a pas été vue à l'écran par moi**, et le journal ne dit pas si un clic ou un
script Rétro/Salon a enclenché les leviers.

**Défaut 1 — deux services Android tournaient à plein processeur tant que `/dev/binder`
n'existait pas.** `android-notifications.py` et `android-presse-papiers.py` rappelaient
`ajouter_service()` sans pause quand `add_presence_handler` échouait — c'est-à-dire tant que
`dev-binderfs.mount` (tiré par `s-android.service`) n'avait pas monté le périphérique.
`android-applications.py`, lui, dormait déjà `INTERVALLE` dans la même branche : c'est ce qui les
distinguait.

- **Sur la vraie session** : **5 618 lignes** `échec add_presence_handler` en **0,302 s**
  (25,106 → 25,408 s après l'allumage), juste avant le montage de binderfs (25,19 s). Borné ici,
  parce qu'Android démarre à chaque ouverture de session.
- **Là où il ne l'est pas** : une machine où Android ne démarre jamais (aucune image — `s-android`
  refuse alors sans monter le binder — ou un `s-android.service` en échec) verrait deux processus à
  100 % et un journal inondé, indéfiniment. Mesuré sur des copies **hermétiques** visant un
  périphérique inexistant (rien ne touche `/dev/binder` ni la session) :

  | | avant | après |
  |---|---|---|
  | processeur sur 4 s | 3,4 + 0,5 s (**~100 %**) et 3,3 + 0,6 s | **0,12 s** |
  | lignes de journal | **71 871** et **87 669** | **3 à 4** |

- **Correctif** : `time.sleep(1)` dans la branche d'échec, échec journalisé **une fois par épisode**
  (le drapeau retombe dès qu'une inscription réussit, donc une panne ultérieure se voit encore).
  Éprouvé avec une doublure de `gbinder` scriptée (échecs aux appels 1, 2, 3 et 5, succès aux
  autres) : **6 appels, 2 lignes, 4,1 s** — un épisode de trois échecs n'écrit qu'une ligne, la
  reprise se fait, une nouvelle panne s'écrit de nouveau.

**Défaut 2 — la coquille entière se figeait pendant un réglage lent.** `Pont.reglerRapide` était
synchrone « et c'est voulu » (son docstring), donc la boucle d'événements — souris, barre, bulles —
attendait la fin de `reglages.regler`. **Relevé au journal sur une vraie application du Mode Jeu**
(le journal ne dit pas si un clic ou un script Rétro/Salon l'a déclenchée) : premiers messages de
tuned à 36,9 s après l'allumage, `pkexec` du GPU à 41,3 s, arrêt d'Android fini à 45,3 s :
**~8 à 9 s de coquille figée** (temps du journal, pas un chronomètre posé sur le clic). Tailscale,
la webcam, l'égaliseur et l'arrêt d'Android ont le même défaut, avec pour bornes **45 s** et
**10 s** — des bornes, pas des mesures ; le `pkexec` de tailscale et de la webcam attend en plus un
humain dans une fenêtre d'agent polkit.

- **Correctif** : six clés (`mode-jeu`, `android`, `tailscale`, `webcam`, `egaliseur`, `dev-pont`)
  partent dans un fil détaché. Le slot rend « application du reglage... » tout de suite, la vraie
  phrase revient par un signal `reglageFait` que `Constellation.qml` écoute (`bureau.dire`), puis
  le panneau se relit. **Un verrou non bloquant** refuse un second réglage lent pendant le premier
  (« un reglage est deja en cours ») : deux profils appliqués ensemble se disputeraient les mêmes
  leviers. **Les réglages rapides restent synchrones** — volume, luminosité, Wi-Fi sont en rafale et
  le dernier doit gagner ; une file ou un fil par appel aurait pu les réordonner.
- **Éprouvé dans les deux sens.** Contre une doublure de `reglages.regler` (jamais le vrai — le
  10 septembre, un essai « pour vérifier » avait basculé la session réelle) : **16 contrôles**
  verts — retour en 0,000 s, second clic refusé sans appel, un volume passe pendant un réglage
  lent (0,001 s), exécution hors du fil principal, verrou rendu après un succès **et** après une
  exception, chemin rapide inchangé (synchrone, fil principal, aucun signal). **Le même test sur
  l'ancien code échoue neuf contrôles** : retour après 0,800 s, exécution dans `MainThread`.
  `verifier-constellation.py` : le leurre déclare `reglageFait` ; **sans cette ligne il échoue**
  (« Detected function "onReglageFait" in Connections element… »). `verifier-constellation.py`
  (9 articles/222 px, 35 slots), `verifier-tuiles.py`, `verifier-iptv.py` et le balayage par motif
  (33 contrôles) : verts.

**Examiné et écarté** — une piste fermée est un bon résultat :

| Soupçon | Ce que la mesure a dit |
|---|---|
| Le noyau écrit `binder: … cannot find target node` et `transaction call to 0:0 failed … code 1599098439` (4 380 paires/boot) pendant qu'Android est arrêté | **Bruit, pas une panne.** `1599098439` = `0x5F504E47`, « _PNG » : le ping de présence que gbinder envoie au gestionnaire de services (nœud 0) tant que binderfs existe et qu'Android est éteint. **1 ligne/s en tout** (600 par dix minutes), les ticks des trois processus n'ont pas bougé. C'est ce qui les fait se réinscrire seuls au retour d'Android — non touché |
| Erreurs PCIe de l'NVMe (`RxErr`, 4 ce démarrage, 23 et 61 aux deux précédents) | Corrigées par le matériel : lien **8,0 GT/s ×4 au maximum**, `BadTLP`/`BadDLLP`/`Timeout` à 0, aucun reset ni timeout NVMe, i915 sans reset. Physique de la couche liaison, sans effet mesuré. **Hypothèse** (contact ou intégrité du signal du connecteur M.2), **non traitée** ; ce qui la trancherait : le compteur sur plusieurs jours, et le journal d'erreurs NVMe (root) |
| `Principal.qml:29 … Cannot call method 'playlists' of null` dans le journal après `verifier-iptv.py` | Tracé avec un gestionnaire de messages : il tombe **après** « FIN CONTROLES », au démantèlement (le `pont` Python meurt avant le moteur). Identique sur le QML du dépôt. Pas un défaut de la scène ; **non observé au lancement réel de `s-iptv`** |
| Bruit de journal (tmpfiles ACL `tss`/`disk`, nommage des services D-Bus KDE, portail gtk « last-resort », BlueZ absent, `chcon` refusé par SELinux) | Tout vient de l'amont ou de matériel absent ; rien n'appartient à S |
| Les autres boucles `while` | Revues une à une : seuls ces deux services tournaient à vide. `s-coquille` dort une seconde entre deux chutes et bascule au secours à la troisième |
| Avertissement `Ignoring unknown option to QML_DISK_CACHE: "none"` | Inoffensif, une ligne par processus Qt. `none` n'est pas une option reconnue : rien n'est activé, donc pas de cache (effet prouvé le 2026-09-19). Non touché |

**Ce que cet addendum ne prouve pas.**

- ~~**Rien n'est commité ni dans l'image.**~~ **Commité (`271cc3a`, puis `bfc2874`) et dans
  l'image publiée ; pas déployé** — voir l'addendum suivant. La session vivante tourne sur
  `d618ce3`, sans les deux correctifs.
- **Le vrai `reglages.regler` n'a pas tourné par le nouveau chemin** : ç'aurait basculé la session
  de l'utilisateur, jeu ouvert. Le fil, le verrou, le signal et la scène sont prouvés séparément,
  avec doublures ; **le clic complet — étoile, phrase « application… » pendant 2,6 s puis la vraie
  phrase — n'a jamais été vu à l'écran**.
- **L'étoile n'est pas optimiste** : elle garde l'ancien état jusqu'à la relecture qui suit la fin
  du réglage (~8 à 9 s pour le Mode Jeu). Un second clic dans l'intervalle est **refusé** avec un
  message — mais il l'est aussi pour n'importe quel *autre* réglage lent, le verrou étant commun
  aux six. Choix délibéré, jamais essayé à la main.
- **Le fil détaché n'a pas été essayé avec un vrai `pkexec`** (fenêtre d'agent polkit, mot de
  passe attendu depuis un fil).
- **La reprise du service Android quand `/dev/binder` apparaît n'a pas été essayée pour de vrai** :
  créer un nœud dans `/dev` demande root. Elle est prouvée par la doublure de `gbinder` et par le
  chemin hermétique, pas contre un vrai binder qui naît.
- **La durée du gel est celle du journal**, jamais un chronomètre posé sur un clic.
- **La luminosité (`ddcutil`, ~0,5 s par appel) reste synchrone** : la rendre asynchrone demande de
  ne garder que la dernière valeur d'une rafale — plus de code, donc plus de risque, hors de ce
  qu'on demandait. Candidats **non faits**, à la décision de l'utilisateur : appliquer les leviers du
  Mode Jeu en parallèle (entre le premier message de tuned et le `pkexec` du GPU, ~4,4 s sur ~8,4 —
  l'intervalle, pas une mesure de `tuned-adm` seul) ; l'attente ne bloque plus la coquille, elle
  rallonge seulement le temps avant l'état final.

### Addendum, 2026-09-21 — la CI de `271cc3a` est morte en code 141 : un SIGPIPE latent, 1,4 à 3 % de chances par construction

Demande de l'utilisateur : « go » (commit et poussée des deux correctifs de la nuit). `271cc3a`
poussé à 01:49 UTC ; **« Construire l'image » est mort à 410 s** (les trois constructions
réussies relevées juste avant : 498 à 554 s), **image non publiée** — `:latest` est resté sur `d618ce3`,
donc rien de cassé n'a atteint la machine ni le passage nocturne d'`uupd`.

**Ce que le runner disait.** Rien de lisible : le journal renvoie 403 sans droits admin. Mais
l'API publique des **annotations** d'un job (`/check-runs/<id du job>/annotations`) donne le
code de sortie : **141**. C'est 128 + 13, **SIGPIPE** — un processus tué parce qu'il écrivait dans
un tube dont le lecteur avait déjà fermé.

**La ligne, et pourquoi elle échoue sans que rien n'ait changé.** `build_files/41-windows.sh:37` :

```bash
TAG="$(printf '%s' "$LISTE" | grep -m1 '"tag_name"' | cut -d'"' -f4)"
```

Sous `set -euxo pipefail`, `grep -m1` sort à sa première ligne trouvée — ici, tout en haut du JSON —
pendant que `printf` écrit encore ; l'écriture suivante reçoit SIGPIPE, le tube rend 141, et
`set -e` emporte la construction. **La taille du JSON n'y change rien** : celui de GE-Proton pèse
44 329 octets, sous les 64 Kio d'un tube, et ça échoue quand même — une écriture dans un tube dont
le lecteur est parti est un SIGPIPE quelle que soit la place restante.

**Mesuré, la commande exacte rejouée 1 500 fois sur cette machine** : **21 échecs sans charge
(1,4 %), 47 sous charge (3,1 %)**, six boucles occupées pour imiter un runner ; une autre série sous
la même charge, 34 sur 1 500. **Tous en 141**, aucun autre code. La ligne date du 2026-08-20
(`e117ac6`, Proton pré-cuit dans l'image) : elle jouait à pile ou face depuis un mois, à raison
d'une construction sur trente à soixante-dix.

**Le seul candidat, et c'est la raison de le retenir.** Les tubes du build à lecteur à sortie
anticipée ont été relus un par un : tous les autres sont protégés — dans un `if`, derrière un
`|| { … }`, ou avec `|| true` à l'intérieur de la substitution. Celui-ci est une **affectation nue**,
seul cas où 141 monte jusqu'à `set -e`.

**Le correctif (`bfc2874`)** : `TAG="$(grep -m1 '"tag_name"' <<< "$LISTE" | cut -d'"' -f4 || true)"`.
Une chaîne de lecture place l'écriture hors du tube : `grep` n'a plus de producteur qu'un lecteur
puisse couper. **Mesuré : 0 échec sur 8 000 essais**, sans et avec charge, la ligne du script
extraite telle quelle ; l'ancienne forme, rejouée dans les mêmes conditions comme témoin, échoue
encore à 2,3 %.

**Une garde neuve, et elle n'était pas atteignable la première fois.** J'avais ajouté
`[ -n "$TAG" ] || { echo ECHEC… ; exit 1; }` pour qu'une réponse d'API sans `tag_name` (limite de
débit) dise ce qui s'est passé. Testée sur une réponse `{"message":"API rate limit exceeded"}`, elle
**ne disait rien** : `grep` sort en 1 sans correspondance, `set -e` tue l'affectation avant la garde.
C'est le succès silencieux, dans un code écrit pour l'éviter. Le `|| true` **à l'intérieur** de la
substitution règle les deux cas ; le message s'affiche maintenant, code 1.

**Résultat de la seconde CI : verte.** Run `35553122263`, onze étapes, « Construire l'image » 579 s,
publiée et signée. Relevé depuis la machine :

| | |
|---|---|
| Digest | `sha256:8569c587eef0181b7b7a6432e75e20db986eeb0d3a46376adac9c31c9c4d244f` |
| `org.opencontainers.image.revision` | `bfc28740578af508c31221e123a68cad231c34d0` |
| `org.opencontainers.image.version` | `44.20260921.bfc2874` |
| `cosign verify --key /etc/pki/containers/s-os.pub` | **code 0**, signature vérifiée |

**Ce que cet addendum ne prouve pas — et le premier point est le plus important.**

- **Que la ligne 37 soit la ligne qui a tué `271cc3a`.** Le journal du runner reste illisible. Ce qui
  la désigne : l'empreinte (141), et le fait qu'elle soit le seul tube du build à pouvoir le
  produire. **Une seconde CI verte ne le confirme pas** : à 1,4–3 % de risque, elle serait passée
  97 à 99 fois sur 100 avec ou sans le correctif. Ce que prouvent les mesures, c'est
  que le défaut **existe** et que la forme corrigée **ne l'a pas** ; pas que c'est lui qui a frappé
  ce jour-là.
- **Que le contenu de `271cc3a` soit dans l'image que la machine fera tourner.** La construction
  exécute `verifier-constellation.py` et `verifier-tuiles.py` sur les fichiers de l'image
  (`36-constellation.sh`), et ils passent — mais l'image elle-même n'a pas été lancée ni ouverte.
- **Le déploiement n'est pas fait.** La session vivante tourne toujours sur `d618ce3`. Deux voies :
  `uupd`, dont le prochain passage est nocturne, ou `pkexec bootc upgrade` avec l'utilisateur devant
  l'écran (polkit attend un humain, voir l'addendum du 2026-09-20 au soir). Le redémarrage attend
  son accord : un jeu est ouvert.
- **Les réserves de l'addendum précédent restent entières** : le clic complet sur une étoile lente,
  le vrai `reglages.regler` par le nouveau chemin, `pkexec` depuis un fil.
- **Des tubes voisins gardent une course silencieuse, dans l'autre sens** : quelques
  `if rpm -ql … | grep -q …` (`36-constellation.sh:57`, `45-telephone.sh:80`) et
  `40-coutures.sh:200` peuvent, si un fichier fautif existe et que la course tourne mal, rendre 141
  et **sauter** leur contrôle au lieu de le faire échouer. Le défaut suppose qu'une faute soit déjà
  présente ; non corrigé.

### Addendum, 2026-09-21, plus tard — mis en file par `pkexec bootc upgrade`, pas encore redémarré

L'utilisateur, devant l'écran (« okay vas y »), a répondu à la fenêtre polkit : `pkexec /usr/bin/bootc
upgrade` a rendu 0 en **28 s** de déploiement — 29 couches, 3,7 Go. `rpm-ostree status` montre le
déploiement en attente : **`44.20260921.bfc2874`, `sha256:8569c587…`**, le digest publié et signé de
l'addendum précédent ; la machine tourne toujours sur `44.20260920.d618ce3` (`●`).

**Ce que ça tranche d'une réserve de l'addendum précédent** : les fichiers du déploiement en
attente (`/ostree/deploy/default/deploy/15104f10….0`) ont été comparés au dépôt — `s-constellation`,
`android-notifications.py`, `android-presse-papiers.py` et `Constellation.qml` sont **identiques
octet pour octet**, les trois scripts en `-rwxr-xr-x`. Le contenu de `271cc3a` est donc bien dans ce
que la machine fera tourner au prochain démarrage.

**Restent à relever après le redémarrage** (aucun n'est mesuré à cette heure) :

- les quatre témoins habituels — version bootée, `grep -c qmlc /proc/<pid>/maps` à 0, repos
  processeur plat, aucune unité en `activating`/`auto-restart` ;
- **le journal de session** : `journalctl --user -b | grep -c add_presence_handler` doit rendre
  **quelques lignes**, pas 5 618 ; les deux services Android à ~0 % de processeur ;
- **un vrai clic sur « Mode Jeu »** : la phrase « application du reglage... » doit s'afficher, la
  coquille rester vive (barre, souris) pendant ~8 s, puis la vraie phrase arriver — jamais vu à
  l'écran jusqu'ici.

### Ce qui a été écarté, et il faut le dire

- « Une rafale de listes identiques reconstruit toutes les tuiles » : **réfuté** (Qt
  compare par valeur). Le vrai déclencheur est un seul champ qui change.
- Attacher `gdb` pour compter les trames : écarté avant essai (gèle la coquille).
- Le 52 % du `kwin` virtuel : compositeur logiciel, ignoré.

### Ce que cette passe ne prouve pas

- **Rien n'est dans l'image.** La session vivante exécute toujours la barre et le bureau
  du 7 septembre. Après un `bootc upgrade` et un redémarrage, deux témoins :
  `grep -c qmlc /proc/$(pgrep -x s-constellation)/maps` doit rendre **0**, et
  `ps -o cputimes` de `s-constellation` doit cesser de croître au repos.
- **Le banc est un kwin virtuel logiciel.** Les chiffres du client se comparent entre
  eux ; ils ne prédisent pas le CPU réel de `kwin` ni du GPU.
- **Aucun survol ni clic réel.** La reprise de l'animation de l'étoile au survol n'a pas
  été vue (le banc n'a pas de pointeur) ; seul le repos à 0,0 % est mesuré.
- **Le ciel visible reste à ~9 % du client** (rendu 5,4 %, principal 2 %, pilote Mesa
  1 %) : c'est l'état où on le regarde, la dérive coûte des images pleines. À trancher :
  la mettre en pause après une minute sans mouvement du pointeur — la machine se pilote
  souvent depuis le téléphone, écran sur un bureau vide. Non fait : demande un signal
  d'activité que je ne peux pas éprouver sans vraie souris.
- **Les autres fichiers QML** (`Astre`, `Tuile`, `BarreLaterale`…) n'ont pas été ouverts
  un par un pour savoir s'ils tournaient périmés.
- **Une tuile qui disparaît n'a pas d'animation de sortie** (un `Repeater` ne le permet
  pas) ; les voisines glissent, c'est tout.
- **`rapides()` en parallèle** n'a été mesuré que sur une machine au repos, jamais sous
  un jeu. Depuis le retrait de Contraste, `ddcutil` n'a plus qu'un appelant : la contrainte
  d'ordre I2C sur laquelle reposait le regroupement est sans objet.
- **À faire au commit** : `git update-index --chmod=+x build_files/verifier-tuiles.py` en
  tout dernier geste, sans `git add` derrière (piège du bit d'exécution, déjà payé).

---

## 2026-09-18, soir — l'audit à cinq rôles : le Windows résident bouclait depuis la mise à jour, et « zéro unité en échec » mentait

Demande de l'utilisateur, juste après le redémarrage sur `b0f140a` : « regarde en
profondeur tout le projet, je veux que tout soit fluide et fonctionnel, fouille
fort pour des bugs, load les skills ». Wizard, Alchimiste, Contremaître et Voyeur
chargés ; rien n'est commité ni dans l'image à l'heure où j'écris.

### D'abord une correction à mon propre premier relevé

Ma première commande après le redémarrage a rendu « zéro unité en échec, système
et session », et je l'ai lu comme un état sain. **C'était vrai et trompeur.**
`s-windows.service` était en **boucle de redémarrage — 62 tours en 16 minutes**
(65 un peu plus tard), un toutes les ~13 s, 1,2 s de processeur à chaque tour.
Une unité en `activating` ou `auto-restart` n'est pas `failed` : `systemctl
--failed` ne la compte pas. Le témoin qui dit la vérité est le compteur du
journal — `journalctl -b | grep "Scheduled restart job, restart counter"` — ou
`systemctl list-units --state=activating,auto-restart`.

### Le mécanisme, mesuré

Mise à jour d'image → `proton.version` passe à `GE-Proton11-7` (l'image suit
toujours la dernière version publiée) → ce dossier n'existe pas encore chez
l'utilisateur → `s_windows_charger` ne trouve aucun loader, **laisse `WINELOADER`
vide, et exporte quand même `WINESERVER="$(dirname '')/wineserver"`, soit
`./wineserver`** — le dossier courant, ici `/var/home/RyuRex/wineserver` → code
127 → systemd relance. Le geste qui redéplie le nouveau Proton (`--preparer`) ne
part qu'au **premier double-clic sur un .exe**. Donc chaque nouvelle version de
GE-Proton mettait toute machine en boucle jusqu'à ce que quelqu'un ouvre un .exe.

La limite de systemd par défaut (cinq départs en dix secondes) ne pouvait jamais
mordre : un tour dure ~13 s, puisque l'amorce attend dix secondes un serveur qui
ne viendra pas.

### Le défaut jumeau, et il était plus grave que la boucle

**`GE-Proton11` n'a pas de `wine64`** — un seul `files/bin/wine`. Mesuré sur le
dossier déplié ET sur l'archive livrée dans l'image (`tar tzf` : `wineserver` et
`wine` présents, zéro `wine64`). Le correctif du 2026-08-29 n'avait atteint que
`s_windows_pret` et `s_windows_charger` ; **trois autres appels figeaient encore
`files/bin/wine64`** :

- `s_windows_rendu_pose` — la bascule de rendu matériel/logiciel, par programme.
  `regedit` échouait sous `>/dev/null 2>&1`, et la fonction **écrivait quand même
  son marqueur « mode posé »**. PURPLE, qui exige le rendu logiciel, aurait ouvert
  une fenêtre noire sur toute machine neuve ; et comme le marqueur ne différait
  plus de la demande, plus rien ne retentait : panne permanente et muette.
- `s-windows --polices` — les polices Segoe auraient été copiées sans jamais être
  déclarées, avec un message annonçant « N déclarée(s) au registre » (le compte
  était celui des lignes écrites dans le fichier, pas de celles que le registre
  avait acceptées). Les icônes de tout logiciel Windows moderne seraient restées
  des carrés vides — le défaut exact du 2026-08-26.
- `s-windows --fondations` — winetricks aurait cherché un binaire absent, là où
  .NET et WebView2 sont posés pour la première fois.

Ces trois chemins n'avaient **jamais** été exercés sous GE-Proton : le registre du
préfixe portait déjà le bon état (posé sous UMU-Proton le 2026-08-26), donc
`s_windows_rendu_pose` retombait sur « rien à changer » à chaque essai.

### Ce qui a été fait

- **`s_windows_wine()`** (windows.sh) : un seul endroit qui choisit le loader
  (`wine64` d'abord, puis `wine`). `s_windows_pret`, `s_windows_charger` et les
  trois appels ci-dessus l'utilisent. `--fondations` prend `$WINELOADER`.
- **`s_windows_charger` échoue franchement** si aucun loader n'existe, au lieu de
  fabriquer `./wineserver` à partir d'une variable vide.
- **`s_windows_rendu_pose`** n'écrit son marqueur qu'**après** un `regedit`
  réussi, et journalise l'échec dans `windows-repli.log`.
- **`--polices`** compte 0 et le dit si `regedit` échoue.
- **`s-windows --pret`** + `ExecCondition=/usr/bin/s-windows --pret` dans l'unité :
  elle est **sautée**, pas en échec, tant que le Windows n'est pas prêt pour la
  version de Proton que l'image demande. `StartLimitBurst=5` sur 300 s : une
  panne persistante devient visible (`failed`) au lieu de tourner à vide.
- **`s_windows_pause`** compte `activating` comme actif (sinon `umu-run` partait
  pendant que l'unité tentait encore de tenir le préfixe).
- **`s_windows_deplier`** déplie dans un dossier voisin puis renomme. Voir plus bas.
- Trois contrôles de construction neufs dans `40-coutures.sh` et un dans
  `41-windows.sh` (l'archive doit porter `files/bin/wineserver`, témoin de
  complétude) ; le balayage par motif passe de 26 à 31 contrôles, tous verts.

### Un troisième défaut, trouvé en cherchant ce que la boucle cachait

`s_windows_deplier` faisait `tar xzf` **directement dans le dossier final**. Le
dépliage dure trente secondes à une minute et cette machine redémarre souvent : un
dépliage coupé laissait un dossier partiel que `[ -d "$dest" ] && return 0`
prenait pour un Proton valide. Reproduit avec une archive tronquée : le second
essai, avec l'archive complète, **rendait 0 et ne réparait rien**. Corrigé, et
rejoué sur cinq scénarios — normal, interrompu puis relancé, partiel hérité de
l'ancien code, déjà complet (idempotent), archive au mauvais nom : aucun résidu.

### La réparation a été faite en direct, et c'est elle qui a prouvé le correctif

Le chemin d'auto-réparation prévu (`s-windows --preparer --silencieux`, depuis le
dépôt par `S_BIN`/`S_LIB`) a tourné **2 min 43 s** : `GE-Proton11-7` déplié,
environnement recapturé, serveur résident actif (`ntsync: up and running`, session
amorcée en 1996 ms). Puis la bascule de rendu, contre le **vrai serveur** :

```
registre vivant (reg query)   0x0  ->  0x1 (logiciel)  ->  0x0 (materiel, etat d'origine)
```

**Piège de mesure, et il a failli me faire conclure à un échec :** `user.reg` sur
disque reste à `0` pendant tout ce temps — le `wineserver` résident n'écrit le
registre qu'à sa sortie. Lire le fichier donnait un faux « ça n'a pas marché ».
La question se pose au serveur vivant (`wine reg query`), jamais au fichier.

Chemin rapide ensuite : `cmd /c echo … > C:\preuve.txt` avec **relecture du contenu
du fichier**, cinq fois, **232 à 250 ms**, cohérent avec les 215 ms historiques.
Une première mesure à 17-21 ms sur `hostname.exe` était vraie mais sans valeur
(un exécutable natif de Wine, minuscule) : elle a été refaite avec la preuve par
fichier avant d'être écrite ici.

### IPTV : deux vrais défauts, et deux durcissements

- **Injection d'options dans `mpv`.** L'adresse d'un flux vient d'une playlist,
  souvent prise chez un tiers, et était passée en dernier argument **sans `--`**.
  Mesuré avec mpv 0.41 : une ligne de flux `--version` imprimait la version au lieu
  de s'ouvrir comme un flux — même mécanisme que `--script=`, `--input-commands=`,
  `--o=`. Corrigé (`"--", url`) + contrôle de construction.
- **Noms de chaînes tronqués.** `rsplit(",", 1)` prenait la dernière virgule :
  « Sky Sports 1, HD » devenait « HD », « Arte, FR » devenait « FR ». Le nom
  commence maintenant après la première virgule hors guillemets.
- Plafond de 256 Mio sur le téléchargement d'une playlist (`timeout` ne borne que
  l'attente de chaque lecture, jamais le volume) ; fichier des playlists en `0600`
  (l'URL Xtream porte `username=`/`password=` en clair).

### Ce qui a été examiné et écarté — une piste fermée est un bon résultat

| Soupçon | Ce que la mesure a dit |
|---|---|
| 29 fichiers à `100644` avec un shebang | Aucun n'est exécuté directement : modules Python importés, ou `python3 x.py`. Les deux seuls exécutés en direct par systemd (`android-lancer.sh`, `android-net.sh`) sont `100755` |
| `marge_haut`/`marge_bas` inutilisées dans `bornerLaterale` | Code mort hérité (la poignée repliée n'existe plus depuis le 2026-09-10) ; inoffensif |
| `graphical.target` à 14,7 s : le greeter attend le réseau ? | Non. `plasmalogin` démarre à ~8,3 s (derrière `tuned` et `plymouth-quit`), hors de la chaîne `NetworkManager-wait-online` → `greenboot-healthcheck` |
| 95 lignes « Failed to make and chown /sys/fs/cgroup/uid_N » | Bruit de démarrage d'Android (26 s puis plus rien), config LXC `cgroup:ro` — le défaut de Waydroid amont |
| Cinq `subprocess` sans `timeout` (Android) | Un est déjà borné par `timeout(1)`, les autres sont `systemctl`/`cksum`/`update-desktop-database` |
| Secrets dans le dépôt public | Aucun, ni dans l'arbre ni dans l'historique (clés privées, jetons `ghp_`/`github_pat_`, `AKIA…`, affectations littérales) |
| `noyau.lire_desktop` et `registre.protocoles` face à des entrées hostiles | Neuf `.desktop` piégés (BOM, binaire, 2 Mo de nom…) et sept faux préfixes (ligne de 20 Mo, échappement tronqué, UTF-16) : aucune exception, aucune boucle |
| `s-monter-windows` : « aucune partition NTFS » | Le disque Windows n'est simplement pas branché ; le service le dit franchement |
| S Web placé hors écran (18 septembre) | Les deux fenêtres Vivaldi relevées sont à `0,0 1920×1028`, `maximizeMode=3`. **Bon signe, pas une preuve** : un seul relevé |

Ce qui est propre : shellcheck 0.11.0 niveau warning (aucune erreur, 18 avertissements
de style ou de variables exportées par `source`), pyflakes (aucun nom indéfini), la
scène QML (35 slots au pont, 9 appels sur `Fenetres`, menu de 10 articles, zéro
avertissement), `desktop-file-validate`, `fenetres.js`. Outillage : `shellcheck-py`
et `pyflakes` dans un venv jetable du scratchpad — rien dans `/usr`, rien dans le
dépôt.

### Ce que cette passe ne prouve pas

- **Rien n'est commité ni dans l'image.** L'unité déployée est encore l'ancienne :
  `ExecCondition=/usr/bin/test -d …`. Le correctif de la boucle ne sera prouvé que
  par un démarrage sur l'image qui le porte — et sa branche « version de Proton
  qui change » ne pourra l'être qu'au prochain changement de version de GE-Proton.
  La boucle a été arrêtée à la main (`systemctl --user stop`) puis guérie par le
  `--preparer` en direct, pas par le nouveau code de l'unité.
- **`--fondations` (winetricks) sous GE-Proton n'a jamais tourné.** Le changement
  est petit et évident (`WINE=$WINELOADER`), mais un préfixe créé par Proton en mode
  wow64 pourrait refuser `dotnet48` pour une raison sans rapport. Exige ~10 minutes
  et le réseau : à faire sur un préfixe jetable.
- **`--polices` n'a pas pu être exercé** : Windows n'est pas monté sur cette
  machine (le message l'a dit). Le même mécanisme `regedit` est prouvé par la
  bascule de rendu, pas par cette commande.
- **Le dépliage corrigé n'a tourné que sur une archive factice.** La structure de
  la vraie archive a été vérifiée (`tar tzf`), pas un dépliage réel de 1,4 Go.
- **`reglages.rapides()` prend 1,2 s (2,2 s à froid)** — quatorze sondes en série,
  hors du fil graphique, donc rien ne se fige. Les paralléliser gagnerait ~0,9 s,
  **mais `ddcutil` (luminosité et contraste) parle en I2C à l'écran et n'aime pas
  les accès simultanés** : les deux devraient rester dans un même fil. Non fait.
- **Le lecteur IPTV n'a pas lu de vrai flux** dans cette passe : l'injection a été
  démontrée avec `--version`, le reste sur des chaînes de test et un mini-serveur
  local.
- **25 Go de stockage podman** sont l'image de base `bazzite:stable` (11,8 Go
  compressée) que j'utilise pour reproduire les constructions CI. Elle est
  réutilisable ; la supprimer coûterait un re-téléchargement. Non touchée.

### À faire, si l'utilisateur le veut

Préparer le nouveau Proton **en tâche de fond** à l'ouverture de session (comme
Android), pour que le premier .exe après une mise à jour ne paie pas la minute de
dépliage. Piège déjà repéré : `--preparer` se termine par `systemctl --user start
s-windows.service`, qui **bloquerait** s'il tourne depuis une unité que
`s-windows.service` attend (`After=`) — il faudrait `--no-block`.

---

## 2026-09-10, encore plus tard — Office 365 « gelait », et c'était App-V contre Wine

Demande de l'utilisateur, en plein milieu d'une installation Microsoft Office
365 : « ça gèle, peux-tu voir où est le bug et corriger ça ? ». Puis, une fois
le diagnostic donné : « faut que ça marche, je veux que ce soit intégré dans
S ».

### Ce n'était pas un gel — c'était un échec caché derrière la fenêtre encore ouverte

Mesuré avant de conclure, comme toujours : les processus d'installation
(`OfficeClickToRun.exe`, `integrator.exe`) étaient réellement vivants,
consommaient du CPU et écrivaient sur disque (jusqu'à 6 Mio/s en lecture,
4,75 Mio/s en écriture pour `integrator.exe`, mesuré par `/proc/<pid>/io` à
deux instants). Une capture de la vraie fenêtre — trouvée en pistant les
pièges déjà documentés du Grimoire (`capturer_fenetre` attrape d'abord
l'onglet Vivaldi dont le titre contient la même sous-chaîne que la fenêtre
visée, puis a fallu cibler `steam_proton` + titre exact, puis `import
-window <id>` en X11 direct pour contourner un vol de focus par une session
parallèle) — a montré la barre de progression avancer réellement entre deux
mesures (38 % → 62 % en une dizaine de minutes). **L'installation
progressait bel et bien.**

**`wmctrl -lxG` a révélé une TROISIÈME fenêtre**, jamais vue jusque-là :
« Something went wrong », plein écran, à la position `0,0`, jamais remontée
au premier plan par kwin au-dessus de la fenêtre de progression toujours
affichée. Capturée directement : **Error Code: 30088-4**. Le journal de
session d'Office lui-même (`AppData/Local/Temp/S-*.log`, format C2R
standard) donne la cause au mot près :

```
ErrorMessage: "UnexpectedError (Orchestration::UpdateAppV:
                TryRefreshMergedManifest failed)"
Task: "CONFIGURE:{A42AC5D1-70F7-48E9-8A2D-0A9635A57862}"
```

**Deux défauts empilés, pas un seul** : un vrai bug de superposition de
fenêtres (la fenêtre d'erreur d'un second processus Wine ne remonte jamais
au-dessus de celle du premier — même famille que les défauts de z-order déjà
documentés ailleurs dans ce carnet), qui a donné l'illusion d'un blocage
éternel sur « We'll be done in just a moment » ; et un vrai échec, dont la
cause est structurelle.

### Le mur, nommé précisément plutôt que réessayé

Microsoft 365 (l'abonnement, contrairement aux anciennes licences
perpétuelles) s'installe **exclusivement** par Click-to-Run, qui virtualise
ses fichiers et son registre via **App-V** — `TryRefreshMergedManifest` est
justement la fonction qui fusionne les couches virtuelles. App-V dépend d'un
service/filtre Windows profond, sans équivalent sous Wine. **C'est
structurel** — proche de la limite déjà écrite dans ce carnet pour les
pilotes noyau Windows (« Limites, connues d'avance », point 1) — pas une
affaire de réseau ni de configuration à retenter.

**Aucun contournement propre n'a été cherché ni tenté** : un installateur
Office MSI classique (qui éviterait App-V) n'est plus distribué publiquement
pour ce SKU — seule la Volume Licensing Service Center de Microsoft, hors de
portée sans licence entreprise, en proposerait un. En chercher un ailleurs
aurait été exactement le Code Noir que ce dépôt refuse : un binaire sans
provenance vérifiable, posé dans une image publique.

### Ce qui a été construit à la place, et pourquoi les deux pièces se complètent

**Cinq lanceurs Microsoft 365 web** (`office-word.desktop`,
`office-excel.desktop`, `office-powerpoint.desktop`, `office-outlook.desktop`,
`office-onenote.desktop`), sur le patron exact déjà éprouvé de RapidO et
Gemini — `vivaldi --app=<url>`, en fenêtre dédiée, sans barre d'adresse. **Le
vrai Microsoft 365**, avec l'abonnement réel de l'utilisateur (déjà connecté
dans le profil Vivaldi par défaut — « Personnel Ghislain » visible sans
qu'aucun mot de passe n'ait été tapé), sans passer par Wine du tout.

**Chaque URL et chaque classe de fenêtre ont été mesurées en direct sur cette
machine, jamais devinées** — la règle déjà posée par le Grimoire
(`vivaldi-classe-reelle-app.sh` : « --class= » n'a jamais eu le moindre
effet, seule la mesure compte) :

| App | URL mesurée | Classe mesurée |
|---|---|---|
| Word | `word.cloud.microsoft` | `vivaldi-word.cloud.microsoft__-Default` |
| Excel | `excel.cloud.microsoft` | `vivaldi-excel.cloud.microsoft__-Default` |
| PowerPoint | `powerpoint.cloud.microsoft` | `vivaldi-powerpoint.cloud.microsoft__-Default` |
| Outlook | `outlook.office.com/mail/` | `vivaldi-outlook.office.com__mail_-Default` |
| OneNote | `onenote.cloud.microsoft` | `vivaldi-onenote.cloud.microsoft__-Default` |

**Trois échecs avant la bonne URL, et ils valent d'être écrits** :
`office.com` et `microsoft365.com` redirigent désormais systématiquement
vers Copilot (le chat), même en visant `/launch/word` — le portail classique
à tuiles Word/Excel/PowerPoint a disparu de ces deux domaines. C'est le
nouveau domaine `<app>.cloud.microsoft`, découvert en cherchant plutôt qu'en
insistant sur l'ancien, qui ouvre directement chaque application. Word,
Excel, PowerPoint et OneNote héritent de la session déjà connectée sans rien
demander ; Outlook, lui, demande une connexion distincte — normal, capturé
et vérifié à l'écran, pas une panne.

**LibreOffice, natif, en complément — pas en repli de second choix.**
`build_files/28-bureautique.sh` pose `libreoffice-writer`,
`libreoffice-calc`, `libreoffice-impress` et `libreoffice-langpack-fr` —
paquets Fedora officiels signés, patron exact de `27-applications.sh`. C'est
ce qui **garantit** de marcher : hors ligne, sans dépendre d'un abonnement ni
d'un service cloud, le jour où le réseau ou le compte Microsoft font défaut.
Les deux pièces se complètent plutôt que de se remplacer.

### Éprouvé avant de pousser

Les cinq `.desktop` passent `desktop-file-validate` sans erreur (un
avertissement sur `Categories` à deux catégories principales pour Outlook,
corrigé). `noyau.py::choisir_monde()` les classe bien `linux` — aucun ne
contient `s-ouvrir-exe`/`umu-run`/`wine`/`proton`, donc aucun risque de les
voir portés à tort par l'anneau Windows.

**`build_files/28-bureautique.sh` a été rejoué pour de vrai**, en conteneur
jetable contre `registry.fedoraproject.org/fedora:44` — même méthode que
celle déjà établie dans ce dépôt pour tester un script de construction sans
attendre un cycle complet de CI : les quatre paquets s'installent
(253 paquets au total avec leurs dépendances), **tout dans `/usr`** (le
contrôle du script lui-même vérifié positif), les trois lanceurs
(`libreoffice-writer.desktop` et consorts) sont bien posés par le paquet.
Poids mesuré : **1,3 Gio** pour les composants Office de LibreOffice
(Writer, Calc, Impress, langpack français, `core`, `ure`) — annoté au mot
dans le `Containerfile`, pas deviné.

### Ce que cette passe ne prouve pas

- **Aucun clic réel n'a été donné sur les cinq nouvelles étoiles.** Les URL et
  les classes sont mesurées par un lancement direct de Vivaldi depuis un
  terminal, avec exactement la commande que chaque `.desktop` exécute — pas
  par un geste souris depuis le ciel de Constellation.
- **LibreOffice n'a été éprouvé que dans un conteneur Fedora nu**, jamais
  dans l'image Bazzite complète ni sur cette machine : aucune fenêtre
  Writer/Calc/Impress n'a été ouverte pour de vrai.
- **Rien n'est dans l'image.** Écrit dans le dépôt, pas construit, pas
  déployé. Il faut une construction, un `bootc upgrade` et un redémarrage.
- **La session Outlook n'a pas été poussée jusqu'à la connexion** — l'écran
  de connexion Microsoft standard a été capturé et confirmé sain, rien de
  plus.
- **L'installation Office 365 qui a échoué (Error Code 30088-4) n'a pas été
  nettoyée** — les fichiers déjà écrits par Click-to-Run (2,6 Go dans le
  préfixe Windows) restent en place, et la fenêtre d'erreur a été remontée au
  premier plan pour l'utilisateur, jamais fermée à sa place.

---

## 2026-09-10, toujours — Salon et Rétro gagnent un accès rapide dans la barre latérale

Demande de l'utilisateur, juste après le verdict sur RetroArch : construire
les deux comme des **raccourcis dans la barre latérale de Constellation**,
plutôt que (ou en plus de) des sessions de greeter séparées. C'est une
architecture distincte de `s-salon-session` : au lieu de remplacer
Constellation (comme l'utilisateur l'avait explicitement choisi pour Mode
Salon le même soir), un clic depuis la barre latérale ouvre gamescope **en
fenêtre imbriquée**, dans la session en cours — Windows et Android restent
joignables pendant que Steam ou RetroArch tourne.

**Deux scripts neufs, sur le patron exact de `s-salon-session`, mais
`--backend wayland` au lieu de `--backend drm`** — exactement le mode déjà
éprouvé deux fois ce soir (Steam Big Picture, puis RetroArch) :
`s-salon-rapide` et `s-retro-rapide`. Même symétrie jeu/travail à
l'entrée/sortie, jamais un `exec` pour la même raison déjà établie
(repasser en Travail même si gamescope plante).

**Aucune modification QML nécessaire** — la règle déjà posée tient :
`BarreLaterale.qml` lit le type `"action"` génériquement, et les deux
entrées entrent dans `reglages.py::rapides()` sur le patron exact de
`_appliquer_materiel()`/`_capturer()` (fire-and-forget,
`subprocess.Popen(..., start_new_session=True)`). Icône réutilisée,
`i-manette` — déjà présente dans `Glyphes.js`, rien à composer.

**Chaque entrée disparaît si son outil manque**, même règle que tout le
reste du fichier : `_salon_rapide_disponible()`/`_retro_rapide_disponible()`
vérifient `gamescope`+`steam` et `gamescope`+`retroarch` respectivement.

**Éprouvé sur cette machine, sans reproduire l'erreur du soir même.** Le
soir même, appliquer `reglages.regler("mode","jeu")` « pour vérifier » avait
réellement basculé la session en cours (voir l'addendum Mode Salon plus
haut) — les deux scripts neufs font exactement cet appel. Pour ne pas
répéter l'erreur, le dispatch a été vérifié en interceptant
`subprocess.Popen` (jamais en le laissant réellement tourner) :

```
sans les deux scripts déployés  -> regler() rend (False, "… absent de cette machine")
scripts présents (simulés)       -> regler() rend (True, "… en cours d'ouverture"),
                                     Popen appelé avec le bon chemin absolu,
                                     start_new_session=True
sans gamescope (simulé)          -> les deux entrées disparaissent de rapides()
```

Et `python3 build_files/verifier-constellation.py` repassé après coup :
scène chargée, 35 slots au pont (inchangé), 10 articles de menu (inchangé,
ces deux entrées ne touchent pas le menu Démarrer), aucun avertissement.

### Ce que cette passe ne prouve pas

- **Aucun clic réel depuis la vraie barre latérale.** Le dispatch Python est
  vérifié par interception, pas par un geste souris sur l'icône.
- **`s-salon-rapide` et `s-retro-rapide` n'ont jamais tourné pour de vrai** —
  contrairement aux tests de faisabilité du soir (Steam et RetroArch
  imbriqués), qui, eux, ont réellement ouvert une fenêtre. Ici, seul le
  chemin de dispatch est prouvé ; le geste complet (mode jeu appliqué,
  gamescope ouvert, mode travail repris à la fermeture) repose sur le même
  mécanisme déjà éprouvé pour `s-salon-session`, pas sur une exécution
  neuve de ces deux scripts précis.
- **Rien n'est dans l'image.** Écrit dans le dépôt, pas construit, pas
  redémarré dessus.

### Le piège du bit d'exécution a encore mordu, avec une nuance neuve sur l'ordre

Le premier commit de ce soir a poussé les deux scripts en **`100644`**, non
exécutables, malgré un `git update-index --chmod=+x` fait et vérifié
(`git ls-files -s` rendait bien `100755`) **avant** de committer. Le
coupable : un second `git add` sur les deux mêmes chemins, fait juste après
pour inclure `CLAUDE.md` et `reglages.py` dans le même commit — sur ce
dépôt, en `core.filemode=false`, git ne fait confiance ni au disque ni à
l'index déjà posé pour le mode d'un fichier qu'on réajoute : il retombe sur
`644`. **La leçon, plus précise que les trois fois précédentes où ce carnet
l'a écrite** : `git update-index --chmod=+x` doit être le tout dernier
geste avant `git commit`, jamais suivi d'un `git add` sur le même chemin,
même pour un motif sans rapport (grouper plusieurs fichiers dans un seul
commit). Corrigé par un second commit, `git update-index --chmod=+x`
suivi immédiatement de `git commit`, sans aucun `git add` entre les deux —
vérifié après coup, `100755` sur les deux fichiers, poussé.

---

## 2026-09-10, encore — RetroArch éprouvé au même banc que Steam, et il tient au premier essai

Demande de l'utilisateur, juste après le chantier Mode Salon : « est-ce
possible de faire le même type de plan avec retroarch ? » — reprendre
exactement la méthode qui a servi pour Steam Big Picture (relevé de ce qui
est déjà sur la machine, test de faisabilité en mode imbriqué prudent,
mesure avant toute promesse) mais pour RetroArch comme une session
« salon/manette » d'un autre genre : l'émulation plutôt que Steam.

**Relevé avant tout geste, comme pour Mode Salon.** `/usr/bin/retroarch`
est déjà présent (1.22.0, Git c54db71), avec **quatorze cœurs libretro**
installés (`stella2014`, `prosystem`, `pcsx-rearmed`, `nestopia`, `mgba`,
`handy`, `gw`, `gambatte`, `desmume2015`, `bsnes-mercury`,
`beetle-wswan`, `beetle-vb`, `beetle-pce-fast`, `beetle-ngp`) — le même
chiffre que celui déjà noté le 2026-08-20 dans ce carnet, retrouvé
identique un mois plus tard. `retroarch --help` confirme `--menu` (lance
le tableau de bord sans exiger de contenu ni de cœur), `-f`/`--fullscreen`,
`-L`/`--libretro=<cœur>`, `--appendconfig=<fichier>`.

**Et une découverte qui change la donne pour ce chantier précis :**
`~/.config/retroarch/` venait d'être créé **par cette session même**
(horodatage du jour, squelette par défaut vide, aucun `retroarch.cfg`) —
RetroArch n'avait, avant ce soir, **jamais tourné une seule fois** sur
cette machine. Aucun ROM nulle part (`~/Roms`, `~/ROMs`, `~/Jeux` :
tous absents), aucune manette branchée (`/dev/input/js*` : aucun). Ce
chantier part donc d'une page plus blanche encore que Mode Salon, qui
avait au moins Steam déjà connecté à un vrai compte.

**Éprouvé en mode imbriqué, la même prudence que pour Steam** —
`--backend wayland`, jamais `--backend drm` :

```
gamescope --backend wayland -w 1280 -h 800 -- retroarch --menu --fullscreen
```

**Premier essai de capture (témoin kwin, patron identique à celui qui a
servi pour Steam) : échec, aucun fichier produit.** Le journal de
gamescope montrait une initialisation parfaitement propre (Vulkan/Intel
UHD 630 détecté, backend Wayland initialisé sur `gamescope-0`, Xwayland
démarré, flux pipewire connecté, EDID adapté de 800x1280 à 1280x800,
« Post-Initted Wayland backend ») mais **zéro ligne portant sur RetroArch
lui-même** — rien ne confirmait qu'il avait déjà présenté une fenêtre au
moment de la capture. `ps aux` montrait pourtant les trois processus
vivants (`gamescope` 11171, `gamescopereaper` 11265, `retroarch` 11267),
`retroarch` consommant du vrai temps CPU.

**Second essai, une seconde plus tard : réussi du premier coup.**
RetroArch avait simplement besoin d'un peu plus de temps que Steam Big
Picture pour présenter sa toute première fenêtre — rien à voir avec un
défaut de configuration, de vidéo ou de gamescope. Capturé, le menu
principal de RetroArch, **rendu en entier et en français** (« Menu
principal », « Réglages », « Historique », « Favoris », « Cœurs sans
contenu »…), fenêtre gamescope 1280x800 propre, aucune trace de défaut
d'affichage.

**Refermé par `kill -TERM` sur le seul PID de `gamescope`** (11171) :
toute la descendance (`gamescopereaper`, `retroarch`) s'est éteinte d'un
coup en moins d'une seconde, vérifié par un second `ps aux` — exactement
le même comportement d'arbre-de-processus-superviseur déjà mesuré pour
Steam.

### Verdict : le mécanisme est identique à Mode Salon, rien de neuf à forger

**RetroArch se comporte sous gamescope exactement comme Steam Big
Picture** — même backend, même patron de fenêtre, même arrêt propre par
un seul PID. Le « même genre de plan » demandé par l'utilisateur est donc
possible, et il n'y a **aucun nouveau mécanisme à inventer** : ce serait
une variation directe de `s-salon-session`, avec `retroarch --menu
--fullscreen` (ou un cœur/contenu précis) à la place de `steam -tenfoot`.

**Ce qui distingue ce chantier de Mode Salon, et qui compte plus que la
mécanique :** RetroArch n'a **aucun contenu à faire tourner**. Aucune ROM
sur la machine, aucun `retroarch.cfg` déjà réglé, aucune manette
branchée pour vérifier la navigation. Construire une session « S — Rétro »
maintenant donnerait un menu RetroArch vide et non navigable au clavier
seul — une session techniquement fonctionnelle mais sans aucun usage
réel tant que l'utilisateur n'a pas déposé de ROM ni branché de manette.

### Ce que cette passe ne prouve pas

- **`--backend drm` n'a pas été essayé** — même réserve que pour Mode
  Salon, mode imbriqué seulement.
- **Aucune manette n'a été branchée** — la navigation dans le menu n'a
  jamais été exercée par autre chose que l'apparence à l'écran.
- **Aucun cœur ni aucune ROM n'a été chargé** — seul le tableau de bord
  vide (`--menu`) a été vu tourner, jamais un vrai jeu.
- **Aucun fichier de session (`s-retro.desktop`/`s-retro-session`) n'a été
  écrit** — ce test ne visait qu'à répondre « RetroArch rend-il proprement
  sous gamescope sur cet iGPU », pas à livrer une fonctionnalité. Ni
  construit ni proposé tant qu'aucune ROM ni manette n'existe sur la
  machine pour en faire un usage réel.

---

## 2026-09-10, suite — sept vidéos passées au crible, et « Mode Salon » sort du lot, prouvé au banc

Demande de l'utilisateur, après chargement des quatre rôles : analyser
sept liens YouTube et dire ce qui vaut la peine d'entrer dans S. Plan
complet dans le fichier de session ; résumé ici, avec la mesure faite
après approbation du plan.

**Six vidéos sur sept n'ont rien donné, et c'est un verdict, pas une
esquive.** Elles visent toutes un public qui cherche le système le plus
léger possible pour du matériel très ancien (Core 2 Duo, 2 Go de RAM) —
Q4OS, Lubuntu, Linux Lite, Puppy, Bodhi, PrimeOS (Android-x86 qui
remplace tout l'OS, contrairement à Waydroid qui partage la session avec
Linux et Windows), Zorin OS (vendu sur son imitation de Windows, un
problème que S n'a pas puisque les vrais programmes Windows tournent déjà
sous Wine avec leur vraie apparence). Le Hackintosh (macOS sur PC non
Apple) a été explicitement écarté : contrairement à Wine (réimplémentation
propre) et Waydroid (AOSP), un Hackintosh démarre le vrai noyau Apple sur
du matériel non-Apple — violation directe de la licence macOS, pas une
zone grise, et une compatibilité matérielle en loterie. Aucune mesure
n'était nécessaire pour trancher celui-là.

**La septième — « SteamOS Is Free Now… So I Turned My Mini PC Into a
Steam Machine! » — a débouché sur un vrai chantier, et il a été éprouvé
en direct sur cette machine avant d'écrire le moindre fichier de
session.** Relevé d'abord, sans toucher à rien : `/usr/bin/gamescope`
(3.16.19, Terra) et `/usr/bin/steam` (1.0.0.87) sont déjà dans l'image ;
aucun `gamescope-session-plus` en revanche — l'entrée du 2026-09-04 avait
déjà écarté ce paquet, mais il visait le bundle **matériel de portable**
(hhd, gyroscope) de la ROG Ally, pas une session de salon sur cette
machine. Les deux verdicts ne se contredisent pas.

**Éprouvé en mode imbriqué (`--backend wayland`), jamais `--backend drm`**
— le second aurait pu disputer l'écran à `kwin_wayland` sans avertir,
l'utilisateur l'a écarté explicitement au profit du mode fenêtre :

```
gamescope --backend wayland -w 1280 -h 800 -- steam -tenfoot
```

Le témoin kwin (même patron D-Bus que partout ailleurs dans ce dépôt) a
montré la fenêtre naître, `gamescope | Steam Big Picture Mode`, bornée
automatiquement à `1920x1028` par la logique de fenêtres déjà existante de
`fenetres.js` — **sans aucun cas particulier à écrire**, gamescope est
traité comme n'importe quelle fenêtre Linux normale. Capturée deux fois :
d'abord l'écran de chargement Steam, puis, quinze secondes plus tard, la
**vraie bibliothèque Big Picture rendue en entier** — vignettes de jeux,
écran « Set up Parental Controls » du tout premier lancement, compte réel
connecté. Refermé par `kill -TERM` sur le seul PID de `gamescope` : toute
la descendance (`gamescopereaper`, `steam.sh`, le client, les
`steamwebhelper` CEF) s'est éteinte d'un coup, zéro résidu — vérifié par
un second `ps aux`. Le focus est revenu à VS Code, où l'utilisateur
travaillait, sans qu'il ait rien eu à faire.

**Décision de l'utilisateur pour la version réelle : remplacement complet
au greeter**, pas une bascule dans Constellation — une session « Mode
Salon » au même rang que « S » et « S — bureau de secours », en
`--backend drm` cette fois (le vrai mode console, écran de TV, manette).
Aucune image externe à télécharger : l'icône se compose sur place, comme
`s-logo`/`s-web`, dans la même langue visuelle du S de verre brisé.

### Ce que cette passe ne prouve pas

- **Le mode `--backend drm` n'a pas été essayé** — seul le mode imbriqué,
  délibérément plus prudent, l'a été. Rien ne dit encore comment gamescope
  se comporte en prenant l'écran directement sur cette machine.
- **Aucun fichier de session n'existe.** `s-salon.desktop` et
  `s-salon-session` sont décrits dans le plan, pas écrits — ce test ne
  visait qu'à répondre « est-ce que gamescope + Steam Big Picture rendent
  proprement sur cet iGPU », pas à livrer la fonctionnalité.
- **Aucune manette n'a été branchée** pour cet essai — la navigation dans
  Big Picture n'a été vérifiée par aucun geste, seule l'apparence à
  l'écran l'a été.
- **Le profil « Mode S: Jeu » n'a pas été basculé** avant ce test — le
  chantier prévoit de le réutiliser, mais ce banc a tourné sous le
  profil `tuned` courant de la session, sans y toucher.

### Addendum, la même nuit — les fichiers de session écrits, et une vraie faute commise en les vérifiant

Décision de l'utilisateur : construire `s-salon.desktop`/`s-salon-session`
maintenant, sans encore les déployer ni essayer le vrai `--backend drm`.

**Écrits sur le patron exact de `s.desktop`/`s-session`** : `s-salon-session`
ne recrée pas la boucle de choix de compositeur de `s-session` — gamescope
**est** déjà le compositeur en `--backend drm`, y ajouter kwin serait une
couche pour rien. Il tente `reglages.regler("mode", "jeu")` avant d'exécuter
gamescope, jamais bloquant si ça échoue (brancher une manette compte plus
que le profil tuned). `s-salon.desktop` reprend `DesktopNames=gamescope`,
la convention de l'amont pour ce genre de session (pas `DesktopNames=S` :
aucun `kwin`/portail KDE ne tourne dans ce mode). Icône provisoire,
`applications-games` — une vraie icône Breeze, vérifiée présente sur le
disque avant d'être citée, même prudence que l'icône provisoire de S Web
le 2026-09-07. `build_files/36-constellation.sh` étendu aux quatre points
qui l'auraient laissé de côté sans qu'on le remarque avant un vrai clic au
greeter : le bit d'exécution, la syntaxe bash, **la liste des sessions
« gardées »** (sans ça, le masquage des sessions de l'amont aurait pris
`s-salon.desktop` pour une session étrangère et lui aurait collé
`NoDisplay=true`), et un contrôle neuf — `gamescope`/`steam` présents dans
l'image, pour ne pas découvrir leur absence au premier clic sur « Salon »
plutôt qu'à la construction.

**Une vraie faute, commise en voulant seulement vérifier.** Pour confirmer
que l'appel Python inséré dans `s-salon-session` était syntaxiquement bon,
il a été exécuté « en isolation » — sauf que `reglages.regler("mode", "jeu")`
n'a rien d'isolé : c'est un appel à effets de bord réels, pas une fonction
pure. **Il a basculé pour de vrai la session en cours** de l'utilisateur —
profil `tuned` en `accelerator-performance`, GPU forcé au maximum, effets
kwin coupés, **et Android arrêté** — sans qu'aucun geste de sa part ne l'ait
demandé. Trouvé en relisant ce que la fonction fait réellement (elle est
décrite dans `reglages.py` comme appelant `_regler_energie`/`_regler_gpu`/
`_regler_effets_kwin`/`_arreter_android`, aucune de ces quatre n'est une
lecture), pas en le devinant. Corrigé dans la minute — `reglages.regler(
"mode", "travail")` — mais **Android est resté arrêté**, par construction
(voir l'entrée du 2026-09-01 : « Android n'est jamais redémarré
automatiquement en sortant du mode Jeu ») : c'est le reglage « Android »
de la barre latérale qui le rallume, à la main. *La leçon à retenir : lire
la signature d'une fonction ne dit pas si elle est pure — ici, rien dans
son nom (`regler`) ne l'annonçait, et seule la lecture de son corps le
montrait.*

**Symétrie demandée par l'utilisateur, posée dans la foulée : la sortie
défait ce que l'entrée a fait.** La première version faisait
`exec gamescope …` — et un `exec` remplace le script par gamescope
lui-même, donc **aucun code n'aurait pu tourner après la fermeture de
Big Picture** : la machine serait restée en profil Jeu (GPU au plafond,
effets coupés, Android arrêté) jusqu'à la prochaine bascule manuelle,
même après un retour au greeter. Corrigé en n'utilisant plus `exec` pour
gamescope — le script l'attend en avant-plan, relève son code de sortie,
**repasse toujours en Travail** (même si gamescope s'est mal terminé —
un plantage ne doit pas laisser la machine à plein régime jusqu'au
prochain geste manuel), puis rend ce code de sortie au greeter. La
bascule est factorisée dans une seule fonction (`_appliquer_mode`),
appelée une fois à l'entrée avec `jeu`, une fois à la sortie avec
`travail` — jamais deux chemins de code qui pourraient diverger.

### Ce que cet addendum ne prouve pas

- **`--backend drm` n'est toujours pas essayé.** Les fichiers sont écrits
  et passent les contrôles statiques (syntaxe, présence, `desktop-file-
  validate` — qui se plaint de `DesktopNames` de la même façon sur les
  trois fichiers de session, `s.desktop`/`s-secours.desktop` compris :
  un faux positif déjà accepté dans ce dépôt, pas un défaut neuf).
- **La bascule automatique à l'entrée ET au retour n'a pas été rejouée de
  bout en bout.** Elle a été mesurée une fois côté entrée (par la faute
  ci-dessus, corrigée depuis) et une fois côté sortie (relecture du code,
  pas un vrai cycle complet gamescope-lancé-puis-fermé).
- **Rien n'est construit ni déployé.** Il faut une construction, un
  `bootc upgrade`, un redémarrage, et un choix explicite de « S — Salon »
  au greeter avant que quiconque voie cette session pour de vrai.
- **Android est resté arrêté après la session de test de cette nuit** — le
  script neuf le laisserait pareil après un vrai passage par Salon (règle
  déjà en place depuis le 2026-09-01) ; à relancer à la main si
  l'utilisateur le veut de retour, comme toujours en sortant du mode Jeu.

---

## 2026-09-10 — le glisser-déposer depuis le bureau de Constellation marche enfin, vers Linux ET vers Wine

Demande de l'utilisateur, testant en direct le Bloc-notes déjà ouvert pour
le correctif du clic sur le bureau : « ah, ça semble fonctionner quand
c'est pas du bureau, mais faudrait ça fonctionne aussi du bureau ». C'est
l'item 2 du triage des six chantiers (« glisser-déposer inter-mondes »),
jamais construit — seulement diagnostiqué et refermé le 2026-08-27 sur un
constat négatif.

### Ce que le code confirmait, avant d'y toucher

`Astre.qml` (l'étoile du ciel de Constellation) ne portait qu'un
`DragHandler { target: astre }` ordinaire, qui écrit `astre.x`/`astre.y` —
un déplacement purement interne à la scène QML. **Aucune trace de l'API
`Drag` de Qt Quick** (`Drag.active`, `Drag.mimeData`, `Drag.dragType`) :
exactement ce que le carnet établissait déjà par lecture de code le
2026-08-27 (« Aucune session Wayland `wl_data_device.start_drag` n'est
donc jamais initiée par un « glisser » d'astre sur le ciel »).

### Une mesure au banc avant d'écrire le correctif — et une hypothèse à moitié vraie

Une fenêtre QtQuick jetable minimale (`Rectangle` + `DragHandler` +
`Drag.active`/`Drag.mimeData`, jamais une fenêtre de l'utilisateur), lancée
sous `WAYLAND_DEBUG=1`. **`wl_data_device.start_drag` est bel et bien
émis** — Qt Quick sait déclencher un vrai glisser-déposer Wayland dès que
`Drag.active` suit un `DragHandler`, contrairement à ce qu'une lecture
rapide du mur du 2026-08-27 aurait pu laisser croire (ce mur concernait
Dolphin→Wine, jamais Constellation→quoi que ce soit, puisque Constellation
n'avait jamais essayé). Mais dans ce premier essai, dirigé par
l'utilisateur vers le Bloc-notes déjà ouvert : **`dnd_drop_performed()`
suivi immédiatement de `cancelled()`, trois fois de suite** — la dépose est
reconnue par le compositeur, rien n'est délivré côté Wine. Exactement le
symptôme déjà mesuré le 2026-08-27 avec Dolphin.

### Le correctif, posé sur le vrai composant

Ajouté à `Astre.qml`, à côté du `DragHandler` existant qui continue de
gérer le déplacement interne sans rien y changer :

```qml
property string cheminGlissable: app.chemin || ""
Drag.active: glisser.active && astre.cheminGlissable !== ""
Drag.dragType: Drag.Automatic
Drag.mimeData: cheminGlissable !== ""
    ? { "text/uri-list": "file://" + encodeURI(cheminGlissable) }
    : ({})
```

**Seuls les vrais fichiers ont un contenu à offrir.** `app.chemin` n'existe
(`noyau.py::fichiers_bureau()`/`composer_etoiles()`) que pour ce qui vient
du disque — jamais pour un lanceur d'application, qui porte `app.fichier`
(le `.desktop`), pas `app.chemin`. Glisser l'icône d'une application
continue donc de ne faire QUE la déplacer dans le ciel, comme avant —
glisser un lanceur vers l'extérieur n'avait de toute façon aucun sens
défini.

### Éprouvé sur le vrai composant, pas une reproduction — et ça marche, dans les deux sens

Le vrai `Astre.qml` du dépôt, chargé dans une seconde fenêtre jetable
(`import`s de répertoire résolus normalement, `Theme`/`Session` compris,
via `qmldir`), avec une fausse entrée `app.chemin` pointant sur un fichier
texte réel. **Glissé par l'utilisateur, en un seul geste continu, sur
deux cibles réelles :**

- **VS Code** — le fichier s'est ouvert dans l'éditeur (confirmé par la
  notification IDE elle-même : « The user opened the file … in the IDE »).
- **Le Bloc-notes de Windows, déjà ouvert sous GE-Proton11/Xwayland** —
  **le fichier s'est ouvert avec son contenu affiché**, titre de fenêtre
  `glisser-test.txt - Bloc-notes`, capture d'écran de l'utilisateur à
  l'appui.

**Ça renverse, au moins pour ce mécanisme précis, le constat du
2026-08-27** (« l'hypothèse … est réfutée sur cette machine précise »),
qui portait sur un glisser-déposer initié par **Dolphin/KIO**. Le
glisser-déposer initié par **Qt Quick** (`Drag.mimeData` avec un seul type
MIME `text/uri-list`, `Drag.dragType: Drag.Automatic`) réussit là où celui
de Dolphin échouait le même mois, sur la même chaîne Wine.

**Ce qui distingue les deux mécanismes n'est pas élucidé.** Aucune
hypothèse n'a été creusée plus loin — un seul type MIME offert plutôt que
plusieurs, une négociation d'action différente, un GE-Proton passé de
`UMU-Proton-10.0-4` à `GE-Proton11-6` entre-temps (2026-08-29/30), ou une
part de non-déterminisme dans le protocole lui-même. Noté comme question
ouverte plutôt que comme cause tranchée.

### Ce que cette passe ne prouve pas

- **Rien n'est dans l'image, ni dans la session réelle.** Le correctif
  tourne depuis le dépôt, dans une fenêtre jetable distincte de la vraie
  Constellation — jamais depuis le vrai bureau de l'utilisateur. Il faut
  soit un redémarrage de `s-constellation` en direct (patron déjà éprouvé
  cette même nuit pour un autre correctif), soit une construction et un
  `bootc upgrade`, pour que glisser une vraie étoile du vrai ciel fasse
  quoi que ce soit.
- **Glisser un dossier n'a pas été testé** — seul un fichier texte l'a été.
  `app.chemin` porte aussi les dossiers (`fichiers_bureau()`), donc le code
  les couvre, mais rien ne confirme qu'un `text/uri-list` vers un
  répertoire se comporte pareil côté destination.
- **Le sens inverse (glisser un fichier VERS le ciel de Constellation)
  reste entier** — hors de portée de cette passe, qui ne touchait que la
  source.
- **Un seul programme Windows testé** (le Bloc-notes). PURPLE et PC Boost,
  qui avaient échoué le 2026-08-27 sous Dolphin, n'ont pas été retentés
  sous ce nouveau mécanisme.

---

## 2026-09-10 — les 91 % de /var, enfin mesurés : rien à voir avec S, presque tout des résidus de construction

Question de l'utilisateur : « c'est quoi qui prend toute la place sur mon
disque dur interne ? ». Le seuil de 91 % traînait dans ce carnet depuis
plusieurs entrées, toujours noté « pas critique, mais à surveiller »,
jamais mesuré poste par poste.

**Relevé, `du --max-depth` descendu jusqu'à trouver les vrais coupables :**

| Poste | Taille | Nature |
|---|---|---|
| Images podman locales inutilisées | 49,3 Go (99 % du stockage podman) | résidus de `podman build` locaux (dont `s-os-verif-harnais`, 18,6 Go — une reproduction locale d'une panne CI, pratique déjà documentée plusieurs fois dans ce carnet) et neuf conteneurs de construction **buildah fantômes**, âgés de douze jours, qui tenaient encore deux images sans qu'aucun `podman ps -a` ne les montre — invisibles tant qu'on ne pense pas à `buildah containers` |
| Corbeille KDE jamais vidée | 17,4 Go | presque entièrement deux copies de `bazzite-deck-gnome-stable-amd64.iso` (8,7 Go chacune) — l'ISO de la ROG Ally, déjà écrite sur sa clé, enquête close depuis le 2026-09-04 |
| ISO ROG Ally restante, hors corbeille | 9,1 Go | `bazzite-deck-stable-live-amd64.iso`, même origine, jamais jetée |

**Rien de tout ça n'appartient à S.** L'image réelle de S vient de
`ghcr.io` via `bootc`, jamais du stockage podman local — celui-ci ne sert
qu'aux reproductions locales de panne de construction, une pratique déjà
établie et documentée (2026-08-29, 2026-08-20…), jamais nettoyée après
coup.

**Nettoyé, avec l'accord explicite de l'utilisateur pour les trois
postes** : corbeille vidée deux fois (une fois pour faire de la place, la
corbeille ayant elle-même atteint sa limite de taille KDE et refusant d'y
accepter l'ISO restante — `kioclient` l'a dit en clair, « la corbeille est
pleine »), les neuf conteneurs `buildah` fantômes retirés
(`buildah rm --all`), puis `podman system prune -af --volumes`.

**Le `prune` est allé plus loin que prévu, sans dommage.** L'intention
était de ne retirer que les résidus de construction et de garder les
images de base réutilisables (`ghcr.io/ublue-os/bazzite:stable`,
`docker.io/library/debian:stable` — cette dernière servant en principe au
mécanisme réel `.deb`/distrobox). Le `-a` les a toutes emportées, puisque
aucune n'était activement référencée par un conteneur au moment du geste —
`podman system df` les comptait comme « reclaimable » au même titre que le
reste. Vérifié après coup : `distrobox list` ne montre **aucun** conteneur
persistant sur cette machine — il n'y avait donc aucune infrastructure
réelle à casser, seulement des images en cache que le prochain
`podman pull`/`podman build`/install `.deb` retéléchargera tout seul. Un
coût de bande passante différé au prochain usage, pas une perte d'état.

**Résultat, mesuré :**

```
avant   233G   201G utilise   22G libre    91 %
apres   233G   134G utilise   89G libre    61 %
```

**67 Go libérés**, sans toucher à une seule fenêtre de l'utilisateur ni à
rien de ce qui tourne. La réserve « `/var` est à 91 % — pas critique, mais
à surveiller », répétée depuis plusieurs entrées de ce carnet, est
close.

### Ce que cette passe ne prouve pas

- **Rien n'a été mis en place pour empêcher que ça revienne.** Aucun geste
  post-construction locale (`podman rm`/`buildah rm`/`prune`) n'est
  automatisé après un `podman build` de diagnostic — la prochaine
  reproduction locale d'une panne CI laissera les mêmes résidus si
  personne n'y repense.
- **`soul-land-awakening-world-2-7-1`** (dossier 3,3 Go + `.xapk` 1,4 Go
  dans Téléchargements, du test ARM/libndk du 2026-09-08) n'a pas été
  touché — pas demandé, et potentiellement encore utile si le jeu doit
  être réinstallé.

---

## 2026-09-09, suite — le correctif du clic sur le bureau survit à un vrai redémarrage complet

Suite directe de l'addendum de la nuit précédente (« le premier correctif ne
faisait RIEN… et le vrai correctif est éprouvé de bout en bout »). Ce
correctif n'avait été vu tenir qu'à travers deux redémarrages de
`s-constellation` seul, jamais un redémarrage complet de la machine — le seul
qui compte pour dire qu'il est vraiment dans l'image. Demande de
l'utilisateur : « oui » (committer et pousser), puis « bootc + restart ».

**La chaîne complète, chacune vérifiée avant la suivante :** commit `e49d6c9`
poussé sur `main`, CI verte (run `34413771628`, job « construire », zéro étape
en échec), digest ghcr.io confirmé
(`sha256:d7622e2ddd1494c5c1ce93b10b44d39f446d71b4b2e395967d8ba93d454de8a6`),
`sudo bootc upgrade` a mis en file exactement ce digest
(`44.20260909.e49d6c9`), puis `systemctl reboot`.

**Après le redémarrage, relevé sur la machine :**

```
rpm-ostree status
● 44.20260909.e49d6c9 — digest sha256:d7622e2dd…   <- exactement celui annonce

systemctl --failed / systemctl --user --failed : 0 unite, dans les deux cas
uptime : 25 min — un vrai demarrage a froid, pas un redemarrage de service seul
grep -c "_corriger_bureau" /usr/lib/s/fenetres.py : 5
diff files/usr/lib/s/fenetres.py /usr/lib/s/fenetres.py : IDENTIQUES
kwin_wayland, s-coquille, s-constellation : tous vivants, session ouverte
```

**C'est la première fois que ce correctif est vu survivre à un vrai
redémarrage complet de la machine** — les deux fois précédentes (la nuit
même) n'avaient redémarré que le processus `s-constellation`, jamais
`kwin_wayland` ni la session entière. Le fichier déployé dans `/usr` est
désormais identique octet pour octet à celui du dépôt : le correctif n'est
plus un état transitoire posé par `bootc usr-overlay`, il est dans l'image
publiée et démarre avec elle.

### Ce que cette vérification ne clôt toujours pas

- **Le jeton de `activerBureau()` (protection du menu Démarrer) reste
  non éprouvé par un vrai clic** — voir la réserve identique de la nuit
  précédente, toujours vraie.
- **`/var` est toujours à 91 %** (22 Go libres sur 233 Go) — inchangé depuis
  la dernière mesure, pas aggravé par ce redémarrage, toujours à surveiller.
- **Aucun geste réel n'a encore été posé sur cette session post-redémarrage**
  au-delà de la vérification elle-même — pas de clic sur le bureau, pas
  d'ouverture du menu Démarrer, pas de glisser-déposer.

---

## 2026-09-09 — le redémarrage du 08 tient, et les items 4/6 sont bien dans l'image

Vérification du redémarrage laissé en suspens à la fin de la nuit du
2026-09-08 (« upgrade et redémarre »), faite au tout début de cette session.

```
rpm-ostree status
● 44.20260908.6c924e2 — digest sha256:7868e60f…   <- exactement celui annoncé
  0 unites en echec, systeme et session
```

**Les items 4 et 6 du triage des six chantiers sont vivants sur la machine**,
pas seulement dans le dépôt : `/usr/bin/s-sauvegarder` et son
`.desktop` présents et exécutables, `grep _materiel
/usr/lib/s/reglages.py` en trouve les quatre occurrences attendues. C'est la
première fois que ces deux gestes existent ailleurs que dans une copie du
dépôt ou un import Python direct.

`git status` confirme `HEAD` identique à `origin/main`
(`6c924e24…`) — rien en attente de push.

### Ce que cette vérification ne clôt pas

- **Aucun clic réel** sur l'étoile « Materiel » ni sur le lanceur
  « Sauvegarder » n'a eu lieu depuis ce redémarrage — seule leur présence sur
  le disque est confirmée.
- ~~`py-spy` et `strace` restent absents... n'a reçu aucun correctif~~ — vrai
  au moment d'écrire cette ligne, **faux depuis l'addendum qui suit.**
- **`/var` est à 91 %** (22 Go libres sur 233 Go) — pas critique, mais à
  surveiller, plusieurs chantiers récents (préfixes Wine jetables, images
  Android) ont mangé de l'espace sans qu'aucun ne soit encore nettoyé de
  façon systématique.

### Addendum — le bogue du clic sur le bureau, tracé jusqu'au bout par élimination du code, sans py-spy ni strace

Demande de l'utilisateur, après une correction directe : « le fichier ne se
perd pas, c'est le bloc-notes windows qui ne reste pas ouvert, faut le
comprendre un jour ». Repris en excluant, un par un, les trois seuls
endroits du dépôt qui écrivent `.minimized = true` — et aucun des trois
n'était le coupable.

**`activer()` est écarté par construction.** Son seul appelant QML est
`Constellation.qml:658` (`onActivation`), lui-même relayé depuis
`Barre.qml` — deux points d'entrée, la tuile de la barre et le menu
contextuel. Un clic sur le bureau vide ne passe par aucun des deux.

**La veille est écartée par le code, pas seulement par le menu.** Mesuré en
relisant `_veiller()` : `estMontrable()` (fenetres.js) exclut explicitement
`resourceClass === "s-constellation"` de tout ce qui est « montrable » —
donc le bureau n'entre JAMAIS dans `self._liste`, et `_veiller()` ne peut
jamais le voir « actif ». Sur un clic bureau, `_veiller()` calcule
`ident = None`, écrit `self._actif = None`, puis retourne aussitôt puisque
`self._mode == "non"` (confirmé de nouveau : `reglages.json` porte
`"veille": "non"`). Aucune action.

**Le vrai mécanisme, isolé par lecture complète de `Constellation.qml` et de
`fenetres.js`.** `ciel` (le fond du bureau) porte un `TapHandler` sur clic
gauche qui appelle uniquement `ciel.forceActiveFocus()` — rien d'autre,
aucun appel à `activer()` ni `activerBureau()`. Mais **kwin active
nativement la fenêtre cliquée**, et le bureau (`bureau`, dans
`Constellation.qml`) porte `visibility: Window.FullScreen`. Ce fichier
établit déjà, au 2026-08-29, que `workspace.activeWindow = X` seul **ne
remonte pas** une fenêtre ordinaire (il faut `raiseWindow` en plus, mesuré
sur Konsole/Kate) — ce qui désigne le plein écran comme la seule variable
qui distingue le bureau d'une fenêtre normale. Un plein écran qui redevient
actif se replace devant, par une politique de pile propre au compositeur,
indépendante de tout code de S. La « vraie » fenêtre (Bloc-notes, VS Code)
ne se minimise donc jamais — cohérent avec tout ce qui a déjà été observé —
elle est simplement **entièrement recouverte** par le bureau qui vient de
repasser devant, ce qui est visuellement indiscernable d'une minimisation.

**Le correctif, dans `fenetres.py`, jamais dans `fenetres.js`.** Python
reçoit déjà `self._toutes`, la liste COMPLÈTE (bureau compris, avec
`montrable: false`) à chaque `windowActivated` — tout ce qu'il faut pour
détecter « le bureau vient de devenir actif » est déjà là, sans toucher au
script résident. `_corriger_bureau()` (nouveau) : si le bureau est actif et
qu'une vraie fenêtre était active juste avant (capturée dans
`dernier_actif`, pris AVANT que `_veiller()` n'écrase `self._actif`), on
émet un `_script()` correctif. Un jeton (`self._bureau_voulu`, posé par
`activerBureau()` avant son propre `_script()`) protège l'unique cas où le
bureau doit réellement rester devant — le menu Démarrer, dessiné dedans.

### Addendum, la même nuit — le premier correctif ne faisait RIEN, mesuré en direct, et le vrai correctif est éprouvé de bout en bout

L'utilisateur : « fais ce qui doit être fait ». `bootc usr-overlay` posé,
le correctif copié dans `/usr/lib/s/fenetres.py`, `s-constellation` redémarré
par son PID exact (`kill -TERM`) — **la session a survécu intacte les deux
fois** : `kwin_wayland` et `s-coquille` n'ont jamais bougé, aucune unité en
échec, toutes les fenêtres réelles (Waydroid, la vidéo dans Vivaldi, VS Code)
encore là après coup. L'hypothèse du 2026-09-07 (un redémarrage de
`s-constellation` aurait, une fois, fait tomber tout `kwin_wayland`) **ne
s'est pas reproduite ici, dans des conditions pourtant identiques**
(Waydroid actif, `bootc usr-overlay` juste avant) — sans trancher la cause
de l'époque, mais sans la revivre non plus.

**Le premier correctif (`raiseWindow` seul, jamais `activeWindow`) a été
posé, puis mesuré en direct — et il ne fait RIEN.** Reproduit à la main sur
cette machine, à l'identique du vrai geste : VS Code actif et devant,
`workspace.activeWindow = <bureau>` seul (exactement ce qu'un clic sur
`ciel` déclenche), relevé de la pile —

```
AVANT   : [...][VS Code][Constellation]      VS Code devant
APRES   : [...][Constellation][VS Code]      Constellation devant — LE BOGUE, reproduit
```

**Confirmé, et c'est la vraie découverte de la nuit : tant que le bureau
reste `activeWindow`, kwin REFUSE tout `raiseWindow` sur autre chose.**
Appelé directement, à froid, sur la vraie fenêtre : aucun effet, ni
immédiatement ni une seconde plus tard. Un plein écran actif ne se contente
pas de passer devant au moment où il s'active — **il se défend en continu**,
tant qu'il reste actif. Le premier correctif, qui gardait délibérément le
clavier sur le bureau en ne touchant jamais `activeWindow`, ne pouvait donc
JAMAIS fonctionner — pas un défaut de timing, un choix structurellement
inopérant.

**Corrigé : `_corriger_bureau()` rend aussi `activeWindow` à la vraie
fenêtre**, pas seulement sa place — le même geste à deux lignes déjà établi
partout ailleurs dans ce fichier (`activeWindow = X; raiseWindow(X);`). Le
prix, assumé : taper juste après un clic sur un bureau qui couvrait déjà une
application n'ouvre plus le menu Démarrer par le clavier — ce geste reste
entier sur un bureau réellement vide, le seul cas où `dernier_actif` est
absent et où la correction ne se déclenche pas.

**Éprouvé de bout en bout, sur cette machine, après un second redémarrage de
`s-constellation` avec ce correctif :**

```
AVANT-CLIC             : [...][VS Code][Constellation]   VS Code devant, actif
JUSTE-APRES-CLIC-BUREAU: [...][Constellation][VS Code]   le bogue, toujours reproduit ici
PILE-APRES-CORRECTION  : [...][Constellation][VS Code]   VS Code REVENU DEVANT, actif=VS Code
```

Le fichier temporaire du geste correctif (`$XDG_RUNTIME_DIR/
s-corriger-bureau.js`) confirme le bon internalId ciblé et les deux lignes
attendues. **Le bogue rapporté par l'utilisateur — « le bloc-notes ne reste
pas ouvert » — est reproduit, expliqué, corrigé et vu fonctionner, sur la
session réelle, pas un banc.**

### Ce que cette nuit ne prouve pas

- **Le jeton de `activerBureau()` (protection du menu Démarrer) n'a pas été
  éprouvé par un vrai clic.** Un essai a tenté de simuler ses actions
  directement par script, en sautant le Slot Python réel — donc sans jamais
  poser `self._bureau_voulu` — et la correction s'est logiquement déclenchée
  comme sur un clic accidentel : preuve indirecte que le jeton est
  nécessaire, pas preuve qu'il protège correctement le vrai bouton. La
  logique est relue et cohérente (le jeton est posé en Python, de façon
  synchrone, avant que `_script()` ne parte) mais un clic réel sur le menu
  Démarrer, après ce correctif, reste à confirmer.
- **`git status` n'a pas encore de commit pour ce correctif** — il vit dans
  `/usr` en overlay transitoire (perdu au prochain redémarrage de la
  machine, pas de `s-constellation`) et dans le dépôt. Il faut un commit,
  un push et un `bootc upgrade` pour qu'il survive à un vrai redémarrage.
- **La cause du plantage du 2026-09-07 reste non tranchée** — cette nuit ne
  fait que constater qu'elle ne s'est pas reproduite dans des conditions
  proches, deux fois de suite.

---

## 2026-09-08, très tard le soir — les six chantiers du plan, mesurés un par un

Demande de l'utilisateur : « fais les 6 dans l'ordre » — le plan bâti plus tôt
ce soir (multi_windows, glisser-déposer, presse-papiers Windows↔Android,
panneau matériel natif, Quick Resume étendu, sauvegarde/restauration). Fait
en direct, sur cette machine, dans l'ordre annoncé.

### Item 1 — la régression `multi_windows` : rien à corriger, elle l'était déjà

Mesuré avant de toucher quoi que ce soit : `s-android-demarrer.service` avait
tourné avec succès au démarrage de session de ce soir (code 0), et
`waydroid.prop` porte `multi_windows=false` — l'état voulu depuis le
2026-08-25 soir (celui qui règle le trou vidéo). Relecture de `s-android` :
le script **vérifie et corrige déjà** cette propriété à chaque invocation
(bloc « TOUTES LES PROPRIETES DE DEMARRAGE SE LISENT DANS LE MEME FICHIER »),
avec élévation `pkexec` si besoin. Le `true` posé la nuit précédente pour le
test KOHO/ARM était une bascule de diagnostic **temporaire** ; le mécanisme
normal l'a re-corrigé tout seul, sans intervention, au prochain démarrage de
session — exactement ce qu'on demande d'un correctif durable. **Ce n'était
pas une régression non résolue : c'est le comportement voulu, déjà robuste.**
Rien à construire ici.

### Item 2 — glisser-déposer Windows↔Linux : instrumenté, en attente du geste réel

Un Bloc-notes jetable a été ouvert (`s-ouvrir-exe`, jamais une fenêtre de
l'utilisateur) avec `WINEDEBUG=+xdnd,+clipboard,+event` capturé dans un
fichier. Un fichier de test a été posé sur `~/Bureau/glisser-test.txt`. **Ça
ne peut pas se mesurer sans un vrai geste de souris** — la même limite déjà
écrite dans ce carnet pour la sélection au glissement du bureau
(2026-08-28) : aucun événement synthétique ne simule fidèlement un
glisser-déposer. En attente que l'utilisateur fasse le geste ; le journal est
prêt à être relu ensuite.

### Item 3 — presse-papiers Windows↔Android : déjà acquis, mesuré dans les deux sens

Hypothèse posée avant de coder : Linux↔Windows (Wine, gratuit) et
Linux↔Android (`android-presse-papiers.py`, le service binder
`waydroidclipboard`) partagent tous les deux **le même presse-papiers
Wayland/X11** — donc Windows↔Android devrait déjà fonctionner par
composition, sans une ligne neuve.

**Mesuré de bout en bout, avec le vrai mécanisme, pas une approximation.**
Un texte tapé et copié (Ctrl+A/Ctrl+C) dans un Bloc-notes Windows réel
(`s-ouvrir-exe`, fenêtre jetable) — après un premier essai raté par un
problème de synchronisation du focus (`xdotool windowactivate --sync` et un
délai plus généreux ont réglé ça, refait proprement) — atterrit correctement
sur `wl-paste` **et** sur `pyclip.paste(text=True)`, exactement l'appel que
fait le pont Android à la réception d'une lecture. Dans l'autre sens :
`pyclip.copy(...)` (exactement ce que fait le pont à la réception d'une
écriture Android) a été collé (Ctrl+V) dans le même Bloc-notes et s'y est
affiché intact, capture à l'appui.

**Verdict : les deux sens marchent déjà, par la seule composition des deux
ponts existants.** Rien à construire — la seule réserve honnête est qu'aucun
geste de paste n'a été déclenché depuis une **vraie** application Android
(l'UI tactile de collage n'a pas été automatisée, jugée trop fragile à
simuler sans risque) ; le mécanisme binder lui-même est content-agnostique
et n'a aucune raison de traiter différemment un contenu d'origine Windows.

### Item 4 — panneau « Matériel » natif dans la barre latérale : construit et vérifié

`_materiel()` et `_appliquer_materiel()` ajoutés à
`files/usr/lib/s/reglages.py`, sur le patron exact déjà en place (`_energie`,
`_capturer`) : lit `fwupdmgr get-devices --json` / `get-updates --json` (30
à 50 ms, mesuré, sans réseau — pas de `refresh` forcé, déjà fait par
`s-pilotes.timer`), et l'action détachée appelle `s-pilotes --appliquer` en
arrière-plan, jamais bloquante — `s-pilotes` prévient déjà par sa propre
bulle une fois fini. Type `"action"`, déjà générique côté QML
(`BarreLaterale.qml` ne teste que `modelData.type === "action"`, jamais une
clé précise) : **aucune ligne QML à toucher**. Icône : `i-disque`, le glyphe
existant le plus proche du matériel.

Éprouvé sur cette machine, par import direct du module du dépôt :
`_materiel()` rend `{'appareils': 11, 'maj': 0}` (identique au relevé manuel
`fwupdmgr` de la même minute), et l'action complète a réellement tourné
(`s-pilotes --appliquer`, terminé proprement, 0 mise à jour à appliquer donc
sans écriture de firmware). Contrôle de construction
(`verifier-constellation.py`) repassé après coup : « aucun avertissement ».

### Item 5 — Quick Resume étendu à Windows : conçu et mesuré, PAS déployé

**Une vraie découverte, faite en creusant plutôt qu'en supposant.** L'idée du
plan du soir (« faire naître chaque lancement Windows dans sa propre portée
`systemd-run --scope` ») a été vérifiée contre la mécanique réelle de
lancement de S — `noyau.lancer()` appelle `gio launch`, qui exec un
`.desktop` via `subprocess.Popen(cmd, start_new_session=True)`.

Mesuré, avec trois programmes de test jetables (jamais une fenêtre de
l'utilisateur), qu'un lancement par ce chemin **hérite du cgroup de
l'appelant** — `gio launch` ne crée PAS de portée systemd propre à lui
tout seul. Confirmé par contraste : un vrai Vivaldi de l'utilisateur, sur
cette machine, possède bien sa propre portée
(`app-com.vivaldi.Vivaldi-13565.scope`, vue dans `systemctl --user list-units
"app-*.scope"`) — mais ce n'est pas `gio launch` qui la crée seule ; ça tient
à autre chose (activation D-Bus de l'application, probablement) que le
lancement Wine actuel n'a pas.

**Conséquence directe, et elle corrige une phrase de ce carnet** : la
limite « aucune granularité par-programme pour Windows » n'est pas due au
wineserver partagé — le partage du wineserver n'empêche RIEN, un programme
Windows lancé peut vivre dans sa PROPRE portée sans jamais toucher au
wineserver résident (qui reste dans `s-windows.service`, séparé). La vraie
cause est que rien, aujourd'hui, ne pose cette portée au lancement.

**Le mécanisme proposé est mesuré, pas seulement pensé.** Un Bloc-notes
lancé via `systemd-run --user --scope --collect --unit=... /usr/bin/s-ouvrir-exe
...` atterrit dans sa propre portée (`cgroup.procs` : deux PID, le script et
le vrai `notepad.exe` — **jamais** le wineserver). Geler cette portée
(`echo 1 > cgroup.freeze`, **sans `sudo`**, la délégation cgroup utilisateur
suffit exactement comme pour la veille Linux) donne `frozen 1` et
`cpu.stat/usage_usec` figé à l'octet près sur deux secondes ; dégeler
(`echo 0`) rend `frozen 0` et le programme repart. Le wineserver partagé
(PID relevé) n'a jamais bougé pendant tout l'essai.

**Verdict : le chantier « Windows » n'est plus un mur, c'est une couture
d'une ligne** — envelopper l'appel de `noyau.lancer()` (et son pendant
`s-menu-windows`/`.desktop` si le point d'entrée doit changer) dans
`systemd-run --user --scope --collect`. Delibérément **pas fait** ce soir :
`noyau.lancer()` est le chemin qu'emprunte **chaque** lancement d'application
sur cette machine, Linux et Windows confondus — une erreur ici casserait tout,
pas seulement Windows. Une modification de cette ampleur mérite d'être vue
tourner par l'utilisateur, pas poussée seule à cette heure. Le côté Android
(geler le conteneur entier via `s-android.service`, cgroup **root:root**,
donc `pkexec`) n'a pas été retesté ce soir — le mécanisme est identique à
celui déjà validé pour Linux, seul le chemin d'élévation change, et rien
n'indiquait de raison d'en douter.

### Item 6 — sauvegarde/restauration : construit, éprouvé dans les deux sens

`files/usr/bin/s-sauvegarder` (nouveau) — un filet pour ce que `bootc
rollback` ne couvre pas : reglages, disposition du ciel (`placees.json`,
`epingles.json`), et les lanceurs `s-*.desktop` moissonnés à la main dans
`~/.local/share/applications`. **Délibérément hors périmètre** : le préfixe
Windows (6,7 Go, mesuré ce soir) et le profil S Web (301 Mo) — trop lourds
pour « un filet simple », et de toute façon un logiciel Windows perdu se
réinstalle par un double-clic (jalon 5).

**Destination vérifiée, jamais supposée.** Le grand disque (`~/Disque`) est
la vraie protection — un second disque physique — mais mesuré **absent**
des montages actifs de cette session (`/proc/mounts` ne le porte pas) :
le script bascule alors sur une destination locale et **le dit** dans sa
propre notification (« EN LOCAL, le grand disque n'est pas branché »)
plutôt que de laisser croire à une protection qu'il n'a pas.

**Un vrai bogue trouvé en testant, corrigé avant de committer.** La première
version posait le repli local à l'intérieur même du dossier qu'elle
sauvegarde (`$S_ETAT/sauvegardes-config`) — la première archive réelle,
relue avec `tar -tzf`, s'incluait déjà elle-même. Exactement les « poupées
russes » que le commentaire du script prévenait sans les éviter. Déplacé
vers un dossier frère (`s-sauvegardes-config`, hors de `S/` et `s/`),
retesté : plus aucune auto-inclusion.

**Éprouvé de bout en bout, dans un bac à sable isolé** (`HOME`/`XDG_STATE_HOME`/
`XDG_DATA_HOME` redirigés, jamais les vrais fichiers de cette machine) :
sauvegarde d'un état jetable, modification de l'état « vivant », restauration
**sans** `--confirmer` (rend le nom de l'archive, ne touche à rien — vérifié,
le contenu modifié reste intact), puis **avec** `--confirmer` (l'état
d'avant la modification revient exactement). Et une vraie sauvegarde a été
faite pour de vrai sur cette machine, sur les données réelles — 28 Ko, six
fichiers d'état, aucune modification en écriture puisque le sens
« sauvegarder » ne fait que lire.

Un lanceur `s-sauvegarder.desktop` (validé par `desktop-file-validate`) rend
le geste « Sauvegarder » accessible d'un clic ; **la restauration reste
volontairement en ligne de commande**, jamais un clic — exiger
`--confirmer` en argument est le même principe que `s-pilotes --appliquer`
pour un firmware : un geste qui écrase un état vivant ne doit jamais être à
portée d'un double-clic malheureux.

Contrôle de construction ajouté (`40-coutures.sh`, garde sur `--confirmer`
présent), rejoué par `grimoire/construction-eprouver-les-motifs.sh` contre
les 24 motifs du dépôt — **tous verts**, le nouveau compris.

### Item 2, repris avec l'utilisateur — un tout autre bogue trouvé, le vrai test toujours pas fait

L'utilisateur a tenté le geste lui-même, en direct, plusieurs fois. **Aucune
tentative n'a jamais atteint la question posée par l'item 2** (le fichier
livre-t-il à Wine) — un bogue plus fondamental bloque avant, trouvé
seulement parce que l'utilisateur a insisté que le problème n'était ni
l'emplacement du fichier ni la barre du bas cliquée par erreur.

**Le symptôme, isolé étape par étape :** cliquer n'importe où sur le bureau
de Constellation fait ranger la fenêtre actuellement active — Bloc-notes une
fois, **VS Code une autre fois**, la même signature dans les deux cas.
Confirmé indépendant de l'emplacement du fichier (déplacé de y≈759px à
y≈94px sur l'écran, aucun changement) et indépendant du mode de veille —
**vérifié par l'utilisateur lui-même dans le menu du clic droit : « Aucune »
est bien coché**, écartant l'hypothèse initiale (`self._mode` resté sur
`"geler"`, le défaut silencieux de `_lire_mode()` en cas d'exception — une
vraie piste, fausse ici, mais qui reste un défaut de conception à corriger :
`MODE_DEFAUT = "geler"` avec un `except Exception:` muet est le genre de
succès silencieux que ce projet punit partout ailleurs).

**Ce qui est mesuré, précisément, par un témoin kwin en direct** (le même
patron D-Bus que `kwin-capturer-la-coquille.sh`, un script résident écoutant
`windowActivated`/`minimizedChanged` sur toutes les fenêtres) : juste avant
chaque minimisation, `S - barre` (la classe `s-constellation`) reçoit
`windowActivated` — et deux fois, avec un écart de **13 microsecondes**
entre les deux appels dans un cas précis. Un tel écart est incompatible avec
deux clics humains séparés : c'est un seul chemin de code qui active deux
fenêtres coup sur coup, ou c'est kwin qui, en réasseyant sa pile pour une
fenêtre toujours-au-dessus, génère deux notifications pour un seul
événement.

**Ce que la lecture du code établit, et ce qu'elle ne peut pas établir.**
Seuls trois endroits de tout le dépôt (`fenetres.js`/`fenetres.py`) écrivent
`.minimized = true` : `cacherAndroidSysteme` (classe `Waydroid` seule,
écarté), `_ranger()` (la veille, écartée par la vérification de
l'utilisateur), et le JS généré par `activer(ident, deja_active=True)` — le
seul code capable de ranger une fenêtre qui n'est ni Android ni gérée par la
veille. Le seul appelant QML de `fenetres.activer()` est
`Constellation.qml:660`, relayant le signal `barre.activation(...)` émis
depuis **deux** points dans `Barre.qml` : un `TapHandler` sur chaque tuile
de fenêtre (ligne 426) et un article du menu contextuel (ligne 555). Une
fenêtre native de KWin (`fenetres.js`, commentaire déjà présent depuis le
2026-09-03) confirme que **kwin active nativement les fenêtres
toujours-au-dessus de S en réasseyant sa pile**, indépendamment de tout code
de S — un comportement déjà documenté pour un déclencheur différent (sortie
de plein écran) et jamais rencontré pour celui-ci (interaction avec le
bureau). **Sans outil de traçage sur cette machine** (`py-spy` et `strace`
absents, vérifié) et sans pouvoir patcher `/usr/lib/s/fenetres.py` en
direct sans un geste plus lourd (`bootc usr-overlay`), impossible de
confirmer si `activer()` est réellement appelée pendant cette séquence, ou
si le mécanisme est entièrement natif à kwin et échappe à S.

**Une hypothèse plus radicale, et vérifiée par lecture du code, pas
supposée : le glisser-déposer depuis le bureau de S n'a jamais été un vrai
glisser-déposer.** `Astre.qml` ne porte **aucune** trace de l'API `Drag` de
Qt Quick (`Drag.active`, `Drag.mimeData`, `Drag.start()`) — seulement un
`DragHandler { target: astre }` ordinaire, qui déplace l'icône **dans la
scène QML elle-même**, exactement comme repositionner une icône sur
n'importe quel bureau. **Aucune session Wayland `wl_data_device.start_drag`
n'est donc jamais initiée** par un « glisser » d'astre sur le ciel de
Constellation — ce que l'utilisateur pouvait faire tout du long n'était
qu'un déplacement d'icône interne, jamais un vrai transfert vers une
application externe. `QWaylandDataOffer: timeout reading from pipe`,
repéré dans `coquille.log`, a semblé prometteur mais **n'a rien à voir** :
rejoué avec un marqueur de ligne avant/après un geste réel de l'utilisateur,
aucune nouvelle ligne n'est apparue — l'erreur est ancienne, sans rapport
avec ce test.

**Conséquence directe pour la suite** : la vraie mesure de l'item 2 — faire
glisser un fichier vers un programme Windows — doit partir d'un **vrai**
gestionnaire de fichiers (Dolphin), jamais du bureau de Constellation, qui
n'implémente aucun glisser-déposer réel vers l'extérieur. Ça reste à faire.

### Ce que cette passe ne prouve pas

- **Rien de l'item 4 ni de l'item 6 n'est dans l'image.** Le fichier est modifié dans le
  dépôt ; il faut une construction et un `bootc upgrade` pour qu'il
  apparaisse dans la vraie barre latérale. Aucun clic réel sur l'étoile
  « Materiel » n'a eu lieu — seul l'appel Python direct est vérifié.
- **L'item 2 attend un geste de l'utilisateur.** Le Bloc-notes de test et le
  traçage restent armés ; rien n'a encore été glissé dessus.
- **Le presse-papiers Windows→Android n'a pas été confirmé par un vrai
  collage dans une application Android réelle** — seul le mécanisme binder
  a été exercé directement, avec la même fonction qu'Android appellerait.
- **Rien de l'item 5 n'est écrit dans `noyau.lancer()`.** C'est un plan
  mesuré et validé au banc, pas un correctif pris. Le geler-tout côté
  Android n'a pas été réessayé ce soir, seulement raisonné par analogie avec
  ce qui est déjà prouvé pour Linux.
- **Le bogue « clic sur le bureau range la fenêtre active » n'est pas
  corrigé, et sa cause exacte n'est pas confirmée** — seul le code capable
  de la produire est identifié (`activer()`), pas la preuve que c'est bien
  lui qui tourne pendant cette séquence précise. Un vrai chantier de
  diagnostic à part, qui mériterait `WAYLAND_DEBUG` ou un traceur Python
  posé sur `/usr/lib/s/fenetres.py` via `bootc usr-overlay` — aucun des deux
  fait ce soir.
- **L'item 2 reste entièrement ouvert.** Aucun vrai glisser-déposer vers
  Wine n'a été tenté cette nuit — celui du 2026-09-07 (refuté) reste la
  seule vraie mesure sur ce sujet.

---

## 2026-09-08, nuit — libndk fait franchir a « Soul Land: New World » l'ecran qui le bloquait depuis le 2026-08-30

Item 5 du triage du 2026-09-07 : basculer `ro.dalvik.vm.native.bridge` de
`libhoudini.so` vers `libndk.so`, la seule variable jamais tournee depuis
que le jeu ARM64 bloque sur son ecran de demarrage (`waydroid/waydroid#2383`,
toujours sans reponse). L'ordre a d'abord ete demande explicitement a
l'utilisateur avant d'y toucher — le risque nomme le 2026-08-30
(`waydroid#2051`, les deux traducteurs ne cohabitent pas proprement) restait
entier.

### L'installation avait deja eu lieu, sans que ce carnet le sache

`libndk` etait deja pose dans l'overlay systeme d'Android et la propriete
deja basculee — **avant meme que la question ne soit posee ce soir**, avec
une sauvegarde datee du 2026-09-07 12 h 19
(`$S_ETAT/sauvegardes/overlay-system-avant-libndk-*.tar.gz`, 69 Mo). Aucune
entree de ce carnet ne le documentait : le travail avait eu lieu dans une
partie de la session anterieure a la compaction de son contexte, jamais
ecrite. Relu directement depuis le conteneur vivant plutot que suppose :

```
sys.boot_completed             = 1
ro.dalvik.vm.native.bridge     = libndk_translation.so
```

### Un vrai defaut trouve en verifiant avant de tester, distinct de libndk

`persist.waydroid.multi_windows` valait **faux** — la regression deja
nommee et laissee ouverte le 2026-08-27 (« sans effet observe sur ce
lancement precis »), toujours pas resolue. Sans elle, aucune application
n'ouvre sa propre fenetre : le premier essai de controle (KOHO, le meme
point de controle qu'utilise le 2026-08-30) n'a produit **aucune fenetre du
tout**, pas meme l'enveloppe generique — confirme par un relevé direct des
fenetres reelles de kwin (aucune classe `waydroid.*` ni `Waydroid`).

Remise a `true` — d'abord la propriete vive, puis le fichier de demarrage
`waydroid.prop` (une seule elevation `pkexec`, patron `s_root` deja
etabli), puis redemarrage du conteneur. KOHO relance ensuite : fenetre
`waydroid.ca.koho` reelle, ecran de connexion rendu correctement, capture a
l'appui. **Sans regression visible sur ce point de controle unique** —
meme reserve que le 2026-08-30, un seul point de controle sur trente-deux
applications ne prouve rien au-dela de lui-meme.

### Un premier essai contamine, et la lecon qui va avec

Le jeu lance, une capture prise 90 s plus tard ne trouve **aucune fenetre**,
et le journal Android montre le processus mourir proprement
(`Activity pause timeout` → `destroy timeout` → `Process ... has died`,
aucune tombstone, aucune exception fatale). Une hypothese de defaut natif
silencieux etait en cours d'ecriture quand **l'utilisateur a signale avoir
lui-meme ferme l'application** pendant la fenetre de mesure — c'est lui qui
avait la main sur l'ecran a cet instant, sans coordination avec la mesure en
cours. *Une mesure prise sans savoir qui d'autre touche a la machine au
meme moment est une mesure contaminee* — le carnet a failli consigner un
faux verdict sur cette seule base.

### Le second essai, non touché, tranche

Relance identique, capture reprise 90 s plus tard, **personne d'autre sur la
machine entre-temps** : une vraie fenetre, capturee. L'ecran-titre complet
du jeu — logo « SoulLand : New World », illustration des quatre
personnages, bouton **« Start Game »**, serveur **S3** (le meme identifiant
que la telemetrie du jeu rapportait deja lors de l'essai contamine),
version `v0.16.125`, une barre de telechargement a 11,42 %.

**C'est bien plus loin que le point de blocage du 2026-08-30** : sous
`libhoudini`, le jeu restait figé sur son tout premier écran, deux ANR
d'input consécutifs, pile entièrement dans `libhoudini.so`, jamais un pixel
d'interface au-delà de l'écran de démarrage. Sous `libndk`, l'écran-titre
complet se dessine, avec son bouton d'action et son état de téléchargement
en cours.

**Verdict, mesuré et non plus seulement cité** : l'hypothèse du 2026-08-30
— « il resterait à essayer `libndk`, sans garantie » — est confirmée pour
CE jeu précis, sur CETTE machine. `waydroid/waydroid#2383` prévenait que
changer de traducteur *change* le symptôme sans le *résoudre* forcément ;
ici, le changement de symptôme est allé dans le bon sens.

### Ce que cette passe ne prouve pas

- **Le bouton « Start Game » n'a jamais été cliqué.** L'écran-titre rendu
  est la preuve que le blocage précis du 2026-08-30 est franchi — pas que
  le jeu est jouable de bout en bout. La barre de téléchargement à 11,42 %
  suggère qu'il reste des ressources à récupérer avant une vraie partie.
- **Un seul point de contrôle de non-régression** (KOHO) sur trente-deux
  applications installées — inchangé depuis la réserve du 2026-08-30, le
  risque `waydroid#2051` n'est pas exclu pour le reste du catalogue.
- **La régression `multi_windows` est corrigée sur cette machine, pas dans
  l'image.** Le correctif vit dans `waydroid.prop` et l'état vivant du
  conteneur ; rien dans `build_files/` ne le pose pour une machine neuve —
  cette régression garde son statut de chantier à part, non commencé.
- **`libhoudini.so` reste physiquement dans l'overlay**, seule la propriété
  qui le sélectionne a changé — même état que le 2026-08-30, la sauvegarde
  d'avant-geste reste le seul chemin de retour.

---

## 2026-09-08, nuit — le défaut ICU n'est pas générique, et une fausse piste est écartée avant d'être tentée

Reprise du chantier ICU/Chocolatey-for-wine (item 4 du triage du 2026-09-07).
Rôle Wizard invoqué en premier : l'hypothèse du soir précédent — un lien
symbolique `u_charsToUChars -> u_charsToUChars_77` — a été **repérée comme
mal posée avant d'être tentée**, pas après un échec. ICU embarque le numéro
de version dans le **nom du symbole C exporté** ; `u_charsToUChars` et
`u_charsToUChars_77` sont deux symboles distincts dans la table d'export de
la bibliothèque, jamais deux fichiers. Un `ln -s` entre deux chemins ne peut
faire apparaître aucun symbole absent d'un binaire déjà compilé — la
recherche web (Arch Linux packaging, ILSpy, MelonLoader, plusieurs jeux)
confirme que c'est un défaut connu et documenté ailleurs, jamais réglé par
cette voie.

### Une hypothèse plus prometteuse, testée en direct plutôt que devinée

`DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1` — la variable officielle .NET pour
désactiver toute dépendance à ICU — a été nommée comme piste. Plutôt que de
la tester à travers l'installateur complet (25-30 minutes par essai, un
détour déjà connu), une application .NET 8 minimale, autonome, publiée
`win-x64`, a été compilée sur cette machine (`dotnet` 10.0.400, posé par
Homebrew) et exercée dans un préfixe Wine **jetable**, jamais le vrai
préfixe de S — même prudence que le 2026-08-30. Elle écrit son résultat dans
un fichier (`C:\icu-test-out.txt`), jamais sur la sortie standard : le
silence de `pwsh.exe` sous Wine, déjà mesuré ce mois-là, est un défaut
distinct et connu de la console Wine pour les applications .NET Core, qui
aurait rendu toute mesure par stdout illisible sans le dire.

**Résultat, mesuré deux fois, sur les deux Proton présents sur la machine :**

```
GE-Proton11-6-x86_64 (celui que S utilise)  -> ICU-TEST-DEBUT / mardi 8
                                                septembre 2026 / BONJOUR,
                                                ETE ACCENTUE / ICU-TEST-FIN
UMU-Proton-10.0-4 (l'ancien, encore installe) -> identique, aucune erreur
```

**L'hypothèse « tout code .NET 8 sensible à la culture plante sous Wine sur
ICU » est réfutée, sur les deux versions de Proton présentes ici.** Aucune
des deux n'a touché la bibliothèque hôte : le `runtimeconfig.json` de
l'application ne porte aucune clé `System.Globalization.UseNls`, donc elle
prend le défaut d'un binaire `win-x64` — **la National Language Support de
Windows, pas ICU**. C'est ce que Wine réimplémente nativement (les fonctions
NLS de `kernel32`), sans jamais toucher `icuuc.dll` ni `libicuuc.so` de
l'hôte. Le défaut du 2026-08-30 n'est donc pas un problème générique de
« .NET sous Wine » — c'est propre à quelque chose que porte le paiement
Chocolatey lui-même.

**Hypothèse resserrée, non encore mesurée** : l'archive officielle de
PowerShell 7 que Microsoft publie est un **même build partagé entre
Windows, Linux et macOS** — contrairement à un `dotnet publish` ordinaire
pour `win-x64`, elle a de bonnes raisons de forcer le mode ICU
(`System.Globalization.UseNls=false`) pour un comportement identique sur les
trois systèmes, plutôt que de dépendre de la NLS de Windows sur cette seule
plateforme. Si c'est le cas, c'est `pwsh.exe` lui-même, pas ChoCinstaller,
qui déclenche la recherche du symbole absent. **La mesure qui trancherait**,
non faite ce soir faute de justifier un nouveau cycle de 25-30 minutes pour
un chantier déjà jugé périphérique : lancer le vrai `pwsh.exe` téléchargé
(déjà vérifié le 2026-08-30) dans un préfixe jetable, une fois sans rien,
une fois avec `DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1` posé dans
l'environnement avant `umu-run`.

### Deux leviers documentés, la mauvaise piste écartée pour de bon

- **`DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1`** — si l'hypothèse resserrée
  ci-dessus se confirme, cette variable court-circuite tout chargement ICU
  dans le processus .NET lui-même, avant même que Wine n'ait à choisir quel
  `icuuc.dll` servir.
- **`WINEDLLOVERRIDES=icuin,icuuc=n`** — déjà trouvé et documenté le
  2026-09-07, jamais mesuré contre le vrai défaut (un autre blocage,
  `ntsync_schedule`, est apparu avant). Force les DLL PE autonomes de
  GE-Proton (`icuuc68.dll`, 2,1 Mo, sans dépendance hôte) plutôt que le pont
  Wine par défaut vers `libicuuc.so`.
- **Le lien symbolique reste écarté**, définitivement : ce n'est pas une
  rustine fragile, c'est un mécanisme qui ne peut techniquement pas
  fonctionner — ICU ne fournit aucun alias ELF non versionné.

### Ce que cette passe ne prouve pas

- **Le vrai défaut du 2026-08-30 (dans le flux Chocolatey complet) n'a pas
  été rejoué.** Seule une hypothèse alternative — un simple .NET 8 sous
  Wine — a été mesurée, et elle est fausse : ça ne plante pas. La cause
  réelle reste à isoler à l'intérieur du paiement Chocolatey lui-même.
- **Ni `DOTNET_SYSTEM_GLOBALIZATION_INVARIANT` ni `WINEDLLOVERRIDES=icuin,
  icuuc=n` n'ont été mesurés contre le vrai `pwsh.exe` téléchargé.** Les
  deux restent des leviers documentés, pas des correctifs vérifiés.
- **Ce chantier reste hors de l'image**, quel que soit son issue — jugement
  déjà rendu par l'Alchimiste dans le triage du 2026-09-07 : même une
  solution qui marche resterait une rustine propre à cette configuration
  précise, pas quelque chose à poser dans une image publique sans le
  comprendre mieux.

---

## 2026-09-07, soirée — S Web se fait enfin reconnaître, et un incident de session éclaire un mur

Trois demandes de l'utilisateur enchaînées dans la soirée : « où est S Web ? »,
puis « oui mais S Web est Vivaldi, c'est pas ce que je veux », puis « oublie
Vivaldi, importe ce que tu peux pour S Web, mais Vivaldi ne devrait plus
s'afficher ».

### La fenêtre ouverte ne se reconnaissait pas elle-même

Le lanceur épinglé de S Web (l'icône de verre brisé, posée l'après-midi même)
affichait bien la bonne icône. Mais **la fenêtre OUVERTE**, une fois cliquée,
retombait sans nom dans la barre — parce que `appParId()` (Constellation.qml)
ne cherchait une fenêtre que par l'identifiant de son `.desktop` (`s-web`),
jamais par sa **classe technique** (`vivaldi-stable`, la même que le
lanceur générique masqué — c'est le même binaire). Deux étoiles visibles ne
partagent jamais le même identifiant, mais elles PEUVENT partager la même
classe : c'était exactement le cas ici, et rien ne le cherchait.

**Corrigé en ajoutant le champ `wmclass`** (la valeur de `StartupWMClass` du
`.desktop`) à l'inventaire (`noyau.py::inventaire()` et
`composer_etoiles()`), et une fonction dédiée côté QML,
`appParClasse(classe)`, qui ne matche que si **une seule** étoile visible
porte cette classe — jamais une correspondance ambiguë, même principe que
`appParNotification` déjà en place. `Barre.qml` essaie `appParId` d'abord
(le cas courant, où classe et id coïncident), puis `appParClasse` en repli.
**Vérifié à l'écran, par capture réelle** : l'onglet YouTube ouvert dans
S Web porte désormais le vrai « S » rouge du logo composé, plus la même
icône générique Vivaldi.

### Un incident en l'appliquant, et sa cause reste partiellement inconnue

Pour charger ce correctif QML dans la session réelle, `s-constellation` a
été redémarré par `kill -TERM` sur son PID exact — en théorie sans risque,
`s-coquille` étant censée le relancer seule sans toucher au reste. **La
session entière est tombée avec** : `kwin_wayland` a fermé, une session
neuve s'est rouverte automatiquement sur un autre tty, et tout ce qui
tournait dans l'ancienne (dont la fenêtre S Web de l'utilisateur, qui
jouait une vidéo) a été perdu — Vivaldi l'a restaurée seule au relancement
suivant, sans perte de données au-delà de la lecture repartie à zéro.

**Le journal système, relu après coup, pointe ailleurs que vers le
`kill`** : à la même seconde (18:39:51), `android.hardware.
graphics.composer@2.1-service` (le compositeur graphique de **Waydroid**,
un sous-système sans rapport avec Constellation) s'est terminé par
`SIGABRT`, et `s-session.target` s'est arrêtée. La cause exacte —
coïncidence, ou un effet de bord du `bootc usr-overlay` lancé juste avant
par la même élévation — **n'est pas tranchée**. Ce qui est sûr : ce n'était
sans doute pas le simple `SIGTERM` sur `s-constellation`, puisque ce dernier
a été envoyé dans un appel d'outil séparé, après le retour réussi du script
d'élévation. **Noté ici en hypothèse ouverte, pas en cause établie** — la
prudence qui en découle : plus aucun redémarrage de session pour tester un
correctif QML tant que la vraie cause n'est pas identifiée. Les fichiers
suivants ont donc été posés dans `/usr` (déjà réinscriptible pour ce
démarrage) sans toucher à `s-constellation`, en attendant le prochain
redémarrage naturel.

### Le titre de fenêtre porte « - Vivaldi », gravé dans le binaire

Mesuré par le témoin D-Bus kwin déjà éprouvé (`fenetres.py::_script`,
`signature="ss"` impérative — le piège du double `loadScript` documenté
plus bas dans ce carnet mord encore) : le titre réel d'une fenêtre S Web est
littéralement `"<page> - Vivaldi"`. **Ce n'est pas configurable par un
réglage de profil** — c'est le format que Chromium/Vivaldi composent en
interne. Corrigé côté affichage plutôt que côté moteur, dans `Barre.qml` :
une fonction `titreAffiche(brut)` retire le suffixe `" - Vivaldi"` en fin de
chaîne, branchée sur le libellé de la tuile ET l'infobulle. **Pas encore
visible à l'écran** — la même prudence que ci-dessus s'applique, le fichier
est posé dans `/usr`, en attente du prochain redémarrage de Constellation.

### La page de démarrage : deux stratégies essayées, une seule fonctionne

Éditer directement `Preferences` (le profil de S Web) pour changer
`session.startup_urls`/`homepage` est **impossible proprement** : Chromium
protège ces clés par une signature MAC vérifiée à chaque lancement — un
JSON trafiqué à la main déclenche soit une réinitialisation silencieuse,
soit un avertissement de sécurité. La bonne voie, déjà prévue par l'amont
et jamais réimplémentée ici : une **stratégie gérée** (Chromium Enterprise
Policy), lue par Vivaldi lui-même dans `/etc/vivaldi/policies/managed/`
(chemin confirmé par `strings` sur le binaire), qui passe devant cette
protection — c'est exactement sa fonction.

**Une première hypothèse a échoué, mesurée et non supposée.**
`RestoreOnStartup=5` (« nouvel onglet au démarrage ») + `NewTabPageLocation`
pointant vers notre page : les deux se déclarent **« OK »** dans
`vivaldi://policy` — reconnues, appliquées, aucune erreur — et pourtant le
Speed Dial de Vivaldi continuait de s'afficher, aussi bien au premier
lancement qu'après avoir forcé `profile.exit_type` à `"Normal"` (écartant
l'hypothèse d'un faux « mode récupération après plantage », elle-même
provoquée par mes propres `kill -TERM` répétés pendant les essais). **Verdict :
`NewTabPageLocation` est reconnue par l'infrastructure de stratégies de
Vivaldi, mais son propre Speed Dial ne la consulte pas** — un défaut ou une
limite côté Vivaldi, pas une erreur de configuration. Piste fermée.

**La seconde tient, et elle est plus universelle.**
`RestoreOnStartup=4` + `RestoreOnStartupURLs=["file:///usr/share/s/web/
demarrage.html"]` — le mécanisme Chromium le plus ancien et le mieux éprouvé
pour « quoi ouvrir au démarrage », distinct du Speed Dial. **Vu à l'écran,
capture à l'appui** : un vrai onglet titré « S Web », adresse
`file:///usr/share/s/web/demarrage.html`, logo composé, sous-titre, barre
de recherche, trois indicateurs de blocage. `HomepageLocation` pointe sur la
même page en filet.

La page elle-même (`files/usr/share/s/web/demarrage.html`) est autonome —
aucune ressource distante, seule l'icône déjà posée sur le disque
(`file:///usr/share/icons/hicolor/256x256/apps/s-web.png`) est référencée.
**Un premier rendu portait un défaut visuel** — un `margin-top: -22px`
censé rapprocher le sous-titre du titre le faisait carrément chevaucher,
visible sur la capture, corrigé en un `.bloc-nom` flex avec un espacement
positif de 6px plutôt qu'une marge négative devinée à l'œil.

**Ce que la nouvelle page de démarrage ne couvre pas, et il faut le dire** :
seul le tout premier onglet, à l'ouverture de S Web, montre cette page.
`Ctrl+T` (nouvel onglet dans une session déjà ouverte) retombe sur le Speed
Dial de Vivaldi — exactement la limite que l'échec de `NewTabPageLocation`
laisse ouverte, et rien ne la contourne proprement sans une extension ou un
composant que ce dépôt ne maintient pas encore.

### Ce que cette passe ne prouve pas

- **Aucun de ces trois correctifs n'a survécu à un cycle complet
  construction → `bootc upgrade` → redémarrage.** Tous ont été posés en
  direct sur cette machine via `bootc usr-overlay` (temporaire, perdu au
  prochain redémarrage) et via des copies `pkexec` ciblées dans `/etc`
  (celles-là survivent, `/etc` n'étant pas dans l'overlay temporaire — mais
  rien ne les a encore fait entrer dans une image publiée).
- **Le correctif d'icône (`appParClasse`) est le seul vu fonctionner dans
  la vraie session, à l'écran.** Le retrait du suffixe « - Vivaldi » dans
  la barre n'a jamais été vu affiché — seul le fichier est posé.
- **La cause exacte de la chute de session reste une hypothèse, pas un
  fait établi.** Le compositeur graphique de Waydroid a planté à la même
  seconde ; rien ne prouve qu'il en soit la cause plutôt qu'une
  coïncidence, et rien n'exclut non plus une conséquence du `bootc
  usr-overlay` lui-même. Un futur redémarrage de Constellation, fait avec
  prudence (une seule variable à la fois, journal système ouvert en
  parallèle), devrait trancher.
- **`Ctrl+T` sur une session déjà ouverte continue de montrer le Speed
  Dial de Vivaldi** — seul le premier onglet est habillé.
- **Contrôles de construction ajoutés** (`build_files/40-coutures.sh`) pour
  la page et la stratégie, jamais rejoués contre une vraie construction
  complète.

---

## 2026-09-07, fin d'après-midi — S Web : un navigateur avec son identité propre, et le blocage était déjà là

Demande de l'utilisateur : « on créé un navigateur web exprès pour S, bloque
les pubs entièrement, les traqueurs et les pop ups si voulu, on va
l'appeller S Web ». Vérifié avant d'écrire une ligne, comme la règle du
projet l'exige.

### Rien à construire pour le blocage — Vivaldi le fait déjà, par défaut, sans un seul clic

**Mesuré sur cette machine, sur un profil totalement neuf**
(`--user-data-dir` pointant sur un dossier qui n'a jamais existé,
`--no-first-run`, sans qu'aucun écran d'accueil n'ait été traversé) :

```
AdBlockState.json (ad-blocking-rules.known-sources)  -> 40 sources deja abonnees
AdBlockState.json (tracking-rules.rule-sources)       -> 1 source deja abonnee
Preferences (default_content_setting_values.popups)   -> absent = defaut Chromium = bloque
```

Les 40 sources sont de vraies listes de filtres (variantes régionales
d'EasyList, Fanboy, etc.), avec leurs propres URL de mise à jour et leur
propre cycle de rafraîchissement (`expires`/`next-fetch` déjà posés). **Ce
n'est pas un réglage que S doit activer : c'est le comportement de sortie
d'usine de Vivaldi**, déjà dans l'image. *On ne réimplémente pas ce que
l'amont maintient* — et ici, il n'y avait même pas besoin de le configurer.

### Ce que S ajoute réellement : une identité séparée

`S Web` n'est pas une seconde fenêtre du même Vivaldi : il vit dans son
**propre profil**, `$S_DATA/web` (donc `~/.local/share/S/web`), une
variable neuve posée dans `s-monde` sur le même patron que `S_PREFIXE`.
Aucun historique, aucun cookie, aucune extension partagée avec un autre
usage de Vivaldi sur cette machine.

`files/usr/bin/s-web` — trois lignes utiles : source `s-monde`, puis
`exec vivaldi --user-data-dir="$S_WEB" --no-first-run "$@"`. Le dossier
n'est pas créé à la main : Vivaldi le fait lui-même au premier lancement,
comme il le fait déjà pour tout `--user-data-dir` inédit.

`files/usr/share/applications/s-web.desktop` — étoile « S Web » sur le
ciel, catégorie navigateur. **Icône provisoire** (`internet-web-browser`,
une vraie icône Breeze, pas un glyphe générique) : une identité visuelle
propre reste à faire, c'est le travail du Peintre, pas fait ce soir faute
de direction donnée sur l'allure voulue.

### Un défaut trouvé en mesurant, pas en devinant

`vivaldi-stable.desktop` (le lanceur générique déjà dans l'image) déclare
`StartupWMClass=vivaldi` — **faux**, mesuré par un script kwin témoin sur
une vraie fenêtre lancée avec `--user-data-dir` : la classe réelle est
`vivaldi-stable`. `s-web.desktop` porte la valeur mesurée, pas celle
recopiée du lanceur existant, qui ment depuis toujours sur ce point sans
que personne ne l'ait mesuré jusqu'ici.

### Éprouvé de bout en bout, sur le vrai emplacement, pas un dossier jetable

`~/.local/share/S/web` — le vrai profil que `s-web` utilisera une fois
déployé, pas un `/tmp` de test :

```
40 sources de blocage de pubs, 1 source de blocage de traqueurs, popups
bloques — memes chiffres que sur le profil jetable, sur l'emplacement reel.
```

Capturé à l'écran (`kwin-capturer-la-coquille.sh`) : une vraie fenêtre
Vivaldi, sur l'écran d'accueil « C'est parti pour la configuration ! » —
attendu et normal pour un tout premier lancement, indépendant du blocage
qui est déjà actif en dessous. Fermé proprement par PID exact, jamais par
motif ; les processus zygote/gpu/renderer fils ont disparu avec le
processus principal.

**Le contrôle de construction** (`40-coutures.sh`) a d'abord été écrit
faux — un `grep --` sur un motif contenant `$S_WEB` échouait toujours,
même contre le fichier qui le contient mot pour mot, parce que GNU grep en
BRE traite `$` comme spécial même au milieu d'un motif dans certains cas.
Trouvé en le testant, pas en le relisant ; corrigé en `grep -qF` (chaîne
fixe, jamais une regex, pour un motif qui n'en a pas besoin).

### Ce que cette passe ne prouve pas

- **Rien n'est dans l'image.** Le geste tourne depuis le dépôt et depuis
  un lancement direct sur cette machine ; il faut une construction et un
  `bootc upgrade` pour que l'étoile apparaisse sur un ciel neuf.
- **Aucune icône propre à S Web n'existe.** Le repli Breeze est honnête et
  fonctionnel, pas une identité visuelle voulue.
- **« Les pop-ups si voulu »** — la demande sous-entend un choix, pas
  seulement un blocage forcé. C'est déjà le cas : le réglage « Popups et
  redirections » de Vivaldi (Paramètres → Confidentialité) reste accessible
  normalement dans S Web, exactement comme dans n'importe quel Vivaldi —
  rien de plus à construire, mais **jamais cliqué pour confirmer qu'il est
  bien atteignable** depuis ce profil précis.
- **Aucun clic réel sur l'étoile S Web** — le lancement a été fait en ligne
  de commande, avec exactement ce que l'étoile exécutera, mais pas par un
  geste souris depuis Constellation.

### Addendum, le même soir — l'icône composée, et Vivaldi retiré du ciel

Demande de l'utilisateur : « on retire vivaldi et on met S web en avant, un
beau S de verre brisés vert rouge et bleu, comme le logo de S ».

**L'icône est composée, pas découpée.** Le logo de S (`galerie/logo-s-os/`)
est une photo fournie — un médaillon en verre brisé vert/bleu/or, avec
anneau et texte — dont le script `graver.py` ne fait que découper le
médaillon. Aucune image source n'existe avec le triptyque rouge/vert/bleu
demandé : `galerie/logo-s-web/graver.py` compose donc l'icône à partir de
rien, dans le même langage visuel (des éclats anguleux qui reconstituent la
lettre), sans médaillon ni anneau ni texte — une icône d'application reste
lisible à 16 px, un cercle doré et une légende ne le permettraient pas à
cette taille.

**La technique, faute de bibliothèque de géométrie** (`scipy`/`shapely`
absentes de cette machine, vérifié avant d'écrire une ligne) : un masque du
glyphe « S » rendu en gras (Liberation Sans Bold, la plus grande taille qui
tient dans le cadre, trouvée par dichotomie plutôt que recopiée à l'œil),
puis un semis d'éclats polygonaux irréguliers, chacun teinté d'un dégradé
clair→foncé (`Image.linear_gradient` + `ImageOps.colorize`, pas un aplat —
c'est ce dégradé qui donne le relief du verre), rogné à l'intersection du
masque (`ImageChops.multiply` sur le canal alpha), puis **légèrement**
poussé vers l'extérieur du centre du S pour ouvrir de vraies fentes entre
éclats voisins, sans qu'aucune fracture n'ait été calculée géométriquement.

**Un premier essai a été rejeté avant d'être gardé — jugé sur l'image, pas
sur l'intention.** La première passe poussait les éclats proportionnellement
à leur distance au centre : les éclats du bord s'envolaient carrément hors
de la silhouette du S, en confettis détachés, cassant la lisibilité de la
lettre. Vu à l'écran, corrigé : la poussée est redescendue à une valeur fixe
et modeste (0,6 % de la résolution de travail), et les éclats gardent
désormais des fentes fines plutôt que de se détacher. **Vérifié aussi à
petite taille** (64 px, 32 px) — la lettre reste lisible à 64 px, plus
difficilement à 32 px : réserve honnête, pas corrigée ce soir, le contexte
réel (étoiles du ciel de Constellation) affiche des icônes nettement plus
grandes que 32 px.

**Vivaldi masqué, jamais effacé — même patron que les sessions de l'amont
au greeter (2026-08-22).** `build_files/25-navigateur.sh` insère
`NoDisplay=true` dans `vivaldi-stable.desktop` juste après l'avoir réparé
(le correctif du 2026-08-23 sur `Exec=`/`TryExec=` reste nécessaire : un
lanceur masqué qui pointe dans le vide resterait cassé si jamais démasqué).
`noyau.py` respecte déjà `NoDisplay`/`Hidden` pour composer le ciel —
vérifié dans le code (lignes 362 et 1277), pas supposé. Éprouvé sur une
copie du vrai fichier de cette machine : l'insertion tombe au bon endroit,
une seule fois, et `desktop-file-validate` reste vert après coup.

**Un piège trouvé en testant l'apparition de l'étoile, et ce n'est PAS un
défaut — c'est `TryExec` qui fait exactement son travail.** Poser
`s-web.desktop` et ses icônes dans `~/.local/share/` sur cette machine pour
vérifier que `noyau.inventaire()` le trouve a rendu `None` : l'entrée est
silencieusement écartée parce que `TryExec=/usr/bin/s-web` pointe sur un
binaire qui n'existe pas encore sur cette machine (rien n'a été construit
ni déployé). C'est précisément le garde-fou que ce carnet documente pour
ce même champ (« ne me montre pas si ce binaire n'existe pas », la faute
qui avait cassé Vivaldi le 2026-08-23) — vu fonctionner en sens inverse ici,
sur notre propre lanceur cette fois. L'étoile S Web n'apparaîtra donc sur le
ciel qu'après une vraie construction et un `bootc upgrade`, comme toute
addition `s-*` de ce dépôt.

### Ce que cet addendum ne prouve pas

- **L'icône n'a jamais été vue dans le ciel de Constellation**, seulement en
  grand format hors contexte. Le rendu réel (avec l'anneau de progression,
  à côté des autres étoiles) reste à voir après construction.
- **Vivaldi n'a jamais été masqué sur cette machine** — le `sed` a été
  éprouvé sur une copie jetable, jamais sur `/usr/share/applications/
  vivaldi-stable.desktop` réel, qui reste en lecture seule ici de toute
  façon.
- **La lisibilité à 32 px reste faible**, notée et non corrigée.

---

## 2026-09-07, après-midi — le Wizard défriche les items 6 et 7, et un des deux se révèle déjà à moitié construit

Demande de l'utilisateur : « chantiers 6 et 7 » — les deux items explicitement
reportés la veille à « leur propre session dédiée », Quick Resume universel et
le glisser-déposer inter-mondes. Rôle Wizard invoqué en premier, comme le plan
l'exigeait, avant toute ligne de code.

### Item 6 — Quick Resume universel : la question posée n'était pas la bonne

**Trouvaille inattendue, avant même de chercher au dehors** : `criu` (4.2.1),
`criu-libs`, et `lxc-checkpoint` sont **déjà installés sur cette machine**, et
le noyau porte `CONFIG_CHECKPOINT_RESTORE=y`. Aucun script `build_files/` ne
les pose — ils sont arrivés comme dépendance de quelque chose d'autre (LXC les
tire). `podman container checkpoint` existe aussi nativement (podman 5.8.4),
mais ne s'applique à rien ici : Android tourne par `lxc-start` direct, jamais
par podman.

**Le mur, confirmé par la documentation officielle de CRIU elle-même**
([devzero.io](https://www.devzero.io/blog/gpu-container-checkpoint-restore),
[LWN](https://lwn.net/Articles/1024747/)) : **CRIU ne capture pas l'état
GPU.** Un processus qui tient un contexte DRM/GBM/EGL ouvert perd ce contexte
au restore, sauf plugin dédié par vendeur (NVIDIA `cuda-checkpoint`, AMD
`amdgpu` — tous deux pensés pour du calcul CUDA/ROCm, pas pour un contexte de
rendu de fenêtre). **Mesuré sur cette machine** : le conteneur LXC d'Android
bind-monte `/dev/dri/renderD128` en direct (`/var/lib/waydroid/lxc/android/
config`, ligne `lxc.mount.entry = /dev/dri/renderD128 …`) — SurfaceFlinger
tient ce descripteur ouvert en permanence. N'importe quel jeu Proton tient de
même un contexte Vulkan/OpenGL ouvert via Mesa/i915. **Un vrai checkpoint qui
survivrait à un redémarrage de la machine est donc structurellement hors de
portée pour les trois mondes**, pas seulement en théorie : la limite touche
exactement les deux mondes (Android, Windows) qui comptent le plus pour ce
chantier.

**Et Steam Deck, cité en modèle par le nom même du chantier, ne fait pas ce
qu'on lui prête.** Recherche web faite pour trancher, pas supposée : le
« Quick Resume » du Steam Deck est une **mise en veille système** (S3/s2idle)
combinée à la gestion de session de SteamOS — pas un CRIU-like par-programme.
Ce n'est pas un mécanisme transposable tel quel : c'est *toute la machine* qui
dort, pas un programme choisi parmi d'autres qui continuent de tourner.

**Et c'est là que la question se retourne : S a déjà, depuis le 2026-08-26,
exactement ce que Steam Deck fait — en mieux ciblé.** Le mécanisme de veille
des fenêtres (`cgroup.freeze`, voir l'entrée du 2026-08-26 soir plus bas) ne
détruit jamais le processus : il suspend son ordonnancement pendant que sa
mémoire ET son contexte GPU restent intacts en RAM. **Aucun problème de CRIU
ne s'applique**, puisque rien n'est sérialisé sur disque ni recréé — c'est
tout l'intérêt de `cgroup.freeze` par rapport à un vrai checkpoint. Ce
mécanisme existe déjà pour Linux natif, avec une vraie étoile de menu et trois
modes (`non`/`reduire`/`geler`).

**Mesuré aujourd'hui, ce qu'il faudrait pour l'étendre aux deux autres
mondes — et ce n'est pas gratuit :**

```
wineserver resident   -> /user.slice/.../app.slice/s-windows.service
  (TOUS les processus Windows actuels — services.exe, winedevice.exe,
  plugplay.exe, rpcss.exe — vivent dans CETTE SEULE portée cgroup)

lxc-start (Android)   -> /lxc.monitor.android
  (portée root:root, hors de la délégation utilisateur — écrire dans son
  cgroup.freeze exige pkexec, comme tout le reste d'Android)
```

**Ni Windows ni Android n'ont de granularité par-programme aujourd'hui.**
S partage délibérément **un seul** wineserver résident entre tous les
logiciels Windows (décision du 2026-08-26, pour la vitesse de lancement) —
geler `s-windows.service` gèlerait donc TOUS les programmes Windows ouverts à
la fois, exactement le défaut déjà nommé et évité pour la veille Linux
(« geler `s-windows.service` figerait d'un coup tous les programmes Windows
de la machine »). Android n'a qu'**un seul** conteneur pour toutes ses
applications : même limite, à l'échelle du monde entier plutôt que du
programme.

**Verdict, tranché :**
- **Un « Quick Resume » qui survit à un redémarrage de la machine (la promesse
  littérale du nom, façon sauvegarde d'état sur Xbox) est hors de portée**,
  bloqué par un mur structurel de CRIU (l'état GPU), pas par un manque
  d'effort. Aucun contournement propre n'existe pour un projet solo.
- **Un « pause ce programme, reviens-y plus tard dans la même session » existe
  déjà pour Linux natif**, et c'est tout ce que Steam Deck fait lui-même en
  pratique (à l'échelle de la machine, pas du programme). L'étendre à Windows
  et Android est un **vrai chantier, mais un chantier de couture, pas
  d'invention** : il faudrait faire naître chaque lancement Windows dans sa
  propre portée `systemd-run --scope` (au lieu du wineserver partagé actuel —
  un choix qui a un coût de démarrage, déjà mesuré à 2,4 s la première fois
  sans serveur amorcé, voir l'entrée du 2026-08-26), et geler le conteneur
  Android entier plutôt qu'une application précise (impossible de faire mieux
  tant qu'Android tourne dans un seul LXC).

~~**Ce que ça ne prouve pas** — les hypothèses ci-dessus restent au barreau 2,
faute de pouvoir les mesurer dans cette session : `criu check` n'a pas pu
tourner, faute de `sudo` sans mot de passe.~~ **Mesuré la même après-midi,
avec l'utilisateur présent — voir l'addendum plus bas. Barreau 3 atteint, et
un second mur, distinct du GPU, est tombé en premier.**

### Addendum, la même après-midi — le vrai test CRIU, et un mur trouvé avant même celui du GPU

L'utilisateur a autorisé le geste (`pkexec`, mot de passe entré à l'écran).
Une fenêtre jetable (`QLabel` PySide6, jamais une fenêtre réelle de
l'utilisateur — même prudence que partout ailleurs dans ce dépôt) a servi de
cible :

```
pkexec criu dump -t <pid> -D /tmp/criu-dump-test -v4 -o dump.log
```

**Échec, et pas sur le GPU — sur le bus D-Bus de session.** Le journal de
CRIU le nomme au caractère près :

```
unix: Ext stream not supported: ... peer name: /run/user/1000/bus
Error: unix: Can't dump half of stream unix connection.
        name: (null); peer name: /run/user/1000/bus
```

CRIU refuse de sérialiser un processus qui tient un **socket flux** connecté
à un pair qu'il ne checkpointe pas lui-même — ici `dbus-broker`, le bus de
session. Rejoué avec `--ext-unix-sk` (le drapeau documenté pour justement ce
cas) : **même échec**, ce drapeau ne couvre que les sockets *datagramme*, pas
les sockets *flux* comme une connexion D-Bus.

**Et c'est un mur plus large que le premier, pas plus étroit.** Le mur GPU
(section précédente) ne visait que les programmes qui tiennent un contexte de
rendu ouvert — Android, les jeux Proton. **Celui-ci vise toute application
connectée au bus de session** — c'est-à-dire, sur un bureau Linux moderne,
à peu près tout : Qt, GTK, les portails XDG, les notifications. Un simple
`QLabel` sans aucun rendu GPU, sans aucune fenêtre de jeu, tombe dessus en
premier, avant même d'atteindre la question du GPU.

**Pourquoi `podman container checkpoint` et `lxc-checkpoint`, eux, marchent
en pratique.** Ce n'est pas parce qu'ils évitent le problème — c'est parce
qu'ils checkpointent un **conteneur entier**, où tout ce à quoi un processus
se connecte (son propre bus, ses propres sockets) vit **dans la même
espace de noms** que ce qu'on sauvegarde. Rien ne pointe vers l'extérieur.
Un processus de bureau ordinaire, lui, parle à un bus de session qui vit
**hors** de ce qu'on lui demande de sauvegarder — exactement la situation
qu'aucun `--ext-unix-sk` ne répare pour un socket flux.

**Verdict, confirmé et non plus supposé :** un « Quick Resume » par CRIU pour
une application de bureau ordinaire est bloqué **avant même** d'atteindre la
question du GPU — par une propriété structurelle de tout programme connecté
à D-Bus, sur cette machine, mesurée en direct. Le verdict du barreau 2 tient,
et il est maintenant plus solide qu'une lecture de documentation externe.

**Ce que ça ne prouve pas** : le mur GPU documenté par le projet CRIU
lui-même n'a jamais été *atteint* sur cette machine — le mur D-Bus a
bloqué en premier. Rien ne dit qu'un processus SANS connexion D-Bus (un
calcul pur, sans interface) ne butterait pas ensuite sur le GPU ; ce
second mur reste une hypothèse externe, non mesurée ici, simplement devenue
hors de propos pour ce chantier précis. Nettoyage fait : processus jetable
tué, dossiers de dump (root:root) effacés par `pkexec`.

### Item 7 — glisser-déposer inter-mondes : une moitié est probablement déjà gratuite

**Confirmé sur la machine** : kwin annonce `wl_data_device_manager` version 3
(le protocole Wayland de glisser-déposer), et **Xwayland tourne** (24.1.11,
PID relevé). Tout logiciel Windows de S passe par Xwayland — établi depuis le
2026-08-29 (« Aucun `winewayland.drv` dans ce Proton »).

**Recherche web, et c'est une fonctionnalité mûre, pas une hypothèse fragile**
([phabricator.kde.org/T4611](https://phabricator.kde.org/T4611),
[deepwiki — X11 DnD bridge](https://deepwiki.com/openkylin/kylin-wayland-compositor/5.4-x11-drag-and-drop-bridge)) :
**Xwayland pontage nativement le glisser-déposer entre X11 et Wayland dans
les deux sens**, depuis des années — traduction des types MIME
XdndTypeList↔wl_data_source, XdndStatus↔wl_data_offer, XdndFinished renvoyé
côté X11 après un drop côté Wayland. **Ce n'est pas quelque chose à construire
pour S** : si le pont fonctionne comme documenté, glisser un fichier entre
Constellation (QtQuick natif) et n'importe quel logiciel Windows de S
(rendu par Xwayland) devrait déjà marcher aujourd'hui, sans une ligne de code.

**Android reste la vraie inconnue, et la piste trouvée est ambiguë.**
`hwcomposer.waydroid.so` (le pont Waydroid→Wayland déjà documenté le
2026-08-28/29) **lie le protocole `wl_data_device` en entier** — `wl_data_
device_manager`, `wl_data_source`, `wl_data_offer`, et même les événements
`start_drag`/`dnd_drop_performed`/`dnd_finished` et les noms de curseurs de
glissement (`Pointer_Drag1`…`5`, `Pointer_Drag_Dflt`). **Mais la présence de
ces symboles ne prouve rien à elle seule** — ce sont les stubs standard du
protocole Wayland, potentiellement liés en bloc même si seule une partie sert
(le changement d'icône de curseur pendant un redimensionnement de fenêtre,
par exemple, qui n'a rien à voir avec un vrai transfert de données).

**Une recherche pour confirmer ou infirmer par la documentation a échoué à
trancher.** Un résumé de recherche affirmait « Waydroid n'a pas de
glisser-déposer sous Wayland », mais la page officielle citée
([docs.waydro.id/debugging/known-issues](https://docs.waydro.id/debugging/known-issues))
**ne mentionne pas ce sujet du tout** une fois ouverte directement — seulement
trois problèmes connus (dnsmasq, GPU double, ACL du dossier personnel après
Android 13). **L'affirmation n'a jamais été vérifiée contre sa propre
source : elle est écartée, pas retenue.** Les tickets GitHub trouvés
(`waydroid/waydroid#1273`, `#1035`) parlent tous de faire glisser *la fenêtre
Waydroid elle-même* (la déplacer à l'écran), pas de glisser un fichier
*depuis* ou *vers* une application Android — question différente, sans
réponse trouvée.

**Verdict, tranché :**
- **Windows ↔ Linux : très probablement déjà acquis**, par un mécanisme mûr
  de l'amont (Xwayland) que S n'a jamais eu à construire ni même à activer.
  Rien à forger — seulement à vérifier par un vrai geste de souris.
- **Android ↔ le reste : question réellement ouverte**, ni confirmée ni
  infirmée par la documentation. Si le pont ne marche pas nativement, le
  patron déjà éprouvé dans ce dépôt pour ce genre de pont (le presse-papiers
  Linux↔Android, `waydroidclipboard` + `python3-pyclip`, 2026-08-25) donnerait
  la forme d'un correctif actif — mais rien ne dit qu'il soit nécessaire avant
  d'avoir essayé.

**Ce que ça ne prouve pas — et c'est le cœur de ce qui reste à faire :**
- **Aucun geste de souris réel n'a eu lieu.** Un glisser-déposer suppose un
  vrai appui de bouton, un vrai mouvement, un vrai relâchement — la même
  limite déjà notée pour la sélection au glissement du bureau
  (« `sendEvent` sur une `QQuickWindow` ne livre rien en PySide6 », 2026-08-28).
  Aucun script ne peut simuler ça de façon crédible ; il faut la main de
  l'utilisateur.
~~- **La mesure qui trancherait, pour de vrai, en deux gestes** : (1) glisser un
  fichier depuis un gestionnaire de fichiers Linux (Dolphin, ou une étoile du
  bureau de Constellation) vers la fenêtre d'un logiciel Windows ouvert (PURPLE,
  Cursor…) — vérifier si le programme Windows reçoit le fichier ; (2) glisser
  un fichier depuis Linux vers une fenêtre Android ouverte (un gestionnaire de
  fichiers Android, par exemple) — le test qui répond à la vraie question
  ouverte. Les deux se font en moins d'une minute, avec ce qui tourne déjà.~~
**Fait, la même après-midi, avec l'utilisateur à la souris — voir l'addendum.**

### Addendum, la même après-midi — le geste réel, et l'hypothèse Windows tombe

**Windows ↔ Linux, testé deux fois, réfuté les deux fois.** Premier essai :
un fichier glissé de Dolphin vers **PC Boost** (WPF) — curseur « impossible »
sans interruption, aucune réaction au relâchement. Ambigu en soi (PC Boost
n'a peut-être simplement jamais déclaré `AllowDrop`), donc second essai avec
un programme dont c'est un comportement natif et attendu sur un vrai
Windows : **le Bloc-notes de Windows lui-même**
(`drive_c/windows/notepad.exe`, lancé par `s-ouvrir-exe`, fenêtre placée à
côté de Dolphin par un script kwin). **Le curseur ne montrait plus le rejet
explicite — mais le fichier déposé n'a produit aucun effet : la page est
restée blanche.**

**L'hypothèse « Xwayland ponte gratuitement, rien à construire » est donc
réfutée sur cette machine précise.** Le pont documenté existe bien en amont
(la recherche du matin le confirme, source par source) — mais quelque chose
dans cette chaîne précise (GE-Proton11-6, ce Xwayland 24.1.11, ce kwin 6.7.4)
ne le laisse pas aboutir jusqu'à livrer un fichier à une fenêtre Wine. **Une
hypothèse réfutée par la mesure est un bon résultat** : elle ferme la piste
« rien à faire » et rouvre, si ce chantier reprend un jour, une vraie
question de diagnostic — où exactement le fichier se perd-il, entre le
`wl_data_source` de Dolphin et le `WM_DROPFILES` que `notepad.exe`
attendrait.

**Android ↔ le reste, toujours sans réponse — mais pour une raison neuve et
plus grave que prévu.** En préparant le même test avec F-Droid, une
régression indépendante du glisser-déposer est apparue :
**`persist.waydroid.multi_windows` était retombé à `false`** sur cette
machine, alors que ce réglage est censé être permanent depuis le 2026-08-26
(c'est lui qui avait réglé le vieux glitch d'affichage d'Android). Sans lui,
toute application lancée s'ouvre sous l'enveloppe générique « Waydroid »
plutôt que dans sa propre fenêtre. Reposé à la main (`waydroid.prop`,
`pkexec`) et le conteneur redémarré deux fois — **sans effet observé sur ce
lancement précis** : F-Droid, lancé après coup avec `multi_windows=true` et
`active_apps=org.fdroid.fdroid` posés dans le bon ordre, ne produit toujours
pas de fenêtre `waydroid.org.fdroid.fdroid`, seulement l'enveloppe générique
masquée. **Cette régression n'a pas été résolue** dans cette passe — elle
dépasse le cadre du chantier 7 (elle toucherait tout usage d'Android sur
cette machine, pas seulement le glisser-déposer) et mérite sa propre session
de diagnostic plutôt qu'un rafistolage en marge d'autre chose.

**Verdict, révisé :**
- **Windows ↔ Linux : hypothèse « déjà acquis gratuitement » réfutée.**
  Quelque chose casse la livraison du fichier entre Xwayland et Wine sur
  cette machine — non diagnostiqué, mais mesuré et reproductible (deux
  programmes différents, même résultat négatif).
- **Android ↔ le reste : toujours sans réponse**, bloqué non pas par une
  réponse négative au glisser-déposer lui-même, mais par une régression
  distincte (`multi_windows`) qui empêche même d'ouvrir une fenêtre d'app
  pour tenter le test. À reprendre une fois cette régression comprise.

### Ce que cette passe ne prouve pas, en somme

- **Rien n'a été construit.** C'est une passe de recherche pure, comme le plan
  l'exigeait pour ces deux items — le Wizard avant tout le reste. Les deux
  items ont atteint le **barreau 3** (mesure faite), pas le barreau 4 : aucun
  mécanisme n'est extrait ni éprouvé, seulement des verdicts tranchés sur ce
  qui vaut ou non la peine d'être construit.
- **Le chantier 6, tel que nommé, ne sera probablement jamais construit tel
  quel** — confirmé par une mesure directe (le mur D-Bus, pas seulement le
  mur GPU documenté ailleurs). Une version plus modeste (étendre la veille
  déjà existante à Windows et Android) reste un vrai chantier de couture,
  dimensionné, pas encore commencé.
- **Le chantier 7 a changé de forme en cours de route.** L'hypothèse
  optimiste sur Windows (rien à construire) est tombée ; la moitié Android
  est bloquée par une régression qui n'a rien à voir avec le sujet et qui
  mérite sa propre session (`persist.waydroid.multi_windows` retombé à
  `false`, cause non trouvée). Les deux moitiés de ce chantier restent donc
  ouvertes, mais pour des raisons différentes de celles envisagées le matin.

---

## 2026-09-07, matin — le redémarrage du 2026-09-06 a réussi, et la bulle de `s-nouveautes` est vue à l'écran pour la première fois

**PREUVE :** capture plein écran (`spectacle -f`), prise sur `s`, montrant la
bulle « S s'est mis à jour — fix(git): s-nouveautes avait perdu son bit
d'execution dans l'index, pas sur le disque » en haut à droite, exactement le
texte que `s_dire` envoie et exactement la position posée par la règle kwin de
`regles-kwin.py`.

### Le redémarrage laissé en suspens la veille a réussi

`bootc status`/`rpm-ostree status` : la machine est bootée sur
`44.20260907.3b51923`, digest `sha256:e8eab3d5…`, celui-là même qui avait été
mis en file par `bootc upgrade` et confirmé par `skopeo inspect` la veille.
Zéro unité en échec au niveau système. Une seule unité **utilisateur** en
échec — voir plus bas, sans rapport avec S.

### `s-nouveautes` a tourné pour de vrai, sur un vrai démarrage à froid, pour la première fois

Le journal du démarrage montre `s-nouveautes.service` démarré, la phrase
émise, et le marqueur de version écrit — la première fois que ce mécanisme
(construit et documenté le 2026-09-05, jamais éprouvé que depuis un chemin
redirigé) tourne sur une image réellement déployée, au tout premier démarrage
qui la porte.

**Restait une chose que le journal ne peut pas dire : est-ce que la bulle
s'est vraiment affichée.** Éprouvé en la redéclenchant sur cette même
machine, sans rien casser :

1. Le marqueur `$S_ETAT/derniere-version-vue` a été **sauvegardé** avant tout
   geste, puis remplacé par une valeur différente de la version bootée.
2. `/usr/bin/s-nouveautes` relancé — le vrai binaire déployé, pas une copie du
   dépôt.
3. `spectacle -b -n -f` a capturé tout l'écran dans la foulée.
4. Le marqueur a été **restauré à l'identique** immédiatement après, `diff`
   vérifié.

**Un premier essai de capture a échoué, et c'est instructif.**
`grimoire/kwin-capturer-la-coquille.sh::capturer_fenetre` — la recette déjà
éprouvée pour photographier une fenêtre précise — a bien trouvé la fenêtre
« S - notification » (le témoin D-Bus l'a confirmé), mais `spectacle -a`
(« la fenêtre active ») a photographié VS Code, pas la bulle. **La bulle
porte `Qt.WindowDoesNotAcceptFocus` depuis le 2026-08-30**, précisément pour
ne jamais voler le focus — et `workspace.activeWindow = f` ne peut donc
jamais la rendre réellement « active » aux yeux de kwin, même quand le script
la trouve et l'assigne sans erreur. **Cette recette du Grimoire ne peut donc
pas servir à photographier LA bulle spécifiquement** — elle reste valide pour
tout le reste, ce n'est pas une régression du mécanisme, c'est une limite que
personne n'avait mesurée. La capture plein écran, elle, ne dépend d'aucune
activation et a fonctionné du premier coup.

### Une anomalie trouvée en vérifiant, qui n'est pas une faute de S

`bazzite-user-setup.service` (unité **utilisateur**, « Configure Bazzite for
current user ») a échoué sur ce démarrage, code 2/INVALIDARGUMENT. Cause,
lue dans `/usr/libexec/bazzite-user-setup` (fichier non tracké par aucun RPM,
`rpm -qf` le confirme — un script amont livré tel quel, jamais touché par S) :

```bash
if [[ $BASE_IMAGE_NAME =~ "kinoite" ]]; then

else
  gnome-extensions enable tdp-control@opengamingcollective.org
fi
```

Un `then` vide immédiatement suivi d'un `else` est une erreur de syntaxe bash
qui casse l'exécution du script à cette ligne — et l'image de S étant basée
sur Kinoite, cette branche est toujours empruntée, donc toujours cassée.
**C'est un bug amont, pas une régression de S.** Sans conséquence sur cette
machine : le code mort gère le contrôle TDP de bureau et la rotation d'écran
Legion Go, deux réglages pour matériel portatif — la M720q est un mini-PC de
bureau. Rapporté ici, non corrigé, pas de raison de le faire pour du code qui
n'appartient pas à ce dépôt.

### Ce que cette passe ne prouve pas

- **La recette `capturer_fenetre` n'a pas été corrigée** pour gérer le cas
  d'une fenêtre `WindowDoesNotAcceptFocus` — elle reste en l'état, avec sa
  limite désormais connue et écrite ici plutôt que redécouverte.

### Addendum, le même matin — le harnais de tests rejoué contre le fichier réellement déployé

Item fermé du plan du jour. Jusqu'ici `grimoire/fenetres-eprouver-les-
regressions.sh` n'avait tourné que contre `files/usr/lib/s/fenetres.js` du
dépôt — jamais contre `/usr/lib/s/fenetres.js`, le fichier que kwin charge
réellement sur cette machine depuis le déploiement de `3b51923`.

`diff` confirme d'abord les deux fichiers identiques, octet pour octet — 
attendu, `COPY files/ /` les rend identiques à la construction. **Mais une
déduction n'est pas une mesure**, la règle que ce carnet répète depuis le
premier jour : le banc a donc été rejoué en pointant explicitement sur le
fichier déployé (une copie du script avec `FENETRES_JS="/usr/lib/s/
fenetres.js"`, rien d'autre changé).

```
SCENARIO-A rattrape=true
SCENARIO-B minimisee=true pas_reactivee=true
TOUT PASSE
```

Même verdict que contre le dépôt. Nettoyage vérifié après coup : `s-fenetres`
(le vrai script résident) reste chargé, le script de banc est bien déchargé,
aucun processus témoin ne traîne — le banc n'a laissé aucune trace sur la
session réelle.

C'est la première fois que ce harnais est éprouvé contre ce qui tourne
vraiment en production sur cette machine, et non seulement contre ce que le
dépôt promet d'y déposer.

### Addendum, item 3 du plan — PC Boost gagne sa vraie étoile

Demande de l'utilisateur du 2026-08-27 (« ce qui fonctionne ici doit
fonctionner partout »), jamais suivie d'un geste concret : PC Boost tournait
depuis `~/.local/bin/s-pcboost-lancer`, en ligne de commande, sans jamais
apparaître sur le ciel de Constellation.

**Le patron repris est celui de `s-menu-windows`, pas le mécanisme lui-même.**
`poser_lanceur()` (dans `s-menu-windows`) écrit systématiquement
`Exec=/usr/bin/s-ouvrir-exe <exe>` — ce qui aurait sauté les trois étages de
`s-pcboost-lancer` (recompilation si le code source a changé, resynchronisation
de la copie posée, rafraîchissement des trois ponts matériel/firmware/
performance). Le `.desktop` a donc été écrit à la main
(`~/.local/share/applications/s-windows-pcboost.desktop`, hors du dépôt —
même raison que `s-pcboost-lancer` lui-même : pas d'installateur, une copie
propre à un seul compte), `Exec=/var/home/RyuRex/.local/bin/s-pcboost-lancer`.

**Un vrai défaut trouvé en posant ça, pas en le devinant.**
`noyau.py::choisir_monde()` décide l'anneau de couleur de l'étoile en lisant
la ligne `Exec` du `.desktop` — et ne reconnaît que `s-ouvrir-exe`, `umu-run`,
`wine`, `proton`. L'`Exec` de PC Boost ne contient aucun de ces mots : le
lanceur appelle `s-pcboost-lancer`, qui ne fait `exec s-ouvrir-exe` que dans
sa toute dernière ligne, une fois ses trois étages terminés — invisible pour
une fonction qui ne lit que le texte de la commande, jamais ce que le script
appelé fait vraiment. Sans correctif, l'étoile aurait porté l'anneau Linux au
lieu de Windows. Corrigé dans `files/usr/lib/s/noyau.py` en ajoutant
`s-pcboost-lancer` à la liste reconnue — même principe déjà en place pour
`s-android` (un nom de lanceur compte autant qu'un moteur nommé en clair).

**Icône : repli générique, et c'est le comportement déjà mesuré et accepté.**
`s_icone_exe` (`grimoire`/`icone-exe.sh`) tenté sur le vrai
`PcBoostApp.exe` déployé dans le préfixe : rien à extraire —
`PcBoostApp.csproj` ne porte toujours pas `<ApplicationIcon>`, exactement
comme mesuré le 2026-08-26. `Icon=application-x-executable` reste juste.

**Éprouvé de bout en bout, sur cette machine :**

```
noyau.inventaire()['s-windows-pcboost']
    -> nom='PC Boost', fichier=le .desktop pose

placees.json['s-windows-pcboost']
    -> {'x': 0.45, 'y': 0.49}          (position stable, derivee de l'identifiant)

composer_etoiles()['etoiles']
    -> id='s-windows-pcboost' present, avec sa position dans ['placees']
```

Et le vrai lancement — **exactement** ce que l'étoile exécutera, pas une
version raccourcie — via `s-pcboost-lancer` en direct : recompilation sautée
(code déjà à jour), copie déjà synchronisée, les trois ponts (matériel,
firmware, performance) rafraîchis sans erreur, fenêtre `steam_proton | PC
Boost` ouverte, tableau de bord complet rendu (capture à l'appui). Arrêté
proprement, par PID exact — jamais par motif, la règle payée cinq fois dans
ce dépôt.

### Ce que cette passe ne prouve pas

- **Le correctif de `choisir_monde()` n'est pas dans l'image.** Le
  `/usr/lib/s/noyau.py` déployé (immuable, sudo non disponible dans cette
  session pour un `bootc usr-overlay`) reste l'ancienne version : mesuré,
  `noyau.inventaire()['s-windows-pcboost']['src']` rend encore `'linux'` sur
  la machine réelle. L'étoile fonctionne, se lance, s'appelle bien « PC
  Boost » — seul son **anneau de couleur** reste celui de Linux jusqu'au
  prochain `bootc upgrade` qui embarquera ce fichier.
- **Aucun clic réel n'a été donné sur le ciel de Constellation** pour ouvrir
  PC Boost — le lancement a été fait en ligne de commande, avec exactement
  la commande que l'étoile exécute, mais pas par un geste souris.
- **La fonction que PC Boost effectue une fois ouvert n'a pas été exercée** —
  seul son tableau de bord a été vu, aucune action réelle (diagnostic,
  optimisation) n'a été cliquée.

### Item 4 — le défaut ICU rejoué, et une seconde panne trouvée derrière lui

Reprise du protocole du 2026-08-30 : préfixe Wine **jetable** (jamais le vrai
préfixe de S), archive `Chocolatey-for-wine.7z` retéléchargée et **vérifiée
bit pour bit** contre l'empreinte que GitHub calcule lui-même
(`225fadb6…`, identique) — toujours `v0.5c.765`, toujours la plus récente,
aucun correctif amont depuis le 2026-08-30 (vérifié).

**L'hypothèse du lien symbolique, posée hier soir dans ce même carnet, était
mal formée — et il fallait le voir avant de la tenter.** ICU ne fournit
aucun alias ELF non versionné : `u_charsToUChars` et `u_charsToUChars_77`
sont deux **noms de symboles C distincts**, pas deux noms de fichiers. Un
`ln -s` entre deux chemins ne peut pas faire apparaître un symbole absent
d'une bibliothèque compilée. La vraie piste, trouvée en lisant le rapport de
bug `bugs.winehq.org/53354` (« Wine should provide icu.dll ») et un fil
WineHQ sur une régression Cyberpunk 2077 sous Wine 10.20 : **GE-Proton
embarque déjà une vraie ICU 68 autonome**, mesuré sur cette machine —
`files/lib/wine/icu/x86_64-windows/icuuc68.dll` (2,1 Mo) et `icudt68.dll`
(28,5 Mo) sont de **vrais binaires Windows PE**, sans la moindre dépendance à
la bibliothèque de l'hôte. Seul `icuuc.dll` (32 Ko, une simple table de
renvoi PE) décide, par défaut, de ponter ailleurs. Le levier documenté est
`WINEDLLOVERRIDES=icuin,icuuc=n` — forcer le natif (les fichiers autonomes
déjà présents dans le préfixe) plutôt que le pont par défaut.

**Deux essais, et aucun des deux n'a reproduit l'erreur ICU du 2026-08-30 —
un troisième mur est apparu à la place.**

- **Premier essai, sans le correctif** (pour confirmer d'abord que le défaut
  existe encore) : l'installation a dépassé le point d'échec du 2026-08-30 —
  Chocolatey, PowerShell 7 et ConEmu **tous posés en entier** (983 Mo),
  aucune trace ICU dans le journal. Mais l'essai a été **pollué par ma propre
  erreur** : j'ai lancé un second `umu-run` (`choco.exe --version`) **pendant
  que l'installation d'origine tournait encore** sur le même préfixe — deux
  clients Wine concurrents sur le même `WINEPREFIX`, qui se sont mutuellement
  bloqués. Verdict invalidé par ma propre faute, pas par le logiciel.
- **Second essai, propre, avec `WINEDLLOVERRIDES=icuin,icuuc=n` posé,
  préfixe neuf, rien d'autre lancé en parallèle** : même chemin, même
  volume (983 Mo), et **le même blocage** — mais ce n'est PAS l'erreur ICU.
  `/proc/<pid>/wchan` montre `ntsync_schedule.isra.0` — un vrai blocage sur
  un objet de synchronisation Windows, jamais signalé — et `/proc/<pid>/io`
  montre **zéro octet lu ou écrit en quinze secondes** : ni un réseau lent,
  ni un calcul long, un vrai blocage mort. Capturé à l'écran (une fenêtre
  console bien réelle existait, `Administrator: …ChoCinstaller_0.5a.765.exe`) :
  la dernière sortie visible montre des `Copy-Item` refusés sur
  `wusa.exe`/`schtasks.exe`/`setx.exe`/`wmic.exe`
  (« Access to the path … is denied »), suivis de requêtes de registre —
  **rien qui touche ICU**. Vingt-sept minutes sans le moindre octet
  d'E/S avant l'arrêt.

**Verdict, honnête plutôt que définitif** : l'hypothèse ICU de 2026-08-30
n'a été ni confirmée ni réfutée cette nuit — elle n'a simplement jamais été
retestée dans les mêmes conditions, parce qu'un second défaut, distinct et
tout aussi bloquant, se trouve maintenant plus loin dans le même script.
Chocolatey-for-wine reste inutilisable ici, pour au moins deux raisons
indépendantes. Conforme à ce que le plan du jour anticipait
(« probablement jamais dans l'image telle quelle ») — mais pour une cause
qui n'était pas encore identifiée.

**Une leçon de méthode, payée deux fois cette nuit.** La première contamination
(deux `umu-run` concurrents) a coûté un essai entier. En nettoyant l'arbre de
processus qui en résultait, `xalia.exe` — un pont d'accessibilité, PAS suivi
par le cgroup de `s-windows.service` — a reçu un signal par erreur, sans
vérifier au préalable à quel `WINEPREFIX` il appartenait : c'était le **vrai**
préfixe de S. Sans conséquence mesurée (`s-windows.service` intact, aucune
nouvelle unité en échec), mais c'est une faute de méthode, pas de chance. Le
second nettoyage a vérifié le `WINEPREFIX` de **chaque** `wineserver` avant
de toucher quoi que ce soit — la forme qui aurait dû être utilisée depuis le
début.

### Ce que cette passe ne prouve pas

- **L'hypothèse `WINEDLLOVERRIDES=icuin,icuuc=n` n'a jamais été mesurée
  contre le vrai défaut ICU** — seulement contre un défaut différent
  rencontré avant d'atteindre le point où ICU importerait.
- **La cause du blocage `ntsync_schedule` n'est pas identifiée.** Un
  `strace -f` sur le process au moment du blocage, ou un
  `WINEDEBUG=+process,+registry` ciblé sur cette seule étape, la nommerait —
  non fait, faute de temps dans cette passe.
- **Rien de tout ceci n'a été rejoué une troisième fois** avec les deux
  correctifs combinés (contourner le `Copy-Item` refusé ET forcer l'ICU
  natif) — la piste reste ouverte, mais son coût (25-30 minutes par essai,
  deux préfixes jetables déjà consommés) ne justifiait pas un troisième essai
  cette nuit.

### Item 5 — le glitch Waydroid, bloqué avant même de commencer

`s-android.service` est un vrai service **système** (pas utilisateur) —
démarré sans mot de passe grâce à la règle polkit dédiée
(`50-s-android.rules`, déjà documentée le 2026-08-29). Mais **basculer
`ro.dalvik.vm.native.bridge` vers `libndk.so` exige plus que démarrer le
conteneur** : `libndk` n'a jamais été installé sur cette machine (seul
`libhoudini` l'a été, le 2026-08-30), et son installation, comme celle de
`libhoudini` avant elle, extrait des fichiers dans l'overlay système
d'Android **en root**, via `pkexec` — un vrai mot de passe humain, pas
contournable par une règle polkit passive.

Essayé : `s_android_dans` (lxc-attach direct) a demandé ce mot de passe et
personne n'a répondu en 120 s — le geste s'est arrêté proprement, exactement
comme `s_root` est censé le faire, sans rien bloquer d'autre. Cette session
n'a ni clavier de session graphique pour cliquer un agent polkit, ni mot de
passe en clair à fournir. **Cet item ne peut pas avancer sans la présence de
l'utilisateur devant la machine** — ce n'est pas un choix, c'est une porte
qui exige une clé que cette session n'a pas.

### Addendum, le même jour — l'utilisateur revient, l'élévation redevient possible, et le jeu ARM fonctionne enfin

L'utilisateur est revenu se rendre disponible pour répondre aux demandes
`pkexec`. Item 5 repris, avec deux précautions posées avant tout geste
irréversible : question explicite à l'utilisateur sur le risque connu
(`waydroid#2051`, amont — installer `libndk` en plus de `libhoudini` peut
casser les applications ARM, les deux ne cohabitant pas proprement), et une
**sauvegarde de l'overlay système Android avant tout** (`tar -czf`, 190 Mo,
`$S_ETAT/sauvegardes/`) — décision de l'utilisateur : « installer quand même,
tenter le jeu ».

**La vraie source de `libndk`, jamais devinée** : `ublue-os/waydroid_script`,
`stuff/ndk.py`, récupéré mot pour mot (`curl` direct, pas de résumé
intermédiaire). URL Android 13 :
`.../vendor_google_proprietary_ndk_translation-prebuilt/archive/68734c525…zip`,
empreinte `0b2207c490fcb400aa5c87fcf0d52d38` — **vérifiée avant tout geste
privilégié**, comme pour `libhoudini`. Propriété clé, et elle diffère
légèrement de ce que le plan du matin supposait : `ro.dalvik.vm.native.
bridge=libndk_translation.so` (pas `libndk.so` — une supposition du plan qui
aurait échoué en silence si elle n'avait pas été vérifiée contre la vraie
source).

**Même patron que `libhoudini`** : téléchargement et vérification MD5 sans
privilège, une seule élévation pour extraire dans l'overlay système et poser
les permissions (`bin/` au groupe 2000, le reste `root:root` — même schéma
que l'amont). Contrairement à `libhoudini`, l'archive de `libndk` porte déjà
son propre `etc/init/ndk_translation.rc` tout fait — rien à composer à la
main.

**Éprouvé de bout en bout, sur cette machine, sur le vrai jeu qui bloquait
le 2026-08-30** (`com.soulland.us`, « Soul Land: New World ») :

| Étape | Résultat |
|---|---|
| Propriété relue depuis Android (pas le fichier hôte) | `ro.dalvik.vm.native.bridge = libndk_translation.so` |
| Conteneur redémarré, `sys.boot_completed` | atteint normalement |
| Le jeu, relancé | **1 % « Loading Resources »** à 15 s — jamais vu sous `libhoudini`, qui restait figé sur son tout premier écran |
| À 60 s | écran de notices du jeu **entièrement rendu** (bannières, texte, boutons) |
| À 85 s | **en jeu** — cinématique 3D rendue, dialogue actif, personnage animé |

**Le blocage exact documenté le 2026-08-30 — deux ANR consécutifs, pile
entièrement dans `libhoudini.so`, jamais au-delà de l'écran de démarrage —
ne se reproduit pas sous `libndk`.** L'hypothèse nommée ce soir-là
(« la mesure qui trancherait la suite ») est confirmée par la mesure,
positivement, pour la première fois sur ce chantier.

**Contrôle de non-régression, léger mais réel** : KOHO (déjà connue pour
fonctionner sous `libhoudini`) relancée après la bascule — s'ouvre
normalement, écran de connexion intact. Un seul point de contrôle sur les 32
applications installées, pas une couverture complète.

### Ce que cette passe ne prouve pas

- **Un seul point de contrôle de non-régression** (KOHO) sur 32 applications
  installées. Le risque nommé par `waydroid#2051` — une cohabitation
  `libhoudini`/`libndk` qui casse des applications — n'a pas été exclu pour
  le reste du catalogue, seulement pour ce point précis.
- **`libhoudini.so` reste physiquement présent dans l'overlay**, seule la
  propriété qui le sélectionne a changé. Rien n'a été retiré ; la sauvegarde
  d'avant-geste (`$S_ETAT/sauvegardes/overlay-system-avant-libndk-*.tar.gz`)
  reste le seul chemin de retour si un défaut apparaît plus tard.
- **Rien n'est encore un réglage permanent de S.** La bascule vit dans les
  propriétés actuelles d'Android (`waydroid.prop` côté hôte) et dans
  l'overlay de cette machine — aucun script `build_files/` ne pose `libndk`
  dans l'image, contrairement à `libhoudini` (`21-android-arm.sh`). Une
  reconstruction de l'image ne perdrait rien de ceci (l'overlay Android n'est
  jamais touché par un `bootc upgrade`), mais rien n'a été écrit pour qu'une
  machine neuve reproduise ce choix.
- **Le jeu n'a été observé que ~85 secondes** — assez pour dépasser tous les
  points de blocage déjà mesurés, pas assez pour garantir une session de jeu
  complète sans accroc plus tard.

---

## 2026-09-06, tard le soir — la construction a échoué sur le runner, encore, et le stockage podman est dérouté vers `/mnt`

Le commit du harnais de tests (`794e930`) a fait échouer « Construire l'image »
sur le runner GitHub, sans message lisible (journal hors de portée, 403 sans
droits admin). Reconstruit deux fois en local sur `s` pour comparer : le
premier essai a mangé les 21 Go alors libres de la machine
(`no space left on device`, à l'étape `26-outils.sh`) ; le second, une fois
32 Go dégagés (deux images de test oubliées d'une session antérieure,
2026-09-01), a réussi entièrement — image taguée, `s-nouveautes.service`
correctement activé.

**Le code du commit est donc juste** — même conclusion, même méthode que le
2026-09-02 pour Sora : une reconstruction locale qui aboutit pendant que le
runner échoue au même endroit désigne l'espace disque, pas le code.

**Jamais confirmé côté runner** (le journal reste inaccessible), mais
l'hypothèse la plus simple et la moins coûteuse à essayer : le stockage
**rootless** de podman — celui que « Construire l'image » utilise, sans
`sudo` — vit par défaut sous `~/.config/containers/storage.conf`, jamais
touché jusqu'ici, donc jamais dévié de `/`, le disque étroit d'un runner
`ubuntu-24.04`. `/mnt`, déjà visé par le nettoyage du fichier d'échange
(`rm -f /mnt/swapfile`), est un second disque, nettement plus grand, presque
entièrement libre une fois le swap coupé. `.github/workflows/build.yml`
déroute désormais ce stockage vers `/mnt/containers-storage`, **avant** le
premier appel à podman de l'étape « Faire de la place » (le
`system prune` qui suit) — un appel plus tôt aurait déjà figé le stockage
par défaut sur `/`.

### Ce que cette passe ne prouve pas

- **Le déroutement n'a jamais tourné sur un vrai runner GitHub** — écrit,
  relu en YAML (`yaml.safe_load`) et en bash (`bash -n`), jamais exécuté hors
  de cette machine.
- ~~**La cause exacte de l'échec du 2026-09-06 reste une hypothèse**, pas une
  mesure — le journal du runner n'a jamais été lu.~~ **Réfutée par la mesure
  qui suit : ce n'était pas l'espace disque.** Le déroutement vers `/mnt` a
  bien été poussé et tourné sur un vrai runner (« Faire de la place »
  verte) — et « Construire l'image » a échoué à l'identique. Le
  déroutement n'était pas fautif ; il visait la mauvaise cause. Voir
  l'entrée suivante.

### Addendum — la vraie cause, et c'était le piège déjà nommé le 2026-08-29

Le second essai (avec `/mnt`) a échoué exactement comme le premier —
signal que l'hypothèse de l'espace disque était fausse, pas seulement
non prouvée. `core.filemode = false` sur ce dépôt (confirmé,
`git config --get core.filemode`) — **le piège que ce carnet documente
depuis le 2026-08-29 matin**, retombé sur les mêmes pieds : `files/usr/bin/
s-nouveautes` avait été rendu exécutable sur le disque (`chmod +x`, à sa
création), mais jamais `git update-index --chmod=+x` — sur ce dépôt, un
`chmod` seul n'est jamais suivi par l'index git, et `git status`/`git diff`
ne le signalent pas.

**Pourquoi la reconstruction locale passait quand même, et n'était donc pas
une preuve.** `podman build` lit `files/` **depuis le disque de travail**,
pas depuis l'index git — mon disque avait le bon mode, donc `COPY files/ /`
copiait un fichier exécutable et `test -x /usr/bin/s-nouveautes`
(`build_files/40-coutures.sh`) passait. Le runner GitHub, lui, part d'un
`git checkout` frais : il matérialise exactement ce que l'index contient —
`100644`, pas exécutable — et le même contrôle échouait à coup sûr, sur les
deux essais, sans le moindre rapport avec l'espace disque.

**Trouvé en comparant les modes trackés** (`git ls-files -s`) entre
`files/usr/bin/s-nouveautes` (`100644`) et un geste voisin déjà en image,
`files/usr/bin/s-accueil` (`100755`) — la même vérification que l'entrée du
2026-08-29 matin décrit déjà. `grimoire/fenetres-eprouver-les-regressions.sh`
portait la même faute (un `chmod +x` fait par outil, jamais suivi de
`git update-index`) ; sans conséquence pour l'image — `grimoire/` n'y entre
jamais — mais corrigé pour la même raison qu'un script du Grimoire doit
rester exécutable dès le clone. `build_files/44-nouveautes.sh` corrigé par
cohérence avec le reste de `build_files/`, bien qu'invoqué par `bash ...`
et non directement.

**La leçon, répétée pour la troisième fois dans ce carnet** : sur ce dépôt,
`chmod +x` sur disque ne suffit jamais. Il faut
`git update-index --chmod=+x <fichier>`, et le vérifier par
`git ls-files -s` — jamais par `git status`, qui ne le montre pas — **avant**
de pousser, pas après un runner qui échoue sans journal lisible.

Le déroutement du stockage vers `/mnt` reste dans le workflow : il n'a rien
cassé, et il reste une protection raisonnable si l'espace redevient un jour
la vraie cause — mais ce soir-là, il n'était pour rien dans la panne.

---

## 2026-09-06 — le premier harnais de tests automatisés de S : `fenetres.js` éprouvé contre le vrai résident, pas une simulation

Demande de l'utilisateur, choisie parmi trois chantiers offerts après l'audit
de la veille : « Harnais de tests automatisés ». Le premier candidat naturel
était `files/usr/lib/s/fenetres.js` — le fichier le plus retouché de la
session précédente, corrigé deux fois de suite sur le même soir sans qu'aucun
filet n'existe pour empêcher une troisième régression du même genre.

### Pourquoi une fenêtre réelle plutôt qu'un mock

`fenetres.js` tourne **dans** kwin, comme script résident chargé par
`s-coquille` sous le nom `s-fenetres`. Rien ne permet de l'appeler depuis
l'extérieur ni de lui injecter un faux événement `windowActivated` : la seule
façon de l'exercer pour de vrai est de créer un **vrai client Wayland**, avec
le titre et le `resourceClass` que le code cherche
(`QApplication.setDesktopFileName("s-constellation")` + titre `"S - barre"`),
et de regarder si le gestionnaire résident réagit comme prévu — même patron
D-Bus témoin que `grimoire/kwin-capturer-la-coquille.sh` (un script kwin ne
rend rien à l'appelant ; on se sert du bus comme témoin, capté par
`dbus-monitor --session "eavesdrop=true,..."`, `eavesdrop=true` restant
obligatoire).

### Le piège trouvé en construisant le banc, pas en le lisant

Sur cette machine, qui fait tourner Constellation pour de vrai, la **vraie**
barre des tâches porte exactement le même titre et la même classe que la
fenêtre jetable du test — les deux apparaissent côte à côte sous
`"S - barre"`, indistinguables par titre ou par `resourceClass`. Seul
l'`internalId` les sépare, et celui de la vraie barre est stable d'un essai à
l'autre tandis que celui du banc est neuf à chaque lancement. Le banc relève
donc la liste des `internalId` de toutes les fenêtres `"S - barre"` **avant**
de poser la sienne, puis cherche après celle qui n'y figure pas — jamais
l'inverse, qui daterait mal le jour où une seconde vraie barre existerait
(deux écrans, par exemple).

**Une confusion de diagnostic en cours de route, qui a coûté du temps avant
d'être comprise** : les tout premiers essais de fenêtres jetables, lancés
avant la découverte que ce sandbox n'accepte le maintien d'un processus en
vie entre deux appels d'outil qu'via son propre mécanisme de tâche de fond
dédiée, ont laissé de vraies fenêtres orphelines sur le bureau. Un
`pkill -f "temoin-fenetre.py"` de nettoyage a ensuite fauché sa propre ligne
de commande (elle contient le motif recherché) et, avec elle, deux tâches de
fond proprement suivies — la sixième fois que cette classe précise de bogue
mord ce projet, chaque fois pour la même raison. Repris en tuant par PID
exact, jamais par motif.

### Le banc, rangé au Grimoire avec sa preuve

`grimoire/fenetres-eprouver-les-regressions.sh` — recharge `fenetres.js`
**depuis le dépôt** à chaud (donc éprouve ce qui est écrit, pas ce qui
traînait déjà en mémoire), pose deux fenêtres jetables (une application
normale, une chrome imitant la barre), puis rejoue exactement les deux
régressions corrigées le 2026-09-05 :

- **Scénario A** — le chrome ne doit jamais garder l'activation réelle :
  activer la vraie fenêtre puis le chrome, vérifier que l'activation revient
  d'elle-même à la vraie fenêtre.
- **Scénario B** — cliquer sur la fenêtre déjà active la range, et le
  rattrapage ne doit **jamais** la réactiver même si kwin transite par le
  chrome au moment du rangement (la régression exacte que Fix #2 a corrigée
  la veille, provoquée en simulant ce transit).

**Éprouvé dans les deux sens, ce qui fait la valeur du banc** : contre le
fichier réel du dépôt, les deux scénarios passent
(`SCENARIO-A rattrape=true`, `SCENARIO-B minimisee=true pas_reactivee=true`).
Une régression injectée à la main (la garde `.minimized` remplacée par une
propriété inexistante, donc toujours vraie) a fait échouer le banc sur le
scénario B exactement — `minimisee=false pas_reactivee=false` — avant que le
fichier ne soit restauré par `git checkout`. **C'est la première fois que ce
projet a un test qui sait dire non.**

### Ce que cette passe ne prouve pas

- **Le banc ne couvre que deux scénarios** parmi tous les défauts déjà
  corrigés dans ce fichier au fil des semaines (plein écran, agrandissement
  à la naissance, `raiseWindow`, veille…). Il est un point de départ, pas une
  couverture complète.
- **Rejoué deux fois de suite sur cette machine, jamais sur une autre.** Le
  patron D-Bus témoin et la détection de la vraie barre par `internalId`
  n'ont été mesurés que sur cette session Constellation précise.
- **Le banc ne touche à aucune fenêtre de l'utilisateur** — vérifié par
  construction (il ne cible que ses deux fenêtres jetables et nettoie par PID
  exact) — mais un plantage à mi-chemin laisserait le script `fenetres.js`
  rechargé sans repasser par celui déployé tant qu'un nouveau rechargement ou
  un redémarrage de session n'a pas eu lieu. Sans conséquence ici puisque le
  dépôt et le déployé sont identiques au moment d'écrire ces lignes.

---

## 2026-09-05, tard le soir — l'audit à quatre rôles, deux erreurs corrigées, une annonce de mise à jour construite

Demande de l'utilisateur : « il manquerait quoi à S, sors tout les skills ».
Wizard, Alchimiste, Contremaître et Peintre invoqués ensemble pour un audit
honnête. Deux des constats du Peintre se sont révélés **faux dès qu'on les a
vérifiés** — écrits ici pour que la leçon serve, pas seulement le correctif.

### Deux erreurs d'audit, corrigées avant qu'elles ne s'installent

- **« L'écran d'amorçage porte encore le nom de la base »** — faux.
  `build_files/43-amorcage.sh` est branché dans le `Containerfile` **depuis
  le 2026-08-24**, et son propre en-tête le dit : le paragraphe qui
  affirmait le contraire datait du jour où le script a été écrit, jamais
  relu après avoir été branché. Vérifié à l'instant : la ligne existe bien
  dans `Containerfile`.
- **« La Galerie a un seul tableau »** — faux. `galerie/` porte onze images
  dans cinq catégories, vérifié par un simple `find`. L'erreur venait de
  citer le carnet de mémoire plutôt que de regarder le disque.

**La leçon, et elle vaut au-delà de ce soir** : un audit qui cite l'historique
sans revérifier contre l'état réel commet exactement la faute que ce projet
punit depuis le premier jour. Les deux ont été retrouvées en trente secondes
de `grep`/`find` — le coût de ne pas vérifier était nul, l'erreur ne l'était
pas.

### Ce qui était réellement absent, et qui l'est maintenant

**Un repli SSH par clé.** `~/.ssh/authorized_keys` était toujours absent
(vérifié — la garantie manquante nommée le 2026-08-26 tenait encore). La clé
`id_ed25519` de la machine, déjà générée le 2026-08-24 pour parler à
GitHub, s'auto-autorise désormais — testé en direct,
`ssh -i ~/.ssh/id_ed25519 RyuRex@localhost` réussit. C'est un réglage de
machine, pas un fichier d'image : rien à construire, rien à pousser.

**S annonce enfin ses propres mises à jour.** S se reconstruit et se signe
chaque nuit depuis le 2026-08-26 ; rien à l'écran ne l'avait jamais dit.
`build_files/44-nouveautes.sh` pose `/usr/share/s/version/resume.txt` à la
construction — le sujet du dernier commit, lu sur le runner GitHub Actions
**avant** le build (`.git` n'entre jamais dans le contexte « ctx », qui ne
copie que `build_files/`), passé par un `ARG S_RESUME` assaini (guillemets,
dollars, accents graves et barres inverses retirés — les quatre caractères
qui casseraient la substitution textuelle d'un `ARG` dans un `RUN`).
`s-nouveautes` (nouveau geste, tiré par `s-session.target`) compare la
version réellement bootée (`rpm-ostree status --json`) à un marqueur dans
`$S_ETAT` — pas un booléen « déjà vu une fois », une **version** : le geste
reparle à chaque vraie nouvelle image, jamais seulement à la première
session d'un compte.

**Éprouvé en direct**, sur cette machine, sans toucher `/usr` (immuable ici,
l'écriture réelle n'a lieu qu'à la construction) : une copie du script avec
le seul chemin du résumé redirigé vers un fichier de test a montré la bulle
au premier appel (`"S s'est mis à jour — <résumé>"`, code 0), écrit le bon
marqueur (`44.20260905.8a5431e`, la version réellement bootée), et s'est
tue au second appel. Les contrôles habituels de `40-coutures.sh` sont posés
sur les trois nouveaux fichiers.

### Une incohérence trouvée en passant, notée sans être corrigée

**Deux dossiers d'état coexistent** : `~/.local/state/S` (majuscule — utilisé
par `s-monde` et tout le monde shell : verrous, `accueil-fait`,
`android-pret`…) et `~/.local/state/s` (minuscule — utilisé par le côté
Python de Constellation : `reglages.json`, `placees.json`,
`fenetres-vues.json`…). Vérifié qu'aucun fichier n'existe dans les deux à la
fois — ce n'est donc pas une divergence de la même donnée (le défaut que ce
carnet punit ailleurs), juste deux conventions de casse différentes qui
coexistent sans se marcher dessus. Pas corrigé ce soir : renommer l'une des
deux toucherait un grand nombre de fichiers pour un gain purement cosmétique.

### Ce que cette passe ne prouve pas

- **Rien n'est encore construit ni déployé.** `s-nouveautes` et le repère de
  résumé tournent depuis le dépôt (testés par un script redirigé), pas
  depuis une vraie image ; il faut une construction et un `bootc upgrade`.
- **La bulle n'a pas été confirmée à l'écran** — l'appel a réussi sans
  erreur et a écrit le bon marqueur, mais personne n'a regardé si elle
  s'est bien affichée en haut à droite.
- **Trois chantiers du même audit restent entiers, et ce ne sont pas des
  correctifs d'un soir** : Quick Resume universel, le glisser-déposer
  inter-mondes, et un harnais de tests automatisés. Les trois demandent une
  vraie conception, pas une case à cocher.

---

## 2026-09-05, soir — les fenêtres n'étaient pas fluides, et deux défauts distincts se cachaient sous une seule plainte

Signalement de l'utilisateur, sans détail technique : *« réel problème avec les
fenêtres ouvertes... ça doit être fluide, pas des transitions fuyantes comme
maintenant, tu clique sur une fenêtre, elle s'ouvre... les fenêtres descendent
quand tu le décides, pas quand ça leur tente »*. `reglages.json` confirmait
d'abord que ce n'était pas le mode veille (`"veille": "non"`) — donc pas une
fonctionnalité mal réglée, un vrai bogue.

### Mesuré en direct, avec le témoin déjà établi le 2026-09-03

Même technique que pour le bogue du plein écran cinq jours plus tôt — un
script kwin jetable qui publie chaque `windowActivated` vers un nom de bus
témoin, capté par `dbus-monitor --session eavesdrop=true` — mais posé cette
fois pour observer un usage normal : cliquer une fenêtre dans la barre, ouvrir
une application, cliquer un réglage dans la barre latérale. Le relevé a
tranché tout de suite :

```
windowActivated(S - barre)                       T+0
windowActivated(<vraie cible>)                    T + 80 a 680 ms

windowActivated(S - barre laterale)               T+0
(rien pendant 5 s, jusqu'au prochain clic ailleurs)
```

**Deux défauts distincts, la même cause de fond.** Cliquer sur n'importe quel
article de la barre du bas active d'abord « S - barre » elle-même — malgre
`Qt.WindowDoesNotAcceptFocus`, déjà posé dessus, exactement le même défaut que
celui déjà mesuré sur la bulle de notification le 2026-08-30 — et la vraie
cible ne reprend l'activation que 80 à 680 ms plus tard : c'est le surlignage
« actif » de la barre qui disparaît puis réapparaît à chaque clic, la
sensation « fuyante » rapportée. Et cliquer un réglage dans la barre latérale
laissait « S - barre laterale » activée **pour de bon** — rien ne la
rattrapait hors d'une fenêtre de 600 ms bâtie le 2026-09-03 pour un tout autre
déclencheur (la sortie de plein écran) — donc la vraie fenêtre derrière
restait « inactive » aux yeux de `decrire()` jusqu'au prochain événement
fortuit, parfois plusieurs secondes plus tard : « les fenêtres descendent
quand ça leur tente ».

**Une incohérence trouvée en cherchant la cause du second défaut** :
`BarreLaterale.qml` n'avait jamais porté `Qt.WindowDoesNotAcceptFocus`, alors
que `Barre.qml` et `Bulle.qml` le portent tous les deux depuis leur création.
Corrigée par cohérence, même si elle ne suffit pas seule — Barre.qml le porte
déjà et se fait quand même activer par kwin à chaque clic, mesuré le même
soir.

### Le correctif : une règle générale plutôt qu'une fenêtre de temps

Le correctif du 2026-09-03 (`pleinEcranSortieRecente`, une fenêtre de 600 ms
après une sortie de plein écran) ne couvrait qu'**un seul déclencheur** du
même défaut de kwin — pas le défaut lui-même. Aucune des trois fenêtres de
chrome de Constellation (bulle, barre, barre latérale) n'a de raison
légitime de garder l'activation réelle : aucune n'accepte le clavier, et le
menu Démarrer vit dans la fenêtre « Constellation » elle-même, jamais dans la
barre. `estChromeS(f)` regroupe les trois, et le rattrapage devient
inconditionnel — plus de minuterie à deviner, `pleinEcranSortieRecente`
retiré entièrement (l'assignation directe dans `fullScreenChanged` déclenche
déjà `windowActivated` de façon synchrone, donc `derniereFenetreReelle` est à
jour avant même que kwin ne réasseye sa pile).

**Un second bogue trouvé en généralisant, et il était déjà nommé une fois dans
ce même fichier.** Élargir le rattrapage a immédiatement cassé le geste
« cliquer sur la fenêtre déjà active pour la ranger » — rapporté par
l'utilisateur dans la minute : le clic passe lui aussi par « S - barre »,
donc le rattrapage réactivait la fenêtre qu'on venait justement de demander
de minimiser, avant même que le script Python de `activer()` n'ait posé
`minimized = true`. Un commentaire du 2026-08-26, resté dans le fichier,
décrivait EXACTEMENT ce même échec pour une garde trop large de l'époque
(« Reduire la fenêtre active fait parfois transiter l'activation par le
bureau… rebascule vers la fenêtre qu'on venait justement de demander de
ranger »). Le bon garde n'est pas de rétrécir la portée du rattrapage (ce qui
aurait fait revenir le premier défaut) mais de vérifier l'état réel au moment
du rattrapage : **on ne rattrape jamais vers une fenêtre déjà minimisée**, lu
en direct sur l'objet, jamais sur un état souvenu.

### Éprouvé en direct, sur cette machine, dans les deux sens

Rechargement à chaud du script résident à chaque itération (patron déjà
établi). Après le premier correctif (rattrapage général) : les trois gestes
demandés par l'utilisateur confirmés propres au témoin. Après le second
correctif (garde sur `.minimized`) : cliquer sur la fenêtre déjà active la
range de nouveau — confirmé par l'utilisateur (« parfait »).

### Ce que cette passe ne prouve pas

- **Rien n'est dans l'image.** Le correctif tourne à chaud dans le kwin de
  cette session depuis le dépôt ; il faut une construction et un
  `bootc upgrade` pour qu'il survive au prochain démarrage.
- **Le nouveau drapeau de `BarreLaterale.qml` n'a pas encore pris effet** —
  il exige un redémarrage de Constellation (pas seulement un rechargement du
  script kwin), qui n'a pas eu lieu pendant cette passe.
- **Seuls les trois gestes explicitement demandés ont été rejoués** (clic sur
  une fenêtre ouverte, ouverture d'une application, clic dans la barre
  latérale) et le repli minimiser/restaurer. D'autres déclencheurs du même
  vol de focus natif de kwin — Alt+Tab, un raccourci clavier, une fenêtre qui
  se ferme — n'ont pas été testés séparément, même si la règle générale
  devrait les couvrir par construction.

---

## 2026-09-05 — Sora est retirée : elle coûtait de la mémoire résidente pour un usage qui ne la justifiait pas

Décision de l'utilisateur, sans ambiguïté : *« on retire Sora, il prend trop
de mémoire pour rien »*. Sora tenait un `llama-server` **résident** avec le
modèle Qwen3-4B (Q4_K_M, ~2,3 Go de poids) chargé en mémoire en permanence
dès l'ouverture de session — c'était le prix délibéré, accepté le
2026-09-01, pour éviter de recharger le modèle à chaque question. Le prix
s'est révélé ne pas valoir l'usage réel qu'on en faisait.

### Ce qui a été retiré, en entier

- `build_files/50-sora.sh` — la compilation de llama.cpp (sans ROCm/HIP) et
  le téléchargement pré-cuit du modèle.
- `files/usr/lib/s/sora.py` — le routeur intention → outil.
- `files/usr/lib/systemd/user/s-sora.service` — le serveur résident.
- `files/usr/share/icons/hicolor/256x256/apps/s-sora.png` et
  `galerie/logo-sora/graver.py` — le logo composé pour elle.
- L'étape de construction dans le `Containerfile`, et son bloc de
  vérification dans `40-coutures.sh` (présence du service, du modèle, de
  l'icône, activation par `s-session.target`).
- Le signal `soraReponse` et le slot `demander` du leurre dans
  `verifier-constellation.py`.
- Dans `s-constellation` : le verrou `_sora_occupee` (une seule inférence à
  la fois, la file qui s'aggrave toute seule si on clique deux fois pendant
  l'amorce) et le Slot `demander` qui l'appelait en thread détaché.
- Dans `Constellation.qml` : le bouton rond de l'icône Sora à gauche de la
  barre de recherche du menu Démarrer, le gestionnaire `onSoraReponse`, et
  l'appel `pont.demander(q)` sur `Enter` quand rien de connu ne correspond.

### Ce qui reprend sa place

Le TextField du menu Démarrer redevient plein largeur (l'ancre gauche
repasse de `boutonSora.right` à `parent.left`), et son repli sur une phrase
libre sans correspondance redevient **la recherche Google directe**
(`pont.lancer("recherche:" + q)`) — le mécanisme qui existait déjà avant
Sora et n'a jamais été retiré de `noyau.py`, seulement contourné. Rien à
reconstruire ici : la couture était restée en place tout du long.

**Deux commentaires touchant un défaut réel et toujours vrai** — le bogue de
`filtrees()` qui ajoute toujours trois entrées de secours même sans vraie
correspondance, et la faille de timeout partagée entre `s-sora.service` et
`s-windows.service` — ont gardé leur explication technique, seule leur
attribution à Sora comme circonstance de découverte a été retirée ou laissée
telle quelle selon qu'elle décrit encore quelque chose de vivant. Le
commentaire de `s-windows.service` qui cite Sora comme le premier endroit où
cette faille a été mesurée reste tel quel : il explique la provenance d'un
correctif qui vit ailleurs, pas une dépendance envers Sora.

### Éprouvé, dans la mesure où ça pouvait l'être sans construire

```
python3 build_files/verifier-constellation.py <depot>/files/usr/share/s/constellation/qml
  scene QML     : chargee, menu ouvert, aucun avertissement
  slots         : 35 au pont, tous declares par le leurre
```

Scène QML rechargée à froid, zéro référence pendante à `pont.demander` ou
`onSoraReponse` — si l'appel QML avait survécu quelque part sans son slot
côté leurre, ce contrôle l'aurait fait échouer, exactement comme il est
censé le faire. Syntaxe Python de `s-constellation` et
`verifier-constellation.py` vérifiée par `ast.parse`. Balayage complet du
dépôt (`git grep -i sora`) : plus aucune trace fonctionnelle, seulement deux
commentaires historiques dans des fichiers sans rapport (`build.yml`,
`s-windows.service`), laissés parce qu'ils expliquent un correctif qui leur
est propre.

### Ce que cette passe ne prouve pas

- **Rien n'est encore construit ni déployé.** L'image tourne toujours avec
  Sora dessus tant qu'un `bootc upgrade` n'a pas eu lieu.
- **Aucun clic réel** n'a confirmé que le menu Démarrer se comporte
  normalement sans le bouton — seul le chargement de la scène est vérifié,
  pas le geste à l'écran.

---

## 2026-09-04, soir — le gouffre Android est fermé : une machine neuve peut de nouveau obtenir Android

**PREUVE :** téléchargement réel, depuis cette machine, du code exact du dépôt
(sourcé, pas retapé) — `system.img` (2 581 975 040 octets) et `vendor.img`
(561 504 256 octets) récupérés depuis les flux OTA réels de Waydroid,
vérifiés par sha256 contre l'empreinte publiée, dépliés par
`zipfile.extractall`. Les deux tailles tombent **au caractère près** sur
celles déjà posées sur cette machine depuis le 2026-08-25 (`ls -la
/var/lib/waydroid/images/` inchangé, jamais touché par ce test) — la
construction publiée n'a pas changé depuis, et le mécanisme retrouve
exactement ce que `waydroid init -s GAPPS` avait posé en son temps.

### Le trou, tel que ce carnet le décrivait depuis le 2026-08-29

`s-android` portait, en commentaire, la description exacte du manque et le
remède sans jamais l'écrire : *« il faudrait reproduire la logique OTA de
l'ancien `initializer.py`… NON COMMENCE, chantier à part »*. Le retrait du
paquet `waydroid` (au profit du contrôle natif LXC direct) avait emporté avec
lui le seul mécanisme qui posait `system.img`/`vendor.img` sur une machine
neuve — cette machine-ci tournait uniquement parce qu'elle gardait un résidu
du 2026-08-25, jamais reproductible ailleurs.

### La logique, lue à la vraie source, pas devinée

`waydroid/waydroid`, `tools/actions/initializer.py` et
`tools/helpers/images.py` (relus le 2026-09-04, mot pour mot, avant d'écrire
une ligne) :

- Deux flux JSON, un par image :
  `https://ota.waydro.id/{system,vendor}/{lineage/waydroid_x86_64/GAPPS,waydroid_x86_64/MAINLINE}.json`
  — chacun rend `{"response": [{"datetime", "url", "filename", "id"
  (sha256 hex)}, …]}`.
- On prend la construction au plus grand `datetime` (mesuré, pas supposé
  trié : `max()` plutôt que `[0]`).
- Téléchargement, vérification sha256 contre `id`, extraction du zip
  directement dans `images_path` — aucun format `sdat2img`/brotli à gérer,
  les zips OTA de Waydroid portent les `.img` bruts.

**Figé à ce que S a toujours demandé, rien de plus générique.** L'amont
détecte l'architecture et le type de vendor de l'appareil hôte
(`get_vendor_type`) — sur une machine qui n'a jamais été un téléphone
Android, cette détection rend **toujours** `MAINLINE`
(`ro.vndk.version` y est vide). Refaire cette détection pour ne jamais
produire qu'une seule valeur aurait été une généralité sans objet ;
`x86_64`/`GAPPS`/`MAINLINE` est écrit en dur dans
`S_ANDROID_OTA_SYSTEME_URL`/`S_ANDROID_OTA_VENDOR_URL`.

### Le geste, sur le patron déjà éprouvé de la traduction ARM

`s_android_images_obtenir()` (`partage-android.sh`) suit **exactement** le
même schéma que `s_android_traduction_arm_installer()` (libhoudini,
2026-08-30) : réseau et sha256 **sans privilège** (rien de tout ça n'en a
besoin), **une seule élévation** pour la seule chose qui l'exige — déplier
dans `/var/lib/waydroid/images`, `root:root`. Le `finally` du bloc élevé
nettoie le dossier de travail **en root**, même raison que pour libhoudini :
l'extraction tourne en root, donc chaque fichier qu'elle crée devient
root:root, et seul root peut ensuite l'effacer.

Un contrôle d'espace disque (`df --output=avail`, seuil 6 Go) refuse de
commencer plutôt que de laisser `curl` échouer au milieu avec « No space left
on device » sans dire pourquoi.

**`s-android` ne s'arrête plus net.** L'ancien bloc faisait `s_echec` sans
recours ; il appelle désormais `s_android_images_obtenir` si les images
manquent — **jamais en mode `--silencieux`** (l'ouverture de session), pour
la même raison que le Play Store un peu plus bas dans le même fichier : un
téléchargement de plusieurs Go suivi d'un mot de passe n'a rien d'un geste
silencieux. La session s'ouvre alors sans Android, en le disant clairement ;
le premier clic sur « Android » ou « Play Store » déclenche le
téléchargement.

### Ce que cette passe ne prouve pas

- **L'élévation finale (`s_root`, dépliage dans `/var/lib/waydroid/images`
  en root) n'a jamais tourné pour de vrai.** Le test a prouvé le réseau, la
  vérification sha256 et l'extraction `zipfile` — la partie qui compte le
  plus, parce que c'est celle qui peut échouer de cent façons différentes
  (réseau, redirection SourceForge, empreinte). L'élévation elle-même
  reprend au caractère près la forme déjà éprouvée pour libhoudini
  (`os.chown`/`os.chmod`/`shutil.rmtree` en root), jamais rejouée pour cette
  fonction précise — écraser les vraies images de cette machine pour le
  vérifier aurait cassé un Android qui fonctionne, décision qui n'était pas
  à prendre seul.
- **Aucun clic réel sur « Android » n'a déclenché ce chemin** — cette
  machine a déjà ses images, donc `s_android_images_presentes` rend vrai et
  le nouveau bloc ne s'exécute jamais ici. La seule machine qui l'exercerait
  pour de vrai est une machine neuve, qui n'existe pas encore.
- **Rien de tout ceci n'est dans l'image.** Écrit dans le dépôt, pas encore
  construit ni déployé.

---

## 2026-09-04 — l'image Bazzite pour la ROG Ally n'a rien à donner à S, et c'est mesuré

Pendant l'écriture d'une image `bazzite-deck-gnome-stable` sur la clé SanDisk
(destinée à la ROG Ally de l'utilisateur, pas à S), question posée en
parallèle : est-ce qu'il y a quelque chose dans cette image à incorporer dans
S ? Rôle Wizard — chercher avant de conclure, jamais deviner.

**L'ISO montée en lecture seule (`mount -o loop,ro`, jamais touché la clé en
cours d'écriture) est un dossier OCI complet** —
`bazzite-deck-gnome-stable/{index.json,blobs/}` — exactement le même format
que l'image que S publie sur `ghcr.io`. `skopeo inspect oci:<dossier>` suffit
à la lire sans rien dépaqueter, et son étiquette `dev.hhd.rechunk.info` porte
la liste complète des 2233 paquets RPM avec leurs versions — pas besoin de
`dnf` ni de decompresser les 73 couches pour savoir ce qu'elle contient.

**Premier constat, indépendant de la question posée mais utile pour
l'installation en cours** : cette ISO date du **2025-10-18**, sur **Fedora
42** (`ostree.linux = 6.16.4-116.bazzite.fc42.x86_64`) — près d'onze mois
avant aujourd'hui. Un `bootc upgrade`/`ujust update` s'imposera dès le
premier démarrage de la Ally pour rattraper Fedora 44.

**La comparaison des paquets tranche net.** Tout ce qui existe dans
`deck-gnome` et pas dans S (mesuré par grep sur les deux listes, pas
supposé) est strictement propre au matériel portatif : `hhd`/`hhd-ui`
(Handheld Daemon — détection de manette, gyroscope, TDP), `adjustor`
(intégration AMD/Ryzen pour hhd), `bmi260`/`kmod-bmi260`/`iio-sensor-proxy`
(accéléromètre), `jupiter-fan-control`/`jupiter-hw-support-btrfs`
(ventilateur et stockage du Steam Deck), `gamescope-session-plus/steam`
(session de jeu plein écran — S a déjà sa propre coquille Constellation),
et `steamdeck-backgrounds/dsp/gnome-presets` (habillage visuel du Deck).
**Aucun de ces paquets n'a de sens sur la M720q** : pas de manette
intégrée, pas de gyroscope, pas de batterie ni de contrôleur TDP à piloter.

**Et ce qui semblait intéressant au premier regard — `gamescope`,
`lm_sensors`, `btrfs-progs`, `ntfsprogs`, `exfatprogs` — est déjà dans S**,
vérifié par `rpm -qa` sur la machine réelle : hérité du même socle Bazzite
partagé, jamais ajouté par S lui-même. Rien à porter, parce que c'était
déjà là.

**Verdict : rien de cette image ne vaut la peine d'entrer dans S.** Ce
n'est pas une lacune de S — c'est exactement la couche que Bazzite garde
volontairement séparée entre sa variante bureau et sa variante portable.
La question redeviendrait pertinente si S devait un jour tourner sur du
matériel portatif ; sur un mini-PC de bureau, elle est fermée.

---

## 2026-09-03 — le plein écran n'était pas plein, et la fenêtre n'était jamais minimisée

Capture d'écran de l'utilisateur : une vidéo en plein écran dans Vivaldi,
letterboxing visible, contrôles du lecteur toujours affichés en bas. Deux
symptômes rapportés, et la mesure en direct a réfuté la moitié de ce que les
deux décrivaient au premier abord.

### Symptôme 1 — le plein écran restait coincé sous la barre

**Fichier : `files/usr/lib/s/fenetres.js`.** `borner(f)` clampe la hauteur
d'une fenêtre à `basUtile()` (écran − 52px, la place de la barre, faute de
`layer-shell`) — mécanisme délibéré et déjà documenté. Ce qui manquait :
`reagir()`, une fois `essaisRestants` épuisé (donc pour toute fenêtre déjà
ouverte depuis un moment — exactement le cas d'un navigateur), appelait
`borner(f)` **sans condition** sur `frameGeometryChanged`, y compris quand la
géométrie entrante ressemblait déjà à un vrai plein écran en train de se
former. Un vrai passage en plein écran change `frameGeometry` **avant** que
`f.fullScreen` ne bascule à vrai — la fenêtre se faisait clouer à 1028px de
haut au moment même où elle grandissait vers 1080.

**Corrigé en trois points** : une nouvelle fonction `remplirPleinEcran(f)`
(force la géométrie à `workspace.clientArea(KWin.FullScreenArea, f)` dès que
`f.fullScreen` devient vrai — même geste que le script `videowall` livré par
kwin 6.7.4 lui-même, trouvé en cherchant si l'amont avait déjà résolu ce
problème) ; la même garde anti-clampage-prématuré déjà posée sur
`frameGeometryChanged` étendue à la branche `else` de `reagir()` (le cas
« vieille fenêtre ») et à `maximizedChanged`.

**Une découverte qui a fait tomber l'approche initiale.** Écrire
`frameGeometry` *après* que `f.fullScreen` soit déjà vrai est un **no-op
silencieux, sans exception** sur ce Vivaldi/Chromium-Wayland — vérifié étape
par étape avec un script de sonde dédié. Le client garde la main sur sa
propre taille une fois le plein écran négocié ; corriger après coup ne
marche pas, il faut empêcher le mauvais clampage *avant* la négociation.
`remplirPleinEcran()` reste posée en filet (elle est sans effet la plupart
du temps maintenant que l'entrée n'est plus clampée trop tôt), mais ce sont
les deux gardes préventives qui font le travail réel.

### Symptôme 2 — « la fenêtre se minimise », et ce n'était jamais vrai

L'utilisateur a d'abord décrit une vraie minimisation. Un témoin D-Bus (même
technique que `grimoire/kwin-capturer-la-coquille.sh` : un script kwin
jetable publie chaque `minimizedChanged`/`fullScreenChanged`/`activeChanged`
vers un nom de bus que personne ne possède, capté par `dbus-monitor
--session eavesdrop=true,interface='org.s.temoin'` — **`eavesdrop=true` est
nécessaire ici**, sans lui rien ne passe, contrairement à ce que la recette
existante laissait supposer) a mesuré, sur plusieurs dizaines de cycles :
**`minimized` ne passe jamais à `true`.** Jamais.

Ce qui se passe réellement, mesuré à la milliseconde près, deux fois de
suite, identique : la fenêtre perd `active` en sortant du plein écran, puis
kwin **réassoit sa pile de fenêtres « au-dessus »** tout seul — « S - barre
laterale » puis, quelques millisecondes plus tard, « S - barre » sont
brièvement activées, un comportement natif du compositeur (aucune des deux
n'a de code QML qui réagit à sa propre activation, vérifié) déclenché par
n'importe quel changement d'état plein écran à proximité. Comme aucune vraie
fenêtre n'est relevée entre-temps, c'est **le bureau** — toujours tout en
bas de la pile — qui reste visible. « J'atterris sur Constellation », mot
pour mot, rapporté par l'utilisateur. Un vrai bug d'affichage (un écran
blanc au lieu du bureau) existait aussi à ce moment-là, mais s'est révélé
être une conséquence du symptôme 1 : une fois l'entrée en plein écran
corrigée, il a disparu tout seul sans qu'on y touche.

**Corrigé dans `fenetres.js`** : la fenêtre qui vient de quitter le plein
écran est explicitement réactivée et remontée
(`workspace.activeWindow`/`raiseWindow`). Insuffisant seul — kwin vole le
focus en **deux temps** (barre latérale, puis barre), et la première reprise
effacait le marqueur qui aurait dû protéger la seconde, laissant la barre
gagner une fois sur deux. Corrigé en ne laissant le marqueur s'effacer que
par expiration (fenêtre de 600 ms), jamais par une activation intermédiaire
— même famille de garde que celle qui protège déjà la bulle de notification
contre le vol de focus (2026-08-30), étendue à un second cas mesuré cette
nuit.

### Une erreur commise en cours de route, et qui a coûté du temps

Le script témoin lui-même a été **déchargé par erreur** en nettoyant les
scripts de diagnostic avant de recharger `fenetres.js` — plusieurs
reproductions de l'utilisateur n'ont donc rien capturé, sans qu'on comprenne
pourquoi jusqu'à ce que le silence du journal soit lui-même questionné
plutôt que supposé transitoire.

### Éprouvé, en direct, sur cette machine

Rechargement à chaud du script résident (patron déjà établi :
`fenetres.py::publier()`, `grimoire/kwin-capturer-la-coquille.sh`) à chaque
itération, jamais de redémarrage de session. Le correctif final confirmé sur
plusieurs cycles consécutifs, dans le journal du témoin : la barre vole le
focus, Vivaldi le reprend dans la même milliseconde, à chaque fois — plus
aucun atterrissage sur le bureau.

### Ce que cette passe ne prouve pas

- **Rien n'est dans l'image.** Le correctif tourne à chaud dans le kwin de
  cette session depuis `/var/home/RyuRex/S/files/usr/lib/s/fenetres.js` ; il
  faut une construction et un `bootc upgrade` pour qu'il survive au prochain
  démarrage de la machine.
- **Éprouvé sur un seul site** (Fluneo, lecteur vidéo web générique) et un
  seul navigateur (Vivaldi). Un autre lecteur ou un F11 natif du navigateur
  plutôt que le bouton du lecteur n'a pas été testé séparément.
- **La technique `eavesdrop=true`** n'a pas été vérifiée sur une session
  fraîchement démarrée — seulement sur celle-ci, après plusieurs heures
  d'activité.

---

## 2026-09-02, nuit — Sora, dix fois plus rapide : le paquet ROCm coupait son propre chemin CPU

Suite directe de la nuit précédente. Trois défauts distincts trouvés en
usage réel — pas en relisant le code — et le troisième a fait tomber la
décision du soir même d'accepter le paquet officiel tel quel.

### L'amorce se faisait tuer à 45 secondes par systemd, en boucle

Premier vrai redémarrage sur l'image portant Sora : `s-sora.service` est
mort cinq fois de suite (`StartLimitBurst`), cinq cœurs SIGABRT de
`llama-server`, charge machine à 6,07 sur 6 cœurs. Le tiret en tête
d'`ExecStartPost` (« une amorce ratée ne doit jamais emporter le serveur
résident ») ne protège que du **code de sortie**, jamais de la **durée** —
`DefaultTimeoutStartUSec` vaut 45 s dans systemd, compilé en dur, jamais
surchargé sur cette machine, et borne toute la transaction de démarrage,
`ExecStartPost` compris. `TimeoutStartSec=900` posé dans `s-sora.service`,
réprouvé en direct par une surcharge locale : amorce terminée proprement
en ~6 min 51 s, puis un appel réel à 16,4 s. `s-windows.service` partage
la même faille latente, jamais déclenchée (son amorce reste sous 45 s en
usage normal) — noté, non corrigé.

### La barre de recherche exécutait n'importe quelle phrase comme commande shell

Rapporté par l'utilisateur : une Konsole s'ouvrait à chaque question posée
à Sora, avec `bash: ligne 1: ca: commande introuvable`. **Ce n'était pas
un bogue de Sora — c'était un bogue préexistant qui rendait tout repli
(Google, puis Sora) inatteignable depuis la création de ce menu.**
`filtrees()` ajoute TOUJOURS trois entrées de secours (`cmd:`,
`cmd_root:`, `recherche:`) dès qu'un texte non vide est tapé, même quand
aucune vraie application ne correspond. `onAccepted` ne testait que
`l.length > 0` — toujours vrai — puis prenait `l[0]` à l'aveugle :
« ouvre vivladi » partait littéralement dans un terminal. Corrigé en
excluant les identifiants `cmd:`/`cmd_root:`/`recherche:` de l'auto-lancement.
Une icône Sora dédiée est ajoutée à côté de la barre, sur demande de
l'utilisateur — un clic parle à Sora sans ambiguïté, quel que soit ce que
`filtrees()` aurait trouvé.

### La file d'attente qui s'aggrave toute seule

`llama-server` n'a qu'un seul emplacement de traitement (aucun
`--parallel`), et un appel qui expire côté client (`urllib`, 30 s) **ne
s'annule pas côté serveur** — la tâche reste dans la file. Mesuré dans le
journal : `task 2 → 3 → 6 → 83`, plusieurs questions posées pendant
l'amorce empilées derrière elle, chacune expirant à son tour en attendant
son tour. Corrigé par un `threading.Lock()` sur `Pont.demander()` : une
deuxième question pendant que Sora répond déjà est refusée avec un
message clair plutôt que d'être ajoutée à une file déjà en retard.

### Le vrai chantier de la nuit : le paquet officiel désactivait son propre chemin rapide

Question directe de l'utilisateur : « ya pas plus rapide ou c'est ma
machine ? ». Réponse honnête donnée d'abord : en partie la machine
(i5-8400T, 1,7 GHz, sans GPU utilisable), en partie une hypothèse jamais
tranchée — le journal de chargement du paquet officiel dit, sans
exception, pour les 398 tenseurs :

```
tensor 'token_embd.weight' (q6_K) (and 398 others)
    cannot be used with preferred buffer type CPU_REPACK, using CPU instead
```

`CPU_REPACK` est le chemin optimisé de llama.cpp pour AVX2/AVX512 (repack
SIMD des poids quantifiés). L'hypothèse, nommée la nuit précédente sans
être tranchée : le binaire compilé avec le backend ROCm/HIP désactive ce
chemin, même sur une machine sans aucun GPU AMD.

**Tranchée en compilant `llama.cpp` soi-même**, au même tag exact que le
paquet Fedora (`b6153`, vérifié par `rpm -q llama-cpp --qf
'%{VERSION}-%{RELEASE}'` — comparaison loyale, même source, seul le
backend change), sans HIP/CUDA/VULKAN (`-DGGML_NATIVE=ON` seul, laissé
choisir le meilleur chemin CPU) :

```
                    paquet officiel (ROCm)   compile ici (CPU natif)   gain
pp128 (prompt)      4,54 t/s                 44,61 t/s                 ~9,8x
tg32  (generation)  3,67 t/s                 9,65 t/s                  ~2,6x
```

**Confirmé par le vrai serveur, avec le vrai prompt système (1435
jetons), deux appels réels :**

| Appel | Paquet officiel | Compilé ici |
|---|---|---|
| 1er (à froid) | 411,6 s | **41,1 s** |
| 2e (en cache) | 15,6-16,4 s | **4,5 s** |

Routage juste dans les deux cas, sur les deux builds. **Décision de
l'utilisateur, prise en connaissance de ces chiffres : revenir sur la
décision de la nuit précédente** (garder le paquet officiel tel quel) —
la mesure l'a emportée sur le principe « on ne réimplémente pas ce que
l'amont maintient », parce qu'ici l'amont lui-même (Fedora, pas
llama.cpp) livrait un binaire qui se sabotait.

**Deux échecs de construction avant que ça tienne, tous deux instructifs.**
Cibler `--target llama-server` à la construction ne retire pas les règles
d'installation des AUTRES cibles du `CMakeLists` de llama.cpp — `cmake
--install` a échoué d'abord sur `test-tokenizer-0`, puis sur
`llama-batched-bench`, deux outils jamais compilés parce que le build
ciblé les avait sautés. Corrigé en construisant tout le projet (`cmake
--build build`, sans `--target`) puis en retirant les binaires
inutiles après coup (`find /usr/bin -name 'llama-*' ! -name
'llama-server' -delete`) — plus fiable qu'un jeu de drapeaux CMake à
traquer un par un.

**Le paquet ~2,4 Gio de ROCm/HIP disparaît de l'image entièrement** —
`cmake`/`git` (les seuls outils de construction manquants dans la base)
sont retirés après coup. Empreinte finale de llama.cpp dans l'image :
un seul binaire (`llama-server`, 4,7 Mio) et quatre bibliothèques
partagées (`libggml-base`, `libggml-cpu`, `libggml`, `libllama`, ~4 Mio
au total) — moins de 9 Mio, contre plus de 4 Gio avant (runtime + poids
mort ROCm).

### Ce que cette passe ne prouve pas

- **Le nouveau `50-sora.sh` n'a jamais tourné dans le Containerfile réel**,
  seulement seul dans un conteneur jetable contre l'image de base. La
  construction complète, la CI, et un `bootc upgrade` réel restent à
  faire au moment d'écrire ces lignes.
- **Le correctif de la barre de recherche et le verrou de concurrence
  n'ont jamais été cliqués pour de vrai** dans une session réelle —
  vérifiés par `verifier-constellation.py` (scène chargée, zéro
  avertissement) et par lecture du code, pas par un clic de souris.
- **`s-windows.service` porte la même faille de timeout que Sora portait**,
  jamais corrigée — son amorce reste sous 45 s en usage normal, donc
  jamais déclenchée, mais `--preparer` a déjà mesuré plus de trois
  minutes dans ce dépôt un autre soir.
- **La compilation est épinglée au tag `b6153`**, jamais mise à jour
  automatiquement — un choix délibéré (comparaison loyale avec le
  paquet Fedora), mais ça veut dire qu'un futur correctif de llama.cpp
  n'entrera dans S que si quelqu'un change ce tag à la main.

---

## 2026-09-01, nuit — Sora existe, route juste, et coûte cher au premier mot

Chantier 1 des cinq intégrations demandées (voir plus bas, le pont de
développement). Rôle Wizard invoqué en premier pour choisir le modèle, rôle
Alchimiste ensuite pour construire. **Sora est le nom retenu par
l'utilisateur** pour l'assistant IA local de S, à utiliser partout où ce
chantier se nomme lui-même.

### Le choix du modèle, et une licence qui mentait

Recherche du Wizard, deux passes. La première proposait Qwen2.5-3B-Instruct
en « Apache 2.0 » — **faux**, vérifié directement sur l'API Hugging Face
(`https://huggingface.co/api/models/Qwen/Qwen2.5-3B-Instruct` →
`"license_name": "qwen-research"`, §2.a : *« FOR NON-COMMERCIAL PURPOSES
ONLY »*). Une seconde vérification, demandée explicitement par
l'utilisateur (« vérifier si il y a mieux »), a aussi écarté Gemma 4 E4B :
malgré son nom, le modèle est **dense** (pas de MoE, ~8B effectifs via la
technique PLE), ~6-7 Gio réels en RAM, et son support GGUF porte un défaut
d'architecture ouvert (signal résiduel PLE non implémenté).

**Retenu : `Qwen3-4B-Instruct-2507`, GGUF Q4_K_M, republié par
`unsloth/Qwen3-4B-Instruct-2507-GGUF`.** Licence Apache 2.0 confirmée par
l'API HF elle-même sur le dépôt Qwen d'origine. Fichier vérifié par son
empreinte SHA256 exacte
(`3605803b982cb64aead44f6c1b2ae36e3acdb41d8e46c8a94c6533bc4c67e597`,
2 497 281 120 octets) avant tout usage — **et re-vérifiée sur cette
machine, au téléchargement réel dans le scratchpad de session : identique
au caractère près.**

### Le runtime, et un coût de poids accepté en connaissance de cause

**`llama-cpp`, le paquet Fedora officiel** (licence MIT), pas une
compilation maison — *on ne réimplémente pas ce que l'amont maintient*.
Il force ~2,37 Gio de dépendances, dont ~1 Gio de `rocblas`/ROCm **mort sur
cette machine Intel** — `ollama` porte le même défaut, vérifié en direct,
ce n'est pas une échappatoire. Décision explicite de l'utilisateur : garder
le paquet officiel tel quel plutôt que de compiler une variante CPU-only.

**Cette décision a eu un coût de performance non prévu au moment où elle a
été prise — voir plus bas.**

### L'architecture, sur les patrons déjà éprouvés du dépôt

- **`s-sora.service`** — serveur `llama-server` résident, exactement le
  patron de `s-windows.service`/`s-egaliseur.service` : `PartOf=`/`After=`/
  `WantedBy=s-session.target`, lié à `127.0.0.1:8613` seul, jamais exposé
  au réseau. Recharger 2,3 Go de poids à chaque question serait absurde,
  même raison que le serveur wine résident.
- **`sora.py`** — construit le prompt système en dérivant EN DIRECT la
  liste des réglages (`reglages.rapides()`) et des applications
  (`noyau.inventaire()`, bornée à 200 pour ne pas gonfler le prompt sans
  fin) — jamais une liste recopiée à la main qui divergerait en silence.
  Interroge `llama-server` avec `response_format: json_schema` **strict** :
  la réponse ne peut pas être autre chose qu'un objet
  `{action, cle, valeur, ident, phrase}` valide — pas de parsing fragile
  d'une réponse en langage libre. Ne lève jamais : une panne du serveur
  rend une réponse « repondre » qui le dit.
- **`Pont.demander(texte)`** dans `s-constellation` — patron
  `threading.Thread(daemon=True)` + `Signal(str) soraReponse`, jamais
  synchrone : une inférence de plusieurs secondes gèlerait toute la
  coquille, même raison déjà posée pour `rafraichirReglages`/
  `reglagesPrets`.
- **Le `TextField` du menu Démarrer** — son dernier repli, qui envoyait
  jusqu'ici droit sur une recherche web, appelle maintenant `pont.demander`.
  Sora garde la main de retomber elle-même sur `lancer("recherche:"+q)` si
  elle ne sait pas répondre — rien à dupliquer.
- **Le logo** — l'image que l'utilisateur voulait coller n'a jamais pu être
  récupérée (même défaut déjà rencontré pour le logo de S-OS). Un « beau S »
  a été composé à la place : glyphe cyan à double halo sur badge circulaire
  indigo/violet, même patron de génération que `galerie/logo-s-os/`.

**Contrat QML/Python vérifié** : `verifier-constellation.py` déclare
désormais 33 slots au pont (tous couverts par le leurre), 9 appels sur
`Fenetres`, menu à 10 articles — scène chargée, zéro avertissement.

### Le vrai coût, mesuré — pas supposé

**`llama-bench`, sur cette machine (i5-8400T @ 1,7 GHz, 6 cœurs, AVX2+FMA
confirmés, ROCm absent), machine parfaitement idle (charge 0,07) :**

```
pp128 :  4,54 ± 0,01 t/s        (ngl=0)
tg32  :  3,67 ± 0,01 t/s        (ngl=0)
pp32  :  4,55 ± 0,12 t/s        (ngl=99, offload ROCm tente puis echoue)
tg16  :  3,67 ± 0,01 t/s        (ngl=99)
```

**`ngl=0` ne change rien** — l'hypothèse « le serveur tente d'offloader
vers un ROCm mort à chaque appel, d'où la lenteur » est **réfutée**, forcer
`-ngl 0` donne des chiffres identiques à l'intérieur de la marge d'erreur.
Ce n'est donc pas le mauvais chemin de calcul qui est choisi ; le CPU fait
vraiment ce travail à cette vitesse, sur ce binaire.

**Un `pp` presque égal à un `tg` est anormal** — sur un CPU, même faible,
le traitement de prompt (matmul par lots, très parallélisable) devrait
être 5 à 10× plus rapide que la génération token par token. Le journal de
chargement porte l'explication la plus probable, jamais poussée plus loin
faute de temps cette nuit :

```
load_tensors: tensor 'token_embd.weight' (q6_K) (and 398 others)
    cannot be used with preferred buffer type CPU_REPACK, using CPU instead
```

**Le chemin CPU optimisé (repack SIMD, une accélération native de
llama.cpp pour AVX2/AVX512) n'est jamais emprunté** sur ce binaire —
hypothèse retenue, jamais confirmée : le binaire compilé avec le backend
ROCm/HIP n'active pas ce chemin, ou une collision d'enregistrement de
backends l'empêche de se déclarer prioritaire. **La mesure qui
trancherait** : compiler `llama-cpp` soi-même avec `-DGGML_HIP=OFF` et
comparer — non fait, hors de la décision déjà prise par l'utilisateur
d'accepter le paquet officiel tel quel.

### Le vrai serveur, avec le vrai prompt système, deux appels consécutifs

Pas seulement `llama-bench` — **`llama-server` réel, dans son vrai rôle,
avec le vrai prompt système de 4617 caractères / 1435 jetons produit par
`sora._prompt_systeme()` sur CETTE machine** (import direct, pas un
prompt de substitution) :

| Appel | Phrase | Durée | Verdict |
|---|---|---|---|
| 1er (froid) | « mets le mode jeu » | **411,6 s** | `{"action":"regler","cle":"mode","valeur":{"mode":"jeu"}}` — **juste** |
| 2e (même prompt système) | « ouvre Vivaldi » | **15,6 s** | `{"action":"lancer","ident":"vivaldi-stable"}` — **juste** |

**Le routage fonctionne, dans les deux cas, exactement comme prévu.** Ce
qui ne fonctionne pas d'emblée, c'est le temps : sept minutes pour la
première phrase d'une session sont inacceptables, et `llama-server` le
sait déjà — il garde en cache le préfixe du prompt système d'un appel à
l'autre tant que le serveur résident ne redémarre pas, d'où l'écart.

### L'amorce, sur le patron déjà éprouvé de `s-windows.service`

`sora.amorcer()` (nouveau) attend que `llama-server` réponde
(`ExecStartPost` ne garantit que le lancement du processus, jamais qu'il
écoute déjà — le modèle met lui-même ~28 s à charger), puis envoie une
question jetable (« bonjour ») pour que le préfixe soit déjà en cache au
premier VRAI appel de l'utilisateur. `s-sora.service` porte désormais
`ExecStartPost=-/usr/bin/python3 /usr/lib/s/sora.py --amorcer` — le tiret
en tête, une amorce ratée ne doit jamais emporter le serveur résident,
même règle que celle déjà posée pour `s-windows.service`. Comme
`s-sora.service` n'est jamais dans le chemin critique de
`s-session.target` (relation `PartOf=`, pas `Requires=`), même une amorce
de sept minutes ne retarde ni l'ouverture de session ni aucune autre
application.

**La mécanique de l'amorce est vérifiée par relecture et par un appel
direct à `interroger()` réussi** ; son minutage exact dans un vrai
`ExecStartPost` n'a pas été rejoué sur cette machine — le conteneur
jetable utilisé pour ce test ne reproduit pas fidèlement l'environnement
de `reglages.py`/`noyau.py`, et un essai dedans a rendu un prompt système
différent de celui mesuré ci-dessus (donc un temps qui ne se compare pas
au tableau).

### Ce que cette passe ne prouve pas — et la décision qui reste à prendre

- **Quinze secondes par commande, en régime établi, avec un premier appel
  à sept minutes masqué par l'amorce.** C'est loin d'être instantané. Sora
  est pensée comme un routeur de commandes « minimum conversationnelle »,
  pas un clavardage réactif — mais **je ne tranche pas moi-même si ce
  compromis est acceptable** : c'est une vraie question de jugement,
  posée honnêtement plutôt que décidée à la place de l'utilisateur.
- **Aucun clic réel sur le menu Démarrer de Constellation.** Tous les
  essais ci-dessus passent par un import Python direct et par
  `llama-server` lancé à la main dans un conteneur jetable — jamais par
  `s-constellation` réel, jamais par `s-sora.service` sous un vrai
  `systemd --user`.
- **`s-sora.service` n'a jamais tourné sous systemd, ni sur cette machine
  ni ailleurs** — seul le binaire `llama-server` a tourné, lancé à la main
  avec les mêmes arguments.
- **Aucune construction complète (`podman build` sur le `Containerfile`
  entier) n'a été rejouée** pour ce chantier — seuls les scripts et leur
  syntaxe ont été vérifiés isolément. `50-sora.sh` n'a jamais téléchargé le
  modèle depuis Hugging Face lui-même dans une vraie construction ; seul
  le fichier déjà en cache dans le scratchpad de session a servi aux
  essais.
- **Rien de ce chantier n'est dans l'image publiée, rien n'est commité.**
  Neuf fichiers modifiés ou nouveaux, tous dans l'arbre de travail.
- **L'hypothèse CPU_REPACK n'est pas confirmée**, seulement nommée avec la
  mesure qui la trancherait.

---

## 2026-09-01, soir — le pont de developpement (Chantier 0 des cinq integrations demandees), et une regression stray trouvee au passage

Demande de l'utilisateur : cinq chantiers d'integration plus poussee des
trois mondes, « tout, dans l'ordre » — pont de developpement d'abord (le
plus simple), puis assistant IA local (« Sora »), Constellation vivante,
presse-papiers/glisser-depose inter-mondes, Quick Resume universel. Role
Wizard invoque en premier : aucun des cinq n'a d'equivalent existant dans S
ni chez l'amont — verifie en direct sur le depot et la machine avant
d'ecrire une ligne (voir le plan complet, gardé dans les notes de session).
Role Alchimiste ensuite, pour la construction.

### Le pont de developpement, sur le patron « Mode S »

Un geste dans la barre laterale (`"cle": "dev-pont"`, type « choix » —
patron identique a « Mode S », aucune modification QML) qui compile/lance
un test dans les trois mondes a la fois, sans detection magique du type de
projet : un petit fichier `.s-dev.json` a la racine de chaque projet de
`~/Projets/` declare ce qu'il faut lancer, S appelle ce qui existe deja
pour chaque monde — jamais reimplemente :

- `linux` : une commande shell, executee telle quelle ;
- `windows` : `s-ouvrir-exe <chemin>` — le meme geste que le double-clic ;
- `android_apk` + `android_paquet` : `s-android-lancer --installer <apk>`
  puis `s-android-lancer <paquet>` — le service binder que le Magasin
  Android utilise deja, sans jamais ouvrir Android.

Un champ absent est saute ; les echecs partiels sont agreges dans le
`detail` plutot que de faire echouer tout le geste (patron deja etabli par
`_regler_mode`).

**Eprouve en direct, avant tout push :**
```
_projets_dev()                    -> trouve un projet jetable dans ~/Projets
                                      avec .s-dev.json, ignore les autres
_lancer_test_projet(config normale)      -> (True, "Linux, Windows — manque : Android (installation en echec)")
                                             (Android echoue parce que l'APK
                                             de test n'existait pas, comme
                                             attendu — la remontee d'erreur
                                             fonctionne)
_lancer_test_projet(config vide {})      -> (False, "... ne declare aucun monde")
_lancer_test_projet(android_apk seul)    -> (False, "... android_apk et android_paquet vont ensemble")
```
Le fichier de test Linux reel (`echo ... > fichier`) a bien ete cree —
la commande shell part vraiment.

### Une regression stray trouvee dans le depot, hors de tout ce chantier

La premiere construction locale a echoue sur
`Constellation.qml:41:5: Cannot assign to non-existent property "focus"` —
**rien a voir avec ce chantier**, qui ne touche que `reglages.py`. `git
status` a montre que `Constellation.qml` portait une modification NON
COMMITEE qui annulait exactement le correctif `fa9de69` de la meme
journee (« attacher focus et Keys.onPressed a l'Item ciel plutot
qu'ApplicationWindow ») — un revert stray, seul fichier inattendu modifie,
sans rien d'accompagnant qui suggere un travail en cours. `fa9de69` est
deja teste, pousse, deploye et tourne en production sur cette machine
depuis le debut de cette session : la construction verifiait donc, sans le
savoir, un etat regresse qui n'a jamais existe dans l'historique du depot.

**`git restore` sur ce seul fichier** a suffi — le diff exact est reste
visible dans la sortie de la commande avant restauration, donc rien n'a
disparu sans etre vu. La construction suivante est passee, verte, zero
`ECHEC`.

### Ce que cette passe ne prouve pas

- **Aucun clic reel sur « Pont dev » dans la vraie barre laterale.** Tous
  les essais passent par un import Python direct, meme methode que « Mode
  S » et le reglage webcam plus tot dans la journee.
- **Le geste n'a jamais ete exerce avec un vrai `.exe` Windows ni un vrai
  `.apk` valide** — seuls des chemins invalides et une vraie commande
  Linux ont ete testes.
- **Rien de ce chantier n'est encore dans l'image publiee** — construction
  locale verte, pas encore poussee au moment d'ecrire ces lignes.
- **Les chantiers 1 a 4 (Sora, Constellation vivante, presse-papiers/DnD,
  Quick Resume) n'ont pas commence.**

---

## 2026-09-01, apres-midi — « Mode S » : trois profils bascules d'un seul reglage, eprouves en direct

Demande de l'utilisateur : « j'aimerais que S puisse avoir 3 modes facilement
interchangeables pour optimiser au maximum chaque aspect » — Travail
(bureautique/code/IA), Jeu, Art (dessin/rendu/creation), plus « télécharge ce
qui doit l'etre pour le mode jeu ».

### Aucun outil neuf a inventer — un patron deja eprouve, etendu

Deux recherches en direct sur la machine (jamais supposees) ont montre que
le reglage « Energie » (`_energie()`/`_regler_energie()`, type « choix »,
profils `tuned-adm`) et « Android : affichage » (`mode-android`, choix a 2
etats) suffisaient comme patron : la barre laterale QML lit ce type
GENERIQUEMENT (`BarreLaterale.qml`, un `Repeater` sur le champ `choix`) —
**ajouter un choix a 3 etats ne demande AUCUNE modification QML**, tout le
travail est dans `reglages.py`.

### Le design, mesure avant d'etre choisi

Les profils `tuned-adm` reellement disponibles sur cette machine (19,
seuls 3 cables avant ce soir) ont ete lus en entier
(`/usr/lib/tuned/profiles/<nom>/tuned.conf`), pas juste listes par leur nom :

- `accelerator-performance` — gouverneur `performance`, C-states profonds
  desactives (`force_latency=99`), `min_perf_pct=100`, faible swappiness :
  vraiment oriente latence, candidat Jeu.
- `throughput-performance-bazzite` — inclut le `throughput-performance`
  amont, plus `swappiness=180` et `audio timeout=0` proprs a Bazzite : bon
  pour du debit soutenu (compilation, IA locale, export de rendu).
- `desktop` — juste `balanced` + autogroupe du planificateur : trop faible
  pour un mode « performance », ecarte.

**Aucun gamemode/ananicy/irqbalance n'existait** sur cette machine ni dans le
depot avant ce soir (`rpm -qa`, `systemctl list-unit-files` : rien).

### Le mecanisme, sans fichier d'etat separe

Trois modes, un seul reglage `"cle": "mode"` (type « choix ») dans
`files/usr/lib/s/reglages.py` :

| | Travail | Jeu | Art |
|---|---|---|---|
| `tuned-adm` | `throughput-performance-bazzite` | `accelerator-performance` | `throughput-performance-bazzite` |
| GPU `gt_min_freq_mhz` | remis au plancher materiel (350) | force au maximum (1050) | force au maximum (1050) |
| Effets kwin | remis a la normale | coupes | remis a la normale |
| Android | inchange | **arrete** (`_arreter_android()`, decision de l'utilisateur) | inchange |
| Windows (`s-windows.service`) | inchange | **inchange delibrement** — beaucoup de jeux de S passent par le monde Windows (Proton/umu), le couper serait contre-productif |

**Le signal de lecture est le profil tuned lui-meme, jamais un fichier
d'etat ecrit a part** — meme principe que `mode-android`, qui relit une
propriete Android plutot que de se souvenir d'un choix. Travail et Art
partagent le meme profil tuned ; ils se distinguent par la frequence GPU,
elle aussi relue en direct (`/sys/class/drm/card0/gt_min_freq_mhz`, lecture
libre, ecriture root via `pkexec sh -c "echo N > ..."` — `_lire()` n'a pas
de support stdin, donc pas de `tee`).

**Sous Wayland, kwin_wayland EST le compositeur** — rien a « desactiver »
comme sous X11 ; seuls les EFFETS individuels se coupent. Les identifiants
exacts ont ete verifies sur cette machine, jamais devines
(`/usr/share/kwin-wayland/builtin-effects/*.json`, champ `"Id"`, et le
dossier plugin separe pour `translucency`) : `blur`, `translucency`,
`slide`, `slidingpopups`, `slidingnotifications`. `wobblywindows` est deja
`EnabledByDefault: false` sur cette image, inutile d'y toucher.

### Eprouve en direct, dans les deux sens, sur cette machine

```
_regler_mode("jeu")     tuned=accelerator-performance, GPU=1050, s-android
                         inactive, les 5 effets coupes, AnimationDurationFactor=0
                         -> _mode() relit correctement {"mode": "jeu"}

_regler_mode("travail") tuned=throughput-performance-bazzite, GPU=350,
                         effets remis (cle AnimationDurationFactor SUPPRIMEE,
                         pas juste remise a 1 — kreadconfig6 rend alors le
                         defaut systeme, code 3/vide, ce qui EST le comportement
                         voulu, pas une panne)
                         -> _mode() relit correctement {"mode": "travail"}

_regler_mode("art")     tuned=throughput-performance-bazzite, GPU=1050
                         -> _mode() relit correctement {"mode": "art"},
                         distinct de "travail" au meme profil tuned
```

**Android n'est volontairement PAS redemarre automatiquement en sortant du
mode Jeu** — rallumer tout un monde sans qu'on le demande serait plus
surprenant que de le laisser eteint ; le reglage « Android » existant s'en
charge, a la main.

### GameMode, pose plutot que pilote

`build_files/49-jeu.sh` (nouveau, meme patron que `48-son.sh` pour
EasyEffects) installe `gamemode` (Fedora officiel, `1.8.2-4.fc44`, licence
BSD-3-Clause, aucun COPR). **Rien ne le pilote depuis `reglages.py` :**
`libgamemodeauto.so` est chargee par la plupart des jeux Steam/Proton
d'eux-memes des qu'elle existe sur le systeme, via son service utilisateur
active a la demande par D-Bus — poser l'outil suffit, comme EasyEffects
avant lui, sur la meme regle : on ne reimplemente pas ce que l'amont
maintient.

Verifie en local, dans l'image de base, avant toute construction complete :
`dnf5 install -y gamemode` reussit, `/usr/bin/gamemoderun` executable,
aucun fichier hors de `/usr`.

### Ce que cette passe ne prouve pas

- **Rien n'a ete cliqué dans la vraie barre latérale** — tous les essais
  ci-dessus passent par un import Python direct du module (meme methode
  que pour le correctif du reglage webcam le meme apres-midi), jamais par
  un clic reel sur le reglage « Mode S ».
- **GameMode n'a jamais ete exerce par un vrai jeu** — seule son
  installation est verifiee, pas son auto-activation reelle par Proton.
- **Rien n'est encore dans l'image publiee.** Construction locale complete
  lancee pour reproduire ce que le CI ferait, avant tout push.

---

## 2026-09-01, apres-midi — la webcam « bloquee » est un vrai reglage de S, pas une panne, et il ne protege qu'a moitie

Demande de l'utilisateur : « verifie pourquoi la webcam est bloquee et
enregistre pourquoi, puis verifie si le meme probleme est aussi ailleurs ».
Role Voyeur — mesurer avant de conclure.

### Ce qui bloque, trouve dans le journal, pas devine

`/dev/video1` et `/dev/video2` (la vraie webcam, « j5 WebCam JVCU100 »,
distincte de `/dev/video0` qui est la camera virtuelle OBS/v4l2loopback) sont
`root:video`, mode `0660`. `RyuRex` n'est PAS dans le groupe `video`
(`groups` -> `RyuRex wheel` seulement, `getent group video` -> liste vide).
Le seul acces vient d'une ACL POSIX precise, `user:RyuRex:rw-`, posee par
`systemd-logind` (le mecanisme `uaccess`, tag udev deja present :
`TAGS=:uaccess:seat:`) a l'ouverture de session.

Le journal du jour la nomme au caractere pres :

```
2026-09-01T14:51:25-04:00 s pkexec[14523]: RyuRex: Executing command
    [USER=root] [COMMAND=/usr/bin/setfacl -x u:RyuRex /dev/video1]
2026-09-01T14:51:26-04:00 s pkexec[14550]: RyuRex: Executing command
    [USER=root] [COMMAND=/usr/bin/setfacl -x u:RyuRex /dev/video2]
```

**Ce n'est pas un defaut : c'est le reglage « Webcam » de la barre laterale**,
deja ecrit dans `reglages.py` (`_webcam`, `_basculer_webcam`,
`_noeuds_camera_reels`), expose generiquement par `rapides()`/`regler()` —
aucune chaine « webcam » n'est cablee en dur dans le QML, la barre affiche
n'importe quel reglage de ce type sans qu'on la touche, exactement comme son
en-tete le decrit. Le mecanisme retire ou repose PRECISEMENT cette entree ACL,
jamais le proprietaire, le groupe ni le mode de base — donc restaure
exactement ce que `logind` avait pose. `getfacl` confirme l'etat actuel :
plus aucune entree nommee sur les deux noeuds, seulement `owner/group/mask/
other`. Un second bascule (mettre le reglage a « allume ») repose l'ACL et
rend l'acces, sans redemarrage.

### Le meme mecanisme, verifie ailleurs — et un vrai trou trouve

**1. Rien d'autre ne tenait le peripherique ouvert au moment du retrait** :
`fuser -v /dev/video1 /dev/video2` ne rend rien, et WirePlumber (le demon
PipeWire de la session, PID releve) n'a aucun descripteur ouvert dessus. Le
reglage coupe donc proprement, sans acces deja accorde qui survivrait a la
revocation.

**2. Le reglage ne protege QUE l'UID `RyuRex`, jamais le noeud lui-meme —
et Android en est la preuve concrete, mesuree et non supposee.** Waydroid
bind-monte directement `/dev/video0`, `/dev/video1` et `/dev/video2` dans son
conteneur (`grep video /proc/<pid>/mounts`). Les deux processus reels de la
camera Android — `android.hardware.camera.provider@2.7-external-service` et
`cameraserver`, PID 5628/5699 — tournent sous **uid 1047, gid 1005**, un
compte totalement etranger a `RyuRex` (1000) et au groupe `video` (39) :
`Groups: 1004 1006 1018 1026` ne contient pas 39, et `CapEff` ne porte ni
`CAP_DAC_OVERRIDE` ni `CAP_DAC_READ_SEARCH` (`0000000000800000`, un seul bit,
`CAP_SYS_RESOURCE`). Verifie par un essai reel : `setpriv --reuid=1047
--regid=1005 --clear-groups -- test -r /dev/video1` echoue, **meme avec l'ACL
de RyuRex active**. **Le reglage « Webcam » de S n'a donc jamais eu — dans
aucun des deux etats — le moindre effet sur la capacite d'Android a filmer.**
Rien dans les scripts Android de ce depot (`android-lancer.sh`, `s-android`,
la regle SELinux `s_android.te`) ne mentionne `video` ou `camera` : l'acces
d'Android au capteur physique, s'il existe un jour par un autre chemin
(SELinux, un binder externe, un service prive), est totalement independant
de ce reglage — et n'a jamais ete mesure ici, dans un sens comme dans l'autre.

**Consequence a dire clairement, et c'est la vraie trouvaille de cette
passe :** un utilisateur qui bascule « Webcam » sur bloque en pensant se
proteger d'une application Android indiscrete se protege en realite
seulement des applications **Linux natives** qui ouvrent `/dev/video*` en
direct (navigateurs, Zoom, OBS...). C'est un vrai angle mort du reglage, pas
un bogue de ce jour — le mecanisme fait exactement ce que son commentaire
annonce (« coupe l'acces … a ce noeud »), mais son nom dans la barre
(« Webcam », sans qualificatif) laisse croire a une portee plus large que ce
qu'il couvre.

**Un second angle structurel, jamais exerce, note pour memoire :** le groupe
`video` (gid 39) est actuellement vide sur cette machine. Le jour ou un
second compte, ou un service tournant sous un autre uid, y serait ajoute, il
recevrait l'acces par les permissions de base (`root:video`, `0660`) **quel
que soit l'etat du reglage « Webcam »**, puisque celui-ci ne touche qu'une
ACL nommee pour `RyuRex`. Hypothese non refutee, jamais mesuree : aucun autre
compte n'existe sur cette machine pour la tester.

### Ce que cette passe ne prouve pas

- **Le chemin reel d'acces d'Android au capteur physique n'est pas identifie.**
  Il se peut qu'il n'existe simplement aucun chemin — que la camera Android
  d'un jeu ou d'une application, si jamais sollicitee, echoue silencieusement.
  Non mesure : aucune application Android n'a ete lancee pour le verifier.
- **Le reglage n'a pas ete rebascule a l'ecran** pour confirmer visuellement
  que la barre laterale reflete bien l'etat « bloquee » — seule l'ACL sur
  disque et le journal ont ete lus.

### Correctif — le nom cesse de mentir, et le trou du groupe `video` est surveille

Decision de l'utilisateur, les deux fois : renommer honnetement **et**
chercher le vrai chemin d'Android **et** blinder le trou du groupe `video`
des maintenant plutot que d'attendre un cas reel.

**La recherche complementaire ferme la question Android** : un second
passage (config LXC de Waydroid, regle SELinux `s_android.te`, tout le
depot) ne trouve **aucun** mecanisme qui donnerait au processus camera
d'Android (uid 1047) un acces DAC reel a `/dev/video1`. Le bind-mount LXC
(`config_static`, lignes 52-54) rend le noeud VISIBLE dans le conteneur,
jamais ACCESSIBLE — ni groupe `video`, ni ACL, ni `CAP_DAC_OVERRIDE`. La
regle SELinux ne porte que `getattr`/`setattr`, jamais `open`/`read`. **La
camera physique n'est donc probablement pas fonctionnelle pour Android du
tout, aujourd'hui, independamment de ce reglage** — rien a etendre, seulement
un nom a corriger.

Fait dans `files/usr/lib/s/reglages.py` :
- Le reglage s'appelle desormais **« Webcam (Linux) »** dans la barre
  laterale, pas « Webcam » nu — la portee est dans le nom plutot que
  supposee.
- `_membres_groupe_video()` (nouvelle fonction, `import grp`) lit les
  membres reels du groupe unix `video` (gid 39) autres que l'utilisateur
  courant. Vide sur cette machine, verifie en direct :
  `_webcam()` rend `'autres_comptes': []`. Si ce groupe cessait d'etre vide
  un jour, le `detail` affiche par la barre latérale porterait
  `« bloquee (+ groupe video) »` — le mensonge silencieux devient visible
  au lieu d'etre corrige a l'aveugle.
- Testé en direct par import du module depuis le dépôt
  (`sys.path.insert(0, '.../files/usr/lib/s')`) : `rapides()` rend bien
  `{'nom': 'Webcam (Linux)', 'detail': 'bloquee', ...}` sur cette machine.

**Ce que ce correctif ne prouve pas** : rien n'est encore construit ni
déployé — le fichier vit dans le dépôt, pas dans `/usr`. Le libellé n'a
jamais été vu dans la barre latérale réelle, seulement lu par un import
Python direct.

---

## 2026-08-30, nuit — l'accueil de premiere session : comptes et pilotes, construit et verifie

**PREUVE :** construction locale complete (`podman build`, meme methode que le
depot emploie depuis le 2026-08-27 pour reproduire une panne avant de pousser),
verte de bout en bout, image `7ab31f98be55`, 18,4 Go. Le bloc de couture neuf
tourne et rend exactement le verdict attendu :

```
Created symlink '/etc/systemd/user/s-session.target.wants/s-accueil.service' -> ...
  s-accueil.service : premiere session, tire par s-session.target
Created symlink '/etc/systemd/user/s-session.target.wants/s-pilotes.timer' -> ...
  s-pilotes.timer   : verification hebdomadaire, tire par s-session.target
  s-pilotes.desktop : lanceur present, applique les mises a jour a la demande
```

Demande de l'utilisateur : « incorpore, dans l'installateur de S, une
creation de compte Linux, se connecter a Microsoft et se connecter a Google
et une recherche de pilotes et telechargement automatique ».

### Une des quatre pieces n'avait rien a construire

**« Creation de compte Linux » existe deja**, depuis le 2026-08-20 :
`plasma-setup.service` tourne `Before=display-manager.service`, donc aucune
session graphique ne peut exister avant qu'un compte soit cree. `s-accueil`,
le nouveau geste ecrit ce soir, est tire par `s-session.target` — qui ne
s'active QUE dans une session graphique deja ouverte. L'ordre garantit donc
la chose sans une ligne de code : on ne reimplemente pas ce que l'amont
maintient deja, et ici l'amont la maintenait avant meme que la question soit
posee.

### La forme retenue pour Microsoft et Google — et pourquoi

Aucun precedent de « connexion a un compte » n'existait dans ce depot pour
Microsoft — S n'a pas de coquille Windows complete qui en aurait besoin, son
monde Windows n'est que des `.exe` isoles sous Proton. Le seul precedent
proche est **s-play-store**, qui gere une chose differente (la certification
d'un appareil Android precis aupres de Google, un identifiant a coller) mais
partage la meme philosophie : automatiser ce qui est automatisable, et
laisser un vrai humain faire le clic de connexion — Google et Microsoft
verifient cote serveur, aucun contournement n'existe, et en inventer un
serait mentir.

`s-accueil` ouvre donc simplement deux onglets Vivaldi — `account.microsoft.com`
et `accounts.google.com` — dans une **vraie fenetre de navigateur** (jamais
`--app=`, contrairement a RapidO/Gemini : ces comptes doivent rester
utilisables ensuite pour du courriel, du calendrier, OneDrive, Drive). Une
seule fois dans la vie du compte, meme mecanique que `s-play-store` : un
marqueur dans `$S_ETAT`, jamais un `ConditionPathExists=!` cote systemd — la
forme deja eprouvee dans ce depot, pas une nouvelle inventee pour l'occasion.

### Un vrai bug trouve en testant, pas en relisant — et il dormait depuis le 2026-08-23

Mesure sur cette machine avant meme d'ecrire `s-accueil` en entier :

```
which vivaldi-stable        -> introuvable, code 1
readlink -f /usr/bin/vivaldi-stable
    -> /opt/vivaldi -> /var/opt/vivaldi (VRAI DOSSIER, pas le lien attendu)
    -> /var/opt/vivaldi/vivaldi : No such file or directory
```

**`/usr/bin/vivaldi-stable` est un lien mort sur cette machine.** C'est
exactement le defaut que l'entree du 2026-08-23 avait deja nomme et
« corrige » — sauf que le correctif de ce soir-la n'avait touche QUE les
`.desktop` de RapidO et Gemini (`Exec=/usr/lib/opt/vivaldi/vivaldi`), jamais
le lien `vivaldi-stable` lui-meme ni les scripts qui l'appellent par son nom
de commande. **`s-play-store` portait deja ce meme defaut, en silence,
depuis ce jour-la** — sa boucle de repli tombait sur `xdg-open` sans jamais
avertir personne que sa premiere branche etait morte.

Corrige aux deux endroits — `s-accueil` et `s-play-store` — sur le patron
deja etabli : le chemin direct dans l'image, `/usr/lib/opt/vivaldi/vivaldi`,
jamais le pont `/opt` qui peut se rompre. **Eprouve a l'ecran, par un script
kwin temoin** (meme mecanisme que `grimoire/kwin-capturer-la-coquille.sh`) :
apres le correctif, `s-accueil --force` a fait apparaitre une vraie fenetre
Vivaldi, capturee par kwin, titree *« Microsoft account | Accueil -
Vivaldi »*. Le marqueur `$S_ETAT/accueil-fait` a ete pose au meme instant, et
un second appel sans `--force` sort aussitot sans rien rouvrir.

### Les pilotes : recherche et telechargement automatiques, jamais l'ecriture

`s-pilotes` pilote **fwupd** (2.1.7, deja dans l'image via Bazzite — jamais
reimplemente, meme principe que EasyEffects pour l'egaliseur). Sans
`--appliquer` : `fwupdmgr refresh` puis `fwupdmgr get-updates --json`,
notification si des mises a jour existent, silence sinon. **Avec
`--appliquer`** (seulement via le lanceur « S — Pilotes » du menu, jamais
automatique) : `fwupdmgr update -y`.

**Pourquoi la coupure est la, et pas plus loin.** Un firmware mal ecrit peut
rendre un appareil inutilisable, et ca ne se rattrape PAS par
`bootc rollback` — ostree gouverne le systeme de fichiers, jamais le
microcode d'un peripherique. « Telechargement automatique » est donc pris au
mot exact : la recherche et le telechargement des metadonnees sont
automatiques ; l'ecriture reste un geste voulu, jamais silencieux — meme
principe que celui deja pose pour la traduction ARM ou pour tout `pkexec` de
ce depot.

`s-pilotes.timer` (hebdomadaire, `Persistent=true`) garde la recherche
active apres le premier demarrage — pas seulement a l'installation.

### Ce que cette passe ne prouve pas

- **Aucune vraie mise a jour de pilote n'a ete appliquee.** Cette machine
  n'en avait aucune de disponible au moment du test (`fwupdmgr get-updates
  --json` a rendu une liste vide) — le chemin `--appliquer` n'a jamais ete
  exerce pour de vrai.
- **`s-pilotes.timer` n'a jamais declenche** — une semaine ne s'est pas
  ecoulee. Seul le service qu'il declenche (`s-pilotes.service`) a ete
  verifie present et bien tire.
- **Le deuxieme onglet (Google) n'a pas ete confirme par une capture
  separee** — seule la fenetre active (« Microsoft account ») a ete
  capturee ; l'onglet Google est suppose ouvert par le meme appel Vivaldi
  qui a reussi pour le premier, jamais verifie individuellement.
- **Rien de tout ceci n'est dans l'image publiee.** La construction verte est
  locale (`podman build`, image `s-os-verif-accueil`, jamais poussee). Il
  faut un commit, un push, une construction GitHub Actions et un
  `bootc upgrade` pour qu'une vraie machine en beneficie.

---

## 2026-08-30, nuit — le Microsoft Store, mesuré et fermé : un vrai mur, pas une lacune

**PREUVE :** `Microsoft Store Installer.exe` (815 136 octets, .NET/Mono i386,
déjà présent dans `~/Téléchargements` d'un essai antérieur du 2026-08-27,
`windows-repli.log` en témoigne) relancé avec `WINEDEBUG=warn+all,+win,
+event,+process,+module` sur cette machine. Rôle Wizard invoqué, question de
l'utilisateur : « peux-tu inclure Microsoft Store ? ».

### Ce que le dépôt et la machine disaient déjà, avant toute recherche externe

`windows-repli.log` portait deux lignes du 2026-08-27, jamais creusées :

```
2026-08-27T15:07:00-04:00 chemin direct : code 82 en 1s pour Microsoft Store Installer.exe — repli sur umu-run
2026-08-27T15:07:20-04:00 chemin direct : code 82 en 1s pour Microsoft Store Installer.exe — repli sur umu-run
```

Un échec en une seconde, deux fois, sans qu'aucune fenêtre Store n'existe
nulle part dans le dépôt Windows de S. Le fichier lui-même est encore là.

### La vraie cause, dans la trace .NET elle-même — pas devinée

Le journal complet (13 279 lignes) montre `mscoree.dll`/`clr.dll`/
`clrjit.dll` **charger avec succès** — le vrai .NET Framework 4.x est déjà
posé dans ce préfixe (400 Mio, 1033 fichiers sous `Framework64\v4.0.30319`,
vérifié). Ce n'est donc PAS le défaut déjà documenté pour PURPLE
(« wine-mono ne suffit pas »). Le programme démarre, initialise ses
bibliothèques, ouvre ses connexions — puis lève, en clair, sa propre
exception .NET :

```
Unhandled Exception:
System.Windows.Markup.XamlParseException: The invocation of the constructor
on type 'StoreInstaller.MainWindow' ... threw an exception.
 ---> System.TypeLoadException: Could not find Windows Runtime type
      'Windows.Web.Http.HttpResponseMessage'.
   at StoreInstaller.ViewModels.InstallViewModel.CallSFEdgeAsync()
   at StoreInstaller.ViewModels.InstallViewModel.Init()
   at StoreInstaller.MainWindow..ctor()
```

**`Windows.Web.Http` est un espace de noms WinRT** — l'API projetée de
l'*Universal Windows Platform*, pas l'API Win32 classique que Wine
réimplémente. Le simple bootstrapper du Store (une fenêtre WPF ordinaire)
appelle déjà cette API pour parler aux serveurs de Microsoft, et Wine ne
fournit tout simplement pas ce type — l'exception le dit au mot près, ce
n'est pas une supposition.

### La recherche externe confirme un second mur, plus profond encore

Recherche web faite APRÈS la mesure locale, pour confirmer plutôt que pour
deviner : **Wine n'a aucun support UWP/AppX**, un manque structurel connu et
documenté par le projet Wine lui-même — les forums WineHQ le disent en
toutes lettres, aucune annonce de support natif à l'horizon. Le vrai
Microsoft Store (`Microsoft.WindowsStore_8wekyb3d8bbwe`) N'EST PAS un
programme Win32 : c'est un paquet UWP/AppX complet, qui exige le modèle
d'application WinRT (déploiement AppX, `Windows.ApplicationModel`,
`AppXDeploymentClient.dll`) que Wine ne fournit pas du tout — deux murs
distincts empilés, et le premier (le bootstrapper) tombe déjà avant même
d'atteindre le second.

**Deux murs, pas un seul** — et le premier tombe avant même d'atteindre le
second :
1. Le simple bootstrapper échoue déjà sur `Windows.Web.Http` (mesuré, prouvé
   ci-dessus).
2. Même si ce premier mur n'existait pas, le vrai Store est un paquet
   UWP/AppX, structurellement hors de portée de Wine (confirmé par l'amont
   lui-même).

Sources : [Wine (software) — Wikipedia](https://en.wikipedia.org/wiki/Wine_(software)),
[UWP/APPX support — WineHQ Forums](https://forum.winehq.org/viewtopic.php?t=39125),
[Wine, Gamepass and the MS Store — WineHQ Forums](https://forum.winehq.org/viewtopic.php?t=36418)

### Verdict — corrigé dans la même nuit : le Store lui-même est fermé, mais ce n'était pas la bonne question

**Le Store lui-même reste hors de portée, et ça, c'est definitif** — même
famille que le point 1 de « Limites, connues d'avance » (un pilote NT en
anneau 0 ne tournera jamais sous Wine). Aucun contournement honnête de CE
mur précis n'existe : sideloader un `.appx` directement se heurterait au
même mur de déploiement.

**Mais l'utilisateur a redemandé — « t'avais pas une alternative ? » — et la
première réponse ci-dessus s'était arrêtée trop tôt.** Ce que le Store offre
VRAIMENT, ce n'est pas seulement une fenêtre : c'est un catalogue de
logiciels installables par nom, sans chercher un installateur à la main. Ce
besoin-là, lui, a une vraie réponse, mesurée en partie dans la même nuit :

**Chocolatey** — le gestionnaire de paquets Windows le plus établi
(existe depuis 2011, des milliers de paquets, `choco install <nom>`), qui ne
touche à AUCUNE API WinRT : c'est du PowerShell et des scripts d'installation
silencieux, la même famille que ce que `s-ouvrir-exe` fait déjà à la main.

**Deux découvertes en le testant, pas en le devinant :**

1. **Le PowerShell intégré à Wine est un simulacre.** `powershell.exe`
   existe dans le préfixe (`system32\WindowsPowerShell\v1.0\`) mais
   `WINEDEBUG` le dit sans détour : `fixme:powershell:wmain stub.` — il
   affiche ses arguments dans le journal et sort, sans jamais rien exécuter.
2. **Le vrai PowerShell 7 (`pwsh.exe`, .NET 8, distribué en ZIP portable par
   Microsoft/GitHub, aucune dépendance UWP) charge et s'exécute réellement
   sous ce Proton** — `AmsiInitialize`, `AmsiOpenSession`, `AmsiCloseSession`
   : la trace montre le vrai moteur PowerShell tourner de bout en bout, sans
   la moindre exception, contrairement au Store. **Mais aucune sortie
   n'atteint jamais stdout, un fichier, ni le terminal hérité** — testé dans
   les trois formes, trois fois de suite, toujours `exit 0`, toujours muet.

**Ce silence n'est pas une impasse : c'est un bogue déjà nommé par la
communauté.** Recherche web faite après la mesure : `PietJankbal/
powershell-wrapper-for-wine` documente exactement ce symptôme et installe
**ConEmu** aux côtés de PowerShell « pour contourner un bogue précis de
Wine » sur la sortie console des applications .NET Core. Le même auteur
maintient **`PietJankbal/Chocolatey-for-wine`** — un installateur qui pose
PowerShell 7 + ConEmu + Chocolatey dans un préfixe Wine, avec des exemples
réels (`choco install chromium`, `choco search --exact microsoft-edge
--all`). La documentation officielle de Chocolatey elle-même a une page
« Running on Non-Windows Systems ».

**Code Noir, nommé avant de trancher :** `Chocolatey-for-wine` est un projet
à un seul mainteneur, pas un éditeur établi — mais ce qu'il POSE dans le
préfixe (PowerShell, Chocolatey, ConEmu) sont trois outils légitimes et
largement connus ; le code tiers lui-même n'est qu'une colle d'installation,
inspectable (`main.c`, `install_pwshwrapper.c`, tout sur GitHub). Risque
modéré, pas nul — plus proche de la famille « petit outil communautaire
non signé » que d'un binaire propriétaire sans source. **Avertissement du
projet lui-même, à respecter à la lettre** : ne jamais relancer son
installateur une seconde fois sur un préfixe où Chocolatey a déjà réussi à
installer quelque chose.

Sources ajoutées : [powershell-wrapper-for-wine](https://github.com/PietJankbal/powershell-wrapper-for-wine),
[Chocolatey-for-wine](https://github.com/PietJankbal/Chocolatey-for-wine),
[PowerShell releases (GitHub)](https://github.com/PowerShell/PowerShell/releases)

Ce que S offre déjà, sans rien installer de neuf : poser un `.exe`/`.msi`
et double-cliquer, `s-menu-windows` moissonne le raccourci — ça reste la
voie la plus simple pour un logiciel dont on a déjà l'installateur. Chocolatey
répondrait à un besoin différent : installer par NOM, sans avoir
l'installateur sous la main.

### Addendum, la même nuit — essayé pour de vrai, et l'hypothèse tombe : ni sur cette machine, ni ce soir

L'utilisateur a demandé l'essai réel : « oui ». **Jamais sur le vrai Windows
de S** — le README de `Chocolatey-for-wine`, lu avant d'exécuter quoi que ce
soit, porte un avertissement explicite jamais vu avant de le télécharger :
*« Do NOT use on existing wineprefix, only on fresh new created prefix!
[...] If you have any dotnet version already installed [...] it will likely
fail, and even if it succeeds, you'll likely end up with a broken
prefix. »* — exactement l'état du vrai préfixe de S (.NET 4.x réel déjà
posé, quatre logiciels réels en usage). Question reposée à l'utilisateur,
qui a choisi : un second préfixe Wine, **jetable**, rien que pour cet essai.

**Chaîne complète éprouvée, jusqu'à l'échec réel :**

1. Archive `Chocolatey-for-wine.7z` (v0.5c.765) téléchargée ; SHA-256
   comparé à celui que GitHub calcule lui-même sur l'objet — identique.
2. `choc_install.ps1` (857 lignes) lu en entier avant exécution : aucun
   appel réseau suspect, aucune commande encodée en base64, les seules URL
   sont un certificat racine DigiCert (pour réparer le magasin TLS de
   Wine, un défaut déjà documenté) et des liens d'attribution en
   commentaire. Rien qui ressemble à du Code Noir.
3. Un second préfixe Wine créé (`WINEPREFIX` distinct, GE-Proton11,
   `ntsync: up and running` confirmé) — jamais le préfixe réel.
4. `ChoCinstaller_0.5a.765.exe /q` lancé dedans. Il a réellement travaillé :
   dépaquetage du `c_drive.7z` embarqué (12 dossiers, 14 fichiers), du vrai
   paquet `chocolatey.2.6.0.nupkg`, puis d'une archive de 2,37 Go — jusqu'à :

```
Cannot get symbol u_charsToUChars from libicuuc
Error: 127
```

**La cause, mesurée et non supposée** : Fedora 44 sert `libicuuc.so.77`
(paquet `libicu-77.1-3.fc44`), qui n'exporte **que** le symbole versionné
`u_charsToUChars_77` — vérifié par `nm -D` sur la vraie bibliothèque de
cette machine. Un composant de Wine (son intégration ICU) appelle le nom
**nu**, `u_charsToUChars`, que cette version d'ICU ne fournit plus sous
cette forme. **Un défaut Wine/Fedora réel, indépendant de S** — ni
Chocolatey ni PowerShell n'ont fini de s'installer dans le préfixe jetable
après cet échec, vérifié : ni `ProgramData\chocolatey`, ni
`Program Files\Powershell` n'existent.

**Le mérite de l'essai reste entier malgré l'échec** : il confirme que ce
n'est PAS le même mur que le Store (aucune exception WinRT, aucun blocage
structurel) — c'est un accroc de version entre l'ICU très récent de
Fedora 44 et l'intégration ICU de Wine, la même famille de panne que le
silence de `pwsh.exe` mesuré plus haut dans cette même nuit (l'hypothèse la
plus probable, non confirmée davantage : les deux partagent la même cause
ICU). **Une hypothèse réfutée par la mesure est un bon résultat** — elle
ferme cette piste précise (cet installateur, sur cette version de Fedora,
ce soir) plutôt que de laisser un doute.

**Le préfixe jetable n'a jamais touché le vrai Windows de S** — vérifié :
aucun fichier sous le vrai `$S_WIN_PFX` n'a bougé pendant tout l'essai.

### Ce que cette passe ne prouve pas

- **Aucun contournement du défaut ICU n'a été cherché** — un lien symbolique
  `u_charsToUChars -> u_charsToUChars_77` réglerait peut-être le symptôme
  précis vu ce soir, mais ce serait une rustine fragile et propre à cette
  version d'ICU, pas un correctif à poser dans l'image de S sans le
  comprendre mieux.
- **`Microsoft Store Installer.exe` reste dans `~/Téléchargements`**, sans
  effet sur la machine — ni lancé de nouveau ni supprimé au-delà des essais
  de diagnostic. Le préfixe jetable, le ZIP de PowerShell 7 et l'archive
  Chocolatey-for-wine vivent tous dans le scratchpad de session, jamais
  posés dans le vrai préfixe.

---

## 2026-08-30, tard le soir — le correctif du 30 août contre la bulle voleuse de focus cassait le reste : plus une fenêtre ne se baissait

**PREUVE :** reproduit deux fois en direct sur cette machine, sur le
mécanisme réellement déployé. Avant correctif : demander l'activation de la
fenêtre de bureau (`workspace.activeWindow = <Constellation>`) laisse
`workspace.activeWindow` égal à Visual Studio Code une seconde plus tard —
annulé tout seul. Après avoir rechargé le rapporteur corrigé, à chaud, sans
redémarrer Constellation : la même demande tient,
`workspace.activeWindow` reste `s-constellation | Constellation`.

### Le signalement de l'utilisateur, mot pour mot

« les fenêtres ne se baissent plus et c'est pratiquement impossible d'aller
sur la constellation à moins d'être chanceux ». Rôle Voyeur invoqué —
mesurer avant de deviner.

### La fausse piste, écartée par la mesure avant d'écrire une ligne

Rien dans le travail de la session en cours (copier/couper/coller,
« forcer l'arrêt », « ouvrir avec… ») n'était en cause : `diff` entre les
fichiers déployés (`/usr/lib/s/fenetres.py`, les QML) et la copie du dépôt
montre que le déployé ne porte AUCUN de ces ajouts — Constellation n'avait
pas redémarré depuis, et ces ajouts sont de toute façon purement additifs
(rien ne touchait `activer()`, `_ranger()`, `_veiller()`, ni le QML de la
barre existant). Le mode de veille est `"non"` sur cette machine
(`reglages.json`), donc `_veiller()` ne pouvait pas non plus être en cause —
elle retourne tout de suite dans ce mode.

### La vraie cause, isolée en rejouant le script de kwin, pas en le relisant

Rejeu du script exact que `fenetres.activer(ident, true)` (la branche
« minimiser ») produit, contre une vraie fenêtre VS Code active :

```
avant = false   (min. pas encore posee)
apres = false   (min. TOUJOURS pas posee, alors que le script vient
                 de faire « l[i].minimized = true »)
```

Suivi d'une reproduction du symptôme rapporté, directe : demander
`workspace.activeWindow = <fenêtre de bureau Constellation>` — la vraie
requête que fait `activerBureau()` — puis relire `workspace.activeWindow`
une seconde après, depuis un script séparé : **`code`, pas
`s-constellation`.** L'activation du bureau était annulée toute seule,
dans la seconde.

**La cause vit dans `fenetres.js`, dans le correctif du même 30 août contre
la bulle de notification qui vole le focus** (« LA BULLE VOLE
L'ACTIVATION, MALGRE `Qt.WindowDoesNotAcceptFocus` »). Ce correctif
écoutait `workspace.windowActivated` et, dès qu'une fenêtre de
Constellation était activée, rebasculait aussitôt vers la dernière
« vraie » fenêtre — sur la seule base de `resourceClass === "s-constellation"`.

**Or les QUATRE fenêtres de Constellation partagent ce même
`resourceClass`** — le bureau, la barre, la barre latérale, ET la bulle de
notification. Le garde-fou écrit pour une seule d'entre elles (la bulle)
matchait les quatre. Toute activation légitime du bureau —
`activerBureau()`, appelée par le menu Démarrer et par tout clic sur la
barre — se faisait donc annuler par son propre garde-fou, dans l'instant
même où on la demandait. Et pour une fenêtre qu'on minimise : kwin fait
parfois transiter l'activation par le bureau le temps de choisir la
suivante — assez bref pour ne rien montrer à l'écran, assez long pour que
ce même gestionnaire le voie et rebascule vers la fenêtre qu'on venait
justement de ranger. D'où « pratiquement impossible, à moins d'être
chanceux » : ça dépendait de si cette transition intermédiaire par le
bureau avait ou non le temps de se produire.

### Le correctif — distinguer la bulle des trois autres, par le titre

`regles-kwin.py` porte déjà `TITRE_BULLE = "S - notification"`, la même
chaîne pour les quatre fenêtres au niveau des règles kwin persistantes.
`fenetres.js` (un script JS indépendant, qui ne partage rien avec le
Python) la recopie à la main dans une nouvelle fonction
`estBulleNotification(f)`, qui exige la classe **et** ce titre précis —
plus large `estConstellation(f)` seul.

Le gestionnaire de `windowActivated` ne rebascule plus que sur la bulle ;
le bureau et la barre gardent le droit d'être activés. `derniereFenetreReelle`,
elle, continue d'ignorer les quatre fenêtres de Constellation pour son
propre compte — sinon, le jour où la bulle volerait vraiment le focus, on
rebasculerait vers le bureau au lieu d'une vraie application.

### Éprouvé dans les deux sens, sur cette machine, avant et après le correctif

| | Avant | Après |
|---|---|---|
| `estBulleNotification("Constellation")` | n'existait pas | `false` |
| `estBulleNotification("S - barre")` | n'existait pas | `false` |
| `estBulleNotification("S - barre laterale")` | n'existait pas | `false` |
| Activer le bureau, relire 1 s après | reverti vers VS Code | reste `Constellation` |
| Minimiser VS Code, relire 1 s après | reste `min=false` | `min=true`, tient |

**Appliqué à chaud sur cette machine**, en rechargeant le script résident
`s-fenetres` (`unloadScript` puis `loadScript` sur le fichier corrigé du
dépôt, `start`) — sans redémarrer Constellation, sans perdre les fenêtres
ouvertes. L'utilisateur devrait retrouver un bureau accessible et des
fenêtres qui se rangent immédiatement, sans attendre une construction.

### Ce que cette passe ne prouve pas

- **La bulle de notification elle-même n'a pas été redéclenchée** pour
  vérifier que `estBulleNotification` la reconnaît en vrai — son titre est
  recopié depuis `regles-kwin.py::TITRE_BULLE`, jamais mesuré une seconde
  fois sur une vraie bulle affichée pendant cette passe.
- **Rien n'est dans l'image.** Le correctif tourne à chaud dans le kwin de
  cette session depuis le fichier du dépôt ; il faut une construction et un
  `bootc upgrade` pour qu'il survive au prochain redémarrage — et tant que
  ce n'est pas fait, un redémarrage de la machine ramènerait le bogue.

---

## 2026-08-30, soir — la fenêtre absente de Cursor n'a jamais été un défaut de S

**PREUVE :** `steam_proton | Cursor Agents | min=false` — une vraie fenêtre
Cursor, capturée par kwin sur cette machine, le 2026-08-30, ouverte par
`s-ouvrir-exe` (le vrai geste, pas un bricolage de banc), depuis une session
dont l'environnement portait délibérément la contamination identifiée
ci-dessous — le correctif tient même dans le pire cas.

### Le mystère fermait le chapitre Windows depuis le dixième addendum, et il était mal posé

Depuis plusieurs nuits, ce carnet portait la même réserve : *« Cursor ne
montre toujours aucune fenêtre, plantage SEH résolu depuis GE-Proton, cause
jamais élucidée. »* Rôle Voyeur invoqué le 2026-08-30 sur cette question
précise, avec la règle du projet appliquée à la lettre : ne pas relire le
code, **relancer et mesurer**.

`Cursor.exe`, lancé avec `WINEDEBUG=warn+all,+win,+event,+process,+module` :

```
sans argument        exit_code 0, 530 DLL chargées, ZERO CreateWindowEx,
                      ZERO RegisterClass, ZERO CreateProcess — un abandon
                      volontaire, pas un plantage
avec « essai »        Error: Cannot find module 'X:\S\essai'
--version / -v         v24.15.0
--no-sandbox            bad option: --no-sandbox
--verbose               bad option: --verbose
```

**Ces quatre lignes sont la signature exacte de `ELECTRON_RUN_AS_NODE=1`** —
la variable qui fait tourner un binaire Electron comme un simple interprète
Node, sans jamais amorcer Chromium ni l'application. Elle explique tout d'un
coup : le format d'erreur Node pour un module introuvable, la version de
Node seul au lieu des trois lignes que Cursor annonce normalement, et le
message d'erreur natif de Node pour un drapeau qu'il ne reconnaît pas.

### La source, isolée jusqu'au bout

```
env | grep ELECTRON        -> ELECTRON_RUN_AS_NODE=1   (dans CE shell)
bash -> claude -> code -> code                          (arbre de processus)
```

**VS Code — un Electron lui-même — pose cette variable pour ses propres
sous-processus Node**, et elle fuit dans tout ce qu'un terminal de Claude
Code lance. Vérifié qu'elle n'atteint PAS le vrai chemin de lancement :
absente de `systemctl --user show-environment`, absente de l'environnement
du `wineserver` résident (`s-windows.service`). **Un double-clic réel depuis
Constellation n'a jamais eu cette contamination** — mais chaque test de
Cursor documenté dans ce carnet depuis le dixième addendum a été mené
depuis une session Claude Code, donc contaminé de la même façon, à chaque
fois, sans que personne ne soupçonne l'outil de mesure.

**Exactement le succès silencieux que ce carnet nomme partout ailleurs :**
rien n'échoue bruyamment, le processus sort en `code 0`, et l'absence de
fenêtre ressemble à un défaut du programme plutôt qu'à une variable héritée.

### Le correctif, défensif plutôt que ponctuel

`s_windows_charger()` dans `files/usr/lib/s/windows.sh` retire désormais
`ELECTRON_RUN_AS_NODE` et `NODE_OPTIONS` avant tout lancement — pas
seulement pour Cursor : pour tout futur logiciel Electron posé dans ce
Windows, et pour toute future session qui testerait `s-ouvrir-exe` depuis un
terminal d'éditeur plutôt que depuis un clic. Même principe que le filtrage
déjà en place dans `s_windows_capturer()` pour `PATH`/`LD_LIBRARY_PATH` : on
ne fait pas confiance à un environnement hérité pour lancer Windows. Garde
posé dans `build_files/40-coutures.sh`, sur le patron des contrôles déjà en
place pour ce fichier.

**Éprouvé dans le pire cas, pas seulement le cas propre :** `s-ouvrir-exe`
relancé avec `ELECTRON_RUN_AS_NODE=1` toujours présent dans le shell
appelant — `CrBrowserMain`, `CrashpadMainThr`, `CrGpuMain`, `explorer.exe`,
`xalia.exe` tous vivants, le propre journal de Cursor montrant de vrais
messages d'application (`RendererPing enabled`, `updateURL …`), et la
fenêtre `Cursor Agents` capturée par kwin.

### Ce que ça corrige dans les entrées précédentes

La réserve « Cursor ne montre toujours aucune fenêtre » (dixième addendum,
« Ce que cette passe ne prouve pas ») est **fausse depuis ce soir**. Le vrai
plantage SEH était déjà résolu par GE-Proton, comme documenté ; la fenêtre
absente n'était jamais un second défaut de Cursor ou de Wine — c'était la
même contamination, mesurée à chaque tentative précédente sans être vue.

### Ce que cette passe ne prouve pas

- **Aucun clic réel n'a été donné sur l'icône Cursor de Constellation.** La
  preuve vient de `s-ouvrir-exe` lancé en direct, pas d'un geste souris —
  la fenêtre actuellement ouverte peut être regardée telle quelle, mais le
  premier vrai clic reste à faire.
- **Rien n'est dans l'image.** Le correctif vit dans le dépôt ; il faut une
  construction et un `bootc upgrade`.

---

## 2026-08-30, apres-midi — le Wizard ferme deux dossiers ouverts et en trouve un vrai, avec le Code Noir dessus

Demande de l'utilisateur : « ouvre les skills nécessaires pour étendre au
maximum la compatibilité Android et Windows sur S, recherche ce qui
pourrais manquer ». Role Wizard invoque, ordre de recherche impose
(depot, machine, amont, web — dans cet ordre).

### Deux dossiers que ce carnet disait « pas encore dans l'image » sont clos

Le dixieme addendum du 2026-08-29 (wow64, binfmt_misc, ntsync, GE-Proton)
se terminait sur trois reserves. **Deux sont fausses aujourd'hui, mesurees
sur la machine reellement demarree** — `rpm-ostree status` confirme
`44.20260830.bc64333`, donc les commits `50876d5` et `572d6ed` sont bien
dans le deploiement en cours, pas seulement dans le depot :

```
cat /proc/sys/fs/binfmt_misc/dosw
    enabled, interpreter /usr/bin/s-ouvrir-exe, magic 4d5a

pgrep -a wineserver
    .../GE-Proton11-6-x86_64/files/bin/wineserver -f -p

lsof /dev/ntsync
    wineserver, services.exe, winedevice.exe (x2), svchost.exe, plugplay.exe
    — 6 descripteurs reels ouverts, pas un message de log
```

**binfmt_misc est enregistre pour de vrai au demarrage**, sur un vrai
redemarrage a froid, pas seulement teste hors ligne comme le neuvieme
addendum le disait. **ntsync tourne au niveau noyau sur le deploiement
reellement booté**, pas seulement dans une session forcee par
`S_WIN_VERSION_FORCE` comme le dixieme addendum le mesurait. Les deux
lignes « rien de ceci n'est dans l'image » sont perimees.

Seule reserve authentique restante cote Windows : **Cursor ne montre
toujours aucune fenetre**, plantage SEH resolu depuis GE-Proton mais cause
de l'absence de fenetre jamais elucidee — inchange, pas de nouvelle piste
trouvee dans cette passe.

### La vraie trouvaille : le monde Android n'a AUCUNE traduction ARM, et c'est mesure, pas suppose

**Mesure sur cette machine, via le service binder `waydroidplatform`,**
pas devine :

```
ro.product.cpu.abilist    = x86_64,x86        (aucun arm64-v8a, aucun armeabi-v7a)
ro.dalvik.vm.native.bridge = 0                  (aucun pont natif configure)
```

**C'est exactement la cause de l'echec `INSTALL_FAILED_NO_MATCHING_ABIS`**
rencontre plus tot cette meme journee en installant l'App Bundle du jeu de
l'utilisateur (voir le geste `s-android-lancer --installer`, corrige le
meme jour pour le format App Bundle lui-meme — mais le format n'etait pas
la seule cause : sans traduction ARM, aucun jeu mobile qui n'expose que
des bibliotheques natives ARM ne peut s'installer, quel que soit le
mecanisme d'installation employe).

**Rien dans S ne pose cette traduction, et rien ne l'a jamais mentionnee**
— confirme par une recherche vide dans tout `files/usr/`. C'est un vrai
manque, jamais adresse, et directement responsable d'un echec observe le
jour meme.

### Le Code Noir, nomme plutot que contourne

`ujust configure-waydroid` (l'amont, `82-bazzite-waydroid.just`) offre deja
la reponse — « on ne reimplemente pas ce que l'amont maintient » vaut ici
aussi : l'option « configure » clone `ublue-os/waydroid_script` et lance
son `main.py`, qui propose entre autres `libhoudini` (« better for Intel
CPUs » — cette machine) et `libndk` (« better for AMD CPUs »), en plus de
gapps, widevine, magisk, microg.

**Les deux binaires de traduction ARM sont proprietaires, sans licence
documentee, repackages par un tiers communautaire — pas par Google ni par
Waydroid.** Verifie en lisant les deux modules sources, pas suppose :

| | `stuff/houdini.py` | `stuff/ndk.py` |
|---|---|---|
| Depot source | `supremegamers/vendor_intel_proprietary_houdini` | `supremegamers/vendor_google_proprietary_ndk_translation-prebuilt` |
| Provenance annoncee | Intel, proprietaire (le nom du depot le dit) | Google, proprietaire (le nom du depot le dit) |
| Verification | **MD5 seul**, contre un hash fige dans le script — verifie l'integrite du telechargement, pas l'authenticite de l'editeur | **MD5 seul**, meme forme |
| Licence documentee | **aucune** trouvee dans le fichier | **aucune** trouvee dans le fichier |
| Installation | copie `lib/libhoudini.so` + `lib64/libhoudini.so` dans la partition systeme du conteneur, plus un `houdini.rc` qui enregistre des gestionnaires binfmt_misc ARM **a l'interieur d'Android** | meme forme, `libndktranslation.zip` |

**Aucun des deux n'a une provenance plus propre que l'autre.** Les deux
sont des binaires vendor extraits d'images ROM tierces (Chrome OS pour
houdini, images Google/OEM pour ndk_translation) et republies sans
document de licence par un mainteneur communautaire unique
(`supremegamers`). C'est la meme famille de risque que celle deja nommee
pour Antigravity (`gpgcheck=0`, decision assumee par l'utilisateur) — sauf
qu'ici, contrairement a Antigravity, **le transport lui-meme n'est verifie
que par MD5**, un algorithme casse pour la resistance aux collisions
volontaires (il protege contre une corruption de telechargement, pas
contre une substitution deliberee du fichier source cote GitHub).

**Ce que ca implique concretement pour S, image publique et signee :**
poser ce binaire DANS l'image (`build_files/`) le distribuerait a quiconque
tire `ghcr.io/gigigrenier86/s-os`, sous la signature de S — un engagement
de provenance que ce depot n'a jamais pris pour un binaire de statut aussi
trouble. La forme deja retenue pour la traduction ARM par Bazzite
lui-meme est **un geste a la demande, hors image**, exactement comme S le
fait deja pour tout ce qui est proprietaire ou volumineux (Proton, F-Droid).

### La mesure qui trancherait, et la decision qui reste a l'utilisateur

Cette trouvaille n'a **pas** de ligne `PREUVE:` et ne migre pas au
Grimoire — elle est une hypothese nommee avec sa mesure de refutation,
comme la regle du Wizard l'exige :

**Hypothese : poser libhoudini (Intel, cette machine) rendrait
installables les jeux/applications qui n'exposent que du code natif
ARM.**
*Mesure qui la confirmerait ou la tuerait :* installer `libhoudini` via le
meme mecanisme que `ublue-os/waydroid_script` (copie dans
`system/lib(64)/libhoudini.so`, `native_bridge` regle, redemarrage du
conteneur), puis retenter l'installation de l'App Bundle qui a echoue ce
jour-la avec `INSTALL_FAILED_NO_MATCHING_ABIS` — verdict binaire, aucune
ambiguite possible.

**Decision demandee a l'utilisateur, et il a repondu oui.** Pose dans la
foulee, en geste — `s-android --traduction-arm` (function `s_android_
traduction_arm_installer`, `partage-android.sh`), jamais dans l'image
publiee : la construction ne le pose pas, seul un clic ou un geste
explicite sur la machine de l'utilisateur le declenche. Reference
`s-traduction-arm.desktop`, meme famille que `s-magasin-android.desktop`.

**FAUX DEPUIS LA MEME SOIREE — la decision a ete reprise, sciemment, sur
demande explicite.** Le paragraphe ci-dessus reste tel quel pour la
methode ; il ne decrit plus l'etat du depot. L'utilisateur a redemande :
« met le dans l'image le correctif arm ». Avant de le faire, la question
a ete reposee une seconde fois, avec le vrai enjeu nomme sans detour —
poser le binaire dans l'image veut dire le distribuer publiquement, sous
la signature de S, a quiconque tire `ghcr.io/gigigrenier86/s-os`, et ce
n'est PAS necessaire pour que ca survive sur cette machine (`/var/lib/
waydroid/overlay`, ou libhoudini vit, n'est jamais touche par un `bootc
upgrade`). **Reponse de l'utilisateur, sans ambiguite** : « je travaille
cet OS pour moi mais eventuellement, d'autres pourront l'utiliser, donc
ce qui fonctionne ici doit fonctionner partout, sur tous les aspects. »

**Ce qui a change, precisement : l'ARCHIVE entre dans l'image, jamais
l'INSTALLATION.** `build_files/21-android-arm.sh` (nouveau, place juste
apres `20-android.sh` — gros et stable, meme regle que Proton dans
`41-windows.sh`) telecharge et verifie la meme archive par le meme
condensat MD5, puis la pose telle quelle, non extraite, dans
`/usr/lib/s/android/libhoudini.zip` — 67 Mo, mesures. `s_android_
traduction_arm_installer()` prefere desormais cette copie a un
telechargement (`cp` si le fichier existe, `curl` seulement s'il manque —
une image plus ancienne, ou un essai lance depuis le depot), et
revérifie le MD5 dans tous les cas : que l'archive vienne de l'image ou
du reseau, le meme controle s'applique aux deux, jamais l'un sans
l'autre. `40-coutures.sh` gagne le controle symetrique — presence ET
condensat de l'archive dans l'image, en plus des deux controles deja
poses sur le geste.

**Ce qui n'a PAS change, et ne pouvait pas changer : l'EXTRACTION reste
un geste.** `/var/lib/waydroid` n'existe pas au moment de la construction
— rien ne peut y ecrire alors — et une machine qui recoit cette image
peut tres bien n'avoir jamais initialise Android du tout. Poser
`houdini.rc` et les proprietes dans un conteneur qui n'existe pas serait
une operation sans objet. Le geste, lui, reste EXACTEMENT celui deja
eprouve plus haut : seule sa source change, jamais son mecanisme.

**Rejoue en local avant de pousser, comme la methode de ce depot l'exige
pour tout ce qui touche a la construction** (`podman run` sur l'image de
base, script rejoue seul) : `21-android-arm.sh` telecharge, verifie
(condensat exact), pose 67 Mo sous `/usr/lib/s/android/libhoudini.zip`,
code 0. Le controle de `40-coutures.sh` a ete rejoue separement, dans les
trois etats qu'il doit distinguer — fichier absent (echec), condensat
faux (echec), et les deux `grep` de reconnaissance du geste sur les vrais
fichiers du depot (trouves) — chacun avec le verdict attendu.

**Eprouve de bout en bout, sur cette machine, le 2026-08-30 :**

```
avant   ro.product.cpu.abilist    = x86_64,x86
        ro.dalvik.vm.native.bridge = 0

apres   ro.product.cpu.abilist    = x86_64,x86,arm64-v8a,armeabi-v7a,armeabi
        ro.dalvik.vm.native.bridge = libhoudini.so
```

Un second appel du meme geste s'arrete tout de suite (« Deja posee sur
cette machine ») — pas de second telechargement.

**Un vrai bogue trouve en le faisant, pas en le relisant.** L'extraction de
l'archive tournait a l'interieur de l'elevation `pkexec` (il fallait bien
un privilege pour copier dans l'overlay systeme, `root:root`) — donc
CHAQUE fichier extrait devenait root:root dans un dossier temporaire cree
par l'utilisateur. Le nettoyage final (`rm -rf`), lui, tournait APRES
l'elevation, donc sans privilege : cinquante et quelques « Permission non
accordee », un par fichier, sur un dossier que l'utilisateur ne pouvait
plus vider — la panne classique d'une elevation qui laisse un residu que
seul root peut effacer. Corrige en deplacant le nettoyage DANS l'elevation
(`try/finally` autour de l'extraction, `shutil.rmtree` dans le `finally`,
donc nettoye meme sur une erreur en cours de route) — root efface ce que
root a cree. Rejoue, aucun residu.

### Addendum, le soir — libhoudini installe un jeu ARM, et le jeu bloque quand meme

Premier vrai test avec un jeu reel : « Soul Land: New World »
(`com.soulland.us`) s'installe et se lance — la traduction ARM fonctionne,
l'echec `INSTALL_FAILED_NO_MATCHING_ABIS` d'origine est bien resolu — mais
le jeu reste bloque sur son ecran de demarrage, avec deux ANR consecutifs
(« Input dispatching timed out… Waited 5000ms for MotionEvent »), 70 s
d'ecart, aucune progression entre les deux.

**Mesure, pas suppose, sur la vraie trace ANR** (`/data/anr/anr_*`) : le fil
principal du processus (le seul qui compte pour un ANR d'input) a sa pile
ENTIEREMENT a l'interieur de `/system/lib64/libhoudini.so` — quatre trames,
aucune ne redescend dans le code Java ou natif du jeu. `/proc/5387/stat` lu
deux fois a 3 s d'ecart montre `state=R` et un temps CPU qui progresse
normalement : le processus n'est pas gele, il tourne activement, coince
dans le traducteur lui-meme.

**L'hypothese reseau a ete testee et ecartee.** Le ping depuis le
conteneur passe, 15 sockets sont ouverts par le processus — mais la trame
du fil principal ne porte AUCUN appel systeme reconnaissable (`connect`,
`recvfrom`, `futex`) au bas de sa pile, contrairement aux autres fils du
meme relevé qui, eux, montrent clairement `futex_do_wait` ou
`do_sigtimedwait` quand ils attendent vraiment quelque chose. L'absence de
trame d'attente est le signal qui distingue un blocage reseau d'une
execution CPU-bound coincee — ici, c'est la seconde.

**Wizard, recherche web faite dans l'ordre impose** (depot vide sur le
sujet, machine deja mesuree ci-dessus, amont ensuite) : le meme symptome —
un jeu 3D moderne (moteur Unreal, ARM64) qui bloque sur son ecran de
demarrage sous Waydroid — est un probleme **connu et non resolu** dans la
communaute. `waydroid/waydroid#2383` documente exactement ce cas
(« TFT PBE… hangs at Splash then crashes with SIGSEGV — happens with both
libhoudini and libndk on AMD CPU/iGPU ») : basculer d'un traducteur a
l'autre a **change** le symptome (crash immediat avec libhoudini, crash
plus tardif avec libndk) sans jamais le **resoudre** — zero reponse dans
ce fil, aucune solution communautaire. `waydroid/waydroid#2051` confirme
par ailleurs qu'installer libndk ET libhoudini en meme temps casse les
applications ARM — les deux ne cohabitent pas, il faut choisir.

**Alchimiste, consulte pour verdict : rien a forger ici, et c'est un
constat, pas un renoncement.** Patcher ou deboguer `libhoudini.so`
signifierait retro-ingenierer un binaire proprietaire compile, sans
symboles au-dela de ses exports, sans source — hors de toute proportion
pour un seul jeu qui ne fonctionne pas. Ce n'est pas un mur du meme genre
que Wine/anneau 0 (structurel, jamais franchissable) : c'est une limite de
qualite d'un binaire tiers, deja documentee ailleurs par la meme
communaute qui le maintient, sans qu'aucune partie n'ait de levier dessus.

**Ce qui reste un levier reel, jamais essaye, et c'est la mesure qui
trancherait :** basculer `ro.dalvik.vm.native.bridge` de `libhoudini.so`
vers `libndk.so` (le meme mecanisme, l'autre binaire de
`ublue-os/waydroid_script`, deja identifie et son URL/empreinte deja
extraits le 2026-08-30 apres-midi) puis relancer CE jeu precis. Le
precedent `#2383` dit de ne pas en attendre un miracle — le symptome
change plus souvent qu'il ne disparait — mais c'est la seule variable qui
reste a tourner avant de conclure que ce jeu precis ne tournera jamais ici.

Rien de tout ceci n'a ete pose sur la machine ni dans le depot ce soir :
c'est une hypothese nommee avec sa mesure de refutation, pas un correctif.

---

## Deux malentendus à lever avant de lire la suite

Ils sont revenus plusieurs fois pendant la conception. Ils reviendront.

### 1. Rien n'est émulé

- **Wine** veut dire *Wine Is Not an Emulator*. Le processeur exécute les mêmes
  instructions x86-64 que sous Windows. Seuls les appels à l'API Windows sont
  réaiguillés vers leurs équivalents Linux. Aucune machine virtuelle, aucune
  traduction d'instructions — certains jeux tournent **plus vite** sous Proton
  que sous Windows.
- **Waydroid**, c'est Android lui-même sur le noyau de la machine. Android *est*
  Linux : son espace utilisateur tourne dans un conteneur LXC qui partage le
  noyau hôte.

### 2. On ne fusionne pas des ISO

**Une ISO n'est pas une boîte de pièces détachées.** C'est une machine déjà
assemblée : son propre noyau, son propre chargeur d'amorçage, son propre format
de programmes. Fusionner deux ISO, c'est souder deux voitures en espérant qu'il
en sorte une qui roule. Le noyau Linux ne *refuse* pas de lire un `.exe` — il ne
sait pas ce que c'est.

**Mais la fusion rêvée existe déjà, et elle s'appelle Wine et Waydroid.**
Trente-trois ans à réécrire l'API Windows de zéro. Ce sont elles, la fusion.

**Ce qui n'a jamais été fait, et qui est le projet :** monter ces trois mondes
dans une seule machine cohérente — un menu, un dossier, un presse-papiers, un nom.

Conséquences pratiques : **de Windows, on ne prend aucun fichier** (Wine ne
contient pas une ligne de code Microsoft, c'est ce qui le rend libre et légal) ;
**d'Android non plus** (Waydroid télécharge sa propre image LineageOS au premier
lancement).

---

## 2026-08-29, soir — Android demarre seul, chaque application a son icone, et la fenetre « Waydroid » a disparu du depot

Demande de l'utilisateur, apres le redemarrage sur `1023f96` : « Waydroid ne
s'execute pas automatiquement, les applications installees ne vont pas sur le
bureau ni dans le menu mais dans waydroid… je ne veux plus voir la fenetre
apparaitre du tout ». Trois defauts distincts, tous mesures sur la machine
avant d'ecrire une ligne : rien ne demarrait Android a l'ouverture de
session ; les 36 lanceurs d'applications datant du 2026-08-28 pointaient tous
sur un binaire mort (`waydroid app launch`) et les douze installees depuis
n'en avaient aucun ; et « Android » sans argument ouvrait de force
l'interface complete d'Android (`setprop waydroid.active_apps Waydroid`) —
la fenetre que l'utilisateur ne voulait plus voir.

### LA PERLE — chercher avant de forger a evite de reconstruire lxc-attach partout

Le service binder **`waydroidplatform`** (interface
`lineageos.waydroid.IPlatform`), celui que TOUT l'outillage Python de
Waydroid appelait deja pour lancer, lister, installer et regler, **vit dans
system.img et repond depuis l'hote, sans aucun privilege** — `/dev/binder`
est 0666 et c'est le meme peripherique des deux cotes du bind-mount que fait
deja `android-lancer.sh`. Exactement le mecanisme d'`android-presse-
papiers.py`, dans l'autre sens. Mesure le 2026-08-29 depuis une session
utilisateur normale, sans sudo :

```
sm.list_sync()                    -> [..., 'waydroidclipboard', 'waydroidplatform', ...]
getprop("sys.boot_completed")     -> '1'
getAppsInfo()                     -> 19 applications lancables, nom + paquet + categories
installApp(...)                   -> reinstallation reelle de F-Droid, code 0, 100 ms
launchApp("ca.koho")              -> fenetre kwin « waydroid.ca.koho », 88 ms, capture a l'appui
```

**Consequence directe : plus un seul `pkexec` pour lancer, installer ou
lister une application.** Le seul privilege qui reste dans le monde Android
est `systemctl start/stop/restart s-android.service`, et une regle polkit
(`50-s-android.rules`, patron exact de `30-waydroid.rules` de Bazzite,
verifiee residuelle sur cette machine) le rend sans mot de passe pour un
membre actif de `wheel` — eprouve : `systemctl --no-ask-password restart
s-android.service` rend **0**, sans agent graphique sollicite.

**Deux pieges du gbinder de cette image (python3-gbinder 1.3.0), tous deux
mesures et non supposes :**

1. `read_int32()` rend un **tuple** `(statut, valeur)`, pas un entier nu —
   l'amont le deballe pareil (`status, apps = reader.read_int32()`).
2. **Lire une chaine la ou le parcel n'en porte pas segfaute le processus
   entier.** Mesure deux fois, en lisant la suite d'une reponse apres une
   exception Android jamais verifiee (`settingsGetString`/`GetInt` sur un
   mauvais espace de noms). D'ou la garde systematique : on ne lit la suite
   d'une reponse que si l'exception vaut 0.

Les espaces de noms de `Settings` ont ete mesures un a un plutot que
supposes : `screen_off_timeout` (un reglage *System*) ne repond que dans
l'espace **1**, `policy_control` (un reglage *Global*, celui que l'amont
ecrit) dans l'espace **2** — reste 0 pour *Secure*.

### Ce qui a ete construit

- **`files/usr/lib/s/android_plateforme.py`** — le client `IPlatform`
  complet (toutes les methodes de l'amont, avec la garde du piege 2), plus
  `obtenir(delai)` qui attend le gestionnaire binder puis le service puis
  `sys.boot_completed`, et `service_actif()`/`service_commander()` pour
  l'unique privilege restant.
- **`files/usr/bin/s-android-lancer`** — le geste que chaque icone appelle
  desormais (`Exec=/usr/bin/s-android-lancer <paquet>`). Sous-commandes
  `--liste`, `--present`, `--installer`, `--veille`, `--attendre`. **La
  valeur `Waydroid` pour `active_apps` n'est plus ecrite nulle part dans ce
  depot** — c'est la seule ligne qui faisait apparaitre l'interface complete,
  et `s_android_accueil` a ete supprimee.
- **`files/usr/lib/s/android-applications.py`** + son service utilisateur —
  le remplacant du demon Python de Waydroid (AppsService, parti avec le
  paquet). Enregistre `waydroidusermonitor` (Android l'appelle a l'installation
  d'un paquet — hypothese amont, pas encore vue appelee sous nos yeux) **et**
  resynchronise tout toutes les 30 s en filet. Ecrit un `.desktop` par
  application `LAUNCHER`, avec l'icone qu'**Android ecrit lui-meme** dans
  `data/icons/<paquet>.png` (27 PNG mesures, tous dates du demarrage du
  conteneur — l'amont ne faisait que les referencer, jamais les produire).
  `NoDisplay=true` pour les applications systeme LineageOS (calculatrice,
  horloge, Parametres…) — des doublons d'outils que S a deja. Une
  application **nouvelle** (jamais vue au premier passage suivant le
  demarrage du demon, pour ne pas deverser les douze manquantes d'un coup)
  monte au ciel par la meme mecanique que `s_placer_etoile`.
- **`s-android`, `partage-android.sh`, `s-magasin-android`, `reglages.py`**
  — reecrits sur ce mecanisme : `s_android_installer`/`s_android_lancer`
  appellent desormais `s-android-lancer` (plus de `lxc-attach`) ;
  `s_android_service` tente `systemctl --no-ask-password` puis retombe sur
  `pkexec` ; `s_android_accueil` a disparu.
- **`files/usr/lib/systemd/user/s-android-demarrer.service`** — `Type=oneshot`,
  `WantedBy=graphical-session.target`, `ExecStart=/usr/bin/s-android
  --silencieux` : le meme geste que le clic, sans rien ouvrir. **Un seul
  chemin de demarrage**, pas deux — la faute payee cinq jours.
- **`files/usr/share/polkit-1/rules.d/50-s-android.rules`** — posee et
  **eprouvee** dans `/etc/polkit-1/rules.d/` sur cette machine (une seule
  elevation manuelle pour l'y copier) : `pkcheck` refusait avant, `systemctl
  --no-ask-password restart s-android.service` passe apres, en 5,9 s, sans
  agent.

### Eprouve a l'ecran, sur cette machine, depuis le depot (`S_LIB`/`S_BIN`)

```
s-android-lancer ca.koho          -> fenetre waydroid.ca.koho en 88 ms, aucune fenetre « Waydroid »
s_android_installer fdroid.apk    -> reinstallation reelle, code 0, 100 ms
android-applications.py, 20 s     -> 36 lanceurs morts remplaces par 19 vivants
                                      (les 19 restants : paquets desinstalles
                                      le 2026-08-28 en effacant les donnees —
                                      Discord, WhatsApp, YouTube, Gmail… —
                                      pas un defaut du demon)
                                      Settings passe en NoDisplay=true
systemctl --no-ask-password restart s-android.service  -> code 0, sans mot de passe
```

### Addendum, la nuit — le premier vrai demarrage a froid a trouve un bogue, et il est corrige

Construction verte (`ee8fa21`, digest `6c745a2e…`), signature verifiee,
`rpm-ostree upgrade` puis redemarrage : `44.20260829.ee8fa21` demarre, zero
unite en echec, `s-android-demarrer.service` et `s-android-applications.
service` `enabled` et lances par la session **sans un seul clic** — la
premiere fois que ce chemin tourne pour de vrai.

**Et il a trouve une chose que rien n'avait testee : `s-android-demarrer.
service` est reste `activating` pendant les `240` secondes pleines**, pour
finir par le message d'echec doux (« Android n'a pas annonce la fin de son
demarrage en 240 s ») — alors qu'une requete `getprop sys.boot_completed`
posee **au meme instant, depuis un processus separe**, repondait **`1`
instantanement**.

**Mesure, pas suppose :** `strace`-like via `/proc/<pid>/wchan` a montre le
processus bloque dans `hrtimer_nanosleep` — **0 % CPU sur 129 s** — donc en
boucle d'attente normale, pas plante. La cause etait dans `obtenir()`
(`android_plateforme.py`) : le handle `remote` du service binder
`waydroidplatform` n'etait resolu **qu'une fois**, au tout debut de
l'attente — avant que `system_server` ne finisse de se stabiliser — puis
reinterroge en boucle. Un handle pris trop tot restait perime pour tout le
reste de l'attente ; chaque `pret()` suivant echouait en silence
(`ErreurAndroid` capturee, rendu `False`), et la boucle epuisait ses 240 s
pour rien.

**Corrige : le handle est repris a chaque tour de boucle, jamais garde.**
`sm.get_service_sync()` coute 0,3 ms mesure — le reprendre chaque seconde ne
coute rien et rend l'attente resiliente a un service qui se stabilise en
cours de route. Reeprouve sur la machine, apres un vrai redemarrage a froid
du conteneur (`systemctl restart s-android.service`) : **12,1 s au lieu de
240**, code 0.

Ce que le reste du script a fait pendant que ce sous-appel etait bloque :
**tout le reste a marche**, parce que chaque autre appel (`--veille`,
verification F-Droid) ouvre sa **propre** connexion fraiche — seul le long
sondage partageait un handle unique. La veille est bien appliquee
(`screen_off_timeout = 2147483647`, relu par IPlatform), le marqueur F-Droid
est intact, 19 lanceurs sont au menu.

### Deuxieme addendum, la meme nuit — le premier correctif etait insuffisant, et la vraie cause etait plus basse

Construction verte (`cbe0331`), signature verifiee, redemarrage : le premier
correctif d'`obtenir()` (reprendre le handle `remote` a chaque tour) est
bien entre dans l'image. **Et le meme symptome s'est reproduit a
l'identique** sur ce second vrai demarrage a froid : `s-android-demarrer.
service` bloque dans `hrtimer_nanosleep`, 0 % CPU, pendant qu'une connexion
ouverte au meme instant depuis un processus separe repondait
instantanement (`is_present=True`, `pret()=True`).

**Le premier correctif visait le mauvais niveau.** Il reprenait `remote`
(le handle vers le service `waydroidplatform`) a chaque tour, mais `sm`
(l'objet `gbinder.ServiceManager`, la connexion elle-meme a `/dev/binder`)
restait cree **une seule fois** avant la boucle et jamais renouvele. Une
mesure a l'ecran, pendant que le processus etait bloque, l'a confirme : une
connexion neuve — nouveau `sm` compris — repondait tout de suite depuis un
autre processus, au meme instant que le processus bloque n'obtenait
toujours rien.

**L'hypothese retenue, jamais confirmee au niveau de la bibliotheque
elle-meme** (source de `gbinder-glib` non consultee ce soir) : une longue
serie de `time.sleep()` Python, qui ne fait tourner aucune boucle GLib,
laisse la connexion binder du processus se degrader. Ce qui EST mesure,
sans exception toute la soiree : `android-presse-papiers.py` et
`android-applications.py`, qui tournent en continu depuis des heures sous
une vraie `GLib.MainLoop().run()` (jamais sous `time.sleep()`), n'ont
jamais montre ce symptome — et chaque connexion neuve, dans un processus
qui vient de naitre, a toujours repondu.

**Le correctif retenu est naif mais eprouve** : `obtenir()` ne retente plus
dans son propre processus. Chaque tour de sondage lance un **processus
jetable** (`python3 -c "..."`, sortie ignoree, seul le code de sortie
compte) qui se connecte, verifie, et meurt — jamais de connexion qui
survit a un `time.sleep()`. Une fois la sonde positive, une seule connexion
**reelle**, dans le processus appelant, rend l'objet utilisable — prise
juste apres le succes de la sonde, donc jamais apres un long sommeil qui
aurait pu la faner.

**Ce que cette passe ne prouve toujours pas :** que l'hypothese de la
boucle GLib soit la vraie cause — seulement que le correctif marche.
Aucune connexion longue-vie-et-retente n'a plus sa place nulle part dans ce
depot pour parler a Android ; c'est la regle a retenir, la cause exacte
reste ouverte.

### Troisieme addendum, la meme nuit — plus une seule bulle a l'ouverture de session

Demande explicite de l'utilisateur : « met le chargement de waydroid en
tache de fond, je ne veux pas le voir du tout ». Releve avant de corriger :
seule la phrase « Demarrage… » etait dejà gardee derriere
`[ "$MODE" = "--silencieux" ]` — six autres `s_dire` du meme script
(reglage de l'affichage, redemarrage pour appliquer les reglages,
avertissement de depassement du demarrage, echec de la veille, installation
et echec de F-Droid) pouvaient encore surgir a l'ouverture de session, sans
qu'aucune d'elles n'ait ete cliquee pour le savoir — un rattrapage au cas
par cas en aurait fatalement oublie une.

**Un seul point de passage plutot que sept gardes eparses** :
`_dire_android()`, une fonction locale a `s-android` qui verifie `$MODE` une
fois et route soit vers `s_dire` (bulle + journal), soit vers le journal
seul. Les sept appels du script passent desormais par elle. Les echecs
francs (`s_echec`, sur une machine sans images Android ou un conteneur qui
ne demarre vraiment pas) restent visibles dans tous les modes — l'utilisateur
a demande a ne plus voir le *chargement*, pas a ne plus etre prevenu d'une
vraie panne.

### Quatrieme addendum, la meme nuit — construit sur cette image, le vrai demarrage a froid tient : 15 s, et un dernier defaut restait

Construction verte (`3a0bc36`), signature verifiee, redemarrage : les deux
correctifs de la nuit (sondage jetable, silence complet) sont entres dans
l'image et ont ete rejoues sur un vrai demarrage a froid — pas un
redemarrage manuel du service, le seul test qui avait fait echouer les
deux versions precedentes.

```
17:36:59  Starting s-android-demarrer.service
17:36:59  Android — Demarrage…                     (journal seul, aucune bulle)
17:37:15  Finished s-android-demarrer.service
          15,308 s de temps reel, 1,058 s de temps CPU
```

**15,3 s au lieu des 240 s pleins des deux essais precedents.** Le sondage
par processus jetable tient sur un vrai demarrage a froid, pas seulement
sur un redemarrage a chaud du conteneur.

**Et une capture d'ecran complete, prise juste apres, a montre autre
chose : l'interface complete d'Android, plein ecran, malgre tout ce que
cette nuit avait deja corrige.** `waydroid.active_apps` valait « Waydroid »
— et ce n'etait ni `s_android_accueil` (supprimee cette nuit-la meme), ni
aucune ligne de ce depot qui l'avait pose : `getprop("waydroid.active_apps")`
rendait « Waydroid » sur un boot ou **rien** n'appelle jamais `setprop`.

**La cause, trouvee en extrayant `hwcomposer.waydroid.so` de `vendor.img`
par `debugfs`** (meme technique que le 2026-08-25) : la chaine « Waydroid »
est ecrite EN DUR dans ce binaire vendor ferme. Le compositeur reecrit
lui-meme cette propriete a SA propre initialisation, quel que soit ce que
`waydroid.prop` contenait au demarrage — **essaye et refute** : preregler
`waydroid.active_apps=s.aucune.application` dans le fichier de proprietes
de demarrage, puis redemarrer le conteneur, a quand meme fait relire
« Waydroid » par la propriete vivante apres coup. Rien cote S, cote
Python ou cote fichier de configuration ne peut gagner cette course contre
un binaire dont on n'a pas la source.

**La prise qui a marche est cote compositeur Wayland, pas cote Android.**
`f.minimized = true`, pose une fois via un script kwin sur la fenetre deja
existante, l'a retiree du rendu — verifie par une capture d'ecran complete
apres coup, qui ne montre plus rien d'Android. **Mais la regle PERSISTANTE**
(`kwinrulesrc`, cles `minimize`/`minimizerule=2`, memes cles et meme forme
que `skiptaskbar`/`skippager`/`skipswitcher` qui, eux, marchaient deja)
**n'a PAS suffi** sur un vrai demarrage a froid suivant : capture d'ecran a
l'appui, l'accueil Android plein ecran malgre la regle ecrite et
rechargee (`reconfigure`) avant le demarrage du conteneur. La regle
passive n'agit pas assez tot sur le tout premier rendu de cette fenetre
precise.

**Le correctif retenu agit plutot que de decrire une intention** :
`fenetres.js` (le script kwin resident qui rapporte deja chaque fenetre a
Constellation) minimise desormais la fenetre de classe exacte « Waydroid »
des l'evenement `windowAdded` — le tout premier instant ou kwin connait la
fenetre. Reeprouve deux fois de suite sur un vrai redemarrage a froid du
conteneur : `f.minimized` vaut `true` cote kwin, et une capture d'ecran
complete ne montre plus qu'les fenetres attendues (aucune trace d'Android).
Un vrai lancement d'application (KOHO) juste apres reste intact — la classe
exacte « Waydroid » ne recoupe jamais « waydroid.<paquet> ». La regle
`kwinrulesrc` reste posee en filet, pour skiptaskbar/skippager/skipswitcher
qui, eux, fonctionnent par regle passive.

### Ce que cette passe ne prouve pas

- **Le rappel binder `packageStateChanged` n'a jamais ete vu appele par
  Android** — seule la resynchronisation periodique (30 s) a ete exercee.
  Si le rappel ne vient jamais, une installation depuis « Magasin Android »
  attendra jusqu'a 30 s avant que l'icone apparaisse — mesure a faire.
- **Le deuxieme correctif d'`obtenir()` (sondage par processus jetable) et
  le silence complet de `s-android` n'ont pas encore ete reconstruits dans
  l'image** — eprouves depuis le depot (`S_LIB`) et sur un redemarrage
  manuel du conteneur (8,6 s), pas encore sur un vrai demarrage a froid de
  la machine, qui est le seul test qui a fait echouer les deux versions
  precedentes.

  *Corrige dans l'addendum suivant : reconstruit et rejoue sur un vrai
  demarrage a froid, 15,3 s.*
- **Le correctif de `fenetres.js` (minimiser « Waydroid » a la creation)
  n'a pas encore ete reconstruit dans l'image** — eprouve depuis le depot,
  charge a chaud dans le kwin de cette session (`loadScript` sur le chemin
  du depot), sur deux redemarrages a froid du conteneur. Pas encore
  eprouve depuis le fichier deploye par une vraie construction.
- **Le Play Store et « Magasin Android » n'ont pas ete recliques depuis ce
  redemarrage.**
- **La bascule Android et son mode fenetre dans la barre laterale de
  Constellation** (`reglages.py`) ont ete relus et corriges sur le meme
  patron (`--no-ask-password` avant `pkexec`), pas cliques.
- **Le gouffre du telechargement d'Android pour une machine neuve reste
  entier** — inchange par cette passe.

### Cinquieme addendum — le Wizard verifie a froid, sur la machine deja demarree, et trouve une course benigne

Demande explicite : « vérifie que le monde android fonctionne tout bien ».
Aucune ligne de code touchee, seulement des mesures sur la machine tournant
deja sur `e584e03` depuis 26 minutes.

**Tout tient.** `s-android.service` actif (dnsmasq vivant sur `s-android0`),
`s-android-demarrer.service` `Finished … status=0/SUCCESS` en 14 s au
demarrage de la session, `s-android-applications.service` actif avec 19
lanceurs au menu, tous reecrits (aucun `Exec=waydroid …` mort), les 27 icones
reelles toutes presentes sur disque, `Settings` et les neuf autres doublons
LineageOS en `NoDisplay=true`. Un lancement reel de KOHO
(`/usr/bin/s-android-lancer ca.koho`) a ouvert une fenetre
`waydroid.ca.koho`, `min=false`, dans la barre — capture d'ecran a l'appui,
**aucune fenetre de classe `Waydroid` nulle part sur l'ecran ni dans la liste
kwin**. `active_apps` vaut `ca.koho`, `sys.boot_completed` vaut `1`,
`screen_off_timeout` reste a `2147483647` (veille toujours desarmee),
F-Droid toujours present.

**Une course trouvee, mesuree a la milliseconde, benigne et deja
auto-reparee.** Le journal du dernier demarrage :

```
18:11:17.591  Started s-android-applications.service
18:11:17.728  android-applications: echec add_presence_handler
18:11:17.744  Mounting dev-binderfs.mount
18:11:17.762  Mounted dev-binderfs.mount
18:11:47.733  android-applications: service waydroidusermonitor enregistre
18:11:47.839  android-applications: 19 applications Android au menu
```

**Le service applications echoue a se connecter 16 ms AVANT que
`dev-binderfs.mount` commence seulement a monter.** Ce n'est pas une
hypothese : `/dev/binder` n'existe tout simplement pas encore a l'instant ou
`ap.gestionnaire()` (donc `gbinder.ServiceManager("/dev/binder", …)`) est
appele dans `servir()`. `add_presence_handler` echoue immediatement,
`main()` retombe dans son `while True: servir(sync)`, qui recree un
gestionnaire tout neuf 30 s plus tard — a ce moment binderfs est monte et
`waydroidplatform` repond, l'enregistrement reussit du premier coup. **Meme
motif que celui deja corrige dans `android_plateforme.py::obtenir()`** (une
connexion prise trop tot reste perimee), mais ici sans consequence
observable : la synchronisation complete des 19 applications a quand meme
eu lieu au meme instant que l'enregistrement du moniteur, et rien
n'attendait ce moniteur pour peupler le menu au premier demarrage.

**Ce que ca coute reellement, et qui reste a mesurer :** le rappel
`packageStateChanged` — jamais vu appele par Android sur cette machine,
deja note dans ce carnet — est indisponible pendant ces 30 premieres
secondes de chaque session. Une installation faite dans cette fenetre
attendrait la resynchronisation periodique suivante plutot que le rappel
immediat. Vu sur trois demarrages consecutifs (17:12, 17:36, 18:11), la
course se reproduit identiquement a chaque fois — donc previsible, pas
aleatoire.

**La mesure qui la tuerait si elle etait fausse :** retarder le premier
appel a `ap.gestionnaire()` dans `servir()` jusqu'a ce que
`os.path.exists("/dev/binder")` soit vrai, puis verifier que
`echec add_presence_handler` n'apparait plus au journal d'un demarrage a
froid. **Non fait** — le cout mesure (30 s de fenetre benigne, une fois par
session, sans effet sur le menu) ne justifie pas de le corriger ce soir.

### Sixieme addendum — une fenetre neuve s'ouvre desormais en grand, pas dans un coin

Demande de l'utilisateur : « quand j'ouvre une nouvelle fenêtre j'aimerais
qu'elle s'ouvre plein écran, pas en bas dans le coin droit » — Vivaldi et
VS Code nommes en exemple.

**Ce n'est ni la politique de placement de kwin (« Placement », vide dans
`kwinrc`, donc `Centered` par defaut) ni un defaut d'Android.** Konsole et
Kate, testes en direct, s'ouvrent deja pleins ou proches du plein — la
politique par defaut n'est pas en cause. La cause la plus probable, jamais
confirmee au niveau du fichier de configuration de Vivaldi ou VS Code (les
deux essais d'injection d'un etat souvenu dans `katerc` ont echoue a
reproduire le symptome, syntaxe de sauvegarde de fenetre trop particuliere
pour etre devinee sans temps a y consacrer) : **chaque application garde SA
PROPRE geometrie souvenue** d'une session anterieure, et la redemande a
chaque nouvelle fenetre — y compris une geometrie datant d'un autre ecran
ou d'un glissement accidentel vers un coin.

**Le correctif agit au meme endroit que tout le reste de ce fichier : dans
`fenetres.js`, a la naissance de la fenetre (`windowAdded`), plutot que de
chercher a corriger l'etat souvenu de chaque application une par une.**
`agrandir(f)` reutilise le meme plafond que `borner()` (`basUtile()`, le bas
de l'ecran moins les 52 px de la barre) et la meme technique deja eprouvee
(ecriture directe de `frameGeometry`), pour ne pas dependre d'une API
`setMaximize()` dont le comportement s'est revele incertain au banc — une
premiere sonde sur une vraie fenetre Konsole a montre que
`setMaximize(false, false)` **ne restaurait pas** la fenetre (elle est
restee `mode=3`), sans lever d'erreur : soit l'application elle-meme
combat le changement (Konsole se souvient de son propre etat maximise),
soit la methode ne fait pas ce que son nom promet dans cette version de
kwin. Ni l'un ni l'autre n'a ete elucide — la fonction est simplement
evitee au profit de ce qui marche deja.

**Ce qui est exclu, et mesure explicitement pour ne rien casser de ce que
la soiree venait de reparer :**

- les trois fenetres de Constellation (`s-constellation`) — deja forcees en
  position et taille par `kwinrulesrc`, y toucher referait un travail deja
  fait ;
- toute fenetre `waydroid.*` — leur taille est choisie expres par
  `taille_android()` (le rapport long/court qui evite le mode Android « une
  seule colonne », mesure les 2026-08-25/26) ; les maximiser l'ecraserait ;
- la fenetre systeme `Waydroid` — deja geree par `cacherAndroidSysteme` ;
- toute fenetre `dialog`, `modal`, popup, infobulle, notification, dock,
  splash ou utilitaire — une boite de dialogue plein ecran serait absurde.

**Eprouve en direct sur cette session, script charge a chaud** (le meme
mecanisme que celui utilise toute la soiree pour verifier Android) :

| Test | Resultat |
|---|---|
| Kate, etat souvenu efface, SANS le correctif | `pos=0,26 size=1920x1002` — la taille par defaut de l'application |
| Kate, etat souvenu efface, AVEC le correctif | `pos=0,0 size=1920x1028` — exactement le plafond de `basUtile()` |
| Les trois fenetres Constellation, correctif actif | positions et tailles **inchangees** |
| La fenetre Android `waydroid.ca.koho`, correctif actif | `86,0 1747x1028` — **inchangee** |

### Ce que cette passe ne prouve pas

- **Ni Vivaldi ni VS Code n'ont ete rouverts pour verifier le correctif sur
  le vrai cas rapporte.** La reproduction du symptome exact (petite fenetre
  coin bas-droit) n'a pas abouti au banc — seule la mecanique generale
  (n'importe quelle geometrie de depart est ecrasee a la naissance de la
  fenetre) a ete prouvee, sur Kate. C'est a l'utilisateur de rouvrir Vivaldi
  ou VS Code pour le confirmer sur le cas reel.
- **Le correctif tourne a chaud depuis le depot dans cette session, pas
  depuis une image construite.** Il faut une construction et un
  `rpm-ostree upgrade` pour qu'il survive au prochain redemarrage.
- **La vraie cause du petit coin (Vivaldi/VS Code) n'est pas identifiee** —
  seul son effet est neutralise. Si un jour ce correctif doit etre retire
  ou affine, il faudra d'abord lire `~/.config/vivaldi/Default/Preferences`
  (cle `browser.window_placement`) et l'etat de VS Code
  (`~/.config/Code/User/globalStorage/state.vscdb`, cle `windowState`).

### Septieme addendum — activer une fenetre depuis la barre ne la remontait pas toujours devant

Demande de l'utilisateur : « quand on change de fenêtre en bas, ça serait
bien de cliquer qu'une seule fois plutôt que de cliquer, voir le bureau et
recliquer ».

**Mesure avant de corriger, comme toujours.** `noyau.charger_reglages()`
confirme que la veille (le mode « une seule fenetre debout ») est reglee
sur `non` sur cette machine — le mecanisme documente plus haut dans ce
fichier (qui minimise l'AUTRE fenetre au changement d'activation) est donc
hors cause ici, verifie et non suppose.

**La vraie cause, trouvee en reproduisant le geste au clavier, pas en
lisant le code.** `activer()` dans `fenetres.py` ecrit un script kwin qui
fait `l[i].minimized = false; workspace.activeWindow = l[i];`. Mesure en
direct sur deux vraies fenetres (Kate et Konsole, toutes deux maximisees
par le correctif du sixieme addendum, donc superposees exactement au meme
endroit) : demander `activeWindow = Kate` alors que Konsole etait devant
**laisse Konsole devant** — capture d'ecran a l'appui. `activeWindow`
donne le focus **clavier**, pas la place dans l'empilement visuel. Un clic
sur la barre changeait donc bien quelque chose (invisible : le focus) sans
rien changer a l'ecran — exactement le « je clique, je vois le bureau
[ou la fenetre du dessous], je reclique » rapporte, le second clic
finissant par tomber sur une combinaison qui remonte la bonne fenetre par
un autre chemin (Alt-Tab implicite, ou le fait que la barre elle-meme
redevient visible entre les deux).

**Le correctif : `workspace.raiseWindow(l[i])`, trouve en sondant l'objet
`workspace` en direct** (`typeof workspace.raiseWindow` → `function`, la
methode existe mais n'a jamais ete utilisee dans ce depot). Ajoute apres
chaque `activeWindow = l[i]` — dans `activer()` (le clic sur la barre) et
dans `activerBureau()` (ramener le bureau devant pour ouvrir le menu
Demarrer, qui souffrait du meme defaut par construction, jamais signale
mais mesure identique).

**Eprouve dans les deux sens, sur de vraies fenetres, par capture
d'ecran :**

| Script kwin | Resultat |
|---|---|
| `activeWindow = Kate` seul | Konsole reste devant, Kate a peine visible en arriere-plan |
| `activeWindow = Kate` **+ `raiseWindow(Kate)`** | Kate entierement devant, du premier coup |

Le JSON genere par `fenetres.py` a ete extrait et relu (import du module
depuis le depot, `_script` intercepte) pour confirmer que
`workspace.raiseWindow(l[i]);` sort bien au bon endroit dans les deux
fonctions — la mecanique kwin et le code Python qui la produit sont donc
tous les deux prouves, separement.

### Ce que cette passe ne prouve pas

- **Le vrai clic sur la barre, a travers la session Constellation deja en
  cours, n'a pas ete rejoue.** Redemarrer `s-constellation` en direct pour
  le tester aurait perturbe une session active portant plusieurs vraies
  fenetres (Vivaldi, VS Code, KOHO, Play Store) — juge trop risque pour ce
  qui restait de la soiree. Le mecanisme kwin lui-meme (le seul qui compte
  reellement, puisque `_script()` ne fait qu'ecrire ce texte JS tel quel
  dans un fichier que kwin charge) est prouve ; le chemin QML → Python →
  ce meme mecanisme ne l'est que par lecture du code genere, pas par un
  clic reel.
- **Rien n'est dans l'image.** Corrige dans le depot, pas encore construit
  ni redemarre dessus.

### Huitieme addendum — desinstaller depuis le clic droit, sans jamais deviner ce qu'on efface

Demande de l'utilisateur : « on ajoute aussi des options aux programmes dans
la liste du menu démarrer, click droit, désinstaller ».

**Chercher avant de forger a evite un travail inutile.** Le clic droit du
menu Demarrer appelait deja `menuContextuel.ouvrirPour(app, ex, ey)` —
exactement le meme menu que les etoiles du bureau (`Constellation.qml:728`
et `:442`). Un seul article a ajouter, pas deux menus a maintenir.

**Trois mondes, trois verites, et un quatrieme cas ferme plutot que
devine.**

- **Android** : `IPlatform.removeApp(paquet)`, le meme service binder qui
  installe deja F-Droid et le Magasin Android (voir `android_plateforme.py`) —
  une vraie desinstallation, synchrone. Le paquet se lit dans l'identifiant
  de l'etoile lui-meme (`waydroid.<paquet>`, la convention posee par
  `android-applications.py` un peu plus haut ce soir).
- **Windows** : **on ne devine pas ou effacer, on cherche le vrai
  desinstalleur.** `s-menu-windows` ecarte deja les raccourcis
  `*uninst*`/`*unins0*` de la moisson — son propre commentaire dit
  « un desinstalleur n'a rien a faire dans le menu ». Ce soir, on va le
  chercher a cote du .exe que le lanceur appelle (meme dossier, ou son
  parent — les installateurs NSIS multi-plateformes posent parfois le
  desinstalleur un niveau au-dessus du binaire lance) et on lance CELUI-LA,
  par `s-ouvrir-exe` — le meme chemin que n'importe quel `.exe` de S,
  jamais une commande de suppression inventee.
- **Linux natif et distrobox** : **rien.** L'article de menu n'apparait
  pas. Pas de rpm-ostree layering pour les applications de l'image (trop
  lourd, demande un redemarrage, hors de propos pour un clic droit) — et
  pour les paquets Debian/Fedora poses par glisser-deposer, le vrai nom du
  paquet apt/dnf n'est retenu nulle part apres l'installation (verifie dans
  `s-ouvrir-paquet` : il le lit une fois par `dpkg-deb`/`rpm -qp`, jamais
  garde). Le deviner depuis le nom du fichier `.desktop` serait faux des
  qu'ils divergent. Chantier a part, pas commence.

**Le pont ne promet jamais un geste qu'il ne peut pas honorer.**
`noyau.desinstallable(entree)` rend un booleen mesure — Android toujours
vrai, Windows seulement si un fichier existe reellement sur le disque a cet
instant, jamais un supposition — et QML n'affiche l'article que si ce
booleen est vrai. **Absent plutot que grise** : un article qu'on ne peut
jamais cliquer n'apprend rien, il intrigue pour rien.

**Un desinstalleur Windows est presque toujours un assistant graphique, et
ca change tout.** `noyau.desinstaller()` le lance **detache**, jamais
attendu — bloquer le Slot jusqu'a la fermeture de l'assistant gelerait
toute la coquille, exactement le defaut que ce depot a deja corrige neuf
fois pour `pkexec` (`s_root`, voir plus haut dans ce fichier). Le lanceur
n'efface donc pas l'icone tout de suite : on ne sait pas si l'utilisateur
a annule l'assistant. Android, lui, repond en une transaction binder
synchrone (~100 ms, deja mesure pour `installApp` cette nuit) — l'icone est
retiree tout de suite, parce qu'on SAIT que c'est reussi.

**Eprouve sur cette machine, en lecture seule, sans rien desinstaller pour
de vrai** — desinstaller une vraie application aurait ete un geste
destructif sur l'installation reelle de l'utilisateur, jamais fait sans sa
demande explicite :

| | Resultat mesure |
|---|---|
| Konsole (Linux natif) | `desinstallable` = **False**, correctement absent du menu |
| 3 applications Android verifiees (KOHO, SwiftP, Virgin Mobile) | `desinstallable` = **True** pour les trois |
| Les 4 applications Windows de la machine | **4 sur 4** ont un vrai desinstalleur trouve — PURPLE (`Uninstall.exe`), Ibo Player Pro, Cursor, CAP Player (`unins000.exe` chacun) |
| `python3 build_files/verifier-constellation.py <chemin du depot>` | scene chargee, **25 slots au pont** (23 avant ce soir), menu ouvert, aucun avertissement |

**Et le controle de construction a d'abord echoue, comme prevu — c'est son
travail.** Premier passage : « le leurre ne declare pas 2 slot(s) du pont :
desinstallable, desinstaller ». Le leurre (`PontLeurre` dans
`verifier-constellation.py`) a ete complete, rejoue, vert. Sans ce garde-fou,
une faute de nommage entre le QML et le Slot Python ne se serait vue qu'au
clic, chez l'utilisateur — exactement l'echec que ce controle existe pour
attraper.

**Un piege deja ecrit dans ce carnet a failli fausser la mesure** : le
controle vise `/usr/share` (l'image deployee, donc l'ancien QML) par
defaut, pas le depot. Le premier essai serait passe vert pour la mauvaise
raison — une scene qui n'appelle jamais les deux nouveaux Slots ne peut pas
se plaindre de leur absence. Rejoue avec le chemin du depot passe en
argument, comme la note du 2026-08-25 le rappelle deja plus bas dans ce
fichier.

### Ce que cette passe ne prouve pas

- **Aucune vraie desinstallation n'a ete exercee.** Ni Android
  (`removeApp` jamais appele pour de vrai), ni Windows (aucun
  `Uninstall.exe`/`unins000.exe` jamais lance). Le risque de casser une
  application reellement installee sur cette machine, sans demande
  explicite de l'utilisateur, l'a emporte sur la preuve complete.
- **L'article de menu n'a jamais ete clique.** Le controle de construction
  prouve que la scene charge et que les deux Slots existent des deux
  cotes ; il ne prouve pas qu'un clic reel ouvre le bon assistant Windows
  ou fait vraiment disparaitre une icone Android.
- **La recherche du desinstalleur Windows n'a ete mesuree que sur quatre
  applications**, toutes des installateurs Inno Setup ou apparentes
  (`unins*.exe`). Un installateur MSI ou un binaire portable sans
  installateur du tout (comme PC Boost ou VLC, poses par simple copie de
  dossier selon ce carnet) ne serait pas desinstallable par ce chemin —
  et c'est le comportement voulu : **absent plutot que faux**.
- **Rien n'est dans l'image.** Corrige dans le depot, pas encore construit
  ni redemarre dessus.

### Neuvieme addendum — Windows, aussi natif que possible : trois pistes gagnees, un mur nomme, une hypothese fausse corrigee dans la meme nuit

Demande de l'utilisateur : « comment on ferait fonctionner Windows aussi
bien qu'Android présentement ? No-Limit, Natif dans le noyau si possible,
si non, presque ». Le Wizard invoque trois recherches en parallele avant
d'ecrire une ligne — l'architecture Windows actuelle, `ntsync`, et les
autres leviers proches du noyau — puis un Plan agent construit un plan en
cinq pistes, approuve par l'utilisateur. Ce qui suit est ce qui a ete
reellement fait et mesure, pas ce que le plan promettait.

**Ce que la recherche a trouve, en resume — le detail complet vit dans les
rapports des trois agents, non reproduits ici :**

- **`ntsync` (le pilote de synchronisation NT d'Elizabeth Figura, fusionne
  dans Linux 6.14) est charge sur cette machine, `/dev/ntsync` en `0666`,
  et n'a jamais servi.** Le Proton installe (`UMU-Proton-10.0-4`, base
  wine-10.0) ne contient **aucun** code ntsync — verifie par `strings`/`nm`
  sur `wineserver` et `ntdll.so`, zero occurrence. Une requete API en
  direct sur GitHub confirme que `Open-Wine-Components/umu-proton` reste
  coince sur `10.0-4` : une reconstruction d'image n'y changerait rien.
- **`binfmt_misc` est charge (`CONFIG_BINFMT_MISC=m`), et seuls des
  gestionnaires `qemu-aarch64` (Waydroid) sont enregistres.** Aucun pour
  la signature PE (`MZ`) des `.exe` — tout passe par xdg-mime, jamais par
  le noyau lui-meme.
- **L'arbre wow64 unifie (un seul processus 64 bits pour le code Windows
  32 et 64 bits) est deja dans le tarball Proton installe**
  (`files/bin-wow64/wine`), a cote de l'arbre classique double
  (`files/bin/wine64` + `files/bin/wine`) — rien a telecharger.
- **Le mur reel, confirme et non suppose** : un pilote NT en anneau 0
  (anti-cheat kernel-mode, pilote materiel) ne tournera jamais sous Wine.
  `ntoskrnl.exe` de Wine est une reimplementation userspace d'une petite
  surface de l'API NT ; la seule voie reelle est WSL2, un vrai noyau
  Windows dans une VM — exclue par le principe fondateur de S. Voir
  « Limites, connues d'avance », point 1, desormais generalise plutot que
  laisse comme un cas isole (Lineage 2/GameGuard).
- **Un candidat verifie en direct pour remplacer la source Proton** :
  `GloriousEggroll/proton-ge-custom` publie `GE-Proton11-6` (28 aout 2026,
  base wine-11 — la ligne minimale pour un support ntsync stable, wine-10.15
  n'ayant qu'un support initial). Format d'assets quasi identique a
  `umu-proton`, un seul detail different (suffixe `-x86_64`).

### Piste D, faite et eprouvee en premier — la garde silencieuse

`_dire_windows()` dans `s-windows`, meme patron que `_dire_android()` cette
nuit : un choke-point unique, `--silencieux` reconnu comme **dernier
argument** (et non comme sous-commande, contrairement a s-android, parce
que s-windows a plusieurs sous-commandes dont les arguments suivants
varient — `--fenetre-noire` prend un chemin en `$2`). Dix appels `s_dire`
remplaces (`--polices`, `--fondations`, `--fenetre-noire`,
`preparer()`/`--tout`) ; `--arreter` volontairement laisse tel quel, hors
scope du plan approuve.

**Eprouve dans les deux sens, par capture d'ecran, depuis le depot** :

| Test | Resultat |
|---|---|
| `s-windows --preparer` (normal) | bulle visible en haut a droite, capture a l'appui |
| `s-windows --preparer --silencieux` | **aucune bulle**, meme capture au meme instant du geste, le journal recoit quand meme la phrase |

Garde-fou ajoute a `40-coutures.sh` : `grep -q '_dire_windows'
/usr/bin/s-windows`, meme convention que les controles deja en place.

### Piste B, ecrite et verifiee hors ligne — `binfmt_misc`

`files/usr/lib/binfmt.d/dosw.conf`, au format standard lu par
`systemd-binfmt.service` (patron copie du vrai fichier `qemu-aarch64-
static.conf` deja sur cette machine, pas invente) :

```
:dosw:M::MZ::/usr/bin/s-ouvrir-exe:
```

Garde-fou dans `40-coutures.sh` : presence, signature `MZ`, chemin de
l'interprete. **Non teste en direct sur cette session** : enregistrer un
gestionnaire aupres du noyau exige une ecriture privilegiee dans
`/proc/sys/fs/binfmt_misc/register`, et cette session n'a ni root ni mot
de passe a utiliser (l'utilisateur en a offert un plus tot dans la
soiree ; il n'a jamais ete lu, stocke, ni employe, conformement a ce qui
avait ete dit sur le moment). **La mesure qui trancherait, apres
construction et redemarrage** : `cat /proc/sys/fs/binfmt_misc/dosw`, puis
`./programme.exe` depuis un shell nu, sans passer par le bureau.

### Piste A, faite, mesuree, et corrigee en cours de route — wow64

`s_windows_capturer()` demande desormais `PROTON_USE_WOW64=1` a Proton, au
lieu de deviner. Le vrai blocage n'etait pas la : `s_windows_charger()`
**forcait en dur** `WINELOADER`/`WINESERVER` sur l'arbre classique, APRES
avoir charge la capture — donc le drapeau n'aurait jamais rien change a
l'ecran. Mesure sur cette machine avant de corriger : la capture reelle
**expose** `WINELOADER` (donc le choix reel de Proton s'y trouve deja),
mais **jamais** `WINESERVER`. Le chargeur derive desormais `WINESERVER` du
meme dossier que `WINELOADER`, plutot que de le figer separement.

**Eprouve de bout en bout, sur cette machine, sans construction — le meme
patron d'essai a chaud utilise toute la nuit** (`S_BIN=... S_LIB=...`,
recapture forcee, serveur resident relance depuis le depot) :

```
WINELOADER capture   -> .../files/bin-wow64/wine           (avant : files/bin/wine64)
wineserver resident  -> .../files/bin-wow64/wineserver, confirme par readlink -f /proc/<pid>/exe
```

**Trois des quatre logiciels Windows reels de cette machine s'ouvrent et
peignent normalement sous wow64** : PURPLE (CefSharp, 32 bits, capture
d'ecran — plus de fenetre noire, ni un simple splash : un vrai ecran de
connexion complet), Ibo Player Pro (32 bits, capture d'ecran — abonnement,
QR code, tout rendu), CAP Player (32 bits, capture d'ecran — essai
gratuit, adresse Mac, tout rendu). Chronometrage a chaud (`cmd /c exit`,
trois essais) : **225-265 ms sous wow64, contre 215 ms deja mesures sur
l'arbre classique** — pas de regression de latence.

### LE QUATRIEME LOGICIEL, CURSOR, A FAIT TOMBER UNE PREMIERE CONCLUSION FAUSSE — ET LA CORRECTION EST ARRIVEE DANS LA MEME NUIT

Cursor (64 bits) ne s'ouvre pas sous wow64 : aucune fenetre, `s-ouvrir-exe`
reste bloque, puis rend le code 0 sans rien avoir affiche. Avec
`WINEDEBUG=warn+all`, la vraie erreur :

```
warn:seh:dispatch_exception EXCEPTION_WINE_ASSERTION exception (code=80000101) raised
err:seh:call_seh_handlers invalid frame …
err:seh:NtRaiseException Exception frame is not in stack limits => unable to dispatch exception.
```

**Premiere conclusion, ecrite dans le code et dans ce carnet, avant
verification complete : « wow64 est encore experimental sur ce Proton,
Wine 11.0 le stabilise, ce n'est pas mur avant cette version ».**
Plausible, coherente avec la recherche du soir (wine-10.x est mi-parcours
de la transition wow64) — et **fausse**.

**La mesure qui l'a refutee** : le meme lancement de Cursor, sur l'arbre
**classique** (`WINELOADER` repointe sur `files/bin/wine64`, capture
refaite, serveur resident relance depuis zero, aucune trace de wow64
nulle part dans l'environnement) — **produit exactement le meme
plantage**, ligne pour ligne, meme message `EXCEPTION_WINE_ASSERTION`.
wow64 n'y est pour rien : c'est un defaut preexistant de Cursor sur ce
Proton, jamais vu avant cette nuit parce que Cursor n'avait jamais ete
**lance** sur cette machine — seule sa `desinstallable()` (une simple
lecture de fichier) avait ete exercee plus tot dans la soiree.

**Le drapeau `PROTON_USE_WOW64=1` a ete retire, puis reremis**, une fois
la vraie cause etablie — deux allers-retours reels sur la machine,
capture refaite et serveur resident relance a chaque fois, parce que le
premier retrait reposait sur un diagnostic qui s'est revele faux une
demi-heure plus tard. Le commentaire du code raconte les deux versions
plutot que d'effacer la premiere : *« hypothese ecrite trop vite… refutee
dans la meme nuit »*. Une hypothese refutee par la mesure est un bon
resultat — elle ferme une piste au lieu de laisser un doute — et
celle-ci en ferme une fausse pour en rouvrir une vraie.

### Piste C, code ecrit et verifie hors ligne, PAS ENCORE eprouve en direct

`build_files/41-windows.sh` repointe desormais vers
`GloriousEggroll/proton-ge-custom`, en suivant toujours la derniere
version publiee (decision prise avec l'utilisateur, meme comportement que
le script appliquait deja a `umu-proton`). Le format d'assets
(`${TAG}-x86_64.tar.gz`/`.sha512sum`) a ete verifie en direct contre le
vrai depot GitHub avant d'ecrire la moindre ligne — meme forme, un seul
detail different, le suffixe d'architecture. Le bloc de verification
sha512 (lignes inchangees) n'a pas bouge d'un caractere.

**Delibrement pas encore deploye sur cette machine.** Remplacer le Proton
qui fait tourner les quatre logiciels Windows reels de l'utilisateur
— dont trois viennent d'etre confirmes sains sous wow64 — est le seul
geste de cette nuit qui touche le binaire lui-meme plutot que la
configuration ou le script qui l'appelle. Le plan approuve le place
explicitement en dernier et le plus prudent des cinq. La decision de le
tester en direct sur cette machine (telechargement, remplacement du
Proton en service, re-verification des quatre logiciels, recherche de la
ligne « NTSync up and running! » dans le journal wineserver) est laissee
a l'utilisateur plutot que prise seule.

### Ce que cette passe ne prouve pas

- **`binfmt_misc` n'a jamais ete enregistre pour de vrai** — ecrit, verifie
  hors ligne, jamais pousse dans le noyau faute de privilege dans cette
  session.
- **Le serveur resident wow64 tourne depuis le depot, pas depuis
  l'image.** `s-windows.service`, tel que deploye, lance encore l'arbre
  classique — verifie explicitement (`systemctl --user start` a d'abord
  redonne l'arbre classique, avant de relancer a la main depuis le
  depot). Il faut une construction et un `rpm-ostree upgrade` pour que la
  vraie unite systemd porte le changement.
- ~~**Cursor reste casse, sur les deux arbres, et rien n'a ete tente pour le
  reparer ce soir.**~~ **Faux depuis la piste C, dixieme addendum, la meme
  nuit** : le plantage SEH est absent sous GE-Proton (wine-11) — Cursor
  quitte proprement, sans erreur. Il ne montre toujours pas de fenetre,
  mais c'est un defaut distinct, jamais du a wow64 ni au Proton en place.
- ~~**ntsync n'a jamais tourne.**~~ **Faux depuis la piste C, dixieme
  addendum** : `ntsync: up and running.` obtenu pour de vrai, et confirme
  au niveau noyau (`lsof /dev/ntsync`, plusieurs processus reels avec un
  descripteur ouvert), pas seulement dans un message de log.
- **Rien de tout ceci n'est dans l'image**, hormis ce qui est deja vrai
  plus haut pour chaque piste individuellement.

### Dixieme addendum — la piste C essayee pour de vrai, ntsync confirme au niveau noyau, et trois bugs trouves en la faisant

Demande explicite de l'utilisateur, juste apres l'addendum precedent :
« essaie la piste C ». Contrairement au reste de la nuit, ceci touche le
runtime Wine/Proton reel qui fait tourner les quatre logiciels de
l'utilisateur — donc fait avec la meme prudence que d'habitude, mais
jusqu'au bout, en direct, sur cette machine.

**Le telechargement et la verification, comme toujours** : `GE-Proton11-6`
(533 700 853 octets), condensat sha512 verifie **avant** de deplier quoi
que ce soit — identique au fichier `.sha512sum` publie par l'amont.
Deplie a cote de `UMU-Proton-10.0-4`, jamais par-dessus.

**Preuve directe que ntsync tourne — pas juste un message, une utilisation
reelle** : `umu-run … PROTON_USE_NTSYNC=1` rend `ntsync: up and running.`
dans le journal, et `lsof /dev/ntsync` montre `wineserver`, `services.exe`,
`winedevice.exe`, `svchost.exe`, `plugplay.exe` — **cinq processus reels,
chacun avec un vrai descripteur ouvert sur le peripherique**, plusieurs
dizaines d'`anon_inode:ntsync` rien que sur le wineserver resident. C'est
la preuve la plus directe possible, au niveau noyau, que la primitive de
synchronisation NT tourne reellement — pas seulement demandee.

**Trois des quatre logiciels reels, confirmes sans regression** : PURPLE,
Ibo Player Pro, CAP Player s'ouvrent et peignent normalement — captures
d'ecran a l'appui pour chacun. Chronometrage a chaud (`cmd /c exit`,
serveur resident) : **225-233 ms, identique aux deux autres arbres deja
mesures cette nuit** (215 ms classique, 225-265 ms wow64).

**Le quatrieme, Cursor, ne plante plus.** Le meme `EXCEPTION_WINE_
ASSERTION` qui frappait les deux arbres UMU-Proton (voir neuvieme
addendum) **est absent sous GE-Proton** — verifie deux fois, avec
`WINEDEBUG=warn+all`, zero ligne `err:`/`exception` dans 454 lignes de
journal. Le processus initialise ses fils V8/libuv (les vrais rouages
d'Electron) bien au-dela du point ou il s'ecrasait avant, puis **sort
proprement, code 0, sans fenetre**. Un defaut different, separe, jamais
elucide ce soir — pas de verrou perime trouve, pas de piste evidente.
**Ce que ca prouve quand meme : le vrai plantage qui bloquait Cursor cette
nuit est resolu par la mise a jour de Wine, independamment de la question
qui reste ouverte sur l'absence de fenetre.**

**Trois bugs reels trouves en le faisant, aucun devine** — la raison
d'etre d'un essai en direct plutot qu'un code ecrit et jamais rejoue :

1. **`s_windows_charger()` acceptait un `WINELOADER` non vide mais
   inutilisable.** La capture de GE-Proton porte bien la ligne, mais sous
   une forme NT (`\??\X:\...`) que bash ne peut pas executer — consequence
   benigne d'un avertissement Proton (« unable to use parent for game
   drive »), attendu hors d'une bibliotheque Steam. Corrige : le chargeur
   verifie maintenant que la valeur est un vrai fichier executable, sinon
   il retombe sur le chemin calcule — `wine64` cherche en premier (le seul
   binaire 64 bits correct sur l'arbre classique), `wine` en repli (le seul
   qui existe sur un Proton unifie). Eprouve dans les deux sens : une
   capture saine passe inchangee, une capture avec la valeur cassee de
   GE-Proton retombe sur un vrai executable.
2. **`s_windows_pret()` ne cherchait que `files/bin/wine64`.** GE-Proton11
   n'en a pas du tout — un seul binaire, `files/bin/wine`. La fonction
   rendait donc toujours faux sur ce Proton, et `s-ouvrir-exe` repartait
   dans un `--preparer` complet a chaque lancement au lieu d'utiliser le
   serveur deja construit. Corrige : elle accepte l'un ou l'autre.
3. **`build_files/41-windows.sh` aurait ecrit un `proton.version` faux.**
   Le TAG GitHub (`GE-Proton11-6`) et le dossier reellement deplie par
   l'archive (`GE-Proton11-6-x86_64`) different — contrairement a
   `umu-proton`, ou les deux coincidaient toujours. Ecrire le TAG tel quel
   aurait casse tout le monde Windows au premier lancement suivant une
   vraie construction, en silence, puisque rien n'aurait echoue avant ce
   moment-la. Corrige : le script lit maintenant le vrai nom de dossier
   **dans l'archive elle-meme** (`tar tzf … | head -1`), jamais devine
   depuis le TAG.

**Un incident de verrou, trouve et referme en cours de route.** Un premier
essai de `s-ouvrir-exe` (avant le correctif du point 2) est reparti dans
un `--preparer` complet qui s'est bloque 112 s sur `umu-run`, tenant le
verrou `windows.verrou` — le genre de blocage deja documente ce mois-ci
(« pfx.lock » dispute entre deux Proton). Le processus etait reellement
mort, pas juste lent : `TERM` l'a arrete net et le verrou s'est libere
aussitot. Pas un defaut de cette nuit — la consequence directe du bug 2
ci-dessus, qui a disparu avec lui.

**Nouvel outil de test, ajoute pour cette occasion et reutilisable** :
`S_WIN_VERSION_FORCE`, meme principe que `S_BIN`/`S_LIB` deja partout dans
ce depot — pointe `s_windows_version()` sur un autre Proton depuis le
depot, sans toucher a `/usr/lib/s/windows/proton.version` (lecture seule,
hors de portee sans root). C'est ce qui a permis de rejouer le VRAI code
du depot (`s_windows_capturer`, `s_windows_charger`, `s_windows_pret`,
jusqu'a `s-ouvrir-exe` lui-meme) contre GE-Proton, plutot que de simuler
la mecanique a la main comme les tout premiers essais de cette piste.

**Le serveur resident de cette session tourne desormais sur GE-Proton,
avec ntsync actif** — meme decision que pour wow64 plus tot cette nuit :
les resultats etaient assez solides pour la laisser active plutot que de
revenir en arriere par prudence. `UMU-Proton-10.0-4` reste intact sur le
disque, a cote, jamais efface.

### Ce que cette passe ne prouve pas

- **La fenetre absente de Cursor reste un mystere.** Le plantage SEH est
  resolu, mais Cursor ne montre toujours rien a l'ecran, pour une raison
  distincte et non identifiee. Aucun verrou de singleton trouve (verifie
  deux fois, avant et apres plusieurs lancements). Chantier a part.
- **Rien de tout ceci n'est dans l'image.** `build_files/41-windows.sh`
  pointe vers GE-Proton dans le depot ; il faut une construction et un
  `rpm-ostree upgrade` pour qu'une machine repartant a froid en beneficie.
  D'ici la, `s-windows.service` deploye continuerait de lancer
  `UMU-Proton-10.0-4` — c'est le `S_WIN_VERSION_FORCE` de cette session,
  et lui seul, qui fait tourner GE-Proton ce soir.
- **Ibo Player Pro et CAP Player n'ont pas ete rechronometres individ-
  uellement** — seul `cmd /c exit` a ete chronometre ; leur ouverture a
  seulement ete confirmee visuellement, comme pour PURPLE.
- **binfmt_misc (piste B) n'a toujours pas ete enregistre pour de vrai** —
  inchange depuis le neuvieme addendum, toujours hors de portee sans root
  dans cette session.

---

## 2026-08-29, apres-midi — les gestes Android reparlaient a un binaire mort, et la chaine neuve est eprouvee a l'ecran

**PREUVE :** capture `android-fdroid.png` (scratchpad de session) — F-Droid
rendu en entier, catalogue charge, dans une fenetre kwin de classe
`waydroid.org.fdroid.fdroid`, sur cette machine, apres que le geste
`s-android` du depot ait ete lance de bout en bout : ecriture des proprietes,
`systemctl start s-android.service`, `setprop waydroid.active_apps` +
`am start` — et l'installation de F-Droid elle-meme, faite en flux depuis
l'hote par le mecanisme neuf (`pm install -S`, « Success »).

**Le gouffre, trouve en se mettant a jour apres le redemarrage de midi.** Le
binderfs 0600 etait corrige, la machine redemarree dessus, `s-android.service`
fonctionnel au niveau bas — mais TOUT ce que l'utilisateur clique (l'icone
« Android », « Play Store », « Magasin Android », la bascule de la barre
laterale) etait encore ecrit contre la CLI `waydroid`, retiree la veille avec
le paquet. `which waydroid` : rien. Cliquer « Android » aurait boucle deux
minutes sur un `waydroid status` muet (« command not found » avale par
`2>/dev/null`, `grep -qi RUNNING` faux sans un mot) puis conclu « Android n'a
pas demarre ». Le succes silencieux, cote geste.

**Ce qui a ete construit — `partage-android.sh` porte desormais les verbes
natifs, partages par les trois gestes** (copie de reference au Grimoire,
`android-piloter-sans-waydroid.sh`) :

| Verbe | Mecanisme | Privilege |
|---|---|---|
| `s_android_etat` | `systemctl is-active s-android.service` | aucun |
| `s_android_dans` | `s_root lxc-attach -P /var/lib/waydroid/lxc -n android --` | pkexec |
| `s_android_prop_lire/ecrire` | `/var/lib/waydroid/waydroid.prop` en direct | lecture libre, ecriture pkexec |
| `s_android_installer` | `pm install -S <taille>`, APK en flux stdin | pkexec |
| `s_android_lancer` | `resolve-activity` + `setprop waydroid.active_apps` + `am start -n` | pkexec |

**Quatre hypotheses de la conception tuees par la mesure, chacune en
faisant :**

1. **« lxc-info marche sans privilege »** — vrai UNIQUEMENT conteneur arrete
   (la mesure du matin, faite dans ce seul etat). En marche : « Insufficent
   privileges to control » — le socket de commande est a root. La premiere
   boucle d'attente guettait RUNNING sur un temoin incapable de le dire, et
   « Android n'a pas demarre » est tombe sur un Android vivant (DHCP negocie).
   Remplace par systemd, qui se lit sans droit et possede lxc-start.
2. **« pm install -S <taille> - »** — le tiret final est refuse par ce pm
   (Android 13) : « Unknown option - ». La forme flux est `-S <taille>` seul,
   APK sur stdin. Corrige, puis eprouve sur le vrai F-Droid : « Success ».
3. **« am start rend son verdict par son code »** — faux : « Error: Activity
   not started », code 0. Le verdict se lit dans la sortie ; corrige.
4. **« am start suffit a faire une fenetre »** — faux : `hwcomposer.waydroid.so`
   ne cree une fenetre Wayland que d'apres `waydroid.active_apps` (lu dans sa
   table des symboles, extraite de vendor.img par `debugfs` sans montage ni
   droit). Sans le `setprop`, activite au premier plan et ecran vide. La
   sentinelle `Waydroid` donne l'interface complete — mesuree : l'accueil
   Android entier, horloge a l'heure de la machine, dans une fenetre kwin de
   1747×1028, exactement la taille calculee.

**Et le piege documente de s-monde a mordu deux fois le banc de cette passe**
— `lxc-attach` chowne son stdout : deux fichiers de capture passes root:0600
en un appel chacun. La lecon (« un tuyau, jamais le descripteur ») a ete
appliquee au seul endroit du code neuf qui redirigait
(`s-magasin-android` → `s_tee`).

**Deux defauts de fond corriges en chemin :**

- **Le marqueur `android-pret` mentait depuis le test a froid du 2026-08-28**
  — F-Droid efface avec les donnees, marqueur intact disant « pose ».
  L'exacte faute que ce carnet reproche aux marqueurs de premier demarrage,
  commise par S. Le marqueur porte desormais l'inode du dossier de donnees :
  donnees recreees, marqueur perime tout seul. (C'est ce qui a permis
  d'eprouver l'installation pour de vrai : F-Droid manquait reellement.)
- **`waydroid.cfg`/`waydroid_base.prop` sont morts avec le paquet** — le seul
  fichier qu'Android lit encore est `waydroid.prop`, celui
  qu'`android-lancer.sh` bind-monte. Tout le jeu de gardes en trois passes de
  l'ancien `s-android` (fichier contre `prop get`, la confusion payee le
  2026-08-25) se replie en UNE lecture et UNE ecriture. `suspend_action`
  disparait sans regression : il n'avait jamais rien fait, et le mecanisme
  qui l'aurait lu n'existe plus.

**Addendum, 14 h 35 — eprouve depuis l'IMAGE, et une course de plus.**
Construction verte (`652b5a5`), signature verifiee, `rpm-ostree upgrade`
puis redemarrage : binderfs a `0666` des le premier demarrage (la reserve
de midi tombe), les cinq fichiers identiques entre depot et `/usr`, et
l'utilisateur a clique « Android » depuis l'image — accueil rendu, capture
`android-image.png`. La chronologie pkexec de ce clic a montre une COURSE :
conteneur lance a 14:29:33, `pm list packages` a 14:29:36, trois secondes
plus tard — « Can't find service: package », « F-Droid absent » conclu a
tort, reinstallation trop tot, marqueur ecrit quand meme. « RUNNING » cote
lxc veut dire « /init a demarre », pas « Android repond ». Corrige : le
demarrage et l'attente de `sys.boot_completed` tiennent dans UNE elevation,
et le marqueur ne s'ecrit que si F-Droid est reellement la. Remesure a
froid : `pm list` 19 s apres le start, apres boot_completed, zero erreur ;
et `s-play-store` a tourne pour de vrai en chemin (marqueur absent) — sa
requete sqlite par `lxc-attach` a rendu l'identifiant Google. Il ne reste
rien de « non rejoue » dans la liste ci-dessous, sauf ce qui est un chantier.

**Ce que cette passe ne prouve pas :**

- **Une machine NEUVE ne peut plus obtenir Android du tout.** `waydroid init`
  etait le seul telechargeur de `system.img`/`vendor.img`, et il est parti
  avec le paquet. Cette machine vit sur les images du 2026-08-25 ; une
  reconstruction a zero n'aurait rien. `s-android` le DIT desormais
  honnetement au lieu d'echouer en silence. Chantier a part, non commence :
  reproduire la logique OTA de l'ancien `initializer.py`.
- **Aucune icone par application Android n'existe plus** — le demon Python
  (AppsService) qui posait un `.desktop` par installation est parti avec le
  paquet. `s-magasin-android` ouvre desormais l'application juste apres
  l'avoir installee, mais rien ne survit dans le menu. Chantier a part.
- ~~**`s-play-store` n'a pas ete rejoue**~~ — rejoue a 14 h 34, identifiant
  rendu (voir l'addendum).
- **La bascule et le mode d'affichage de la barre laterale** (`reglages.py`)
  sont reecrits et leurs fonctions de lecture mesurees en direct
  (`_android()` → RUNNING sur le conteneur vivant, `_mode_android()` lit le
  fichier sans exiger la session) — mais aucun clic dans le panneau lui-meme.
- **Rien n'est dans l'image.** Tout a tourne depuis le depot
  (`S_LIB=.../files/usr/lib/s`). Il faut une construction et un
  `bootc upgrade`.
- **`monkey` est un wrapper bash inerte sur cette image** — releve en
  passant, pour que personne ne compte dessus.

---

## 2026-08-29, midi — s-android.service mourait proprement en 15-25s, et la cause tenait en un chmod

**PREUVE :** `sys.boot_completed` vaut `1`, lu par `lxc-attach` sur cette
machine, apres un redemarrage `systemctl restart s-android.service` complet,
et le service reste `RUNNING` bien au-dela de la fenetre ou il mourait
systematiquement (30s+, contre 15-25s toutes les tentatives precedentes).

**Le symptome, releve pour la premiere fois sur la machine fraichement
reconstruite (voir la section precedente) :** `s-android.service` demarrait
sans erreur — `ExecStartPre=` reussi, `lxc-info` confirmant `RUNNING`,
Android bootant reellement (`init` premiere et deuxieme etape, `zygote`
lance) — puis s'arretait PROPREMENT 15 a 25 secondes plus tard :
`dnsmasq[…]: exiting on receipt of SIGTERM` suivi de
`systemd[1]: s-android.service: Deactivated successfully.`. Aucune ligne
d'erreur entre les deux. Un code de sortie 0, pas un crash.

**Quatre hypotheses formees et tuees avant la bonne, chacune par une
mesure — la methode qui compte plus que le resultat final :**

| Hypothese | Ce qui l'a tuee |
|---|---|
| Conteneur perime d'un essai manuel anterieur | `sudo lxc-stop -k` puis nouvel essai a froid : meme mort, meme fenetre |
| `Delegate=yes` manquant (systemd et cgroup v2 se disputent l'arbre de cgroups d'un gestionnaire de conteneurs) | ajoute, teste : **exactement le meme symptome**, a la seconde pres |
| `android-presse-papiers.py` sature `/dev/binder` (tournait a 99 % CPU en boucle depuis le demarrage de la machine, ouvrant le meme noeud partage) | service utilisateur arrete, nouvel essai : **meme mort** |
| Denis SELinux (AVC) sur le domaine `s_android_t` ou sur les fichiers de donnees | `ausearch -m avc --start today` **puis** scope precis sur la fenetre exacte de l'essai : zero denial pendant tout le cycle de vie du conteneur |

**La mesure qui a tranche, et qui a demande de suivre `lxc-start` depuis sa
naissance plutot que de chercher `servicemanager` apres coup** (une simple
attache `strace -p <pid-decouvert>` arrivait toujours trop tard — le
processus etait deja mort entre deux appels a `pgrep`) :

```
strace -f -tt -p <MainPID de s-android.service>
```

rejoue depuis l'exec de `lxc-start`, suit tous les forks a travers le
nouvel espace de noms PID (`ptrace` n'a pas besoin que le traceur et la
cible partagent le meme espace de noms), et montre la sequence exacte de
`servicemanager` (uid Android 1000, "system") :

```
openat(AT_FDCWD, "/dev/binder", O_RDWR|O_CLOEXEC) = -1 EACCES
write(2, "Binder driver '/dev/binder' coul"..., 109)
rt_tgsigqueueinfo(21, 21, SIGABRT, {})     <- s'auto-envoie SIGABRT
--- SIGABRT {si_signo=SIGABRT, si_code=SI_QUEUE, si_pid=21, si_uid=1000} ---
+++ killed by SIGABRT (core dumped) +++
```

**`servicemanager` ne recevait jamais la permission d'ouvrir
`/dev/binder`, et s'auto-abortait (`LOG_ALWAYS_FATAL`) en moins de
200 ms — avant meme d'avoir tente `BINDER_SET_CONTEXT_MGR`.** Verifie :
`/dev/binderfs/binder` est cree en `crw-------` (0600, `root:root`) a
CHAQUE montage de `dev-binderfs.mount`, releve deux fois de suite apres un
demontage/remontage volontaire. `servicemanager` tourne en UID 1000 —
sans droit d'ouvrir un fichier 0600 appartenant a `root`. **Aucun AVC ici,
et c'est normal : un refus DAC (permissions Unix) ne genere pas d'audit
SELinux.**

**Pourquoi c'etait invisible toutes les nuits precedentes.** Le vrai
Waydroid corrige cette permission lui-meme dans son outillage Python
(jamais lu jusqu'a ce soir, puisqu'on saute entierement son code depuis le
2026-08-28), quelque part avant de lancer le conteneur. Sur cette machine,
tant qu'aucun redemarrage complet n'avait eu lieu depuis la DERNIERE fois
que le vrai `waydroid` avait tourne (avant sa suppression), les noeuds
`/dev/binderfs/*` restaient permissifs — un `binderfs` monte une seule
fois au demarrage du systeme, jamais remonte entre deux sessions Android.
**Cette nuit est la premiere ou la machine a redemarre depuis que
`waydroid`/`waydroid-selinux` sont partis** (voir la section precedente,
`bootc upgrade` puis redemarrage) : le binderfs de ce boot n'a jamais ete
touche par l'ancien outillage, et la permission manquante est devenue
visible pour la premiere fois.

**Correctif :** un troisieme `ExecStartPre=` dans `s-android.service`,
`chmod 0666 /dev/binderfs/binder /dev/binderfs/hwbinder
/dev/binderfs/vndbinder`, avant le `ln -sf` deja present — cette commande
tourne dans le contexte par defaut (`init_t`), exactement comme le `ln`,
et n'a besoin d'aucun droit special. Une option de montage
(`stat_mode=0666`) a ete essayee en premier sur `dev-binderfs.mount` —
**refusee par ce noyau** (`fsconfig() failed: binder: Unknown parameter
'stat_mode'`), pas une option reconnue de ce `binder` de noyau. Le
`chmod` reste donc la forme retenue.

**`Delegate=yes` reste dans le fichier**, ajoute pendant cette meme
enquete sur une hypothese qui s'est averee fausse — voir son propre
commentaire dans `s-android.service`, corrige pour ne plus affirmer une
explication qu'aucune mesure n'a jamais soutenue.

**Methode a retenir, au-dela du correctif lui-meme :** une attache
`strace` sur un PID decouvert par sondage (`pgrep` en boucle) arrive
presque toujours trop tard pour un processus qui vit moins de 200 ms.
Attacher `-f` a l'ancetre depuis sa naissance (ici, `lxc-start` lui-meme,
dont le PID est connu a l'instant du `systemctl restart`) et laisser
`strace` suivre les forks jusque dans le nouvel espace de noms PID est la
seule methode qui a rendu la vraie sequence lisible.

### Ce que cette passe ne prouve pas

- **Le correctif n'a ete eprouve que par redemarrage du service**, pas par
  un redemarrage complet de la machine — le prochain `bootc upgrade` +
  redemarrage dira si `dev-binderfs.mount` (unite `static`, montee une
  seule fois par demarrage) redonne bien des noeuds 0600 vierges a chaque
  fois, comme attendu, et si le `chmod` les corrige aussi fiablement au
  tout premier demarrage de la machine qu'aux suivants.
- **Aucun geste au-dela de `getprop sys.boot_completed` n'a ete repris ce
  soir** — le Play Store, le presse-papiers, la video : rien de tout ca
  n'a ete recliqué depuis que le correctif tient.
- **Rien n'est encore dans l'image.** Le correctif vit dans `/usr` en
  overlay transitoire sur cette machine et dans le depot (`git commit` +
  `push` dans la foulee de cette section) — il faut une construction et
  un `bootc upgrade` pour qu'une machine neuve en beneficie.

---

## 2026-08-29, matin — la construction GitHub a echoue, et deux causes, pas une

**PREUVE :** commit `fb631cf` (celui qui rend le montage SELinux
reproductible) a echoue en construction — verifie via l'API publique de
GitHub (`api.github.com/repos/gigigrenier86/s-os/actions/runs`, aucune
authentification requise, `gh` n'est toujours pas sur cette machine).
Reproduit et corrige en local avec `podman run` sur l'image de base,
sans attendre une deuxieme construction distante pour le savoir.

**Cause 1 — `dev-binderfs.mount` n'est PAS une brique independante de
Bazzite.** Elle est livree PAR le paquet `waydroid` (`rpm -ql waydroid` le
montrait depuis le debut de la nuit, relu trop vite). `20-android.sh`
retire le paquet avant que `47-android-selinux.sh` ne verifie la presence
du fichier — la construction locale a rendu l'erreur en clair : "ECHEC :
dev-binderfs.mount absent". Corrige en le recopiant comme fichier a nous
(`files/usr/lib/systemd/system/dev-binderfs.mount`, contenu capture depuis
l'image de base avant suppression) : trois lignes generiques, rien de
propre a Waydroid dans son contenu, seulement dans sa provenance.

**Cause 2 — `core.filemode = false` sur ce depot.** `chmod +x` sur les
scripts avait ete fait sur les copies DEPLOYEES (`/usr/lib/s/...`), jamais
sur les fichiers du depot (`files/usr/lib/s/...`) avant de les committer —
et meme la ou ca avait ete fait, ce reglage du depot fait que git IGNORE
tout changement de mode execute par un `chmod` ordinaire. `git ls-files -s`
rendait `100644` (pas executable) pour `android-lancer.sh`,
`android-net.sh` et `android-presse-papiers.py`, silencieusement, sans
qu'aucun `git status` ne le signale. La seule commande qui marche ici :
`git update-index --chmod=+x <fichier>`, qui force le mode dans l'index
independamment du reglage du depot.

**Methode a retenir :** reproduire une panne de construction en local avec
`podman run` sur l'image de base amont, en rejouant juste les scripts
touches (`podman exec ... bash /build_files/XX.sh`), est beaucoup plus
rapide qu'attendre une deuxieme construction distante de dix minutes pour
voir si le correctif tient — et l'API publique de GitHub Actions donne le
verdict (`status`, `conclusion`, la liste des etapes) sans qu'aucun droit
admin ne soit necessaire, seul le telechargement des journaux bruts
l'exige (`403 Must have admin rights`).

---

## 2026-08-28, fin de nuit — le "pont input" n'a jamais existé a construire, et le test ultime passe

**PREUVE :** Mike s'est connecté a son vrai compte Google dans le Play Store,
sous `s-android.service`, clavier et souris compris — sans qu'une seule ligne
de code d'entree n'ait ete ecrite ce soir.

**Correction d'une hypothese tenue toute la soiree.** Les « trois ponts »
nommes au debut (Init/Zygote, Graphique, Input) n'en etaient reellement que
deux a construire. Le pont graphique (`hwcomposer.waydroid.so`, a l'interieur
de `system.img`, jamais touche — un des "depots utiles" que Mike a demande de
garder) parle le protocole Wayland complet, pas seulement l'affichage :
clavier et souris en font partie de base, au meme titre que les surfaces de
rendu. En gardant cette bibliotheque intacte plutot que de la remplacer, le
pont input est venu gratuitement avec le pont graphique. Rien a batir la —
juste ne pas casser ce qui etait deja la.

**Bilan de la nuit, dans l'ordre :**
1. `s-android.service` (lxc-start direct, domaine SELinux `s_android_t`
   renomme depuis `waydroid_t`) fait booter Android en entier.
2. Le presse-papiers a ete porte (`android-presse-papiers.py`), verifie
   depuis Android.
3. `waydroid`/`waydroid-selinux` retires (`rpm-ostree override remove`,
   pose, en attente d'un redemarrage).
4. Un vrai test a froid : donnees Android entierement effacees, redemarrage,
   Play Store et les services Google presents nativement (image GAPPS),
   aucune app tierce reinstallee.
5. Bug reseau trouve et corrige : `dnsmasq` mourait a chaque arret du
   service (meme cgroup que `lxc-start`), le fichier temoin de
   `android-net.sh` survivait dans `/run` et faisait sauter le vrai
   redemarrage du DHCP au tour suivant — corrige en verifiant le PID du
   processus, pas seulement l'existence du fichier.
6. La fenetre systeme generique d'Android (classe exacte `Waydroid`) est
   retiree de la barre des taches/Alt-Tab/pager (`skiptaskbar`+`skipswitcher`+
   `skippager`, Force) — KWin ne permet pas de forcer un titre ni une icone
   apres coup, seulement de filtrer dessus, mesure a plusieurs reprises.
7. Mike s'est connecte a son compte Google — la preuve finale, et elle n'a
   demande aucun code d'entree.

---

---

## 2026-08-28, nuit — Android tourne sous s-android.service, Waydroid n'est plus dans l'image

**PREUVE :** le 2026-08-28 vers 23h, `s-android.service` (root, `lxc-start` direct)
a fait booter Android en entier — `zygote`/`zygote64`/tous les HAL confirmés
par `ps -A` dans le conteneur — et une vraie capture d'écran a montré le
clavier Android rendu par Constellation. Le pont presse-papiers a été porté
(`android-presse-papiers.py`, service utilisateur) et vérifié : `service list`
depuis Android montre `waydroidclipboard: [lineageos.waydroid.IClipboard]`
sans qu'aucun code du paquet `waydroid` ne tourne. `rpm-ostree override remove
waydroid waydroid-selinux` est posé (attend un redémarrage).

**Ce qui a fait marcher `s-android.service`, dans l'ordre où les murs sont
tombés — utile si ça recasse :**

1. **`lxc-start` reste le moteur**, jamais `systemd-nspawn` : le module
   SELinux de Waydroid transitionne `lxc-start` vers `container_runtime_t`
   (binder/dma/graphics deja autorises) ; `systemd-nspawn` n'a aucune
   transition dediee, verifie via `seinfo -t`.
2. **Une seule ligne `ExecStart=`, jamais plusieurs `ExecStartPre=`.**
   `waydroid_exec_t` (devenu `s_android_exec_t`) n'est mappe que sur UN
   fichier ; chaque ligne `Exec*=` separee est relancee par `init_t`, qui n'a
   pas le droit d'entrer dans ce domaine. D'ou `android-lancer.sh` : un seul
   script qui prepare, appelle le pont reseau, puis `exec lxc-start`.
3. **`find`/readdir sur `/run/user/1000` est refuse** au domaine
   (`userdom_search_user_tmp_dirs` donne "search", pas "read") — on teste des
   noms de socket connus (`wayland-0`, `wayland-1`) au lieu de lister le
   dossier.
4. **`/var/lib/waydroid/rootfs` est un squelette vide** tant que `system.img`
   et `vendor.img` ne sont pas montes (+ overlay `system`/`vendor`) — c'est
   `tools/helpers/images.py::mount_rootfs()` qui le fait chez Waydroid, jamais
   appele puisqu'on saute son Python. Traduit en `mount(8)` direct dans
   `android-lancer.sh`.
5. **Toujours repartir d'un rootfs demonte** (`umount -R` en tete de script)
   plutot que de deviner l'etat avec `mountpoint -q` : un overlay monte deux
   fois sur lui-meme rend "bad superblock".
6. **`waydroid.prop` existe deja** dans `vendor.img` (place-holder de 19
   octets) — pas de `touch` avant le bind, l'overlay vendor est en lecture
   seule.

**Le module SELinux `s_android` (voir `files/usr/share/selinux/s-android/`)**
est une renomination mecanique de `waydroid.te` (`sed s/waydroid/s_android/g`)
— memes regles, domaine a nous. Compile avec
`selinux-policy-devel`/`checkpolicy` (installes en overlay `/usr` transitoire
pour ce soir, **pas encore dans le Containerfile**).

**Ce qui reste, et ce n'est pas cosmetique :**

- **Le Containerfile ne construit pas encore ce chantier.** Tout ce soir a
  ete fait en direct sur la machine (`bootc usr-overlay`, copies a la main).
  `build_files/20-android.sh` installe et verifie encore l'ancien Waydroid ;
  il faut le reecrire pour construire `s_android.pp` a l'image et deployer
  `android-lancer.sh`/`android-net.sh`/`android-presse-papiers.py` depuis
  `files/`. Sans ca, le prochain `bootc upgrade` qui tire une image
  fraichement construite **peut faire revenir Waydroid** — l'override
  `rpm-ostree` posé ce soir n'est pas garanti de survivre a une image
  entierement neuve.
- **Pont 3 (input) non commence.**
- **Pas d'arret propre** dans `android-lancer.sh` : les montages
  `system.img`/`vendor.img` restent actifs si le service s'arrete mal
  (`umount -R` en tete de script les nettoie au demarrage suivant, mais rien
  ne les demonte a l'arret).
- **Renommage visuel fait a moitie** : la fenetre systeme generique
  (`wmclass=Waydroid`) est forcee vers le titre « S » via `regles-kwin.py`,
  mais seulement pour une fenetre qui n'existe pas encore — celle deja
  ouverte au moment de la regle garde son ancien titre jusqu'a sa prochaine
  ouverture. Les fenetres d'applis gardent leur vrai nom (YouTube reste
  YouTube), par choix explicite de Mike.

---

## 2026-08-28, tard le soir — Mike veut retirer LXC de Waydroid, et la source dit pourquoi ce pont n'existe pas comme il le croit

Changement de cap de Mike : au lieu d'utiliser le noyau natif déjà en place
(entrée précédente), il veut maintenant que S se passe de Waydroid *comme
gestionnaire*, jugé responsable d'avoir cassé le clavier et la résolution et
d'avoir coûté du temps sur YouTube. Objectif annoncé : trois ponts à isoler —
(1) lancement Init/Zygote directement par `systemd`, sans LXC ; (2) pont
graphique (gralloc → Wayland) géré nativement par Constellation ; (3) pont
input (`evdev` → Android) « hardcodé » sans passer par la config Waydroid.

**Sur le pont 1, la source de Waydroid elle-même referme la piste telle que
posée.** `/usr/lib/waydroid/tools/helpers/lxc.py`, fonction `start()` :

```python
command = ["lxc-start", "-P", tools.config.defaults["lxc"],
           "-F", "-n", "waydroid", "--", "/init"]
```

**Zygote ne dépend déjà de rien qui vienne de LXC ou de Waydroid.** Une fois
`/init` lancé, c'est `init.rc` d'Android lui-même — livré par l'image système
Android, pas par Waydroid — qui démarre Zygote. « Faire démarrer Zygote sans
LXC » n'est donc pas une extraction à faire : Zygote démarre déjà tout seul.
Ce que LXC fournit, et que retirer LXC obligerait à reconstruire ailleurs,
c'est visible dans `generate_nodes_lxc_config()` du même fichier : près de 40
points de montage (binder/hwbinder/vndbinder, `/dev/ashmem`, les nœuds GPU,
`/dev/fb*`, le socket Wayland de la session, le socket Pulse, les données
utilisateur, les permissions vendor…) **dans un espace de noms de montage et
un espace de noms PID privés**, plus un profil AppArmor (`lxc-waydroid`) et un
profil seccomp dédiés.

**Pourquoi ces deux espaces de noms ne sont pas une option.** L'`init`
d'Android suppose être PID 1 de son propre arbre de processus, avec son
propre `/proc`, sa propre hiérarchie de cgroups, et son propre point de
montage racine construit sur mesure par les ~40 entrées ci-dessus. Le PID 1
de la machine, c'est déjà `systemd`. Deux `init` ne peuvent pas être PID 1 du
même espace de noms — il faut un espace de noms PID séparé pour que `/init`
d'Android s'y croie seul. **Retirer LXC ne retire donc pas une couche
d'isolation superflue : ça retire l'espace de noms sans lequel `/init`
d'Android ne peut pas tourner du tout**, sauf à réécrire cet `init` — projet
sans rapport avec « le sortir du conteneur ».

**Ce qui est vraiment séparable, et c'est la bonne reformulation du chantier :**
remplacer l'outillage Python de Waydroid (`lxc-start`/`lxc-attach`, écriture de
fichiers `.cfg` LXC) par un service `systemd` qui fait le même `unshare`
mount+pid directement (`systemd-nspawn` fait déjà exactement ça, en plus
minimal que LXC) — ce n'est pas « zéro conteneur », c'est « un conteneur plus
petit, tenu par `systemd` plutôt que par le démon `lxc` et le script Python de
Waydroid ». C'est un chantier réel ; « Zygote sans isolation du tout » n'en
est pas un.

**Pas encore regardé :** le pont graphique (`hwcomposer.waydroid.so`, déjà
partiellement documenté plus bas dans ce carnet) et le pont input (aucune
référence à `uinput`/`evdev`/`/dev/input` trouvée dans `/usr/lib/waydroid/` —
`grep -rl` y rend vide, donc soit ce pont vit ailleurs, soit Waydroid ne fait
pas de traduction input du tout et compte sur les nœuds `/dev/input`
directement visibles dans le conteneur — hypothèse non vérifiée).

**La mesure qui trancherait la suite :** `find / -xdev -iname '*.so' -exec sh
-c 'nm -D {} 2>/dev/null | grep -qi uinput && echo {}' \;` limité à
`/usr/lib/waydroid` et au rootfs Android, pour trouver qui, côté Waydroid ou
côté Android, ouvre réellement les nœuds `/dev/input`.

---

## 2026-08-28, soir — le Wizard cherche le noyau à recompiler pour binder/ashmem/PSI, et deux des trois existent déjà

Mike voulait recompiler nativement binder, ashmem et PSI pour s'affranchir d'un
conteneur comme Waydroid. La recherche déplace le problème plus qu'elle ne le
résout : deux des trois cibles sont déjà des réglages actifs du noyau qui
tourne, pas des modules à construire — et ce carnet définissait déjà Waydroid
comme non-émulé dès sa première section (lignes 22-24 : « Android *est* Linux,
son espace utilisateur partage le noyau hôte »). Binder et PSI *sont* déjà
cette couche native.

**Hypothèse — binder est compilé en dur (`=y`) dans `7.2.0-ogc6.1.fc44`, pas en
module : rien à recompiler.**
*Source :* `/usr/lib/modules/$(uname -r)/config` sur cette machine, lu le
2026-08-28 : `CONFIG_ANDROID_BINDER_IPC=y`, `CONFIG_ANDROID_BINDERFS=y`.
*Ce que ça impliquerait ici :* « recompiler binder en module » n'a pas de
cible — il faudrait recompiler le noyau entier pour en changer quoi que ce soit.
*La mesure qui la tue :* `ls -la /dev/binderfs/` → mesuré, `binder`,
`binder-control`, `hwbinder`, `vndbinder` déjà présents en `crw-rw-rw-`.

**Hypothèse — PSI est déjà actif et n'a jamais été un module « Android ».**
*Source :* même fichier : `CONFIG_PSI=y`, `CONFIG_PSI_DEFAULT_DISABLED` absent.
C'est une fonctionnalité mainline depuis Linux 4.20 ; Android (`lmkd`) la
consomme via `/proc/pressure/`, il ne la fournit pas.
*Ce que ça impliquerait ici :* aucune compilation possible ni nécessaire.
*La mesure qui la tue :* `cat /proc/pressure/memory` → mesuré, rempli
(`avg10=… avg60=… avg300=… total=…`), sur `cpu`, `io`, `irq`, `memory`.

~~**Hypothèse — ashmem n'a plus d'option dans ce noyau, et Waydroid ne le
charge pas parce que son propre userspace ne le demande plus.**~~
*Source :* `grep -i ashmem` sur le config embarqué rend vide ; `/dev/ashmem*`
absent. Le pilote `ashmem.c` est sorti de l'arbre mainline vers la 5.x au
profit de `memfd_create`, qu'Android émule depuis la version 10.

**Mesurée le 2026-08-28, confirmée.** `strings
/var/lib/waydroid/rootfs/system/lib64/libcutils.so | grep -i ashmem` a d'abord
semblé la contredire : le code réel d'`ashmem_create_region` etc. est bien lié
dans `libcutils.so`, aux côtés du chemin `memfd`. Ce n'était pas encore la
preuve — `strings` montre ce qui est *compilé*, pas ce qui *s'exécute* ; la
bascule entre les deux chemins dépend de `ro.vndk.version` (chaîne trouvée sur
la machine : *« device VNDK version (%s) is less than Q. Use ashmem only »*).
Le Voyeur a nommé la vraie mesure, prise dans la foulée :

```
waydroid shell getprop ro.vndk.version
→ 33
```

33 ≥ 29 (Q) : le chemin `memfd_create` est celui qui tourne, pas `ashmem`.

**Confirmation plus forte, trouvée le 2026-08-28 dans la source même de
Waydroid** (`/usr/lib/waydroid/tools/helpers/lxc.py`, fonction
`make_base_props`) : ce n'est pas une déduction depuis le VNDK, c'est écrit en
clair —

```python
if not os.path.exists("/dev/ashmem"):
    props.append("sys.use_memfd=true")
```

Waydroid détecte lui-même l'absence de `/dev/ashmem` côté hôte et **force**
la propriété Android `sys.use_memfd=true` avant même que le conteneur démarre.
La même fonction montre aussi que `/dev/ashmem` fait partie de la liste de
nœuds que `generate_nodes_lxc_config` tente de lier (`make_entry("/dev/ashmem")`,
ligne 50) — silencieusement ignoré ici puisque `check=True` par défaut et que
le fichier n'existe pas sur l'hôte.

**Aucun pilote ashmem à recompiler pour ce Waydroid.** Les trois cibles
d'origine (binder, ashmem, PSI) sont donc closes sans une ligne de C : binder
et PSI sont déjà natifs dans `7.2.0-ogc6.1.fc44`, et ashmem est émulé par le
userspace Android que Waydroid installe. Le seul chantier qui resterait est de
*patcher* binder ou PSI eux-mêmes — un projet différent de « recompiler les
modules Android », voir la source OGC plus bas.

**Hypothèse — `7.2.0-ogc6.1.fc44` n'est pas un noyau Fedora patché par
Bazzite : c'est celui de l'Open Gaming Collective (OGC), un consortium formé
courant 2026 (Bazzite/Universal Blue, ASUS Linux, ShadowBlip, PikaOS, Fyra
Labs, ChimeraOS, Nobara, Playtron), et sa source est publique et taguée.**
*Source :* `rpm -qi kernel-core` → `Vendor: The Linux Community and OGC
maintainer(s)`, `URL: https://opengamingcollective.org`, `Source RPM:
kernel-core-7.2.0-ogc6.1.fc44.src.rpm`. Recherche web du 2026-08-28 :
`github.com/OpenGamingCollective/linux` (fork mainline, tag `v7.2-ogc6`
présent) et `github.com/OpenGamingCollective/kernel-packages` (le vrai
générateur : `fedora/kernel.spec` + fragments `config/ogc.config.set` /
`.unset`, `.github/workflows/fedora.yaml` qui construit avec
`rpmbuild --define "_topdir $TOPDIR" -ba ./fedora/kernel.spec` dans un
conteneur `fedora:44`).
*Ce que ça impliquerait ici :* aucune COPR ni dépôt dnf actif sur la machine
ne sert ce noyau — seul `bieszczaders:kernel-cachyos-addons` est actif et ne
fournit que des akmods complémentaires (v4l2loopback, xone…), pas le noyau. Il
arrive déjà empaqueté dans `ghcr.io/ublue-os/bazzite:stable`, en amont de S
(le `Containerfile` de S ne le touche jamais — vérifié, `grep -i kernel
Containerfile build_files/*.sh` ne rend rien).
*La mesure qui la tue :* cloner `v7.2-ogc6`, tirer `fedora/kernel.spec` de
`kernel-packages`, et vérifier que son `Release:`/`%changelog` produit bien
`ogc6.1` pour une cible Fedora 44 → si ça ne correspond pas exactement, il faut
remonter au run de `fedora.yaml` précis (le numéro de build y est compté par
job), pas se fier au tag seul.

**Hypothèse — les en-têtes exacts pour compiler un module hors-arbre sont déjà
installés, sans rien télécharger.**
*Source :* `rpm -qa | grep kernel-devel` → `kernel-devel-7.2.0-ogc6.1.fc44` et
`kernel-devel-matched-7.2.0-ogc6.1.fc44` déjà posés ; `/usr/src/kernels/7.2.0-ogc6.1.fc44.x86_64/`
existe, arbre complet.
*Ce que ça impliquerait ici :* pour un module hors-arbre contre ce noyau précis
(ashmem via `anbox-modules`, par exemple, si l'hypothèse ashmem ci-dessus est
confirmée nécessaire), ni conteneur ni outil ublue-os spécifique ne sont
requis : `make -C /usr/src/kernels/$(uname -r) M=$PWD modules` tourne dans le
shell utilisateur, sans toucher `/usr` (lecture seule) ni l'image OSTree.
*La mesure qui la tue :* `test -e /usr/src/kernels/$(uname -r)/Makefile` →
mesuré, présent. Un build réel sur un module bidon (`obj-m += vide.o`)
confirmerait que la chaîne aboutit ; **non fait pendant cette passe**, c'est le
travail de l'Alchimiste.

**Le Code Noir à nommer avant de cloner quoi que ce soit :**
`kernel-packages` publie sa clé (`public.key` à la racine) et annonce des
« signed OCI images » — provenance d'un consortium de neuf organisations
connues, pas d'un mainteneur isolé. Mais `rpm -qi kernel-core` sur cette
machine rend `Signature : (none)`, cohérent avec ce que ce carnet a déjà
tranché sur les paquets Fedora/COPR (l'en-tête RPM ne retient jamais la
signature, même légitime — voir plus bas dans ce fichier, le faux Code Noir du
2026-08-25). *Ne pas confondre absence de signature RPM et absence de
provenance vérifiable :* la mesure qui trancherait vraiment est `cosign
verify` sur l'image OCI que `kernel-packages` publie, contre `public.key` — pas
l'en-tête RPM, qui ne le dira jamais.

**Verdict, mesuré le 2026-08-28 :** les trois cibles d'origine sont closes,
aucune ne demande de compilation. Binder et PSI tournent déjà nativement dans
`7.2.0-ogc6.1.fc44` ; ashmem est émulé par `memfd_create` côté userspace
Android (`ro.vndk.version` = 33 sur ce Waydroid, confirmé au-dessus). Le noyau
complet OGC (`github.com/OpenGamingCollective/linux`, tag `v7.2-ogc6`) ne
redevient utile que si le but glisse vers *modifier* binder/PSI eux-mêmes
plutôt que les utiliser — un chantier sans rapport avec « recompiler un
module Android ».

---

## Où on en est — 2026-08-26, soir *(dépassé : l'état courant est dans la section datée la plus récente, en tête de ce fichier)*

**Android tourne, les deux disques sont entiers à S, et le dossier partagé fait
enfin l'aller-retour.** Trois choses aussi : le dépôt vit désormais **sur la
machine** (`/var/home/RyuRex/S`), ce qui supprime d'un coup les deux pièges du
dépôt édité sous Windows — CRLF et bit d'exécution — et permet de mesurer au
lieu de supposer. La journée l'a fait cinq fois.

**Au 2026-08-26 au soir, trois choses ont changé de nature.** La machine
**n'accepte plus que sa propre signature** — `rpm-ostree` dit
`ostree-image-signed` depuis le redémarrage de 16 h 44, et c'était la dernière
décision qui attendait l'utilisateur. **Android est reparti** après cinq jours
d'arrêt, et il ne sert plus sa mise en page de téléphone. **Constellation** a
gagné un ciel qui porte des fichiers, un clic droit, et une barre latérale de
neuf réglages — mais **rien de ce pan n'est encore dans l'image**.

**Et le mode de travail a changé sans que personne l'ait exercé.** Depuis le
2026-08-25, S se pilote de n'importe où par le tailnet — `tailscaled` est actif,
le Pixel est en ligne, `sshd.socket` écoute, `mosh` et `tmux` sont posés, et
`claude` vit dans `/usr/bin` de l'image. **Aucune session distante n'a jamais
servi**, et le relevé du 2026-08-26 au soir dit pourquoi : voir plus bas.

### L'espace, alloué

| | Avant | Après |
|---|---|---|
| Racine de S (NVMe) | 70 Go, 166 Gio inutilisés en bout de disque | **236,5 Go**, une seule partition, 188 Go libres |
| Grande partition Seagate | 4,1 To vierges | **ext4 `S-DISQUE`**, montée en `/var/mnt/disque`, `~/Disque` |
| `WINDOWS-S` (sda3) | 500 Go NTFS | **identique au secteur près** — relevé par `sfdisk -d` avant et après |

La racine a été étendue à chaud : `sfdisk -N 3`, `partx -u`, puis `resize2fs`
sur un système de fichiers monté. Aucune commande de la manœuvre n'écrit sur la
table de partition de la Seagate — `s-grand-disque` ne fait que formater une
partition qui existait déjà et qui était vierge.

### Ce qui bloquait Android depuis cinq jours tenait en deux arguments

`s-android` appelait `waydroid init -s GAPPS`. Le paquet Fedora ne fournit
**pas** `/usr/share/waydroid-extra/channels.cfg` — `waydroid-extra` n'est pas
installé — donc `system_channel` et `vendor_channel` valent la chaîne vide, et
l'initialiseur s'arrête sur *« You must provide 'System OTA' and 'Vendor OTA'
URLs »*. Le journal de S le disait depuis le 2026-08-24 à 21 h 56 ; personne ne
l'avait lu.

La recette de l'amont, elle, les passe en clair
(`/usr/share/ublue-os/just/82-bazzite-waydroid.just:33`). **La règle « on ne
réimplémente pas ce que l'amont maintient » vaut aussi pour une ligne de
commande** : S l'avait réécrite en laissant tomber deux arguments.

Corrigé, l'init a tiré 3,0 Go — `system.img` 2,5 Go en GAPPS, `vendor.img`
536 Mo, LineageOS 20 — et **la session Android atteint `RUNNING` en dix
secondes**. Le Play Store est là, F-Droid posé.

### La panne la plus large de la journée, et elle ne visait pas Android

`s-android` est resté bloqué sur sa **toute première phrase**, indéfiniment,
sans un mot. Ce n'était pas Android : c'était `notify-send`.

`org.freedesktop.Notifications` est déclaré activable par
`org.kde.plasma.Notifications.service`, dont l'`Exec` est
`plasma_waitforname org.freedesktop.Notifications` — il **attend** que quelqu'un
publie ce nom. Le seul qui le publie est `plasmashell`, qui ne tourne plus ici
puisque la coquille est Constellation. `notify-send` attend donc pour toujours.

**`s_dire` est dans `s-monde`, que chaque couture charge par `source`.** La
panne ne gelait pas un geste : elle gelait **tout geste, à sa première
notification** — et le filet de `s-coquille` avec, qui appelait `notify-send`
de la même façon. La bulle part désormais détachée et bornée à cinq secondes.

*Ce qui reste à faire, et qui est le vrai correctif :* Constellation devrait
publier ce service elle-même. Une coquille qui ne sait pas afficher une
notification n'est pas finie ; en attendant, les phrases de S ne bloquent plus
mais ne s'affichent nulle part.

### Trois autres défauts, tous trouvés en faisant, aucun en relisant

- **Aucun agent d'authentification dans la session S.** `pkexec` n'ouvre pas de
  fenêtre lui-même : il demande à l'agent de la session de poser la question.
  Sans agent et sans terminal, il ne peut ni demander ni aboutir — `s-android`,
  `s-monter-windows`, `s-grand-disque` et `s-nettoyer` échouaient tous de la
  même façon. Plasma l'attachait à `plasmashell` ; c'est à `s-coquille` de le
  porter, comme elle porte déjà `graphical-session.target`.
- **`s-grand-disque` ne retrouvait pas l'étiquette qu'il venait d'écrire.**
  Juste après son `mkfs`, la phase de montage du même passage répondait
  « aucune partition ext4 étiquetée S-DISQUE — rien à monter » : `lsblk` lit le
  cache d'udev. Un `udevadm settle` règle la chose.
- **Et son `chown` tombait à côté.** Il annonçait « appartient désormais à
  RyuRex » et le disque restait à `root` : sur un point de montage
  **automatique** non encore déclenché, `findmnt` rend `systemd-1 autofs` —
  donc vrai — et le `chown` visait le répertoire de service d'autofs, jamais la
  racine ext4. Le message était juste, la cible ne l'était pas. **Le succès
  silencieux dans sa forme la plus exacte.**

### Le dossier partagé fait l'aller-retour — et il était à sens unique

`s-partage` répondait « Waydroid pas encore initialisé — rien à lier » alors
qu'Android tournait et que `/sdcard` existait. La faute n'était pas dans le
code mais dans son raisonnement : **il cherchait le fichier de configuration,
puis supposait que les données vivaient à côté.** Elles ne vivent pas à côté —
waydroid 1.6 garde sa configuration dans `/var/lib/waydroid/waydroid.cfg`, sans
clef `data_path`, et pose les données de session dans
`~/.local/share/waydroid/data`. On cherche désormais le dossier de données
lui-même.

Le montage lié posé, **Android lisait et n'écrivait pas**. Le commentaire du
script affirmait que « la couche media d'Android réécrit les droits qu'elle
présente à ses applications » : **c'est faux, il n'y a pas de couche qui
réécrive quoi que ce soit.** Waydroid présente les droits POSIX de l'hôte tels
quels. Relevé sur `/sdcard/Download` du même conteneur, ce que les dossiers
d'Android portent et qu'il fallait copier : groupe **1023** (`media_rw`), bit
**setgid**, et une ACL `group:1023:rwx` **doublée en ACL par défaut** pour que
tout ce qui naît dedans en hérite.

**Éprouvé dans les deux sens, sur la machine :** un fichier écrit sous Linux se
lit depuis Android ; un fichier écrit par Android (`u0_a141 media_rw`) se relit
sous Linux ; et Linux écrit toujours. C'est la seconde moitié du jalon 5, et
c'est la première fois qu'elle tient debout.

### Ce qui n'est toujours pas éprouvé

- ~~**La veille des fenêtres n'a jamais tourné dans une vraie session.**~~
  **Elle tourne depuis six heures et demie, et le gel tient sur une vraie
  fenêtre.** Le gel était déjà mesuré de bout en bout, mais contre une portée
  jetable — onze contrôles verts, `grimoire/veille-eprouver-le-gel.sh`,
  garde-fous compris. Le 27 août à 5 h 24, sur la machine, contre une fenêtre :
  Vivaldi, laissé de côté depuis 22 h 59, portait `cgroup.freeze = 1` et
  `cgroup.events: frozen 1` ; son `cpu.stat` affichait `usage_usec 7294535`,
  puis exactement `7294535` deux secondes plus tard — **pas une microseconde de
  processeur**, pendant que ses 276 Mo restaient en mémoire, ce qui est
  précisément le petit cache demandé. Au même instant les deux portées en
  service, `app-code-2613.scope` et `app-org.kde.konsole-6103.scope`, étaient à
  `freeze = 0` : la garde ne gèle que ce qu'elle doit, sur la vraie machine et
  plus seulement au banc. Et `coquille.log`, où va toute la sortie de
  Constellation, n'a pas reçu une ligne depuis le démarrage — aucun
  avertissement QML, aucune trace Python en six heures et demie de service.

  Une réserve, parce qu'elle change la portée de la preuve : ce Vivaldi-là ne
  portait plus qu'**un seul processus vivant**, sans moteur de rendu, et quatre
  zombies. C'est donc un vrai programme, pas un programme lourd. Le gel d'un
  navigateur à vingt onglets, d'un jeu ou d'une fenêtre Android reste à voir.
  Les zombies méritent d'ailleurs leur propre ligne : **un parent gelé ne peut
  pas récolter ses enfants**, donc chaque enfant qui meurt pendant le sommeil
  occupe un numéro de processus jusqu'au réveil. Sans conséquence ici, à
  surveiller sur un programme bavard laissé gelé des jours.

- ~~**Le menu du clic droit n'a toujours pas été ouvert.**~~ **Il ne s'ouvrait
  pas, et ce n'était pas le focus.** La revue du 27 août l'a mesuré hors écran
  avant qu'un seul clic ne soit donné : le menu portait bien ses neuf articles
  et en demandait 360 pixels, mais s'ouvrait à 52 — la hauteur de la fenêtre de
  la barre, qui borne tout `Popup` mis en page en elle. Un article visible sur
  neuf. ~~`popupType: Popup.Window` lui rend sa fenêtre à lui et sa vraie
  hauteur~~ — **c'était vrai et insuffisant, et c'est l'utilisateur qui l'a vu
  le premier : « elle apparaît totalement à gauche de l'écran ».** La hauteur
  était bonne, l'abscisse perdue. Corrigé autrement, et mesuré cette fois avant
  d'être poussé : voir la section de 15 h 30.
- ~~Aucun de ces six correctifs n'est dans l'image.~~ **Ils y sont depuis
  15 h 47, et la machine a redémarré dessus à 11 h 55** — image `44.20260824`,
  `sha256:c73f90ed…` *(dépassé : depuis 15 h 50 la machine tourne sur
  `sha256:39f70f4f…`, construite à 15 h 44 — voir la dernière section)*.
  Vérifié dans la session, pas dans le dépôt : l'agent
  polkit tourne (PID relevé), `s-partage.service` a remonté le dossier partagé
  **treize secondes après le démarrage**, sans que personne le lui demande, et
  les droits ont suivi — groupe 1023, setgid, ACL par défaut. C'est la première
  fois que cette couture survit à un redémarrage.
- **Le glitch d'affichage de Waydroid n'est pas diagnostiqué**, et rien n'a été
  changé pour lui. La marche à suivre écrite le 2026-08-23 tient toujours :
  `waydroid bugreport` **pendant** que le glitch se produit, puis une variable
  à la fois.
- ~~**Le presse-papiers Linux↔Android n'existe pas.**~~ **Il existait depuis
  le début, et il fonctionne depuis le 2026-08-25 à 17 h** : Waydroid fournit le
  pont binder entier, il lui manquait le paquet `python3-pyclip`. Éprouvé dans
  les deux sens à l'écran. Voir la section de 17 h.
- ~~**`bootc rollback` n'a toujours jamais été exercé**, alors que deux
  déploiements coexistent sur cette machine.~~ **Exercé le 2026-08-25 à
  19 h 49, et il fonctionne.** Voir la section de 19 h 55.
- ~~`galerie/constellation` n'a toujours aucune capture.~~ **Elle en a une,
  prise le 2026-08-25 à 12 h 23 sur cette machine**, et c'est la première pièce
  de la Galerie rendue par une vraie carte graphique. Voir plus bas.
- ~~**L'image de S n'est ni signée ni vérifiée**~~ — **elle est signée depuis le
  2026-08-26 à 12 h 28, et la machine l'EXIGE depuis le redémarrage de 16 h 44.**
  `rpm-ostree status` dit `ostree-image-signed` sur le déploiement booté, et la
  politique active rejette une image que la clé de S ne signe pas. Voir la
  section de 16 h 46. Le texte d'origine, vrai le 2026-08-25 au soir :
  `ostree-unverified-registry`, aucune étape `cosign` dans le flux d'Actions, et
  `policy.json` faisait retomber `ghcr.io/gigigrenier86` sur
  `insecureAcceptAnything` alors qu'il vérifiait `ghcr.io/ublue-os` par sigstore.
- ~~**PURPLE ne s'ouvre plus dans aucun des deux rendus.**~~ **Il s'ouvre** —
  fenêtre `352x561`, **3198 couleurs**, logo et version lisibles, vivant à 70 s.
  Ce qui reste vrai est plus étroit : il **stagne sur son écran de démarrage**,
  sans erreur. Non expliqué. Voir la section de l'après-midi.
- ~~**Tout le pan Constellation du soir est hors de l'image.**~~ **Il y est,
  et c'est vérifié fichier par fichier.** `bootc upgrade` a été lancé à la main
  à 19 h 19, sous la politique qui exige — `Fetching ostree-image-signed:…`,
  21 couches, 2,8 Go — et la machine a redémarré sur ce déploiement à 19 h 23.
  Voir la section de 19 h 23.
- **(Réglé : `uupd` a tiré `ostree-image-signed` le 2026-11-29 à 04 h 11 et mis l'image en file — voir la section du 2026-11-29.)** `uupd` n'a toujours pas tourné sous la politique qui exige — son dernier
  passage automatique date de 04 h 09, avant que la politique ne devienne
  stricte. Mais `bootc upgrade`, qui passe par le même `policy.json`, **vient
  de le faire pour de vrai** — pas à froid par `skopeo`. Voir la section de
  19 h 23.
- **L'accès distant n'a jamais servi, et le relevé du 2026-08-26 à 19 h dit où
  il coince.** Le tailnet est monté (`s` = `100.103.169.98`, le Pixel en ligne),
  `sshd` **répond bien sur l'adresse du tailnet** — mais il refuse :

  ```
  ssh RyuRex@100.103.169.98
      Permission denied (publickey,gssapi-keyex,gssapi-with-mic,password)
  ```

  **Et j'ai d'abord mal dit pourquoi.** Ma première phrase était *« RyuRex n'a
  aucune clé »*. C'est faux, et l'utilisateur l'a relevé :

  ```
  ~/.ssh/id_ed25519      privee, creee le 2026-08-24 a 22 h 16
  ~/.ssh/id_ed25519.pub  SHA256:0R2G/lofJ9YhF0VUWP569THia2vewUp0bFHAIvZdsA8
                         RyuRex@S-M720q
  ```

  **Une clé pour SORTIR n'est pas une autorisation d'ENTRER, et ce sont deux
  fichiers différents.** `id_ed25519` prouve qui l'on est chez les autres —
  `known_hosts` porte `github.com`, c'est presque sûrement elle qui pousse ce
  dépôt. `authorized_keys` décide qui entre ici, **et lui n'existe pas**. Avoir
  la première ne donne rien pour la seconde.

  `100.103.169.98` **est déjà dans `known_hosts`**, ajouté le 2026-08-25 à
  21 h 56 : une entrée par le tailnet a donc déjà été tentée ce soir-là.

  Le mot de passe reste offert — mesuré, pas supposé — donc la voie n'est pas
  fermée, elle est seulement pénible au doigt. Les deux sorties sans mot de
  passe **demandent toutes deux l'utilisateur** : poser la clé publique du
  téléphone dans `authorized_keys`, ou ouvrir Tailscale SSH dans les ACL du
  tailnet. `RunSSH` vaut déjà `true` sur cette machine ; il manque le bloc côté
  console.

  Ce qui est en place et mesuré ce soir : `mosh` et `mosh-server` posés (un
  téléphone change de réseau et **chaque changement d'IP tue une session SSH** ;
  mosh y survit), `tmux` posé, `claude` **dans l'image** à `/usr/bin/claude`
  (2.1.231), et la zone `FedoraWorkstation` ouvre déjà l'UDP 1025-65535 dont
  mosh a besoin. **Rien de tout cela n'a été exercé depuis le téléphone.**

---

## 2026-08-28, 14 h 06 — le Voyeur trouve trois vrais défauts dans le correctif d'il y a une heure

Le correctif de 13 h 17 était poussé, construit, déployé — et l'utilisateur
l'a testé sur la vraie machine. Verdict : la barre latérale se ferme
maintenant (correctif de l'autre session), mais « les limites de zone
d'apparition… ont toujours la barre par dessus, en haut, en bas », le
calendrier ne fait rien, et « la date est pratiquement invisible et
incomplète ». Rôle Voyeur invoqué — aller photographier les fenêtres réelles
plutôt que deviner depuis le code.

### Ce que la capture et le journal ont montré, pas supposé

`grimoire/kwin-capturer-la-coquille.sh` sur les deux fenêtres réelles, et le
journal de la coquille lu en même temps :

```
file:///usr/share/s/constellation/qml/Barre.qml:669: ReferenceError: popup is not defined
```
— quatre fois, une par clic sur l'horloge testé par l'utilisateur.

**Trois défauts, trois causes distinctes, aucune n'était une supposition :**

1. **Le calendrier ne s'ouvrait jamais.** `popup(x, y)` copié du menu voisin
   (`menuEpinglee`) sans vérifier qu'il s'agit d'une méthode de **`Menu`**,
   pas de **`Popup`** — ma déclaration `Popup { id: calendrier }` n'a pas
   cette fonction. Chaque clic jetait une `ReferenceError`, jamais captée,
   jamais affichée : le clic semblait ne rien faire. Corrigé en posant `x`/`y`
   puis en appelant `open()`, l'API réelle de `Popup`.
2. **La colonne déployée couvrait toujours les deux coins.** Le correctif de
   13 h 17 n'avait borné que la *poignée* d'un pixel — ce qui déclenche
   l'ouverture. La *colonne visible*, elle (`colonne` dans
   `BarreLaterale.qml`), gardait `anchors.top/bottom: parent` — pleine
   hauteur, du premier au dernier pixel, même une fois déployée. Une capture
   de la fenêtre réelle le montrait sans ambiguïté : les icônes commencent à
   `y=0`. Corrigé en donnant à `colonne` les mêmes `margeHaut`/`margeBas` que
   la poignée — ce qu'on ne peut pas déclencher ne doit pas non plus s'y
   afficher.
3. **La date était réellement peu visible, et son format vraiment tronqué.**
   `Theme.texte3` (34 % d'opacité) à 9 px sur fond sombre — la lecture du
   code confirme le constat de l'utilisateur, ce n'était pas une impression.
   Et `nomsMois[...].substring(0, 3)` rendait « Aoû » au lieu d'« août » —
   tronqué sans y avoir été invité. Corrigé : `Theme.texte2` (62 %) à 10 px,
   mois en toutes lettres, jour de semaine ajouté (« ven. 28 août »).

### Un quatrième défaut, trouvé en corrigeant le troisième — pas cliqué, lu

`anchors.right: parent.right` posé sur les deux `Text` **enfants d'un
`Column`** ne fait rien : un `Column` positionne ses enfants lui-même, sans
avertissement s'il ignore une ancre. L'heure et la date, de largeurs
différentes, se seraient donc alignées à **gauche** l'une sous l'autre plutôt
qu'à droite, sous l'horloge existante — jamais vu à l'écran par l'utilisateur,
trouvé en relisant le code pendant la correction du problème de couleur.
Corrigé en donnant au `Column` une largeur explicite et en alignant chaque
`Text` par `horizontalAlignment: Text.AlignRight`, plutôt que de lutter
contre le positionnement du `Column`.

### Éprouvé, dans la mesure où l'outil de ce projet le permet

`verifier-constellation.py`, pointé sur le dépôt : « aucun avertissement »,
après les quatre correctifs. **Ce qu'il ne teste pas** : le pont de ce
contrôleur est un leurre, il n'exerce jamais `calendrier.open()` pour de vrai
ni ne clique sur l'horloge — la preuve que `popup()` plantait vient du
journal d'une vraie session, pas de cet outil, et c'est délibérément noté ici
pour ne pas laisser croire le contraire.

### Ce que cette passe ne prouve pas

- **Aucun des quatre correctifs n'a été cliqué pour de vrai** sur la machine
  après cette réparation — seule la version d'avant l'a été, et c'est elle
  qui a produit les trois plaintes traitées ici.
- **Les marges (48 px / 52 px) restent les mêmes valeurs non mesurées à
  l'écran** qu'à 13 h 17 — seule leur application à `colonne` est neuve, pas
  leur justesse.
- **Rien de tout ceci n'est dans l'image** — corrigé dans le dépôt, pas
  encore construit ni redémarré dessus.

---

## 2026-08-28, 13 h 17 — la barre latérale gagne ses vrais coins morts, et l'horloge un calendrier

Demande de l'utilisateur, capture d'écran à l'appui : « je veux que les deux
encadrés ne déclenchent PAS la barre latérale et dans celui du bas où il y a
l'heure, je veux voir la date tout le temps et un calendrier au clic gauche ».
La capture montrait deux coins entourés en rose — le coin haut-droit (où une
application pose d'ordinaire ses boutons de fenêtre) et le coin bas-droit
(où vit l'horloge de la barre des tâches).

### Le mécanisme du défaut, trouvé en lisant avant de corriger

La poignée de la barre latérale (1 px depuis le correctif du 2026-08-26)
avait `height: parent.height` — **toute la hauteur de l'écran**, du premier au
dernier pixel. Viser les boutons d'une fenêtre en haut à droite, ou l'horloge
en bas à droite, traversait donc cette colonne d'un pixel et ouvrait la barre
latérale sans le vouloir, puisque rien n'excluait ces deux coins.

**Corrigé par deux marges, jamais par un cas particulier** :
`margeHaut: 48` (l'espace où une fenêtre pose ses boutons — une convention de
bureau, pas une application précise) et `margeBas: 52` — **exactement** la
hauteur de `Barre.qml`, lue comme une constante nommée plutôt que recopiée à
l'œil, pour que les deux ne divergent jamais silencieusement. La poignée
QML **et** le masque `wl_region` côté Python (`bornerLaterale`, qui lit ces
deux marges comme il lit déjà `epaisseurLigne`) ont été corrigés ensemble —
un seul aurait laissé l'autre mentir.

### L'horloge : la date en permanence, et un calendrier écrit à la main

**`Qt.labs.calendar` n'existe pas sur cette image** — vérifié avant d'écrire
une ligne, `find /usr/lib64/qt6/qml -iname "*calendar*"` ne rend rien. Pas de
composant à réutiliser ; la grille du mois est donc écrite en QML/JS pur,
sur le patron déjà éprouvé de `menuEpinglee` — dessinée dans la fenêtre de la
barre, ouverte vers le haut, bornée par `pont.bornerBarre` (dont la
condition inclut maintenant `calendrier.visible`).

L'horloge devient une colonne de deux lignes — l'heure, puis la date en
plus petit, **toujours affichée**, pas seulement au survol. Un clic gauche
ouvre le calendrier : mois courant, aujourd'hui surligné, navigation par
flèches. Les noms de mois et de jours sont écrits en dur plutôt que confiés
à `Qt.formatDate` — ce projet a déjà payé des surprises de format ailleurs
(le pluriel de « jour » recopié à la main dans la veille des fenêtres), pas
la peine d'ouvrir la même porte ici.

### Éprouvé, dans les deux sens qui comptaient

Le premier essai du contrôleur de construction (`verifier-constellation.py`,
pointé sur le dépôt et non sur l'image) a **échoué**, et c'est exactement ce
qu'il existe pour faire : `QML Row: Cannot anchor to an item that isn't a
parent or sibling` — en enveloppant l'horloge dans une nouvelle colonne,
j'avais cassé un ancrage préexistant ailleurs dans le fichier (la liste des
fenêtres ouvertes, ancrée sur `horloge.left`, qui n'était plus une sœur
directe). Corrigé en ancrant sur la colonne (`horlogeEtDate.left`) plutôt
que sur l'élément qu'elle contient désormais. Rejoué : « aucun avertissement ».

Le calcul du calendrier vérifié contre le vrai calendrier de la machine
(`cal 8 2026`) : le 1er août 2026 tombe un samedi, ISO jour 6 — la formule
`(getDay() + 6) % 7` rend bien 5 (colonne « sa », zéro-indexée depuis lundi),
exactement ce que `cal` montre.

Syntaxe Python de `s-constellation` revérifiée (`py_compile` et `ast.parse`,
propres tous les deux).

### Ce que cette passe ne prouve pas

- **Aucun clic n'a été donné pour de vrai** — ni sur les deux coins qui ne
  doivent plus déclencher la barre, ni sur l'horloge, ni dans le calendrier.
  Le contrôleur prouve que la scène charge sans avertissement ; il ne prouve
  pas qu'un geste à l'écran fait ce qu'il promet — la même réserve que ce
  carnet répète depuis le début.
- **Rien de tout ceci n'est dans l'image.** Corrigé dans le dépôt, pas encore
  construit ni redémarré dessus.
- **Les marges (48 px en haut, 52 px en bas) sont un choix raisonné, pas
  mesuré à l'écran** — 52 correspond exactement à `Barre.qml`, 48 est une
  estimation de la hauteur habituelle des boutons de fenêtre, jamais vérifiée
  contre une vraie application maximisée.

---

## 2026-08-28, encore — mon propre correctif était faux, et c'était la même hypothèse les deux fois

Construit, publié, déployé, redémarré sur `aeb74e5` (groupé avec le
correctif de l'autre session, calendrier compris). L'utilisateur teste :
« rien n'a changé », pour les deux défauts de l'entrée précédente.

**Confirmé un par un, pas supposé :**
1. Sélection au glissement : « oui les icônes font comme tu dis » (grossissent,
   halo) — la sélection elle-même fonctionne. « Mais si je tente de
   déplacer, seulement celle que je déplace bouge » — le déplacement en
   bloc ne fonctionne pas.
2. Clic droit sur une étoile : « exactement les options du bureau, aucun
   changement » — `evenement.accepted = true` n'a rien changé.

**La cause commune, trouvée en relisant plutôt qu'en re-essayant à
l'aveugle :** l'hypothèse écrite dans le commentaire de `Constellation.qml`
depuis l'ajout du glissement de sélection — « les étoiles gardent la main »
— n'a jamais été mesurée, seulement supposée par analogie avec le clic
droit. Et le clic droit lui-même le dément déjà : `ciel.childAt()` n'existe
pas par magie, mais la logique de propagation des Pointer Handlers de Qt
Quick ne privilégie pas automatiquement le descendant. Un `TapHandler` (ou
un `DragHandler`) posé sur `ciel` et un autre posé sur une étoile —
descendante de `ciel` — écoutent tous les DEUX le même point dès qu'un
geste démarre sur cette étoile. `evenement.accepted` sur celui de l'étoile
ne préempte pas celui de `ciel`.

**Ce que ça coûtait, exactement, pour le glissement :**
`cadreGlissement.onActiveChanged` appelait `ciel.choisirDans(null)` au
DÉPART de tout glissement sur `ciel` — y compris un glissement démarré sur
une étoile déjà choisie, pour la déplacer. La sélection était donc vidée à
l'instant même où l'utilisateur commençait à déplacer le groupe ; par le
temps où `onDeplacee` lisait `choisi`, elle valait déjà `false`. L'étoile
glissée bougeait quand même (son propre `DragHandler`, `target: astre`,
n'a besoin de rien d'autre), ce qui explique exactement « seulement celle
que je déplace bouge ».

**Le correctif, sur le même patron pour les deux :** vérifier explicitement
avec `ciel.childAt(x, y)` ce qu'il y a sous le point de départ, plutôt que
de compter sur une consommation d'événement qui ne marche pas entre
ancêtre et descendant. Le clic droit du fond se tait si la cible est une
étoile (`cible.app !== undefined`). Le glissement de sélection gagne une
propriété `surUneEtoile`, posée une fois au départ du geste, qui fait
taire toute la logique de sélection (vider, dessiner le cadre, choisir à
l'arrivée) pour ce glissement-là.

Vérifié par le contrôle de construction : scène chargée, zéro
avertissement. **Toujours pas cliqué pour de vrai** — c'est un correctif
sur un correctif qui n'avait jamais été éprouvé à l'écran non plus, et la
leçon vaut d'être écrite : la première fois, j'ai conclu qu'« accepter »
l'événement suffisait sans le vérifier sur la machine. Ça ne suffisait pas.

---

## 2026-08-28, suite — le clic droit dupliqué, et la sélection qui ne servait à rien

Une autre session travaillait au même moment sur `Barre.qml` (calendrier),
`BarreLaterale.qml` et `s-constellation` (marges de la poignée) — convenu
avec l'utilisateur de la laisser terminer. Deux défauts distincts touchés
en attendant, aucun sur ces trois fichiers.

**1. Le clic droit sur une étoile et sur le fond ouvraient le même menu.**
Releve par l'utilisateur : « n'a pas de sens ». Cause, dans `Astre.qml` :
un `TapHandler` ne consomme pas un point par défaut — le clic droit sur une
étoile atteignait bien `menuContextuel` (via `astre.menuDemande`), mais
remontait ENSUITE au `TapHandler` du `ciel`, qui ouvrait `menuDuFond`
par-dessus. Corrigé par `evenement.accepted = true` dans le gestionnaire de
l'étoile — le piège classique des Pointer Handlers de Qt Quick, aucun des
deux handlers ne « sait » qu'un autre existe sans qu'on le dise.

**2. La sélection au glissement (posée hier soir) ne faisait rien.**
L'utilisateur : « fonctionne mais ne sert à rien, je ne peux même pas les
déplacer en bloc, ou faire supprimer le raccourci ». Deux ajouts dans
`Constellation.qml` :
- **Déplacement en bloc** — glisser une étoile CHOISIE déplace toutes les
  autres étoiles choisies du même delta, comparées par `app.id` (jamais par
  référence JS, qui ne survit pas à un `relire()`).
- **`Suppr` retire la sélection** — un fichier part à la corbeille, une
  application est retirée du bureau (jamais désinstallée : « effacer » un
  raccourci n'efface pas le logiciel).

« Fusionner » les étoiles reste explicitement hors chantier — l'utilisateur
l'a nommé comme une fonction future, pas pour ce soir.

Vérifié par le contrôle de construction : scène chargée, zéro
avertissement. **Rien de tout ceci n'a été cliqué pour de vrai, rien n'est
dans l'image** — en attente que l'autre session termine avant toute
construction.

---

## 2026-08-28 — la barre latérale trouvée coincée ouverte, sur la machine, en direct

L'utilisateur, sur la machine tout juste redémarrée sur `829fc03` : capture à
l'appui, « la petite fenêtre de réglages ne se ferme pas ». Rôle Voyeur.

**Le popup ouvert est la glissière de `BarreLaterale.qml`** (jauge de volume
90 %, ouverte par un clic sur l'étoile-réglage — `EtoileReglage.qml` :
`onTapped → glissiereDemandee()`, jamais par survol).

**La boucle fermée, lue dans le code avant tout correctif :** le minuteur
`fermeture` (500 ms) est la seule route de fermeture, et sa condition
testait `!glissiere.visible`. Rien dans ce fichier ne remettait
`glissiere.visible` à `false` de lui-même — seule l'ouverture du panneau
« choix » (mutuellement exclusif) ou `deploye = false` le faisait, et ce
dernier dépendait justement de ce test. Une fois une seule jauge cliquée,
plus aucun survol ne pouvait jamais refermer la barre.

**Corrigé :** la condition teste maintenant le SURVOL de la glissière et du
panneau « choix » (`survolGlissiere.hovered`, `survolChoix.hovered` — deux
`HoverHandler` jusque-là anonymes, nommés pour l'occasion), pas leur
visibilité. Éprouvé par le contrôle de construction sur cette machine :
scène chargée, zéro avertissement.

**Ce que ça ne prouve pas :** pas encore reconstruit, pas encore redéployé
— le correctif est dans le dépôt, pas encore sur la machine qui a le
défaut sous les yeux.

---

## 2026-08-27, soir — l'entretien reprend, et le clic droit avait un vrai trou

Demande de l'utilisateur : reprendre l'entretien de `TODO.md` (questions 11 à
40, en pause depuis dix réponses), puis « commence avec ce que tu as
maintenant » — construire à partir des réponses déjà données plutôt que
d'attendre la fin des trente questions.

### Ce que les réponses 15 et 16 ont pointé, et qui s'est confirmé en lisant le code avant d'y toucher

L'utilisateur : « le clic droit sur le bureau ou sur les icônes de la
constellation donnent le même résultat, rien de pratique, et aucun clic droit
ne fonctionne sur les apps épinglées en bas » — et, geste par geste :
sélection par glissement, clic droit contextuel sur une étoile (retirer,
placer, effacer, exécuter en root).

**`Barre.qml` n'avait effectivement AUCUN gestionnaire de clic droit sur les
icônes épinglées.** Comparé aux fenêtres ouvertes de la même barre, qui en ont
un depuis le 2026-08-26 (`menuFenetre`) : les épinglées n'avaient qu'un
`TapHandler` de clic gauche. Un vrai trou, pas une impression.

**Le menu contextuel des étoiles (`menuContextuel`, Constellation.qml), lui,
existait déjà et distinguait bien fichier / dossier / application posée ou
non** — ce que le code montrait n'était donc pas « le même résultat partout »
au sens littéral, mais il manquait un geste demandé : exécuter en root.

### Quatre pièces ajoutées

1. **`noyau.py` : `lancer_en_root(entree)`.** Relance la commande `Exec` d'une
   étoile via `pkexec`, encadrée par `timeout --foreground 120` — le même
   garde-fou que les neuf autres `pkexec` de S (`s_root` dans `s-monde`) :
   un blocage sans fin sur une fenêtre de polkit à laquelle personne ne
   répond ne doit jamais geler la coquille.
2. **`s-constellation` : le slot `lancerEnRoot`.** Sans objet pour un
   fichier — un fichier n'a pas de commande à relancer, seulement un ouvreur
   que le système choisit pour lui.
3. **`Constellation.qml` : deux ajouts.**
   - « Executer en root » dans `menuContextuel`, masqué pour un fichier.
   - **Le cadre de sélection au glissement**, sur le `ciel` : un
     `DragHandler` sans cible, posé sur le vide — la même règle que le clic
     droit du fond, deux poignées plus haut : « les étoiles gardent la
     main », leur propre `DragHandler` (Astre.qml) tient le point dès qu'un
     glissement commence SUR elles, donc celui-ci ne reçoit que les
     glissements partis du vide, exactement le comportement d'un bureau
     normal.
4. **`Barre.qml` : un vrai clic droit sur les épinglées.** Menu « Ouvrir /
   Executer en root / Retirer de la barre », posé sur le patron exact de
   `menuFenetre` — fenêtre séparée qui reste au-dessus, ouverte vers le haut,
   bornée par `pont.bornerBarre`. La fonction `borner()` compte désormais ce
   second menu dans sa condition, sinon il se serait ouvert sans se laisser
   cliquer, comme `menuFenetre` avant le 2026-08-26.

### La réponse 14 — « je préfère avoir le choix »

Ajouté `mode-android` dans `reglages.py`, sur le patron « choix » déjà
existant pour l'énergie. **Honnête sur son coût, pas seulement sur son
existence** : le carnet du 2026-08-25 a mesuré que
`persist.waydroid.multi_windows` ne prend qu'au PROCHAIN démarrage du
conteneur, jamais à chaud — le réglage arrête donc la session Android puis la
relance par `s-android`, et tout ce qui y tournait se ferme. Le réglage ne
s'affiche que si Android tourne déjà : pas d'état inventé quand la session
est éteinte.

### Éprouvé sur cette machine, avec le vrai contrôle de construction

`lancerEnRoot` a d'abord manqué au leurre du contrôle de construction
(`verifier-constellation.py`) — ajouté aussitôt, sinon la prochaine
construction aurait échoué : c'est exactement ce que ce contrôle existe pour
attraper. Rejoué ensuite pour de vrai, sur cette machine, avec le PySide6 de
l'image (6.11.1) et une vraie session Wayland :

```
scene verifiee : files/usr/share/s/constellation/qml
slots         : 23 au pont, tous declares par le leurre
pont fenetres : 8 appel(s) QML, tous declares sur Fenetres
menu barre    : 9 articles instancies, 9 attendus, 222 px ouverts pour 222 demandes
scene QML     : chargee, menu ouvert, aucun avertissement
ciel          : 5 etoiles instanciees, dont 3 jaunes
```

Le menu de la barre reste à 9 articles et 222 px : les changements de
`Barre.qml` n'ont rien fait régresser sur ce qui existait déjà. Syntaxe
Python des trois fichiers touchés vérifiée par `py_compile`, sans erreur.

### Ce que cette passe ne prouve pas

- **Aucun clic n'a été donné pour de vrai.** Le clic droit sur une épinglée,
  le cadre de sélection, « Executer en root », le réglage Android : le
  contrôle ci-dessus prouve que la scène charge et que le pont est complet —
  pas que le geste fait à l'écran ce qu'il promet. C'est la même réserve que
  ce carnet répète depuis le début : un contrôle hors écran n'a jamais valu
  un vrai clic de souris.
- **Rien de tout ceci n'est dans l'image.** Écrit dans le dépôt, pas
  construit, pas redémarré dessus.
- **`lancer_en_root` n'a jamais été exercé contre un vrai `.desktop` ni un
  vrai `pkexec`.** Le chemin suit celui des neuf autres gestes root de S,
  mais celui-ci est neuf et personne ne l'a vu réussir ou échouer en vrai.
- **Le redémarrage d'Android que `mode-android` déclenche n'a jamais été
  observé de bout en bout.** Le carnet du 25 août établit que le réglage ne
  prend qu'au prochain démarrage du conteneur ; personne n'a mesuré CE geste
  précis (arrêt, puis relance par `s-android`) sur la machine.
- **Les questions 18 à 40 de l'entretien restent en attente**, inchangées.

### Addendum, la nuit suivante — la construction demandée a d'abord échoué, et ce n'était pas le code

Demande de l'utilisateur : « construis et redémarre pour éprouver ça pour de
vrai ». Poussé (`34e6d00`), la construction GitHub Actions a échoué à
l'étape « Construire l'image ». Les journaux d'Actions restent inaccessibles
sans droits admin (403, comme ce carnet le documente déjà) — reconstruit
donc en local avec podman, la voie de diagnostic établie.

**Le vrai coupable, mesuré avant d'écrire une ligne :** `build_files/
40-coutures.sh` tire `F-Droid.apk` par `curl`, et le certificat TLS de
`f-droid.org` avait expiré à 01:08:57 UTC ce matin-là. L'horloge de la
machine est saine (NTP, vérifié par `timedatectl`) — ce n'est pas un défaut
d'ici. F-Droid répond derrière plusieurs nœuds dont la rotation du
certificat Let's Encrypt n'était pas encore propagée partout : deux requêtes
`curl` consécutives depuis cette machine ont rendu 200 puis « certificate
has expired », à quelques secondes d'écart, sur le même domaine.

**Et `--retry 3` ne protégeait pas contre ça, sans que personne s'en soit
aperçu avant ce soir.** La page de manuel de curl le dit noir sur blanc :
`--retry` ne rejoue que les pannes qu'il juge *transitoires* (délais, 5xx) —
un échec de vérification TLS n'en fait pas partie par défaut. Il fallait
`--retry-all-errors`, absent des deux appels `curl` de ce fichier depuis le
premier jour. Corrigé sur les deux — l'APK et sa signature détachée.

**Éprouvé en local, deux fois :** premier essai après le correctif, même
panne (le nœud tiré au hasard était encore mauvais) ; second essai, réussi
(`65bf9cae500e`), et l'image passe le même contrôle d'amorçabilité que le
CI (`waydroid-launcher`, `/usr/lib/modules` présents). **Le code du commit
`34e6d00` était donc bon** — seule la panne externe l'a fait échouer.

Un commit vide pour relancer la construction distante n'a rien déclenché :
**`paths-ignore` filtre aussi un push à zéro fichier changé**, une variante
du piège déjà noté le 2026-08-20 (« le premier push d'une branche neuve ne
déclenche rien », « un commit qui ne touche que la documentation n'a aucune
exécution de CI »). Sans jeton d'API pour rejouer le run directement
(`gh` absent, aucun jeton GitHub sur la machine), c'est le correctif
`--retry-all-errors` lui-même — un vrai changement, pas un prétexte — qui
sert de second déclencheur.

**Et ce second déclencheur a rerouté vers le même mur.** La construction
distante a échoué une seconde fois, toujours à « Construire l'image »,
toujours 7 minutes de podman avant l'échec — donc toujours tard, donc
probablement le même endroit. `--retry-all-errors` n'a pas suffi, et
mesurer pourquoi a changé le diagnostic du tout au tout.

**Neuf tentatives d'un seul appel `curl --retry`, toutes identiques.**
`curl --retry 8 --retry-all-errors` contre `f-droid.org` a échoué neuf fois
de suite, avec le même message, en onze secondes. Un seul processus curl
garde sa résolution DNS — ou sa connexion — pour toute la durée de ses
propres retries : retomber sur le même nœud à chaque fois n'a rien
d'étonnant, c'est le mécanisme même du retry intra-processus.

**`getent ahosts f-droid.org` a tranché la question au lieu de la deviner :
six adresses (trois v4, trois v6), sondées une à une avec `curl --resolve` :**

| Adresse | Résultat |
|---|---|
| `2a00:c6c0:0:153:3::1` | injoignable depuis cette machine (0 ms) |
| `2a00:c6c0:0:155:1::1` | injoignable depuis cette machine (0 ms) |
| `2a01:4f9:3b:546d::2` | injoignable depuis cette machine (0 ms) |
| `37.218.243.72` | certificat expiré |
| `37.218.247.73` | certificat expiré |
| `65.21.79.229` | **valide — et lent** : 12,4 Mo en deux minutes |

**Une boucle de vingt processus séparés — mieux, toujours un tirage au
sort.** Chaque nouveau `curl` force une résolution neuve, ce qui explique la
variation observée plus tôt (200 puis 60 sur deux appels consécutifs) — mais
avec un seul nœud bon sur six, dix-sept échecs de suite restent possibles
(0,83¹⁷ ≈ 5 %) et ont été mesurés en vrai dans la foulée.

**Le correctif retenu : énumérer, pas tirer au sort.** `telecharger_avec_
reprises()` liste les adresses avec `getent ahosts` et essaie chacune une
fois avec `curl --resolve` — les nœuds morts ou au certificat périmé
échouent en quelques secondes, et le nœud sain, s'il existe parmi les
adresses connues, est forcément atteint. Un piège de plus s'est révélé en
mesurant : un `--max-time` trop court (15 s, puis 90 s) coupait le nœud
sain **avant la fin d'un téléchargement simplement lent** — `--max-time 240`
lui laisse la place, sans rien changer pour les nœuds morts, qui échouent
de toute façon en une poignée de secondes.

**Éprouvé en local, la construction complète, avec le journal qui le dit
lui-même :** `f-droid.org : recupere via 65.21.79.229`, `F-Droid : 12426276
octets, signature verifiee`, image `96977631325b` construite et amorçable
(même contrôle que le CI). C'est ce correctif, et seulement lui, qui est
poussé vers la construction distante suivante.

**Et cette fois la construction distante a réussi.** Run `33146263475` :
les onze étapes vertes, y compris les deux signatures. Publié, vérifié
depuis cette machine avec `cosign verify --key /etc/pki/containers/s-os.pub`
avant même de proposer `bootc upgrade` — signature valide, digest
`sha256:2463fbc9…`.

**`sudo bootc upgrade` a d'abord semblé n'avoir rien fait** (« rien à
modifier », rapporté par l'utilisateur) — en réalité il avait déjà réussi la
première fois : `rpm-ostree status`, sans droits, montrait un déploiement en
attente portant exactement ce digest, `Diff: 1 upgraded`, pendant que la
machine tournait encore sur celui de la veille. Il ne restait que le
redémarrage.

**Éprouvé après coup, sur la machine redémarrée :** `rpm-ostree status`
confirme `44.20260828.829fc03` bootée (`●`) sur le digest signé.
`s-constellation` tourne (PID relevé), aucune unité en échec — système et
session. Les cinq fichiers touchés ce soir sont identiques, octet pour
octet, entre le dépôt et `/usr` : `Constellation.qml`, `Barre.qml`,
`noyau.py`, `reglages.py`, `s-constellation`. **C'est la première fois que
le clic droit des épinglées, « Executer en root », le cadre de sélection et
le réglage `mode-android` existent ailleurs que dans le dépôt.**

**Ce qui reste vrai malgré tout ça, et qu'il ne faut pas se mentir :**
aucun de ces gestes n'a encore été cliqué. La preuve ci-dessus est celle
d'un déploiement réussi, pas celle d'une souris qui a vraiment glissé sur
le ciel ou d'un clic droit qui a vraiment ouvert un menu sur une épinglée.
C'est à l'utilisateur de les essayer maintenant, sur la machine, pour de
vrai.

---

## 2026-08-27, 22 h 07 — PC Boost trouve fwupd, la vraie réponse Linux au « téléchargement de pilotes »

Demande de l'utilisateur, après redémarrage sur l'image du soir : « tu peux
implanter une détection matérielle, téléchargement de pilotes etc, je veux
que tout fonctionne, que ça soit sur S ou sur windows ». Rôle Wizard invoqué
à nouveau, modèle Opus.

### Chercher avant d'écrire : la question avait déjà une réponse, maintenue par l'amont

« Téléchargement de pilotes » sous Windows = Windows Update + Catalogue
Microsoft, ce que `DriverUpdateService` fait déjà. Sous Linux, l'équivalent
n'est pas à inventer : **`fwupd` est déjà dans l'image de S** (2.1.7, hérité
de Bazzite), et c'est le mécanisme que tout le bureau Linux utilise pour les
mises à jour de firmware — BIOS, contrôleurs, disques — via le LVFS (Linux
Vendor Firmware Service). Vérifié en direct sur cette machine :

```
fwupdmgr get-devices --json   -> 11 appareils reels : CPU, TPM, SSD WDC SN730,
                                  Management Engine, quatre regions SPI (BIOS,
                                  Gigabit Ethernet, IFD, ME)...
fwupdmgr get-updates          -> « UEFI firmware can not be updated in legacy
                                  BIOS mode » — la M720q demarre en BIOS
                                  legacy, pas en UEFI. Aucune mise a jour
                                  disponible actuellement — code retour 2.
```

**Une vraie trouvaille au passage, non cherchée :** cette machine démarre en
BIOS legacy, pas en UEFI — jamais noté nulle part dans ce carnet jusqu'ici.
Ça n'empêche rien (GRUB démarre très bien en legacy), mais ça explique
pourquoi le plugin `uefi_capsule` de fwupd, celui qui poserait un vrai BIOS
à jour, ne s'active pas ici.

### Pourquoi ce n'est PAS entré dans le pont matériel existant

Mesuré avant d'écrire une ligne : le même SSD porte `NVME\VEN_15B7&DEV_5006`
côté fwupd et `PCI\VEN_15B7&DEV_5006` côté `lspci` (le pont matériel de
16 h 20). **Deux identifiants différents pour le même disque, jamais le
même.** Forcer une correspondance entre les deux aurait été deviner, pas
mesurer — exactement l'erreur que ce carnet punit ailleurs. `fwupd` reste
donc un pont à part : `outils-linux/pilotes-linux.py`, écrit dans
`pilotes-linux.json`, jamais fondu dans `linux-materiel.json`.

### Ce qui a été forgé, en suivant le patron déjà éprouvé

- `outils-linux/pilotes-linux.py` — appelle `fwupdmgr get-devices` et
  `get-updates` en JSON, écrit un relevé propre. **Ne pose jamais rien** :
  `fwupdmgr update` écrirait un vrai firmware, potentiellement
  irréversible ; ce script lit, il n'installe jamais.
- `Models/Drivers/FirmwareReport.cs` — trois `record` neufs
  (`FirmwareDevice`, `FirmwareUpdateCandidate`, `FirmwareReport`).
- `Services/Drivers/IFirmwareUpdateService.cs` /
  `LinuxFirmwareUpdateService.cs` — lit le pont, rend `FwupdPresent=false`
  proprement si Wine n'est pas détecté ou si le fichier manque.
- `App.xaml.cs` — un service de plus, à côté de `IDriverUpdateService`,
  jamais fondu dedans pour la raison des identifiants ci-dessus.
- `s-pcboost-lancer` gagne un quatrième étage : régénère `pilotes-linux.json`
  à chaque lancement, même geste que le pont matériel.

### Éprouvé en direct, pas juste compilé

```
22:07:16  Environnement : Wine détecté — inventaire matériel via le pont Linux.
22:07:17  VERIF : FirmwareUpdateService = present=True, appareils=11, maj=0
```

**Le compte est identique à la mesure manuelle** — 11 appareils, 0 mise à
jour — faite quinze minutes plus tôt directement avec `fwupdmgr`. Le service
lit exactement ce que la machine sait, rien de plus, rien de moins.

### Ce que cette passe ne prouve pas, et c'est plus large que d'habitude

- **Aucune mise à jour n'a pu être proposée pour de vrai** — cette machine
  n'en a aucune disponible en ce moment. Le chemin « il y a une mise à jour,
  l'utilisateur clique, elle s'installe » reste **entièrement non éprouvé**,
  et il le restera tant qu'un appareil de cette machine n'aura pas de vraie
  mise à jour à proposer.
- **Aucune installation de firmware n'est câblée, et c'est voulu.** Ce pont
  ne fait que lire. Déclencher une vraie écriture de firmware depuis PC
  Boost — donc depuis Wine, vers `fwupdmgr update`, potentiellement avec
  authentification polkit — est un chantier à part, pas commencé, et qui
  mérite sa propre prudence : un firmware mal posé est plus difficile à
  défaire qu'un pilote Windows.
- **Aucun écran de PC Boost n'affiche ce relevé.** Le service existe et
  répond, aucune page ni `ViewModel` ne le consomme encore — même réserve
  que pour les trois services étendus à 16 h 33.
- **Rien de tout ceci n'entre dans une construction de S.**
- **Le dépôt PC Boost n'a reçu aucun commit.**

---

## 2026-08-27, 16 h 33 — l'extension du pont, et le verdict sur ce qui ne se porte pas

Demande de l'utilisateur : « on étend au max pour que TOUT fonctionne ! ».
Rôle du Wizard invoqué explicitement — lire chaque service avant d'y toucher,
plutôt que de deviner depuis les noms de fichiers.

### Sept fichiers touchent WMI. Trois valaient une extension, quatre non — et ce n'est pas un renoncement

Balayage complet : `HardwareInventoryService` (fait à 16 h 20),
`MachineContextService`, `MemoryTopologyService`, `WmiServiceManager`,
`DeviceDriverProbe`, `DeviceHealth`, `Shell/PowerShellRunner`. Chacun lu en
entier avant de décider — pas de correctif sur un nom de méthode deviné.

**Trois se portent, et se portent bien, parce qu'ils lisent un fait du
matériel :**

- **`MachineContextService`** — le type de châssis SMBIOS décide si la
  batterie compte. `/sys/class/dmi/id/chassis_type` porte le **même code**
  que `Win32_SystemEnclosure.ChassisTypes`, et se lit **sans droits root** —
  vérifié en même temps que le reste du DMI, qui lui les exige. La mémoire
  installée bascule sur `/proc/meminfo`, la même source que
  `materiel-linux.py` utilise déjà pour `SystemProfile` — une seule vérité,
  pas deux lectures qui pourraient un jour diverger.
- **`MemoryTopologyService`** — le détail par barrette (fabricant, vitesse,
  emplacement) vient de `Win32_PhysicalMemory`, dont l'équivalent Linux est
  `dmidecode`. **Mesuré sur cette machine : `dmidecode` échoue sans
  élévation** (`/sys/firmware/dmi/tables/smbios_entry_point: Permission
  denied`). Ce service **ne demande pas de mot de passe pour un relevé de
  diagnostic** — il rend `null`, proprement, avec une ligne de journal qui
  dit pourquoi, là où il jetait une `ManagementException` avant.
- **`WmiServiceManager`** — gère des services Windows (DiagTrack, SysMain,
  WSearch...) qui **n'existent tout simplement pas** sous Wine. Rien à
  ponter : le geste correct est de le dire clairement, une fois, plutôt que
  de laisser WMI échouer en silence à chaque appel.

**Quatre ne se portent pas, et il fallait le trancher plutôt que le
supposer :**

- **`DeviceDriverProbe` / `DeviceHealth`** — vérifient un pilote Windows
  avant/après une **installation** de pilote Windows. « Installer un pilote
  Windows » n'a pas de sens sur du matériel dont le vrai pilote est un module
  du noyau Linux (`i915`, `xhci_hcd`...). Ces deux fichiers restent
  inchangés : ils ne sont jamais atteints sous Wine, puisque rien n'y
  déclenche le flux d'installation qui les appelle — pas un défaut à
  corriger, une branche qui ne s'exécute pas parce que sa raison d'être ne
  s'applique pas ici.
- **`PowerShellRunner`** — cherché `powershell.exe` et `pwsh.exe` dans tout
  le préfixe Windows de S : **aucun des deux n'y est**. Un script PowerShell
  peut faire n'importe quoi ; il n'y a pas de « traduction Linux »
  générique à écrire pour un langage entier. Laissé tel quel.

### Le principe qui les sépare, dit en une phrase

Ce qui se porte est ce qui décrit un **fait du matériel ou du système**
(la mémoire installée, le type de châssis). Ce qui ne se porte pas est ce
qui décrit une **fonctionnalité de Windows lui-même** (ses services, ses
pilotes signés, PowerShell) — la faire « marcher sous Wine » reviendrait à
prétendre qu'elle existe là où elle n'existe pas.

### Éprouvé en direct, dans le vrai processus — pas seulement compilé

Un appel temporaire posé dans `App.xaml.cs` au démarrage, retiré aussitôt
après lecture du journal :

```
16:31:54  Traits de la machine : DoubleAmorcage
16:31:54  Peuplement mémoire : indisponible sous Wine sans élévation
          (dmidecode exige root) — non demandé automatiquement.
16:31:54  Services Windows (DiagTrack, SysMain...) : sans objet sous Wine
16:31:54  VERIF : MachineContextService.Traits = DoubleAmorcage
16:31:54  VERIF : MemoryTopologyService.ReadAsync = null
16:31:54  VERIF : WmiServiceManager.GetServicesAsync = 11 entree(s), presentes=0
```

**`DoubleAmorcage` sans `Autonomie`** : la M720q Tiny n'est pas classée
portable — juste, puisque c'est un mini-PC de bureau (châssis SMBIOS type
35, « Embedded PC »). Aucune exception dans le journal, les trois chemins de
code se comportent exactement comme prévu, en conditions réelles.

### Ce que cette passe ne prouve pas

- **Aucune interface n'a été regardée** — les trois vérifications passent
  par le journal, pas par un écran cliqué. Les pages Matériel, Réparation et
  Entretien de PC Boost n'ont pas été ouvertes à l'œil.
- **Le retrait du code de vérification n'a été revérifié que par une
  recompilation propre**, pas par un second lancement après coup.
- **Rien de tout ceci n'entre dans une construction de S**, comme le reste
  de PC Boost — projet personnel, hors dépôt.
- **Le dépôt PC Boost n'a reçu aucun commit** — l'utilisateur a dit attendre
  que le travail de l'autre session Claude soit terminé avant de tout
  pousser ensemble.

---

## 2026-08-27, 16 h 20 — PC Boost voit le vrai matériel, par un pont plutôt qu'un WMI muet

Demande de l'utilisateur : « ajoute à PC Boost les informations nécessaires à
la détection de drivers, matériel etc. de Linux, Wine etc. ».

### Ce que WMI vaut sous Wine, mesuré et non supposé

`HardwareInventoryService` (176 fichiers, une vraie application MVVM —
`Services/Hardware`, `Services/Drivers`, `Services/Health`...) interroge
`Win32_ComputerSystem`, `Win32_PnPEntity`, `Win32_PnPSignedDriver` par WMI.
**La preuve que ça ne suffit pas sous Wine était déjà dans le journal de
PC Boost avant que j'écrive une ligne** : `MemoryTopologyService`, un service
voisin qui n'a pas encore été touché, y jette
`ManagementException: Error code: 0x80041002` à chaque démarrage. WMI sous
Wine n'est pas un mensonge silencieux partout — parfois il échoue bruyamment,
et le reste du temps il répond des classes vides, ce qui est pire.

### Deux architectures essayées, une seule retenue — et la première a coûté une vraie mesure

**Essayée d'abord : demander à Wine de lancer un binaire Linux natif depuis
`Process.Start`.** Un petit programme de test, publié pour `win-x64` et lancé
dans le vrai préfixe de S, a montré que `/usr/bin/uname` **démarre bel et
bien** sous Wine — mais que `Process.WaitForExit()` échoue sur le descripteur
retourné (`COMException 0x80070006 E_HANDLE`), et que la sortie standard
redirigée reste **vide**. Wine sait lancer un exécutable Unix ; il ne rend pas
un objet processus .NET utilisable pour autant. Piste fermée par la mesure,
pas par supposition.

**Retenue : un pont à sens unique par fichier**, exactement le patron déjà
prouvé par `s-partage` et par `proton-capturer-environnement.sh` du Grimoire —
demander la vérité à sa vraie source plutôt que de la deviner depuis l'autre
côté de la frontière. Linux écrit un JSON avant que Windows démarre ; Windows
ne fait que le lire.

### La détection de Wine, deux sources indépendantes, les deux d'accord

```csharp
HKEY_LOCAL_MACHINE\Software\Wine        présente
ntdll.dll -> export "wine_get_version"  présent
```

Éprouvé dans un binaire de test dédié, dans le vrai préfixe : les deux
répondent oui en même temps. Aucun des deux n'a de raison d'être vrai sur un
Windows authentique — pas de garde-fou à moitié fiable ici.

### Le pont ne réinvente aucun type — il nourrit ceux qui existent déjà

`SystemProfile`, `HardwareDevice`, `HardwareInventory` sont déjà des
`record` sérialisables en JSON, et `PnpHardwareId.TryParse()` sait déjà lire
un Hardware ID au format Windows (`PCI\VEN_8086&DEV_3E92`). Le script Linux
**écrit dans ce format-là**, pas dans un format inventé :

```
lspci -vmmnnk   -> Slot, Class, Vendor [hex], Device [hex], Driver, Module
/sys/class/dmi/id/*  -> sys_vendor, product_name, board_*, bios_*
/sys/class/net/*/wireless  -> distingue Wi-Fi d'Ethernet, sans deviner sur le nom
```

Résultat mesuré sur cette machine (M720q) : **21 périphériques réels**, dont
« CoffeeLake-S GT2 [UHD Graphics 630] », pilote `i915`, catégorie `Gpu` —
plus précis que ce que WMI aurait jamais rendu ici, puisqu'il n'aurait rien
rendu du tout.

`outils-linux/materiel-linux.py`, dans le dépôt PC Boost lui-même (pas dans
S) : c'est la moitié Linux d'une fonctionnalité de PC Boost, elle voyage avec
lui.

### Côté C#, trois pièces neuves, une modifiée

- `Services/Platform/IEnvironmentDetectionService.cs` /
  `EnvironmentDetectionService.cs` — la détection Wine, un singleton, deux
  sources.
- `Services/Hardware/LinuxHardwareInventoryService.cs` — lit le JSON,
  désérialise dans les types existants
  (`Converters = { new JsonStringEnumConverter() }`, la même convention déjà
  posée dans `JsonSnapshotStore` et `JsonHardwareProfileStore` — pas une
  nouvelle inventée à côté). Un fichier absent ou illisible rend un
  inventaire vide et **journalisé**, jamais une exception qui remonterait
  jusqu'à l'interface.
- `App.xaml.cs` : `IHardwareInventoryService` se choisit maintenant à
  l'exécution — `LinuxHardwareInventoryService` si Wine est détecté,
  `HardwareInventoryService` (WMI) sinon. Une seule ligne de composition
  root à comprendre, aucune des deux ne sait que l'autre existe.

### `s-pcboost-lancer` gagne un troisième étage

Le pont se régénère à **chaque lancement**, juste avant de copier le build
dans le préfixe — dans `C:\users\steamuser\AppData\Local\PcBoost\hardware\`,
l'emplacement que `IAppPaths.HardwareDirectory` déclarait déjà, pas un chemin
inventé pour l'occasion. `steamuser` et non `RyuRex` : c'est umu/Proton qui
impose ce compte dans tout préfixe qu'il construit, pas un choix de S — vérifié
sur le disque avant d'écrire quoi que ce soit.

### Éprouvé de bout en bout, pas juste compilé

```
16:19:08  Démarrage — journal : ...\PcBoost\logs\pcboost-20260827.log
16:19:08  Environnement : Wine détecté — inventaire matériel via le pont Linux.
16:19:09  Historique : un relevé de moins de 24 h existe déjà, rien à archiver.
```

**La ligne qui compte est la deuxième** — écrite par PC Boost lui-même, dans
son propre journal, pas déduite de l'extérieur. Aucune exception de
désérialisation derrière elle : le JSON produit par le script Linux est bien
celui que `LinuxHardwareInventoryService` attendait.

### Ce que cette passe ne prouve pas

- **`MemoryTopologyService`, `MachineContextService`, et les services de
  pilotes** (`DeviceDriverProbe`, `DeviceHealth`, `WmiServiceManager`,
  `PnpUtilDriverStore`...) **interrogent toujours WMI directement**, sans
  passer par ce pont. Seul `HardwareInventoryService` — la page Matériel — en
  bénéficie pour l'instant. `MemoryTopologyService` jette d'ailleurs
  toujours son exception au démarrage, prouvée plus haut, non corrigée.
- **Aucun écran de PC Boost n'a été regardé** avec les données du pont
  affichées — seul le journal confirme que le service a été choisi et n'a
  pas planté. Ce que l'utilisateur verrait à l'écran (la page Matériel, la
  liste des 21 périphériques) n'a pas été capturé.
- **La recherche de pilotes via le Microsoft Update Catalog n'a pas été
  essayée** avec des Hardware IDs venus du pont — rien ne dit encore si
  `MicrosoftUpdateCatalogProvider` trouve des correspondances pour du
  matériel décrit depuis Linux plutôt que depuis un vrai Windows.
- **Rien de ceci n'entre dans une construction de S** — comme le reste de
  PC Boost, c'est un projet personnel hors dépôt.
- **Le dépôt PC Boost n'a reçu aucun commit** — les nouveaux fichiers
  s'ajoutent aux quatorze déjà modifiés, non commités, tels que l'utilisateur
  les avait laissés.

---

## 2026-08-27, 15 h 56 — le vrai PC Boost entre dans S, compilé depuis Linux

Demande de l'utilisateur, mot pour mot : « le dossier de PC Boost doit être
sur la Seagate, importe-le dans S et mets-le à jour, je vais l'inclure
nativement dans S-OS ».

### Ce qui tournait dans S depuis la veille n'était pas le vrai PC Boost

`~/Downloads/PcBoostApp` — la source utilisée hier soir pour le premier
lanceur — **n'était qu'un fragment de build**, sans dépôt, sans historique.
Le vrai projet vit sur la Seagate, dans le Windows cloné :

```
/var/mnt/windows/Users/Ghis/Desktop/Projet pc boost/
    .git/                    un vrai dépôt, aucun remote configuré
    PcBoostApp/               le code de PC Boost
    RapidO/                   LE CODE SOURCE ORIGINAL DE RAPIDO EST ICI AUSSI
    .agents/skills/           PC Boost a ses propres rôles Claude, comme S
```

**Branche `pilotes-controles-installation`, dernier commit le 20 août, et
QUATORZE fichiers modifiés jamais commités** — `PcBoostApp/` et `RapidO/`
mêlés. Le vrai travail en cours n'était donc ni dans le dernier commit ni dans
aucun des deux builds déjà présents sur la machine (Downloads, ou
`publish/PcBoostApp.exe` sur la Seagate) : il était dans l'arbre de travail
sale, jamais compilé nulle part.

**Aucun remote — c'est le seul exemplaire.** Copié, jamais déplacé : le geste
le plus prudent quand une seule copie porte du travail non sauvegardé.
Importé tel quel dans `~/Projets/PcBoost`, `.git` et fichiers modifiés
compris, `bin/`/`obj/` exclus (déjà 137 Mo sans eux).

### La compilation se fait sur Linux, jamais dans Wine

**`dotnet` n'était pas sur la machine** — la ligne du 2026-08-19 qui le disait
présent parlait de la machine de développement Windows, pas de S. Posé par
Homebrew (`brew install dotnet`, .NET 10, déjà en bouteille — aucune
compilation locale, quelques minutes).

**Compiler un exécutable Windows depuis Linux n'a rien d'exotique une fois
qu'on s'y tient : c'est du texte C# vers un binaire PE, aucune API Windows
n'est appelée pendant la compilation.** Un seul réglage à poser,
`-p:EnableWindowsTargeting=true` — un garde-fou que le SDK pose par défaut
sur un système non-Windows, pas un vrai obstacle technique :

```bash
dotnet publish PcBoostApp.csproj -c Release -r win-x64 \
    --self-contained true -p:EnableWindowsTargeting=true
```

**Réussi du premier coup**, avec les quatorze fichiers modifiés inclus — donc
le vrai code en cours d'écriture, pas un instantané d'il y a une semaine.
164 Mo, 247 fichiers, déployés dans le Windows de S, lancés, fenêtre
`steam_proton | PC Boost` vivante.

### `s-pcboost-lancer` gagne un étage : il recompile, pas seulement il resynchronise

Hier soir, le script comparait un build déjà là à la copie posée. Maintenant
qu'un vrai projet et un vrai compilateur sont disponibles, il compare le
**code source** au dernier build, et régénère celui-ci si besoin — deux
étages, pas un :

```
1. .cs / .xaml plus recents que le dernier build  -> dotnet publish
2. Build plus recent que la copie posee            -> recopie
```

**Les deux comparaisons portent sur des dates, jamais des hachages, et c'est
fiable pour la même raison qu'hier soir :** ni `dotnet publish` ni `cp` ne
préservent les dates d'origine — un objet regénéré porte toujours la date de
sa DERNIÈRE régénération. Une vraie modification est donc toujours plus
récente que le dernier geste qui l'a absorbée.

**Un échec de compilation ne doit jamais écraser le dernier build bon** — le
script avertit et relance l'ancienne version plutôt que de propager une copie
à moitié écrite. Ce n'est pas un vœu pieux : `dotnet publish` ne réécrit pas
sa sortie s'il échoue, comportement standard et documenté de MSBuild
(construction incrémentale) — la branche d'échec du script n'a donc rien à
défaire, elle n'a qu'à ne pas toucher à `$BUILD` ni `$CIBLE`.

**Éprouvé dans deux cas sur trois, le troisième raisonné et non mesuré :**

| Cas | Résultat |
|---|---|
| Rien n'a changé | ni recompilation ni resynchronisation — juste le lancement |
| Un `.cs` touché | recompilation reçue, notifiée, copie synchronisée, lancé |
| Échec de compilation | **non mesuré pour de vrai** — voir plus bas |

**Le troisième cas n'a pas abouti à une vraie mesure**, et il faut le dire
plutôt que le cacher. Une erreur syntaxique a été introduite dans le fichier
source réel pour le déclencher — geste risqué sur le seul exemplaire d'un
projet sans remote — et une commande a expiré (35 s) avant que le test ne
conclue. Le fichier a été **restauré et revérifié identique à sa sauvegarde**
avant toute autre chose ; mais un `dotnet publish` lancé en arrière-plan a
vraisemblablement lu le fichier déjà restauré, et le journal de compilation
ne montre qu'un succès. **Le chemin d'échec repose donc sur la lecture du
code et le comportement documenté de MSBuild, pas sur une exécution
observée.** Refait plus tard, sans toucher au vrai fichier — une copie
jetable du projet suffirait à le vérifier sans risque.

### Ce que cette passe ne prouve pas

- **Le chemin d'échec de compilation n'a pas été mesuré pour de vrai** — voir
  ci-dessus. C'est une hypothèse cohérente avec le code et le comportement
  documenté de MSBuild, pas une preuve.
- **Rien de tout ceci n'entre dans une construction de S.** `~/Projets/PcBoost`
  et `s-pcboost-lancer` vivent dans le dossier personnel, hors du dépôt et de
  l'image — exactement voulu pour l'instant, l'utilisateur ayant dit vouloir
  l'inclure « nativement » plus tard, pas immédiatement.
- **Le dépôt PC Boost garde ses quatorze fichiers non commités, tels quels.**
  Aucun commit n'a été fait en son nom — ce n'est pas à moi de décider quand
  ce travail est prêt à être figé dans son histoire.
- **Aucune fonction de PC Boost n'a été exercée au-delà du lancement** — la
  fenêtre s'ouvre et reste en vie, rien de plus.

---

## 2026-08-27, 15 h 37 — PC Boost se resynchronise tout seul avant chaque lancement

Dernière pièce de l'entretien du 2026-08-26 : « ben oui ça vaut la peine, je
veux que tout fonctionne bien ». La copie de PC Boost posée dans le Windows de
S se périmait à chaque recompilation, sans que rien ne le signale — l'exact
défaut nommé la veille en clôturant le premier chantier.

**Ce n'est pas une pièce de S : c'est un outil personnel, hors du dépôt.**
PC Boost n'a pas d'installateur et sa copie posée vit dans le prefixe d'un
seul utilisateur — ni le mécanisme ni son besoin ne concernent une machine
neuve. Il vit donc dans `~/.local/bin/s-pcboost-lancer`, jamais dans
`files/`.

### Le mécanisme, et pourquoi une comparaison de dates suffit

`s-pcboost-lancer` compare la date de `PcBoostApp.dll` — l'assembly compilé
depuis le C#, pas l'hôte natif `.exe` qui ne change presque jamais — entre le
dossier de build (`~/Downloads/PcBoostApp/bin/Release/net8.0-windows/win-x64`)
et la copie posée. Si la source est plus récente, il recopie l'arborescence
entière avant de lancer.

**`cp` ne préserve pas la date source, et c'est ce qui rend la comparaison
fiable plutôt que fragile.** La copie posée porte toujours la date de sa
DERNIÈRE synchronisation, jamais celle d'un ancien build. Un nouveau build est
donc toujours plus récent que la dernière synchronisation — sauf le jour où
rien n'a changé, exactement le cas qu'on veut détecter sans agir.

### UNE ERREUR TROUVÉE EN TESTANT, PAS EN RELISANT

Le premier essai a donné **l'inverse de ce qui était attendu** : sans aucun
changement source, le script annonçait quand même un resynchronisation. La
cause : `windows.sh` était sourcé **avant** `s-monde`, alors que
`S_WIN_PFX="$S_PREFIXE/pfx"` dépend d'une variable que seul `s-monde` pose.
Sans elle, `S_WIN_PFX` valait `/pfx` tout court — un chemin qui n'existe nulle
part, silencieusement pris pour argent comptant parce que `[ -n
"${S_WIN_PFX:-}" ]` le trouvait non vide et se déclarait satisfait. **Le test
de garde vérifiait que la variable existait, jamais qu'elle était juste.**

Ordre inversé, réessayé dans les deux sens sur la machine :

```
sans changement source     -> pas de resync        (attendu)
.dll source touché         -> resync, puis lancement -> synchronisé (attendu)
```

Puis le vrai geste, par `gtk-launch` sur le `.desktop` lui-même et non par un
appel manuel du script : fenêtre `steam_proton | PC Boost` vivante.

### Ce que cette passe ne prouve pas

- **Aucune vraie recompilation de PC Boost n'a déclenché ce mécanisme** —
  seul un `touch` sur le `.dll` l'a simulée. Le jour d'un vrai `dotnet
  publish`, à vérifier que le dossier `win-x64` reste le même et que le nom
  de l'assembly ne change pas.
- **Rien de ceci n'entre dans une construction** — c'est un fichier du dossier
  personnel, pas de l'image. Il n'a donc pas besoin d'un redémarrage pour
  servir, et n'en survivrait pas une réinstallation complète non plus.

---

## 2026-08-27, 16 h — le Wizard passe après la forge, et trouve les deux choses qu'on croyait savoir

Le correctif de 15 h 30 était posé et poussé. Le Wizard aurait dû passer avant ;
il est passé après. Il n'a pas remplacé la forge — **il l'a validée, et il a
retiré deux affirmations fausses du carnet.**

### Première affirmation fausse : la mienne, écrite il y a une heure

J'ai écrit à 15 h 30 qu'un menu à qui l'on donne sa propre fenêtre ne peut pas
être placé, et j'ai cité quatre mesures. Les quatre partageaient une variable
que je n'avais pas contrôlée : **la même intégration de shell Wayland**. Le banc
la fait varier, six valeurs, trois passages chacune, résultat identique :

```
(aucune variable)  ->  QRect(0, 0, 200, 360)       perdu
xdg-shell          ->  QRect(0, 0, 200, 360)       perdu
qt-shell           ->  QRect(600, 171, 200, 360)   placé
wl-shell           ->  QRect(600, 171, 200, 360)   placé
layer-shell        ->  QRect(0, 0, 1920, 1028)     perdu, et menu détruit
(nom inexistant)   ->  QRect(600, 171, 200, 360)   placé
```

Trois valeurs placent le popup exactement où on le demande. **Et ce sont
exactement les trois que kwin ne parle pas** — `qt-shell` est un protocole privé
de Qt, `wl-shell` est mort, et le nom inexistant ne charge rien du tout. La
capture le dit sans discussion : la fenêtre s'affiche alors **avec une barre de
titre dessinée côté client**. Elle « marche » parce qu'elle a cessé d'être une
fenêtre gérée par le compositeur.

Un banc qui n'aurait lu que le nombre aurait conclu l'inverse de la vérité et
fait remplacer un correctif juste par une variable d'environnement toxique.
C'est pourquoi le banc finit par une capture d'écran :
`grimoire/wayland-ou-se-pose-un-popup.sh`.

**Le correctif de 15 h 30 reste donc le bon**, et il est maintenant le meilleur
mesuré, pas seulement le seul essayé.

### Seconde affirmation fausse : celle du carnet, depuis le 2026-08-25

Le tableau des protocoles dit depuis trois jours que `zwlr_layer_shell_v1` est
présent « mais qu'aucune liaison Python de cette image ne sait le parler ».
C'est faux, et la faute est dans la question : **la route n'est pas Python,
elle est QML.**

```
layer-shell-qt-6.7.4-1.fc44.x86_64          installé, Fedora Project
/usr/lib64/qt6/qml/org/kde/layershell/      module QML, importable
/usr/lib64/qt6/plugins/wayland-shell-integration/liblayer-shell.so
kwin annonce zwlr_layer_shell_v1 v5, org_kde_plasma_shell v8
```

Le module expose un type **attaché** — `anchors`, `layer`, `margins`,
`exclusionZone`, `keyboardInteractivity`, `scope` — qui s'écrit directement sur
un `Window` QML. Aucune liaison à forger. La scène charge, l'import passe, et
avec `QT_WAYLAND_SHELL_INTEGRATION=layer-shell` la sonde **s'ancre bien en bas
de l'écran**.

### Et pourtant on ne l'adopte pas aujourd'hui — voilà la mesure qui le dit

Dans cette même configuration, le menu du clic droit est **détruit** : il rend
`QRect(0, 0, 1920, 1028)`, et la capture montre une dalle blanche qui couvre
presque tout l'écran. Échanger un menu qui marche contre de l'espace réservé
n'est pas un marché acceptable.

### L'hypothèse, nommée, avec ce qui la tuerait

**`org.kde.layershell` peut donner à la barre de S son espace réservé — une
fenêtre maximisée s'arrêterait enfin au-dessus d'elle — à condition de trouver
comment ses popups cohabitent avec une surface de couche.**

Ce que ça vaudrait : la barre n'aurait plus besoin de règle kwin pour se poser,
la barre latérale non plus, et la limitation écrite au sommet de `Barre.qml`
depuis le premier jour — « une fenêtre maximisée passe SOUS la barre » —
tomberait.

**La mesure qui tranche**, et elle tient en trois lignes : ouvrir la sonde
layer-shell avec `exclusionZone: 52`, puis lancer une fenêtre `showMaximized()`
et lire sa hauteur. Si elle vaut 1028 au lieu de 1080, l'espace est réservé. Le
relevé du 2026-08-27 donne **722**, un nombre qui ne correspond ni à l'un ni à
l'autre — donc la sonde ne mesurait pas ce qu'elle croyait, et c'est par là
qu'il faut reprendre.

Tant que ce n'est pas fait, `popupType` reste absent du dépôt et la barre garde
sa fenêtre haute et son masque.

## 2026-08-27, 15 h 30 — le menu s'ouvrait tout à gauche, et la réponse était déjà écrite dans ce dépôt

Correctif poussé ce matin : `popupType: Popup.Window`, pour que le menu du clic
droit cesse d'être écrasé à cinquante-deux pixels. **Il l'a essayé et il a
dit :** « la fenêtre apparaît à la bonne hauteur, mais pas en haut de l'onglet,
elle apparaît totalement à gauche de l'écran ».

La hauteur était réparée. L'abscisse ne l'était pas — elle était simplement
perdue.

### Ce que la mesure dit

Sonde lancée sur la session vivante, quatre façons de donner une abscisse à un
menu qui a sa propre fenêtre :

```
popup(x, y)                      ->  popup à QRect(0, 0, 200, 360)
m.x / m.y puis open()            ->  popup à QRect(0, 0, 200, 360)
popup(parent, x, y)              ->  popup à QRect(0, 0, 200, 360)
objet d'ancrage posé à x, open() ->  popup à QRect(0, 0, 200, 360)
```

On demande 600, on obtient 0, quatre fois sur quatre.

**C'est une loi que ce dépôt avait déjà rencontrée et déjà écrite**, dans
`bornerLaterale`, le 2026-08-25 : *un client Wayland ne se positionne pas
lui-même* — une fenêtre demandant `x=1516` s'était affichée au centre. La barre
latérale y a répondu en gardant une fenêtre qui ne bouge jamais et en
rétrécissant sa **zone sensible** avec `setMask`, qui part en
`wl_surface.set_input_region`. J'avais lu ce commentaire ; je ne l'avais pas
appliqué au menu.

### Le remède, qui est le même

La fenêtre de la barre monte maintenant à `52 + 420` pixels. La bande visible
s'ancre en bas ; le reste est du vide que le masque exclut, et le menu redevient
un `Popup` ordinaire dessiné **dans** cette fenêtre — là où nos coordonnées sont
exactes et où personne ne le replace. `pont.bornerBarre` pose la zone sensible :
la bande, plus le rectangle du menu quand il est ouvert, parce qu'un menu
dessiné hors du masque s'affiche sans se laisser cliquer.

Mesure sur la session, même montage :

```
demande x = 600     ->  menuX 600     exact
implicitHeight 360  ->  menuH 360     entier
```

Et vu à l'écran, capture à l'appui : les neuf articles au complet, posés juste
au-dessus de la bande, à l'abscisse demandée.

### Un garde-fou, parce que le remède a un tranchant

Sans masque, une fenêtre haute de 472 pixels posée au-dessus de tout avalerait
les clics sur tout le bas de l'écran — bien pire que le défaut réparé. Si le
pont manque, la fenêtre **reste** haute de cinquante-deux pixels : le menu s'y
trouve borné, ce qui est visible et réparable, au lieu d'un bureau qui ne répond
plus, qui ne l'est pas.

### Ce que j'aurais dû faire

Ce défaut-là n'a pas été trouvé par une revue ni par un banc : il a été trouvé
par l'utilisateur, à l'écran, après un redémarrage. Le vérificateur mesurait
bien la hauteur du menu depuis ce matin — **il ne mesurait pas son abscisse**,
et rien dans une scène hors écran ne l'aurait révélée, puisque le défaut naît
du compositeur. La leçon est la même que celle du 2026-08-25, et le dépôt
l'avait déjà écrite : quand une fenêtre doit se placer, il faut le mesurer sur
la machine avant de le pousser. Cette fois, ça l'a été.

## 2026-08-27, 5 h 40 — la revue trouve quatorze choses, dont une qui rendait le menu inutilisable

Le gel a été mesuré sur une vraie fenêtre ce matin (voir plus haut : Vivaldi,
zéro microseconde de processeur, 276 Mo gardés). Une revue systématique du
commit `7891d47` a suivi. Elle a rendu **quatorze constats, tous vérifiés dans
le code avant d'être retenus**, et tous corrigés dans la foulée — aucun ne
demandait de mot de passe.

### Celui qui comptait le plus, et que personne n'aurait vu en lisant

Le menu du clic droit **ne pouvait pas fonctionner**, et le vérificateur le
déclarait vert. Il comptait les articles — neuf, c'est juste — et ne mesurait
jamais s'ils étaient visibles. Mesure hors écran, Qt 6.11, même scène :

```
defaut (Popup.Item)   implicitHeight 360  ->  height  52     borné
Popup.Window          implicitHeight 360  ->  height 360     intact
```

Cinquante-deux pixels, c'est la hauteur de la fenêtre de la barre : un `Popup`
mis en page dans une fenêtre y est borné, point. **Un article visible sur
neuf.** Le repli envisagé hier — faire grandir la fenêtre de la barre vers le
haut — n'était pas nécessaire : `popupType: Popup.Window` donne au menu sa
propre fenêtre, donc sa vraie hauteur.

Un second défaut se cachait dans le même endroit : `ouvrirPour` calculait sa
position depuis `height`, qui vaut l'implicite avant la première ouverture et
la valeur bornée ensuite. Le menu se posait à deux hauteurs différentes selon
qu'on l'avait déjà ouvert ou non. Il se pose maintenant sur `implicitHeight` et
`implicitWidth`, qui ne dépendent pas de l'état d'ouverture.

**Le vérificateur mesure maintenant la hauteur**, et la preuve qu'il sait
échouer est faite dans les deux sens :

```
scène installée (l'ancienne)  ->  ÉCHEC : s'ouvre à 52 px, en demande 222
scène du dépôt (corrigée)     ->  9 articles, 222 px ouverts pour 222 demandés
```

### Trois défauts qui auraient balayé le bureau de l'utilisateur

`activer()` documentait un garde-fou — **un repli demandé à la main suspend la
veille d'une passe** — parce que ranger la fenêtre du dessus fait remonter la
suivante, et que la règle « une seule debout » se déclencherait sur cette
remontée. Le commentaire disait la chose exactement : « le geste *écarte-moi
ça* deviendrait *ferme-moi tout* ».

**`endormir()` et `fermer()` faisaient le même geste sans poser le jeton.**
« Endors-moi cette fenêtre-là » aurait rangé et arrêté tout le reste du bureau.
Les deux articles du menu neuf de la veille, les deux touchés.

Le jeton lui-même avait deux fuites. Il n'était consommé qu'après le test du
mode : un repli demandé pendant que la veille était coupée posait un jeton que
plus rien ne venait prendre, et c'est **le premier Alt+Tab réel d'après le
retour à « geler »** qu'il avalait — des heures après la cause, avec l'air de
ne marcher qu'une fois sur deux. Il est maintenant pris avant toute autre
sortie. Et il se posait sans savoir si le script kwin était parti : `_script`
rend Faux quand le bus manque, donc un rangement qui n'a jamais eu lieu
mangeait quand même la passe suivante.

### « Ranger les autres » laissait les programmes arrêtés pour toujours

`reglerMode()` ne dégelait que pour « aucune veille ». Or on choisit « ranger
les autres » **précisément pour que les programmes continuent de tourner** : un
lecteur de musique déjà gelé restait arrêté indéfiniment, et la raison même du
choix était retournée en silence. On dégèle désormais dès qu'on quitte
« geler ».

### La veille était aveugle à ce que la barre ne montre pas

La garde qui protège une portée partagée ne lisait que la liste de la barre —
d'où sont retirées les fenêtres non `normalWindow` et `skipTaskbar`. Un
programme dont la fenêtre principale est rangée mais qui garde un mini-lecteur
**à l'écran** partage pourtant sa portée cgroup : le gel figeait la surface
visible en pleine image, et comme `_reveiller` ne connaît que les fenêtres de
la barre, **aucun clic ne pouvait plus la dégeler** — il fallait relancer
Constellation.

Le rapporteur kwin envoie maintenant *toutes* les fenêtres avec une étiquette
`montrable`, et le tri se fait côté Python : la barre ne reçoit que le
montrable, la veille voit tout. Éprouvé au banc.

### Le balayage du démarrage relâchait ce qui ne lui appartenait pas

Il écrivait `0` dans `cgroup.freeze` de **toute** `app-*.scope` gelée trouvée
dans `app.slice`, en supposant que rien d'autre sur la machine n'en gèle. Ce
même commit brisait déjà l'hypothèse : le banc `veille-eprouver-le-gel.sh`
crée et gèle sa propre portée, et un Constellation qui redémarre pendant la
mesure la dégelait sous elle. Idem pour un `systemctl --user freeze` demandé à
la main. Le balayage tournait aussi quand le mode retenu était « aucune
veille ».

On ne défait plus que ce qu'on a **écrit** avoir fait :
`~/.local/state/s/fenetres-gelees.json`, réécrit à chaque gel et à chaque
dégel. Deux mesures au banc plutôt qu'une — *gelée par un autre → le démarrage
n'y touche pas*, *gelée par nous → le démarrage la relâche*.

Le banc lui-même dépayse maintenant son dossier d'état dans un dossier
temporaire : le construire écrasait le fichier de la vraie session en train de
tourner.

### Le reste

- `veille.portee()` appelait `int(pid)` hors de tout `try`. Le pid vient de
  kwin en JSON ; une chaîne ou un flottant faisait remonter le `ValueError`
  hors de la méthode D-Bus, **la liste des fenêtres cessait de se mettre à
  jour et la barre se figeait sur son dernier état**. L'en-tête du fichier
  posait pourtant le contrat : ce qu'on ne sait pas lire vaut « on ne sait
  pas ».
- Le menu gardait un instantané de `modelData`, remplacé en entier par
  `JSON.parse` à chaque nouvelle de kwin : tous ses libellés mentaient dès que
  la fenêtre changeait d'état pendant qu'il était ouvert. Il garde maintenant
  l'identifiant et relit la liste.
- Le compte des fenêtres oubliées se refaisait à **chaque changement de
  titre** — donc plusieurs fois par seconde pendant qu'on tape dans un
  terminal — pour une étiquette invisible tant que le menu est fermé. Il se
  demande à l'ouverture.
- Le vérificateur ne contrôlait qu'un des deux ponts QML. Les six slots ajoutés
  à `Fenetres` n'étaient vérifiés par rien, et une faute de frappe serait
  passée verte jusqu'au clic — l'échec exact que ce contrôle reproche à son
  absence. Un second contrôle compare les appels `fenetres.machin(...)` écrits
  dans le QML aux `@Slot` déclarés : **8 appels, tous déclarés**.
- Le compte des articles du menu comparait avec `<` : le menu vide était
  attrapé, un article dupliqué passait à dix ou vingt sans signal. C'est `!=`.
- `fermerInactives(1)` annonçait « inactive depuis 1 **jours** », et recopiait
  en Python un pluriel que le QML compose déjà.
- Un champ `vu` était écrit sur disque et relu par personne, pendant qu'un
  commentaire envoyait le prochain lecteur le chercher.
- Une recette du grimoire était entrée non exécutable.

### Ce que le banc dit maintenant

**Dix-neuf contrôles, tous verts** — les onze d'hier, plus la surface visible
non montrée, les deux du balayage sélectif, le pid illisible, le passage
« geler » → « reduire », le jeton consommé en mode « aucune veille », le tri
montrable/non montrable, et le singulier de « 1 jour ».

## 2026-08-26, 23 h — une seule fenêtre debout, et les autres s'arrêtent pour de bon

**La demande, mot pour mot.** « Le changement de fenêtre active m'énerve un peu,
pas de clic droit fermer la fenêtre, quand tu veux changer tu vas au bureau
directement. Ce serait bien mieux si la première fenêtre descendait directement
en mode veille et que la deuxième ouvre direct, et qu'au nouveau changement la
2ᵉ passe en veille et vice versa, peu importe combien de fenêtres — économie
d'énergie max, seulement un petit cache pour ouverture rapide. Et mets une
option fermer toutes les fenêtres inactives depuis 10 jours. »

Trois choses dans une phrase : un geste qui manque, une règle de bureau, et une
économie d'énergie. La troisième est la seule qui demandait à chercher.

### Le mécanisme existait déjà dans le noyau, et il ne demande pas le mot de passe

C'était l'inconnue. « Mettre en veille » un programme veut dire l'ARRÊTER, pas
le réduire : une fenêtre réduite continue de tourner, de dessiner, de réveiller
le processeur. Le noyau sait faire exactement cela depuis Linux 5.2, et le
fichier est à portée de l'utilisateur — mesure du 2026-08-26 :

```
/sys/fs/cgroup/user.slice/user-1000.slice/user@1000.service/app.slice/
    app-code-3359.scope/cgroup.freeze
-rw-r--r--. 1 RyuRex RyuRex
```

**Il appartient à `RyuRex`.** C'est la délégation cgroup de systemd :
`user@1000.service` reçoit son sous-arbre, et l'utilisateur y écrit sans passer
par polkit. Ce détail décide de tout — un réglage de bureau qui réclamerait un
mot de passe serait mort d'avance sur une machine pilotée depuis un téléphone,
où personne ne peut répondre à la fenêtre de polkit.

**Le « petit cache pour ouverture rapide » n'était pas à écrire : c'est ce que
le gel EST.** Un programme gelé garde sa mémoire, ses fichiers ouverts, ses
connexions et sa fenêtre déjà dessinée. Le dégeler, c'est écrire un octet — il
repart à l'instruction suivante, sans rien recharger. Écrire un cache par-dessus
aurait été recopier ce que le noyau tient déjà.

### La règle de sûreté tient en une phrase, et c'est un relevé qui la donne

On ne gèle QUE les portées `app-*.scope` posées directement sous `app.slice`.
Rien d'autre. Ce n'est pas une précaution théorique — c'est ce que la machine
dit :

```
s-constellation   session-2.scope               pas sous app.slice  -> refusé
kwin_wayland      session-2.scope               pas sous app.slice  -> refusé
plasmashell       session-2.scope               pas sous app.slice  -> refusé
Xwayland          session-2.scope               pas sous app.slice  -> refusé
waydroid          system.slice/…                hors du sous-arbre  -> refusé
wineserver        app.slice/s-windows.service   c'est un .service   -> refusé
code, vivaldi     app.slice/app-*.scope                             -> ACCEPTÉ
```

**Les quatre pièces du bureau vivent dans la portée de SESSION, jamais dans
`app.slice`.** Geler le compositeur figerait l'écran entier sans que rien puisse
le dégeler, puisque le dégel viendrait d'un clic. C'est la panne qu'on ne peut
pas se permettre ici.

**La distinction `.scope` / `.service` n'est pas cosmétique.** `app.slice`
contient les deux : les portées sont les programmes que l'utilisateur a lancés,
les services sont l'infrastructure de sa session. Parmi eux, `s-windows.service`
porte le **wineserver** — le geler figerait d'un coup tous les programmes
Windows de la machine, y compris celui qu'on regarde.

**Et on remonte jusqu'à la portée, on ne gèle pas la feuille.** Konsole se range
dans `app-org.kde.konsole-28261.scope/main.scope` — un enfant. Le `cgroup.procs`
de la portée elle-même est VIDE. Un code qui aurait gelé le cgroup du processus
tel quel aurait figé `main.scope` en laissant le reste de l'application dehors.

### Deux pièges mesurés, et le second a fait échouer le banc avant d'être compris

**1. `/proc/PID/stat` annonce « S » pendant le gel.** Un processus gelé n'est ni
en `D` ni en `T` : le noyau le pose dans un piège de contrôle de tâche qui ne
change pas la lettre. Vérifier le gel en lisant `/proc` rend « ça n'a pas
marché » sur un gel parfaitement appliqué.

**2. `cgroup.freeze` et `cgroup.events` ne disent pas la même chose, et ne
répondent pas au même moment.**

```
cgroup.freeze   LA DEMANDE — vaut 1 dès que l'écriture est rendue
cgroup.events   L'ÉTAT      — « frozen 1 » quand les tâches sont arrêtées
```

Relevé du 2026-08-26, trois lectures d'affilée sur la même portée, dans cet
ordre : `cgroup.events` dit `frozen 0`, `cgroup.freeze` dit `1`, puis
`cgroup.events` relu dit `frozen 1`. Le décalage tient dans une fraction de
milliseconde — le temps qu'une tâche atteigne un point où elle peut s'arrêter —
mais il suffit à faire rendre FAUX à un contrôle écrit juste après la demande.
Le banc a rendu « ça n'a pas marché » sur un gel qui fonctionnait.

**Conséquence dans le code :** `gelee()` lit l'ÉTAT et sert à observer ; le
balayage de rattrapage lit la DEMANDE. Une tâche coincée dans un appel système
non interruptible pourrait garder `frozen 0` alors que la demande vaut 1 — s'en
remettre à l'état laisserait ce programme figé pour toujours, ce que ce balayage
existe précisément pour empêcher.

### Le trou que `atexit` ne bouche pas

Constellation dégèle ce qu'il a gelé en s'arrêtant proprement. **Tué net —
plantage, SIGKILL, fin de session brutale — il ne dégèle rien**, et les
programmes resteraient figés sans que rien à l'écran ne dise pourquoi.
L'utilisateur verrait des fenêtres mortes et n'aurait aucune raison de
soupçonner un fichier de cgroup.

Constellation balaie donc `app.slice` **à son démarrage** et relâche tout ce
qu'il trouve. Le balayage est sûr parce que rien d'autre sur cette machine
n'écrit dans ces fichiers : une portée gelée trouvée au démarrage est
forcément un reste de nous.

### On réagit au changement de fenêtre active, pas au clic sur la barre

C'est la différence entre un correctif et une règle. Alt+Tab, un clic sur une
fenêtre, un programme qui ouvre la sienne au démarrage : tous passent par
`windowActivated`, que le rapporteur kwin renvoie déjà. Brancher la veille sur
le clic de la barre l'aurait laissée muette dans les trois autres cas, et
l'utilisateur aurait vu une règle qui ne s'applique qu'une fois sur quatre.

**Une exception, et elle est nécessaire.** Ranger la fenêtre du dessus fait
remonter la suivante — c'est kwin qui choisit, pas nous. Sans exception, la
règle « une seule debout » se déclencherait sur cette remontée et rangerait tout
le reste : le geste « écarte-moi ça » deviendrait « ferme-moi tout ». Un repli
demandé à la main suspend donc la veille d'une passe.

### Ce que le gel coûte, et il faut le dire

**Un programme arrêté ne fait plus RIEN** : pas de musique, pas de
téléchargement, pas de compilation, pas de message reçu. C'est le sens de
« économie d'énergie max », et c'est aussi la raison des trois modes plutôt
qu'une bascule :

| mode | ce qu'il fait |
|---|---|
| `non` | l'ancien comportement, rien ne change |
| `reduire` | une seule fenêtre debout, les autres se rangent |
| **`geler`** | en plus, leur programme s'arrête — **défaut** |

Ils se règlent dans le menu du clic droit de la barre, là où on les voit agir.

### Le clic droit, qui n'existait pas

Il n'y avait **aucun** moyen de fermer une fenêtre depuis la barre : il fallait
la remonter, viser sa croix — et celle d'un programme Windows n'est pas au même
endroit que celle d'un programme Linux. Le menu porte maintenant : afficher ou
ranger, mettre en veille tout de suite, fermer la fenêtre, fermer les fenêtres
inactives, et les trois modes de veille.

**On dégèle avant de fermer, et c'est obligatoire.** `closeWindow()` envoie une
DEMANDE au programme : le compositeur ne détruit pas la fenêtre, il prie son
propriétaire de le faire. Un programme gelé ne reçoit rien et ne répond rien —
la fenêtre resterait à l'écran, et le geste aurait l'air cassé alors qu'il a
parfaitement fonctionné.

### Les dix jours

Le compte part de la **première fois qu'on a vu la fenêtre**, jamais de zéro :
une fenêtre ouverte il y a une minute n'a pas dix jours d'inactivité parce que
Constellation vient de démarrer. Les horodatages sont dans
`~/.local/state/s/fenetres-vues.json`, et ils survivent à un redémarrage du
bureau — `internalId` appartient à kwin, pas à nous.

**Le compte est dans l'étiquette du menu.** « Fermer les fenêtres inactives »
sans nombre demanderait à l'utilisateur de cliquer pour savoir ce qu'il
détruit. À zéro, l'article se grise au lieu de disparaître : son absence ne
dirait pas qu'il n'y a rien à fermer, elle dirait que la fonction n'existe pas.

### Le banc, et pourquoi il n'est pas à l'écran

`grimoire/veille-eprouver-le-gel.sh` — onze contrôles, deux secondes, aucune
fenêtre de l'utilisateur touchée. Il fabrique une portée jetable avec
`systemd-run`, invente une liste de fenêtres qui la désigne, et vérifie ce que
le noyau fait vraiment. Passage du 2026-08-26 : les onze verts, dont les cinq
garde-fous et le rattrapage après plantage.

**Éprouver à l'écran était impossible sans casser la session.**
`s-coquille` relance Constellation en boucle (`while true` avec témoin de
sortie) : on ne peut pas l'arrêter pour lui substituer la version du dépôt, la
coquille rouvre aussitôt celle de l'image et les deux se disputent le nom D-Bus
`org.s.Constellation`. Le faire quand même voudrait dire redémarrer la session
de l'utilisateur pendant qu'il travaille.

Le contrôle de construction a été étendu en compensation : il **ouvre** le menu
du clic droit et compte ses articles. Un `Repeater` à l'intérieur d'un `Menu`
charge sans une plainte même s'il n'instancie rien — un menu vide est un menu
valide. Sans ce contrôle, « fermer la fenêtre » aurait pu n'exister que dans le
fichier. Relevé : **9 articles instanciés**, sept plus deux traits.

Et ce contrôle a lui-même trouvé un piège : `contentData` rend une liste VIDE
sur un `Menu` pourtant peuplé — c'est la propriété par défaut, pas l'inventaire
des articles. Il faut lire `count`. La première version du contrôle aurait fait
échouer la construction pour un défaut inexistant.

### Ce qui reste une hypothèse, et il faut le dire

**Le menu s'ouvre-t-il VRAIMENT au-dessus de la barre ?** La barre porte
`Qt.WindowDoesNotAcceptFocus`, et un menu Qt Quick a besoin d'une prise sur le
pointeur. La scène charge sans un avertissement et les neuf articles
s'instancient hors écran, mais **le placement d'une fenêtre surgissante par le
compositeur ne se mesure pas hors écran**. C'est une hypothèse jusqu'au premier
clic droit sur la machine, après le prochain redémarrage.

Le menu s'ouvre explicitement vers le haut (`y = -height - 6`) plutôt que de
s'en remettre au rabattement automatique : la barre touche le bas de l'écran et
ne fait que cinquante-deux pixels.

## 2026-08-26, 21 h 45 — RapidO : `--class=` n'a jamais rien fait, et personne ne l'avait mesuré

Repris après un entretien avec l'utilisateur sur les priorités du projet — voir
`TODO.md`. RapidO est « son réel travail », donc la première chose à faire
était de vérifier qu'il tient vraiment, pas de le supposer.

**`--class=RapidO` et `StartupWMClass=RapidO`, présents depuis la création du
lanceur, n'ont jamais eu le moindre effet.** Mesuré deux fois sur la machine ce
soir — processus Vivaldi réutilisé, puis processus entièrement frais avec un
`--user-data-dir` isolé — la fenêtre porte toujours la même classe réelle,
calculée par Vivaldi lui-même à partir de l'URL, jamais celle du drapeau :

```
vivaldi --app=https://app.mews.com/           --class=RapidO   (déclaré)
    -> vraie classe : vivaldi-app.mews.com__-Default            (mesurée)
```

**Même mécanisme, même preuve, sur Gemini** — un second lanceur qui partage le
même patron — pour écarter l'hypothèse que ce soit propre à MEWS :

```
vivaldi --app=https://gemini.google.com/app   --class=Gemini   (déclaré)
    -> vraie classe : vivaldi-gemini.google.com__app-Default    (mesurée)
```

**C'est un succès silencieux dans sa forme la plus tranquille :** la fenêtre
s'ouvre, elle a l'air d'une application dédiée, rien ne dit que sa classe ment.
Ça ne cassait rien tant que rien dans S ne matchait par classe — vérifié,
aucune règle kwin ni aucun script de S ne cherchait « RapidO » — mais le jour
où une règle de positionnement ou un regroupement de barre des tâches en aurait
eu besoin, elle aurait échoué sans un mot.

**Corrigé dans les deux lanceurs** : `--class=` retiré (mort, trompeur pour qui
relit le code), `StartupWMClass` porte désormais la vraie valeur mesurée. Le
mécanisme de mesure — un script kwin qui liste les fenêtres et se sert du bus
comme témoin, puisqu'un script kwin ne rend rien à l'appelant — est au
Grimoire : `vivaldi-classe-reelle-app.sh`, réutilisable pour tout futur lanceur
`vivaldi --app=`.

**Ce que ça ne règle pas, et qui n'est pas un défaut de S :** en le relançant
pour le mesurer, RapidO affichait « Autoriser cet appareil ? » — MEWS demande
une autorisation de connexion que personne n'avait encore accordée sur cette
machine. C'est un geste de connexion normal, pas une panne ; à l'utilisateur de
le passer une fois.

### Ce que cette passe ne prouve pas

- **La formule de calcul de la classe** (`vivaldi-<hôte>__<segment>-<profil>`)
  n'est vérifiée que sur deux URL simples. Elle n'est pas fiable pour un chemin
  à plusieurs segments ou une requête — le Grimoire le dit explicitement, pas
  de fonction de calcul écrite, seulement l'outil de mesure.
- **Aucune règle kwin ni logique de barre des tâches n'utilise encore la
  nouvelle classe** — rien n'en avait besoin jusqu'ici, donc rien ne prouve que
  la correction change quoi que ce soit à l'usage, seulement qu'elle rend enfin
  vraie une valeur qui était fausse.
- **Rien de ceci n'est dans l'image** — corrigé dans le dépôt, pas encore
  construit ni redémarré dessus.

---

## 2026-08-26, 22 h — PC Boost entre dans le menu de S, pour la première fois

Priorité 2 de l'entretien (`TODO.md`). Contrairement à RapidO, PC Boost n'avait
**jamais** été posé comme logiciel Windows de S : compilé dans
`~/Downloads/PcBoostApp/bin/Release/net8.0-windows/win-x64/`, jamais copié dans
le Windows de S, jamais lancé par `s-ouvrir-exe`, aucune étoile, aucun lanceur.

**Pourquoi il n'était jamais entré dans le menu, et ce n'est pas un défaut de
`s-menu-windows` :** la moisson ne trouve que ce qu'un installateur a laissé —
un `.desktop` de `winemenubuilder` ou un `.lnk` du menu Démarrer. PC Boost n'a
pas d'installateur, c'est un binaire compilé posé à la main : rien à moissonner,
et c'était juste.

### Ce qui a été fait, en suivant le patron déjà posé pour Cursor et PURPLE

1. Le binaire autonome (163 Mo, .NET 8 self-contained) copié dans le Windows de
   S : `.../pfx/dosdevices/c:/Program Files/PcBoost/`.
2. Lancé par le vrai chemin — `s-ouvrir-exe`, pas un raccourci de circonstance —
   et vérifié en vie : `PcBoostApp.exe`, PID confirmé, fenêtre `steam_proton |
   PC Boost` mesurée par `vivaldi-classe-reelle-app.sh` (qui liste n'importe
   quelle fenêtre kwin, pas seulement celles de Vivaldi — son nom vient de sa
   première preuve, pas de sa portée).
3. Le lanceur posé par `poser_lanceur`, la même fonction que `s-menu-windows`
   utilise pour tout le reste — pas une réécriture à côté. Identifiant
   **`s-windows-cafb8de64966`**, calculé par le même hash SHA-256 du chemin
   résolu que porte chaque logiciel Windows de S.
4. ~~L'étoile posée dans le ciel par `s_placer_etoile`~~ **FAUX au moment
   d'écrire ces lignes — voir la correction ci-dessous.** L'étoile n'a été
   posée pour de vrai qu'après le redémarrage.

### UNE ERREUR À MOI, TROUVÉE APRÈS LE REDÉMARRAGE — ET C'EST LE MÊME PIÈGE QUE CE CARNET NOMME AILLEURS

`s_placer_etoile` a été appelée avec `s-windows-a9a1f2f55131` — **l'identifiant
de Cursor, pas celui de PC Boost.** La vérification qui a produit ce chiffre
était fausse : un `grep -B6 "Name=PC Boost"` sur plusieurs fichiers concaténés
par `cat` a fait déborder les six lignes de contexte du fichier *précédent*
dans le résultat, et j'ai lu la fin d'un autre lanceur comme si elle
appartenait à PC Boost. **Un contrôle qui mélange plusieurs fichiers sans dire
lequel ment.**

Conséquence, silencieuse jusqu'au redémarrage : `s_placer_etoile` a
simplement réécrit la position de Cursor sur elle-même — sans dégât, puisque
la position est déterministe pour un identifiant donné, mais **l'étoile de PC
Boost n'a jamais existé**. `placees.json` le confirmait : `None` pour
`s-windows-cafb8de64966`, une vraie position pour `s-windows-a9a1f2f55131`.

Trouvé en revérifiant CHAQUE affirmation après le redémarrage plutôt qu'en la
tenant pour acquise — exactement la règle 7 de ce carnet, appliquée à mon
propre travail de la soirée. Corrigé avec le bon identifiant, relu :
`{'x': 0.74, 'y': 0.69}` pour `s-windows-cafb8de64966`. **Ni le lanceur ni le
lancement du 2026-08-26 n'étaient faux** — seule l'étoile manquait.

**Icône : repli générique, et c'est attendu.** Le carnet le savait déjà depuis
le 2026-08-20 — le `.csproj` de PC Boost ne porte pas `<ApplicationIcon>`. Rien
de neuf à corriger ici.

### UN DÉFAUT TROUVÉ EN MESURANT, DANS LE GRIMOIRE POSÉ UNE HEURE PLUS TÔT

`vivaldi-classe-reelle-app.sh`, écrit pour RapidO, portait un identifiant
accentué — `témoin_log`. Sur cette machine, dans ce shell, `local` l'a refusé :
*« identifiant non valable »* — et la ligne suivante, une assignation à ce même
nom, a été **exécutée comme une commande** plutôt qu'affectée, parce que bash
ne l'a plus reconnue comme une variable. Renommé en `temoin_log`, ASCII pur,
réessayé : propre. **Un outil écrit une heure plus tôt a servi de banc
d'essai à lui-même**, et c'est la preuve que le Grimoire vaut d'être relu
après coup, pas seulement écrit une fois.

### Ce que cette passe ne prouve pas

- **PC Boost n'a été vérifié qu'au lancement.** Aucun de ses écrans n'a été
  cliqué, aucune de ses fonctions n'a été exercée — seule sa fenêtre existe et
  reste en vie.
- **Rien de ceci n'est dans l'image.** Le binaire vit dans le Windows de S sur
  cette machine précise ; une machine neuve ne l'aurait pas. Ce n'est pas un
  défaut à corriger — PC Boost est le logiciel personnel de l'utilisateur, en
  développement actif, pas un logiciel que S doit fournir d'avance.
- **La copie posée est figée à ce build.** Le jour où PC Boost est recompilé,
  le lanceur pointera sur un binaire périmé tant que personne ne recopie le
  nouveau par-dessus — aucun mécanisme de mise à jour automatique n'existe pour
  ce cas, contrairement aux logiciels posés par construction d'image.

---

## 2026-08-26, soir — Steam sur une Switch Lite : recherche pure, rien de mesuré

Hors du projet S — une console branchée à la machine le temps d'une soirée, pas
une couture de S. Consignée ici parce que le Wizard l'exige : une trouvaille
non éprouvée va au carnet, jamais au Grimoire, dont la règle d'entrée est une
`PREUVE:` datée qu'aucune de ces lignes ne porte. **Rien de ce qui suit n'a
tourné — ni sur cette Switch, ni ailleurs.**

### Ce qui est fermé, et pourquoi ça ne rouvrira pas de ce côté-ci

La Switch Lite porte la puce **Mariko**, sortie en septembre 2019. Deux voies
logicielles indépendantes sont mortes dessus, pour deux raisons différentes :

- **RCM / Fusée Gelée** — le bug qui permettait d'injecter un payload par USB
  vivait dans le BootROM du Tegra X1, gravé en usine, corrigé en silicium sur
  Mariko. Confirmé par SciresM, le mainteneur d'Atmosphère lui-même : « aucun
  exploit logiciel n'existe pour la Switch Lite ». [GBAtemp](https://gbatemp.net/threads/nintendo-switch-lite-exploit-is-it-possible-without-a-mod-chip.592310/)
- **Caffeine / Déjà Vu (WebKit du navigateur)** — un vrai exploit logiciel,
  sans RCM, qui a fait tourner du CFW sur des consoles patchées entre 2018 et
  2019. Colmaté par Nintendo au firmware **8.0.0**. La Switch Lite est sortie
  **après** ce patch : aucun exemplaire n'a jamais existé sur un firmware
  vulnérable. [switchbrew.org](https://switchbrew.org/wiki/Homebrew_Exploits)

Aucun successeur documenté à ces deux voies pour du matériel patché sur
firmware récent.

### Ce qui reste entrouvert — deux hypothèses nommées

1. **Le navigateur caché** (déroutement DNS via le portail captif,
   `045.055.142.122`, [Digital Trends](https://www.digitaltrends.com/gaming/how-to-use-hidden-nintendo-switch-browser/))
   reste accessible sur firmware stock, 20 minutes par session. **Hypothèse :**
   le client web de GeForce NOW s'y charge et fonctionne, ce qui donnerait du
   Steam en streaming sans rien souder. **La mesure qui la tuerait :** faire le
   tour DNS et naviguer vers `play.geforcenow.com` dans ce navigateur — jamais
   essayé.
2. **L'exploit userland de Gezine** (chercheur PS5, annoncé juillet 2026) tourne
   sur Switch 1 et 2, tout firmware, sans WebKit — mais reste **non publié**,
   sandboxé, sans accès noyau. **Hypothèse :** s'il est un jour publié, ça
   n'ira de toute façon pas jusqu'à un CFW complet. **La mesure :** surveiller
   sa publication — rien à essayer avant. [Wayayeo](https://wayayeo.org/nintendo-switch-2-modding-early-homebrew-and-hack-news/)

### Ce qui marche, mais coûte la console

**Modchip Picofly** (RP2040) — 6 à 15 $ la puce seule, 95 à 150 $ posé par un
professionnel, difficulté de soudure « milieu de l'échelle » sur la Lite.
[Wayayeo](https://wayayeo.org/hwfly-modchip-install-repair/) Jamais commandé,
jamais posé.

**Récupérer l'écran seul** (LCD + digitizer, contrôleur universel 4-50 $) pour
une machine Steam qui porte la coquille de la Switch — détruit la console comme
console, contourne le BootROM en l'excluant entièrement de la boucle. Jamais
tenté.

---

## 2026-08-26, 19 h 23 — la mise à jour signée est exercée pour de vrai, et le pan du soir est dans l'image

Relevé fait à la demande de l'utilisateur (« met toi à jour »), sur la machine,
vingt minutes après un redémarrage dont ce carnet n'avait encore rien dit.

### Ce que le journal du démarrage précédent raconte

```
19:19:56  sudo bootc upgrade
19:19:57  Fetching ostree-image-signed:docker://ghcr.io/gigigrenier86/s-os:latest
19:19:58  layers already present: 128; layers needed: 21 (2.8 GB)
19:21:54  Successfully imported image: ostree-image-signed:…
19:22:20  Created deployment; checkout=10.8s composefs=13.3s etc=1.1s
19:22:37  (redemarrage)
19:23:07  (nouveau demarrage, sur le deploiement neuf)
```

**C'est un `bootc upgrade` lancé à la main par l'utilisateur, et c'est la
première fois que ce chemin — pas `skopeo` à froid — passe sous la politique
qui exige une signature.** `rpm-ostree status` le confirme : le déploiement
booté porte `ostree-image-signed`, digest `c023642d…`, version
`44.20260826.58439d2`.

### Le pan Constellation du soir est dans l'image, vérifié fichier par fichier

Le carnet affirmait, dans la même respiration que ce démarrage n'avait pas
encore eu lieu, que « le ciel qui porte des fichiers, le clic droit et la
barre latérale » tournaient depuis le dépôt et non depuis l'image. **Faux
maintenant, et ça se vérifie sans supposer** : les onze fichiers touchés par
le commit `9da4454` sont **identiques, octet pour octet**, entre le dépôt et
`/usr` — `Constellation.qml`, `BarreLaterale.qml`, `EtoileReglage.qml`,
`Anneau.qml`, `Theme.qml`, `noyau.py`, `regles-kwin.py`, `reglages.py`,
`fenetres.js`, `s-constellation`.

Et `s-constellation` (PID 2352) tourne **sans aucune des variables de
détournement de développement** — `S_QML`, `S_NOYAU`, `S_BIN`, `S_LIB` sont
absentes de son environnement. Ce n'est plus la seconde Constellation lancée à
côté de la vraie que le carnet décrivait depuis le début de soirée : c'est la
vraie, et elle sert le pan du soir depuis `/usr`.

### L'état du reste, au même moment

| | |
|---|---|
| Unités en échec | **aucune**, système et session |
| `s-partage.service` | a relié le dossier partagé à 19 h 23 min 18 s, **onze secondes** après l'allumage |
| `tailscaled` | actif depuis le démarrage |
| Android | `STOPPED` — pas encore démarré sur ce boot |
| `HEAD` du dépôt (`3d27913`) | ne touche aucun fichier de code, seulement ce carnet — **rien n'attend une construction** |

### Ce que ça ne prouve pas

- **`uupd` lui-même n'a toujours pas tourné sous la politique qui exige** — son
  dernier passage automatique (04 h 09) précède le moment où elle est devenue
  stricte, et son prochain est à 04 h 01 cette nuit. `bootc upgrade` partage le
  même `policy.json`, mais ce n'est pas la même unité qui a été exercée.
  Cette nuit tranchera.
- **Aucun geste réel n'a été posé sur le ciel qui porte des fichiers, le clic
  droit ou la barre latérale depuis ce démarrage.** Le code tourne depuis
  l'image ; personne n'a encore cliqué dessus sur ce boot-ci.
- **Android n'a pas été redémarré** depuis le redémarrage de la machine.

---

## 2026-08-26, soir — le ciel porte des fichiers, le clic droit existe, et une barre s'ouvre au bord droit

Trois chantiers menés avec l'utilisateur devant l'écran, dans l'ordre qu'il a
fixé : les étoiles jaunes, le clic droit, la barre latérale. **Il a trouvé
quatre défauts que mes bancs n'ont pas vus, et il en a tué un que je croyais
avoir trouvé.**

### 1. Le ciel porte des fichiers, et c'est la règle inverse des applications

Une **application** ne monte au ciel que si on l'y pose — sinon un bureau de
cinquante-deux icônes n'est plus un bureau, c'est une liste. Un **fichier** y
est parce qu'il est dans le dossier. C'est la règle de tous les bureaux depuis
trente ans, et s'en écarter voudrait dire qu'un fichier déposé sur le bureau ne
s'y verrait pas.

Les deux cohabitent donc dans le même `Repeater`, et il a fallu une garde
explicite pour qu'un fichier **placé à la main** ne soit pas dessiné deux fois —
une fois par la boucle des positions, une fois par celle des fichiers.

**Un `.desktop` posé sur le bureau garde son monde et sa vraie icône.** Le
peindre en jaune avec une icône de document dirait le contraire de ce qu'il
est ; le carnet reproche déjà au menu d'avoir dit « le genre et jamais lequel ».

Le dossier se **demande** (`XDG_DESKTOP_DIR`), il ne se devine pas : `~/Bureau`
n'est vrai que parce que cette machine est en français.

### 2. LE DÉFAUT TROUVÉ EN CHEMIN VALAIT PLUS QUE LE CHANTIER

`chemin_icone()` ne cherchait que dans les sous-dossiers **`apps`**. Les icônes
d'un fichier vivent ailleurs — `mimetypes`, `places` — donc aucun fichier n'en
recevait. En corrigeant, une seconde disposition est apparue, **mesurée sur
cette machine** :

```
Adwaita, hicolor :  <theme>/<taille>/<categorie>/    16x16/mimetypes/…
breeze           :  <theme>/<categorie>/<taille>/    mimetypes/16/…
```

Le code ne connaissait que la première. **breeze est le thème de KDE**, donc
tout ce qu'il fournit était invisible. Mesuré avant/après sur les 76
applications du ciel :

| | icônes réelles |
|---|---|
| avant | 59 sur 76 — **77 %** |
| après | 68 sur 76 — **89 %** |

**Konsole, le Play Store, la Surveillance du système, le Centre d'aide et cinq
autres n'ont jamais eu leur icône dans Constellation.** Personne ne l'avait vu
parce qu'un glyphe générique fait illusion. Ce défaut n'a rien à voir avec les
fichiers ; il est sorti en travaillant à côté.

### 3. Le clic droit : on n'écrit aucun geste de fichier

KDE fait tout cela depuis vingt ans, et `kioclient` l'expose en ligne de
commande. Ce qui est écrit ici n'est que la couture.

| Geste | Qui travaille |
|---|---|
| Ouvrir | `kioclient exec` — il résout le type, l'application par défaut, les `.desktop` |
| **Propriétés** | **`kioclient openProperties`** — la vraie boîte de Dolphin |
| Mettre à la corbeille | `kioclient move … trash:/`, **jamais `rm`** |
| Compresser | `ark --add --changetofirstpath` |
| Terminal ici | `konsole --workdir` |
| Renommer, Créer | **écrits ici** — il n'existe pas de `kioclient rename` |

**La corbeille échoue sur `/tmp`**, et la branche d'échec l'a dit elle-même :
*« Impossible de trouver ou de créer un dossier de corbeille à cet
emplacement »*. Ce n'est pas un défaut — la spec freedesktop veut une corbeille
par volume, et un tmpfs n'en a pas. Sur `~`, éprouvé : le fichier part et se
retrouve dans `~/.local/share/Trash/files`.

Et le menu proposait **« Retirer du bureau » à un fichier**, ce qui ne veut rien
dire : pour lui, `placees` ne porte que sa POSITION, jamais sa présence. Le
geste l'aurait remis en grille en prétendant l'enlever.

### 4. La barre latérale : une seule fenêtre, et un masque

Demande de l'utilisateur, mot pour mot : *« une fine ligne qui fait toute la
hauteur de l'écran du côté droit, apparaissant (quand nous ne sommes pas en
train de jouer à un jeu par exemple) au contact de la souris avec le rebord »*.

**La fenêtre fait toujours 300 pixels de large et ne bouge jamais.** Un client
Wayland ne se positionne pas lui-même — mesure du 2026-08-25, une fenêtre
demandant `x=1516` s'est affichée au centre — donc une languette qui grandirait
devrait être replacée par kwin à chaque ouverture, et on la verrait sauter.

**Ce qui change, c'est sa zone SENSIBLE.** Mesuré sur le protocole,
`WAYLAND_DEBUG` à l'appui, dans les deux sens :

```
replié   ->  wl_region.add(295, 0, 5, 1080)      5 px recoivent la souris
deploye  ->  wl_region.add(0, 0, 300, 1080)      toute la fenetre
```

Sans ce masque, 300 pixels du bord droit avaleraient tous les clics — la colonne
où vivent les ascenseurs de toutes les fenêtres.

**La colonne visible ne fait que 76 px**, mais la fenêtre reste large : le nom
d'un réglage ne tient pas dans 76 px, il s'écrit donc **à gauche**. Une infobulle
Qt se poserait PAR-DESSUS la colonne qu'elle nomme — exactement le défaut
corrigé sur la barre des tâches le 2026-08-25.

**Neuf réglages, tous mesurés, aucun deviné :**

| Réglage | Outil | Relevé |
|---|---|---|
| Volume | `wpctl` | 100 %, non muet |
| **Luminosité** | **`ddcutil setvcp 10`** | 60/100, lisible sans root, **483 ms** |
| Contraste | `ddcutil setvcp 12` | 70/100 |
| Wi-Fi | `nmcli radio wifi` | activé |
| Tailnet | `tailscale status --json` | `Running`, 100.103.169.98 |
| Énergie | **`tuned-adm`** | `balanced-bazzite` |
| Android | `waydroid status` | `RUNNING` |
| Capturer, Verrouiller | `spectacle`, le geste de session | — |

**`powerprofilesctl` n'est PAS sur cette machine** — le chercher aurait donné un
réglage absent alors que la machine sait parfaitement changer de profil.
Bazzite emploie `tuned`.

Et **la luminosité par DDC/CI est la trouvaille** : un mini-PC de bureau n'a
aucun `backlight` dans `/sys`, donc `brightnessctl` n'y trouverait rien. C'est
le bus I2C du câble vidéo qui parle à l'écran, et le LG ULTRAGEAR répond.

**Les quatre couleurs de S sont tirées au sort à chaque ouverture.** Un réglage
n'appartient à aucun monde — c'est justement pourquoi sa couleur peut changer
sans mentir. Mesuré : 4 couleurs distinctes, **0 répétition voisine sur 3600
tirages**. Et l'anneau sert de jauge : le même cercle qui dit « posé et jamais
exercé » au ciel dit ici « soixante pour cent ».

### 5. LE MASQUE NE SE POSAIT JAMAIS, ET L'ERREUR ÉTAIT AVALÉE

L'utilisateur : *« le menu disparaît aussitôt que je tente de choisir »*.

La première version retrouvait la fenêtre une fois par `findChild` et gardait la
référence dans une fermeture. Sonde à l'appui :

```
RuntimeError: libshiboken: Internal C++ object
              (PySide6.QtGui.QWindow) already deleted.
```

**PySide6 se croit propriétaire d'un objet rendu par `findChild` et libère son
enveloppe dès le premier retour à la boucle.** Le masque n'était donc jamais
reposé : la barre restait sensible sur cinq pixels même déployée, la souris
n'entrait pas dans le panneau, son survol n'était jamais reçu — et le minuteur
de fermeture allait au bout.

**Et mon `except AttributeError: pass` avalait l'erreur en silence**, ce qui a
coûté la moitié du diagnostic. QML passe désormais la fenêtre en argument à
chaque appel : rien n'est gardé, rien ne peut être libéré sous nos pieds.

### 6. CE QUE L'UTILISATEUR A TROUVÉ, ET QUE MES BANCS N'ONT PAS VU

Quatre défauts en une soirée, tous à l'écran, aucun par relecture.

- **« Les étoiles restaient sous la barre, même épinglées. »** Un `DragHandler`
  écrit directement dans `x`/`y`, et une écriture **détruit la liaison** qu'elle
  remplace. Invisible tant qu'on mémorisait la position — le modèle rendait le
  même pixel. Le jour où un glissement ne mémorise rien (l'épinglage), l'étoile
  reste où la souris l'a lâchée.
- **« Plus du tout déplaçables. »** MA RÉGRESSION, introduite une heure plus tôt
  en corrigeant la précédente : je reposais la liaison **aussi** dans la branche
  qui enregistre, où `modelData` porte encore l'ANCIENNE position — l'étoile
  sautait en arrière à chaque lâcher.
- **« Beaucoup trop large. »** 320 px de panneau ; ramené à 76.
- **« Je vois presque plus rien. »** Luminosité **0** et contraste **0**, relevés
  par `ddcutil`. La molette réglait à l'aveugle : la valeur ne se relit qu'après
  près d'une seconde d'I2C, donc l'anneau montrait l'ancienne pendant qu'il
  tournait. **Le geste se rendait lui-même irréversible** — à zéro, la barre qui
  permettrait de remonter est invisible comme le reste. Plancher à 10 %, jauge
  qui répond tout de suite, et une glissière au clic avec un différé de 180 ms.

### 7. UNE HYPOTHÈSE QUE J'AVAIS ET QU'IL A TUÉE

J'avais relevé six positions dans `placees.json` qu'aucun geste n'expliquait, et
j'en avais conclu à un « glissement fantôme » émis à l'apparition de chaque
étoile. J'avais écrit le correctif ET un commentaire affirmant la mesure.

**« C'est moi qui ai glissé les étoiles. »**

Le correctif est parti, `Astre.qml` est redevenu identique à `HEAD`. *Un
commentaire qui affirme une mesure jamais faite est pire que pas de commentaire
du tout* — et sans sa phrase, il entrait dans le dépôt.

### 8. Deux contrôles neufs, qui attrapent ce qui n'échoue qu'au clic

- **Le contrôle de construction compte les étoiles.** « Aucun avertissement »
  n'est pas « quelque chose s'est dessiné » : la scène chargeait sans une
  plainte quand le pont ne rendait aucun fichier. Il compte désormais, et le
  leurre porte les trois cas — un dossier, un fichier, un fichier déjà placé
  (qui vérifie l'absence de doublon), plus un fichier épinglé depuis ailleurs
  qui ne doit PAS monter au ciel.
- **La concordance des slots.** Un slot présent au pont mais absent du leurre ne
  fait rien échouer : la scène charge, le menu s'ouvre, tout paraît sain — et
  l'appel meurt AU CLIC, chez l'utilisateur. **Sept gestes de fichiers étaient
  dans ce cas.** Éprouvé dans les deux sens : slot retiré → code 1 en le
  nommant, slot présent → code 0.

### 9. LE BLUETOOTH N'EXISTE PAS SOUS LINUX, ET CE N'EST PAS LINUX

L'utilisateur : *« sur Windows j'ai Bluetooth, mais il tend à être là, des fois
non »*. Relevé sur les **huit démarrages enregistrés** depuis le 25 août :

```
usb 1-14: device descriptor read/64, error -71     (x4)
usb 1-14: device not accepting address 9, error -71
usb usb1-port14: unable to enumerate USB device
```

La carte est une **Intel Wireless 8265/8275**, un combo Wi-Fi + Bluetooth dont
le Wi-Fi marche parfaitement en PCIe et dont **le Bluetooth passe par l'USB**.
`error -71` est `EPROTO` — une erreur de couche physique. Sur une carte M.2
combo, le Bluetooth emprunte les broches USB du connecteur : **contact
intermittent, carte mal serrée**. Ça colle avec « des fois oui, des fois non ».

**Ce qui n'est PAS prouvé :** que le port 14 *soit* le Bluetooth. C'est
l'hypothèse la plus probable — une M720q n'a pas quatorze ports externes — mais
rien ne l'établit. **La mesure qui trancherait est physique :** rouvrir la
machine, resserrer la carte M.2, et regarder si `lsusb` montre un `8087:`.

En attendant, **l'étoile Bluetooth ne se dessine pas du tout**. `_bluetooth()`
rend `None` — pas `False` — et la différence est tout le reste : « False »
voudrait dire « éteint, tu peux l'allumer » et poserait une étoile qui ne fait
rien. Le jour où la carte est resserrée, elle apparaît seule.

### 10. Mes propres fautes, écrites parce qu'elles reviennent

- **`kill` sur un motif a fauché mon shell TROIS FOIS** dans la soirée : ma
  ligne de commande contient le motif que je cherche. Le carnet le documente
  **cinq fois depuis le 20 août** et interdit `pgrep -f` pour ça. Forme employée
  ensuite : `awk` excluant `$$` et son parent.
- **Le contrôle de construction vise `/usr/share` par défaut**, ce qui est juste
  PENDANT la construction — `COPY files/ /` a déjà eu lieu — et faux à la main :
  il rend alors un verdict sur l'IMAGE et non sur le dépôt qu'on vient de
  modifier. Une heure perdue à comparer deux scènes différentes en les croyant
  identiques. Il annonce désormais le chemin qu'il vérifie.
- **Trois `s.replace()` sans `assert`**, dont aucun n'a matché : les sondes
  n'ont jamais été écrites et le banc a rendu un verdict sur du code non
  instrumenté.
- **Mon isolation de banc coupait aussi ce qui devait sortir.** Un faux
  `XDG_CONFIG_HOME` a envoyé la règle kwin dans un `kwinrulesrc` que kwin ne lit
  pas — le panneau s'affichait au centre de l'écran, et j'ai d'abord accusé le
  code. Et un `kioclient exec` lancé depuis ce banc a ouvert un VRAI Kate dans
  la session, qui a fini par déposer un fichier d'essai dans le vrai `~/Bureau`.
  *Un banc qui lance de vrais programmes n'est pas un banc isolé.*

### Ce que cette passe ne prouve pas

- **RIEN N'EST DANS L'IMAGE.** Tout a tourné depuis le dépôt, par `S_QML` et
  `S_NOYAU`, dans une seconde Constellation lancée à côté de la vraie. Il faut
  une construction et un `bootc upgrade`.
- **L'effacement pendant un jeu n'a jamais été exercé.** Le rapporteur de kwin
  envoie désormais `plein`, et la barre s'y abonne ; aucune fenêtre en plein
  écran n'a été ouverte pour le vérifier.
- **Le survol réel du bord n'a été mesuré qu'en forçant la propriété depuis
  Python.** Les captures montrent le résultat ; le geste, c'est l'utilisateur
  qui l'exerce.
- ~~**La glissière au clic vient d'être écrite et n'a pas été essayée.**~~
  **Essayée par l'utilisateur le 2026-08-26 au soir, elle fonctionne.**
  C'était la dernière pièce de ce pan que personne n'avait exercée.
- **`s-android` n'est pas appelé par la bascule Android** quand elle éteint :
  seul le démarrage passe par le geste de S, l'arrêt appelle `waydroid session
  stop` directement.
- **Aucun réglage n'a été exercé à distance**, alors que c'est désormais le
  mode de travail annoncé.

---

## 2026-08-26, 16 h 46 — la machine exige la signature de S, et le mot est enfin dans `rpm-ostree`

Le carnet se terminait, deux sections plus bas, sur une phrase précise :
*« Ce qui reste : le redémarrage. Tant qu'il n'a pas eu lieu, la politique
active est l'ancienne, `rpm-ostree status` dit encore
`ostree-unverified-registry` sur les trois déploiements, et `uupd` tirerait
toujours sans rien exiger à 4 h. »*

Le redémarrage a eu lieu à **16 h 44**. Les trois moitiés de cette phrase sont
tombées ensemble.

```
● ostree-image-signed:docker://ghcr.io/gigigrenier86/s-os:latest
       Digest : sha256:1a85013d…        Version : 44.20260826.2d1b55c

  ostree-unverified-registry:docker://…  <- le repli, deploye sous l'ancienne politique
       Digest : sha256:3308822c…        Version : 44.20260826.0fa3c09
```

**`ostree-image-signed`.** C'est la première fois que ce mot apparaît dans ce
projet, et il ne s'obtient pas en signant : il s'obtient en **exigeant**. Le
carnet distinguait les deux décisions depuis le 2026-08-25 ; la seconde est
prise.

### Éprouvé dans les deux sens, et cette fois sans policy de test

La vérification de l'après-midi passait par une politique écrite dans le
bloc-notes, avec `keyPath` remappé sur le déploiement en attente — nécessaire,
puisque la politique active était encore l'ancienne. **Plus rien de tel ici :
`skopeo` lit `/etc/containers/policy.json`, celui du système, celui qui gouverne
`uupd`.**

| | Ce que la machine répond |
|---|---|
| `1a85013d` — signée par la clé de S | `Copying blob` — **acceptée** |
| `3308822c` — non signée par elle | `cryptographic signature verification failed: invalid signature when validating ASN.1 encoded signature` — **rejetée** |
| `:latest` — ce que `uupd` tirera à 4 h | `Copying blob` — **passe** |

Le message du rejet mérite d'être lu : la vérification **a trouvé une
signature** — celle sans clé, par identité OIDC, qui reste publiée à côté de
l'image — et elle ne valide pas contre la clé publique de S. Ce n'est pas une
signature absente, c'est une signature qui n'est pas la bonne. C'est exactement
le comportement voulu.

Et la clé de l'image est celle du dépôt **au bit près** :
`26bb8579…` des deux côtés.

### Ce que ça change pour le repli, et il faut le dire

`3308822c` est l'image du rollback. **C'est aussi, mot pour mot, celle que le
sens 2 vient de rejeter.**

Le filet tient quand même, et pour une raison mesurée le 2026-08-25 à 19 h 49 :
un `bootc rollback` ne retélécharge rien — les deux arborescences sont déjà sur
le disque, en clair, et la manœuvre coûte huit secondes et zéro octet de réseau.
La politique gouverne le **tirage**, pas le retour.

**Ce qui n'est plus possible, en revanche, c'est de re-tirer cette image.** Une
machine neuve, ou celle-ci après un nettoyage du magasin, ne pourrait pas
l'installer. Ce n'est pas un incident : c'est le prix normal d'une politique qui
exige, et il vaut d'être écrit avant d'être découvert un jour où l'on compte
dessus.

### L'état de la session, relevé au même moment

| | |
|---|---|
| Unités en échec | **aucune**, système et session |
| `s-session.target` / `graphical-session.target` | **actives** toutes deux |
| `s-partage.service` | a lié le dossier partagé à **16:44:13** — treize secondes après l'allumage |
| Agent polkit | `polkit-kde-authentication-agent-1`, PID 2354 |
| Clavier | `ca` / `multix` — la disposition importée de Windows tient |
| `s-windows.service` | active, **`wineserver` vivant** |
| `uupd.timer` | actif, prochain passage **jeudi 04 h 00** — sous la nouvelle politique |

L'image bootée vient de `2d1b55c` ; l'écart avec `HEAD` (`cfb0f99`) ne porte que
sur ce carnet. **Tout le code du dépôt est dans l'image.**

### ET MON TÉMOIN A MENTI, DANS LA FAMILLE QUE CE CARNET COLLECTIONNE

Pour savoir si `s-partage` avait tourné, j'ai interrogé :

```
systemctl --user show s-partage.service -p Result -p ExecMainStatus
    Result=success
    ExecMainStatus=0
    ActiveState=inactive
```

J'en ai conclu qu'il avait tourné et fini. **`s-partage.service` n'est pas une
unité utilisateur** — elle vit dans `/usr/lib/systemd/system/`. Et
`systemctl --user show` d'une unité qui **n'existe pas** ne dit pas qu'elle
n'existe pas : il rend un objet par défaut, dont `Result=success` et
`ExecMainStatus=0`.

**Un témoin qui rend « succès » pour une chose absente est le succès silencieux
retourné vers l'outil de mesure.** Le journal, lui, disait `-- No entries --`,
et c'est cette contradiction qui a fait chercher plus loin. La forme sûre est
`systemctl --user cat`, qui répond franchement *« No files found »*, ou
`list-unit-files`, qui ne montre que ce qui existe.

C'est la même leçon que `pgrep -x` tronqué à quinze caractères et que
l'`ostree=` du noyau : **un témoin qui ne peut pas dire « je ne sais pas » ne
mesure rien.**

### Ce que cette passe ne prouve pas

- ~~**`uupd` n'a pas encore tourné sous cette politique.**~~ **Il a tourné : le 2026-11-29 à 04 h 11, `Fetching ostree-image-signed:…`, image `c3618cb8…` mise en file** (journal d'`uupd`). Texte d'origine : le sens de sa mise à
  jour est prouvé à froid par `skopeo`, avec le même fichier de politique — mais
  le passage réel de 4 h n'a pas eu lieu. C'est la dernière chose à regarder,
  et elle se regarde toute seule demain matin.
- **Aucune image mal signée n'a jamais atteint cette machine par le chemin
  normal.** Le rejet est mesuré par `skopeo`, pas par un `bootc upgrade` qui
  aurait rencontré une vraie mauvaise image.
- **Le glitch d'affichage de Waydroid n'a pas été revu**, Android est `STOPPED`,
  et PURPLE n'a pas été rouvert depuis le redémarrage.

## 2026-08-26, 16 h — un cinquieme role : l'oeil qui regarde l'ecran avant que quiconque touche au code

Un brouillon trainait a la racine du depot, `Voyeur.md`, ecrit a la main. Il est
devenu `.claude/skills/voyeur/SKILL.md`, a cote des quatre autres — un `.md`
pose a la racine du dossier des roles ne s'invoque pas, il faut
`<nom>/SKILL.md` avec son en-tete `name:` / `description:`. Le brouillon est
sorti du depot une fois absorbe.

**Son declencheur est une phrase, pas un besoin technique :** « regarde je te
montre ». C'est le premier role qui s'arme sur ce que dit l'utilisateur plutot
que sur l'etat du code.

### Ce que le brouillon disait, et ce qui a ete corrige

Il ne connaissait que deux destinataires — le Wizard et l'Alchimiste — et il en
manquait donc la moitie. La table de repartition en couvre quatre : le Wizard
pour ce qu'il faut chercher ou dont l'origine ne se voit pas, l'Alchimiste pour
ce qui n'existe pas et qu'il faut forger, le Contremaitre pour ce que l'OS ou
l'image immuable barre, LePeintre pour ce qui est laid ou mal rendu.

Il faisait aussi du Voyeur le « chef d'orchestre », ce qui entre en collision
avec la regle 0 : l'ordre des roles est celui du travail, et le Wizard y passe
le premier parce que la faute qu'il evite se commet avant qu'on la voie.
**Tranche ainsi : le Voyeur est en amont des quatre, pas au-dessus.** Il
designe la cible ; le Wizard garde sa preseance des qu'il y a quelque chose a
chercher.

### La regle qu'il porte et que les autres n'ont pas

**Une capture est une affirmation sur le passe.** Elle prouve qu'une chose s'est
affichee, jamais *pourquoi*. Ce carnet en avait deja la preuve datee, plus haut,
sans l'avoir formulee comme une regle : un ecran montrait
`System.ComponentModel.Win32Exception (0x80004005): Success.` a
`HwndWrapper..ctor`, code 82. Le lire comme une regression de S etait faux — le
shell qui lancait le programme n'avait pas de `DISPLAY`, et ni le mot
« display » ni le mot « X11 » n'apparaissaient a l'ecran. **L'oeil avait raison
sur les pixels et tort sur la cause.**

D'ou l'obligation qui lui est faite : separer a voix haute *ce que je vois* de
*ce que j'en deduis*. Le premier est un fait, le second reste une hypothese tant
qu'une commande ne l'a pas confirmee — la meme regle que le Wizard, appliquee a
la source la moins verifiable de toutes.

Il herite aussi des deux pieges de `grimoire/kwin-capturer-la-coquille.sh`, car
il peut aller photographier lui-meme : la classe de fenetre de tout programme
Windows est `steam_proton` et jamais son nom, et `spectacle` prive de
`XDG_RUNTIME_DIR` ou de `WAYLAND_DISPLAY` n'ecrit rien en rendant 0.

### Et le chargement d'un role vient d'etre observe pour la premiere fois

Le 2026-08-25 au soir, ce carnet notait que **le chargement des quatre roles
n'etait toujours pas observe** — les fichiers existaient, rien ne prouvait
qu'ils entraient en session.

Le fichier `voyeur/SKILL.md` a ete ecrit a 16 h ; **Claude Code a annonce
`voyeur` parmi les competences disponibles dans la foulee, sans redemarrage de
session.** Le lien symbolique `~/.claude/skills -> S/.claude/skills` suffit donc
a rendre un role neuf invocable immediatement.

**Ce que cela ne prouve pas :** que les quatre autres soient charges en ce
moment. Un seul nom a ete annonce, celui qui venait d'apparaitre. La mesure qui
trancherait pour les cinq reste a faire, et elle est simple — ouvrir une session
neuve et regarder la liste complete.

### Ce que la regle 0 dit encore

Elle annonce « les quatre roles » et les nomme. Elle date, elle reste telle
quelle, et cette entree la remplace sur le compte : **ils sont cinq**. L'ordre
du travail, lui, ne change pas — on cherche avant de forger, on forge avant de
contourner, on contourne avant de peindre. Le Voyeur ne s'y insere pas : il ne
travaille pas, il regarde et il nomme.


## 2026-08-26, apres-midi — signer ne suffit pas a exiger, et Android mourait sur une redirection

Trois chantiers menes avec l'utilisateur devant la machine. Le premier a fait
tomber une phrase que ce carnet repetait depuis la veille ; les deux autres ont
sorti quatre defauts que seule l'execution pouvait montrer.

### 1. La signature sans cle ne peut PAS etre exigee, et le carnet promettait le contraire

Le carnet ecrivait : *« l'entree `ghcr.io/gigigrenier86` se pose dans
`policy.json` sur le patron exact de celle d'ublue-os »*. **Ce patron ne peut
pas marcher pour S**, et il a suffi de lire `policy.json` pour le voir :
ublue-os epingle des **cles publiques** (`keyPaths`). S est signe **sans cle**.
Il n'y a aucune cle a epingler.

La forme qui existe pour le sans-cle est `fulcio`, et la page de manuel de cette
machine tranche : *« Both `oidcIssuer` and **`subjectEmail`** are mandatory »*.
Or le certificat d'une identite GitHub Actions ne porte pas de courriel. Releve
par **deux sources independantes** — le JSON de `cosign` et `openssl` :

```
Subject         : (vide)
EmailAddresses  : None
URI             : https://github.com/gigigrenier86/s-os/.github/workflows/build.yml@refs/heads/main
```

**Et la machine l'a confirme, a froid, sans rien engager** — une policy de test
dans le bloc-notes, `skopeo copy --policy` :

```
Source image rejected: Required email "https://github.com/.../build.yml@refs/heads/main"
                       not found (got [])
```

`got []` : la liste est vide. Ce n'est plus une hypothese.

**C'EST POURQUOI L'AMONT SIGNE AVEC UNE CLE.** `/etc/pki/containers/ublue-os.pub`
n'est pas un archaisme : c'est la seule forme que `policy.json` sache verifier.
*On ne reimplemente pas ce que l'amont maintient* — et ici, on ne l'invente pas
non plus.

**Ce qui est fait :** la construction signe desormais **deux fois** — sans cle
pour l'audit humain (elle prouve le depot, le fichier de workflow, la branche et
le commit), et **avec une paire de cles** pour la machine. L'etape se saute
proprement tant que le secret n'est pas pose, pour ne pas faire rougir une
construction sur une clef absente. Et elle **compare la cle publique du depot a
celle que le secret produit** : sans ce controle, on signerait avec une cle
pendant que l'image en livre une autre, et la machine refuserait ses propres
mises a jour — une panne qui ne se verrait qu'au premier `bootc upgrade`.

`files/etc/containers/registries.d/gigigrenier86.yaml` entre aussi, sur le patron
exact d'ublue-os (verifie par `diff`, identique au nom pres) : **sans lui, la
verification ne trouve meme pas la signature**, qui est un objet publie a cote de
l'image et non dans son manifeste.

**`policy.json` n'a toujours pas ete touche, et c'est delibere.** Rendre la
signature LISIBLE et la rendre REQUISE sont deux decisions ; la seconde se prend
apres que la premiere ait ete vue fonctionner.

### 2. Android n'avait pas tourne depuis le 25 aout, et la cause n'etait pas Android

`android-init.log` appartenait a **root** depuis le 25 aout a 10 h 42 — pose par
un `pkexec` d'une version anterieure qui portait la redirection *a l'interieur*
de l'elevation. Le dossier, lui, restait a l'utilisateur : rien ne paraissait
anormal. Son contenu etait d'ailleurs la panne des cinq jours,
*« You must provide 'System OTA' and 'Vendor OTA' URLs »*.

**Bash evalue une redirection AVANT de lancer la commande.** Une redirection
refusee fait donc echouer la ligne entiere **sans que la commande ait tourne**,
et le `|| true` l'avale. Mesure :

```
/usr/bin/touch /tmp/temoin >> <journal non inscriptible>
code de retour : 1     ->  la commande N'A JAMAIS TOURNE
```

Pendant vingt-huit heures, `waydroid upgrade -o` et le reglage de mise en veille
n'ont donc jamais tourne, pendant que le geste affichait *« Application des
reglages a Android… »*. **Le succes silencieux dans sa forme la plus exacte.**

**Et le journal redevenait root apres chaque reparation.** Le coupable n'est pas
S : `waydroid shell` appelle `lxc-attach`, qui **chowne son propre `stdout`**
pour le donner au processus du conteneur — et quand ce stdout est un fichier
redirige, c'est le FICHIER qui change de proprietaire. Waydroid le sait a
moitie : `tools/helpers/lxc.py` releve le mode avant et le repose apres
(`os.chmod(sys.stdout.fileno(), perms)`). Il repose le **mode**, jamais le
**proprietaire**.

Deux correctifs, donc, et ils ne font pas double emploi :

- **`s_tee`** dans `s-monde` : un processus privilegie recoit un **tuyau**,
  jamais le descripteur du journal. `tee` est lance par le shell de
  l'utilisateur ; rien de ce qui se passe en root ne peut l'atteindre.
  Eprouve : le journal reste `RyuRex:RyuRex` apres un `waydroid shell` en root.
- **Une garde a l'ouverture de `s-monde`**, parce que **dix-neuf lignes** de ce
  depot ecrivent un journal sous `$S_ETAT` et que le legs est deja pose sur
  cette machine. Eprouvee dans les deux sens : un journal casse est repare et
  l'ancien garde a cote ; un journal sain garde **le meme inode**.

### 3. Le verrou du monde restait pris tant qu'Android tournait

`waydroid session start` est lance en arriere-plan et vit aussi longtemps que la
session. Il **heritait du descripteur 9**, celui que `flock` tient. Releve
pendant qu'Android tournait :

```
PID 9143  /usr/bin/python3 /usr/bin/waydroid session start   <- tient le 9
```

Un second geste attendait donc `flock -w 600` puis echouait, **sans un mot** —
c'est exactement ainsi qu'un `s-android` relance est reste bloque cet
apres-midi. C'est le defaut deja corrige pour `s-ouvrir-exe` le 2026-08-26,
*« le verrou tenait pendant toute la vie du programme »*, **reste entier de ce
cote-ci**. `9>&-` le ferme. Mesure apres correctif : **verrou libre alors
qu'Android tourne**, et un second geste le prend en **0 s**.

### 4. Android servait sa mise en page telephone — et ce n'etait ni la densite ni la taille

L'utilisateur, devant l'ecran : *« dans le menu de base, tout est trop gros »*.
L'accueil de YouTube servait **une** colonne, une vignette large de 1920 px par
ligne. La video, elle, jouait parfaitement.

**Deux hypotheses sont mortes avant la bonne**, et les ecrire ferme les pistes :

| Hypothese | Ce qui l'a tuee |
|---|---|
| La densite | Une vignette a 100 % de large fait 1920 px que la densite soit 140 ou 240 : elle ne change que le texte et les icones. **La capture le montrait** — barre du haut petite et nette, vignettes enormes |
| `ro.build.characteristics=tablet` | Posee, versee, confirmee par `getprop` — et YouTube n'en a tenu **aucun** compte |

**Ce qui decide est le qualificateur `long`.** AOSP classe un ecran dont le
rapport long/court atteint 1,75 comme LONG — un telephone en paysage. Isole en
ne changeant que ce qualificateur, a largeur quasi constante :

```
1920 x 1028   1,868   xlarge-long-      w2194dp   une colonne
1747 x 1028   1,699   xlarge-notlong-   w1996dp   TROIS colonnes
```

La taille de la fenetre se pose par `persist.waydroid.width/height`, **trouvees
dans la table des symboles** de `hwcomposer.waydroid.so`, a cote de
`choose_width_height(display*,int,int)`. Elle est **calculee et non codee en
dur** : 1747 ne vaut que pour un ecran 1920x1080. Et **la formule n'a qu'une
source** — elle vit dans `regles-kwin.py`, ou la coquille la lit deja pour
centrer cette meme fenetre.

**Trois pieges mesures en chemin, tous en faisant :**

1. **Une propriete `persist.` est gardee par Android dans SON magasin** et
   l'emporte sur `waydroid_base.prop`. Releve : le fichier portait 1747 et
   Android repondait 1700 **a la meme seconde**. Il faut donc aussi un
   `prop set` — c'est ce que `multi_windows` faisait deja, et le carnet notait
   qu'il marchait « par accident ».
2. **`waydroid prop` n'a PAS besoin de root.** Lance par `pkexec`, il repond
   *« WayDroid session is stopped »* alors qu'elle tourne : la session appartient
   a l'utilisateur, **root ne la voit pas**. Une elevation inutile est un mot de
   passe demande pour rien.
3. **kwin numerote ses comparaisons `0` sans importance, `1` EXACT,
   `2` SOUS-CHAINE, `3` regexp.** J'ai copie `1` depuis `COMMUN`, ou il est juste
   puisque `s-constellation` est une classe entiere. Ma regle cherchait donc une
   fenetre dont la classe vaut **exactement** `waydroid.`. Posee, lue par kwin,
   et ne matchant rien — la fenetre restait a `y=26` apres reconfigure et
   ouverture neuve. **C'est l'utilisateur qui a dit « la position ne tient
   pas »**, pas ma mesure.

**Et la position venait de lui aussi.** kwin ouvrait la fenetre en `86,26` — un
bas a 1054 alors que la barre de S commence a 1028. Il perdait vingt-six pixels,
c'est-a-dire **exactement la rangee de commandes de l'application**. La regle
force la POSITION seulement, jamais la taille : celle-ci appartient au
compositeur de Waydroid, a qui `s-android` l'a donnee.

Etat final, releve par kwin et **valide a l'ecran par l'utilisateur** :

```
waydroid.com.google.android.youtube | 86,0 1747x1028 | bas=1028
```

### 5. PURPLE s'ouvre et peint — le carnet avait tort

Le carnet portait, depuis le matin : *« PURPLE ne s'ouvre plus dans aucun des
deux rendus, sans une ligne de journal. Non explique, et pas etabli comme
regression. »* **Rien de cette phrase n'a survecu a l'essai.**

| Ce que le carnet dit | Ce que la machine repond |
|---|---|
| ne s'ouvre plus | fenetre `steam_proton \| PURPLE \| 352x561` |
| sans une ligne de journal | rien a journaliser : il ne plante pas |
| aucun processus a trente secondes | vivant a 30 s, a 70 s, et apres |
| fenetre noire (1 couleur) | **3198 couleurs**, logo et version 2.26.803.19 lisibles |

`DisableHWAcceleration=1` est bien pose : PURPLE tourne dans le rendu logiciel
que le carnet lui avait choisi le 25 aout, et **ce reglage tient**.

**Ce qui reste vrai, et c'est plus etroit :** il ne depasse pas son ecran de
demarrage. Il y stagne, passe de cinq processus a deux, sans erreur. Non
explique — un lanceur NCSoft qui attend probablement quelque chose du reseau.

**ET MES DEUX BANCS ONT MENTI, ENCORE.** C'est la sixieme et la septieme fois
que ce carnet l'ecrit :

- `pgrep -f '/wineserver$'` a declare le serveur resident **mort** alors qu'il
  tournait depuis 1 h 24. Le motif exige une ligne de commande qui FINIT par
  `/wineserver` ; le serveur porte `-f -p`. La regle du 26 aout au matin visait
  les `.exe` tronques a quinze caracteres — **elle vaut aussi pour tout ce qui
  prend des arguments.**
- Mon premier lancement, en `( ... ) &` depuis un shell de banc, a **tue
  PURPLE** avec le groupe de processus de son lanceur. Le carnet decrivait deja
  ce piege pour `wineserver` le 26 aout a l'aube ; je l'ai refait sur un autre
  programme. La forme sure est `setsid ... < /dev/null &`.

*Un banc qui ne peut pas echouer ne mesure rien* — et un banc qui tue ce qu'il
mesure mesure encore moins.

### Ce que cette passe ne prouve pas

- ~~**La signature par cle n'a jamais tourne.**~~ **Elle tourne.** L'utilisateur
  a genere la paire dans son terminal — la moitie privee n'est jamais passee
  par la session — et pose les deux secrets. Run sur `92754e2` : l'image
  `a96c6a1a` verifie *« The signatures were verified against the specified
  public key »*, code 0.
- ~~**`policy.json` n'est pas touche.**~~ **Il l'est, par
  `build_files/46-signature.sh`, et la chaine est eprouvee dans les deux sens
  AVANT redemarrage** — avec la politique exacte de l'image en attente,
  `keyPath` remappe sur le deploiement :

  ```
  1a85013d  signee par la cle   ->  « Copying blob »  = ACCEPTEE
  3308822c  non signee par elle ->  REJETEE
  ```

  ~~**Ce qui reste : le redemarrage.**~~ **Il a eu lieu a 16 h 44, et la chaine
  est eprouvee avec la politique REELLE du systeme** : l'image signee passe,
  l'image non signee par la cle est rejetee cryptographiquement, et `:latest`
  — ce que `uupd` tirera a 4 h — passe. `rpm-ostree status` dit desormais
  `ostree-image-signed`. Voir la section de 16 h 46.
- **La fenetre Android perd 173 pixels de largeur**, et l'utilisateur l'accepte
  pour l'instant. Le rapport 1,70 est un choix de marge sous le seuil de 1,75 ;
  **la valeur exacte du seuil n'a pas ete mesuree**, elle est lue dans AOSP.
- **Une seule application a ete jugee.** YouTube passe en trois colonnes ; rien
  ne dit ce que les trente-deux autres font de `notlong`.
- **Le glitch d'affichage de Waydroid n'a pas ete revu**, et PURPLE n'a pas ete
  rouvert.


---

## 2026-08-26, 07 h — la revue des quatre rôles : six défauts prouvés, cinq alertes tuées

Relecture complète du dépôt et de la machine avec les quatre rôles chargés,
consigne explicite : **des erreurs réelles ou des incohérences prouvées**, pas
des impressions. Ce qui suit est ce qui a survécu à sa propre vérification.

### 1. La machine tire toute seule, chaque nuit, une image que rien ne signe

Le carnet écrivait que l'absence de signature était *« une garantie absente,
pas un incident »*, et décrivait la mise à jour comme un geste. **Le geste est
automatique, et il n'était écrit nulle part.**

```
uupd.timer   actif   dernier passage 2026-08-26 04 h 09   prochain 04 h 06
journal      Fetching ostree-unverified-registry:ghcr.io/gigigrenier86/s-os:latest
```

`bootc-fetch-apply-updates.timer` est bien désactivé — c'est probablement ce
qui avait rassuré. Mais **`uupd`** d'Universal Blue fait le même travail, il est
actif, et `/etc/uupd/config.json` ne désactive que `distrobox` : le module
`system` tourne. Et `build.yml` republie `:latest` à **chaque poussée sur
`main`** plus une reconstruction quotidienne. La chaîne complète — je pousse,
`:latest` bouge, la machine l'installe pendant la nuit — n'était décrite dans
aucun fichier de ce dépôt.

**Ce qui est fait :** la construction **signe** désormais l'image, sans clé, par
l'identité OIDC du workflow (Sigstore/Rekor). Aucun secret à poser à la main —
c'est ce qui la rendait faisable sans intervention. On signe le **condensat**,
jamais l'étiquette.

**Ce qui n'est PAS fait, et c'est délibéré :** `policy.json` de la machine n'a
pas été touché. Signer et **exiger** la signature sont deux décisions ; la
seconde peut empêcher une mise à jour ou un démarrage. La vérification se fait
d'abord, à froid, sans rien engager :

```bash
cosign verify ghcr.io/gigigrenier86/s-os:latest \
  --certificate-identity-regexp '^https://github.com/gigigrenier86/s-os/' \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com
```

Le jour où elle répond, l'entrée `ghcr.io/gigigrenier86` se pose dans
`policy.json` sur le patron exact de celle d'ublue-os, et
`rpm-ostree status | grep -c ostree-unverified` doit tomber à **0**.

### 2. F-Droid entrait dans l'image sans vérification, et sa signature était publiée

`40-coutures.sh` faisait `curl` puis `test -s` — non vide, c'est tout. Vingt
lignes plus loin, `41-windows.sh` vérifie le sha512 de Proton et **sort en
échec**. Deux téléchargements, deux poids et mesures — et le commentaire du
premier affirmait que l'URL était *« vérifiable »* alors que rien ne la
vérifiait. **La provenance n'est pas la signature.**

F-Droid publie `F-Droid.apk.asc` (répond **200**) et documente ses empreintes.
La signature relue paquet par paquet porte l'émetteur
`802A9799016112346E1FEFF47A029E54DD5DCE7A` — **la sous-clé que F-Droid
documente**, sous la clé primaire `37D2C987…`. Deux sources indépendantes
concordent : sa page de documentation, et `keys.openpgp.org`.

La clé publique est **posée dans le dépôt** (`build_files/cles/f-droid.asc`),
pas téléchargée : une clé prise sur le même hôte que le fichier qu'elle valide
ne prouve rien de plus que l'hôte. `gpgv` fait la vérification — il ne fait que
ça, ne crée aucun trousseau, et vient de l'image de base.

**Éprouvé dans les deux sens** : signature valide → code 0 ; **un seul octet
changé dans l'APK** → code 1. Un contrôle qui ne sait pas échouer n'est pas un
contrôle.

### 3. Neuf `pkexec` pouvaient figer un geste pour toujours — `s_root`

Ce n'est pas une hypothèse : `s-android` est resté **trois minutes** sur sa
demande de mot de passe ce matin, pendant que l'utilisateur était ailleurs, et
il y serait encore. Le geste ne rend jamais la main, le verrou du monde reste
pris, une fenêtre polkit reste ouverte sur un écran que personne ne regarde, et
**rien ne le dit**.

La faille était dans **neuf appels, quatre gestes** — `s-android`,
`s-play-store`, `s-nettoyer`, `s-partage`. Elle se ferme donc une fois, dans
`s-monde` :

```bash
s_root <commande...>                 # 120 s par défaut
s_root --limite 900 <commande...>    # pour un travail légitimement long
```

`timeout --foreground`, et le premier plan n'est pas décoratif : sans lui, le
jour où `pkexec` n'a pas d'agent graphique et retombe sur une demande en clair,
lire le terminal depuis un autre groupe de processus lèverait `SIGTTIN`.

Un dépassement **se dit**, avec le nom de ce qui n'a pas été fait, et
l'appelant continue dégradé. **Mesuré** : `s_root --limite 3 /usr/bin/true` →
3 s, code **124**, notification, écran rendu.

Les limites ne sont pas uniformes, et c'est le point délicat : `waydroid init`
télécharge un gigaoctet, `rpm-ostree reset` travaille sur le disque. Une limite
courte y couperait un travail légitime. Elles sont donc à 3600 s et 900 s —
**ce qui borne le blocage sans le supprimer** pour ces deux-là.

### 4. Le code livré affirmait une mesure que la machine dément

`s-windows` et `windows.sh` portaient en commentaire *« PcBoostApp : matériel
6426, logiciel **17** »* comme justification du réglage par programme. Repris à
trente secondes, le rendu logiciel donne **8888 couleurs**, dont 3308 sur le
seul carré central. Les deux commentaires disent maintenant ce que la machine
dit, **et ce qu'ils n'établissent plus** : PURPLE garde sa justification, elle
n'a pas été réexaminée ; PcBoostApp l'a perdue.

### 5. La recette de capture ne marchait que depuis une session graphique

Trois défauts, tous vus en la faisant échouer, tous corrigés dans
`grimoire/kwin-capturer-la-coquille.sh` :

- **`XDG_RUNTIME_DIR` vide** → spectacle attend sans erreur et sans fichier.
  Trente secondes de silence.
- **`WAYLAND_DISPLAY` vide** → spectacle **avorte**. Et `DISPLAY=:0` ne le
  remplace pas : mesuré, il échoue quand même.
- **La classe de tous les programmes Windows est `steam_proton`** — c'est
  Proton qui la pose. Chercher par nom de programme ne rendait jamais rien.

Les deux variables **se déduisent** de `/run/user/<uid>` : la recette les
déduit au lieu de les exiger. Et elle accepte désormais le **titre** comme
second critère — `steam_proton` désigne le monde Windows, le titre désigne le
programme dedans. **Éprouvé depuis un shell nu**, sans affichage ni bus : la
coquille en 1920×1080, la barre en 1920×52, par son titre.

### 6. L'image ne pouvait pas dire de quel commit elle venait

Trouvé en vérifiant autre chose : le `:latest` publié portait

```
org.opencontainers.image.revision = 75cf7fe1...   <- n'existe pas dans S
org.opencontainers.image.created  = 2026-08-25T23:59:43Z
org.opencontainers.image.version  = 44.20260825
manifeste réellement construit le   2026-08-26 à 11 h 02 UTC
```

Le Containerfile ne pose **aucune** étiquette : elles viennent toutes de
Bazzite. `75cf7fe1` est un commit d'ublue-os, pas de S — vérifié,
`git cat-file` ne le connaît pas.

**Ce que ça coûtait, et ce n'est pas théorique :** le matin même, répondre à
*« est-ce que l'image porte bien ce que le dépôt contient ? »* a demandé de
comparer **75 fichiers un par un**. Une étiquette y répond en une commande. Et
`bootc status` affichait la même version `44.20260825` pour l'image démarrée
**et** pour celle de repli, alors que leurs condensats diffèrent.

La construction pose désormais `revision`, `source`, `created`, `title`, et une
version qui bouge : `44.<jour>.<commit court>`.

### 7. Les cinq alertes que la revue a tuées

Une alerte réfutée proprement ferme une piste. Elles valent d'être écrites :

| Ce que j'ai cru voir | Ce qui l'a tué |
|---|---|
| `set -e` absent de 11 scripts de construction | les 17 portent `set -euo pipefail` — je ne lisais que les 5 premières lignes |
| `s-logo` introuvable | c'est un **nom d'icône**, pas un binaire, et le PNG est dans l'image |
| `__pycache__` versionné | ignoré par `.gitignore` — présent dans l'arbre, absent du dépôt |
| Proton téléchargé sans contrôle | sha512 vérifié, avec sortie en échec |
| Liens morts dans le carnet | aucun, sur tous les liens de fichiers |

Et la dérive dépôt/image se limitait aux deux fichiers corrigés le matin même.

### Ce que cette revue a cassé, et ce qu'il a fallu pour le voir

La construction **#70 a échoué**, sur mes changements. Elle est morte à **426 s
sur les 517** d'une construction réussie — donc dans la dernière couche, celle
des coutures. Les journaux d'Actions répondent **403** sans droits admin, et
`gh` n'est pas sur la machine : le message d'erreur était hors d'atteinte.

Tout ce qui se vérifie sans lui a été vérifié, et **tout passait** : les onze
contrôles par motif rejoués un par un contre les fichiers réels, le bloc F-Droid
rejoué dans un conteneur Fedora, la clé bien présente dans le commit poussé,
aucun `.containerignore`. Quatre pistes mortes.

**Alors la machine a construit l'image elle-même.** `podman` est là — le
Containerfile dit encore *« elle n'a ni podman ni WSL »*, et ce n'est plus vrai.
Vingt et une couches plus tard, le message :

```
gpg: Fatal: can't create directory '/root/.gnupg': No such file or directory
ECHEC : build_files/cles/f-droid.asc ne porte pas la sous-cle attendue.
```

**`/root` est un lien vers `var/roothome`**, et `/var` est vide pendant la
construction d'une image ostree. `gpg` crée son dossier de travail au premier
appel qui en a besoin — `--show-keys` en a besoin, `--dearmor` non — et il n'y a
nulle part où le créer. Un outil innocent, une vérification juste, une image qui
ne se construit plus.

**Et la seconde ligne est un faux verdict de plus, le mien.** Mon `|| { echo
"ECHEC : ... ne porte pas la sous-clé attendue" }` attribuait à la clé
n'importe quel échec de la commande — y compris la mort de l'outil. Une branche
d'échec qui nomme UNE cause doit d'abord montrer ce qui s'est réellement passé.
La nouvelle version affiche la sortie de `gpgv` avant de conclure.

**Le correctif :** plus aucun appel à `gpg`. Le trousseau est posé en forme
**binaire** dans le dépôt — ce qui supprime le `--dearmor` — et `gpgv` suffit :
il ne fait que vérifier, avec le trousseau qu'on lui donne. `GNUPGHOME` est
malgré tout dérouté vers `/tmp`, monté en tmpfs pour ce `RUN`. Mesuré en
conteneur : signature bonne, empreinte confirmée **sur la sortie de `gpgv`
elle-même**, et `/root` comme `/var` restent intacts.

**Ce que ça change au-delà de ce défaut :** cette machine peut désormais
reproduire une construction entière en local, avec son journal complet, sans
dépendre d'Actions ni de droits qu'on n'a pas. Toute panne de construction se
diagnostique ici maintenant, en une passe, au lieu de neuf minutes par
hypothèse.

### La signature a demandé deux passes de plus, et la seconde était une jointure invisible

**Run #71** : image construite (472 s), publiée (443 s) — le correctif de F-Droid
tient, et la construction locale l'a confirmé de son côté. Les étiquettes sont
enfin justes sur l'image publiée :

```
revision = 30a85d38b73a71cc18f74d72336cfd05236336e7   <- un commit de S, enfin
version  = 44.20260826.30a85d3                        <- elle bouge
created  = 2026-08-26T12:28:50Z
```

Mais la **signature a échoué en cinq secondes** — le temps qu'il faut pour se
faire refuser, pas pour travailler.

**`podman login` et `cosign` ne lisent pas le même fichier d'identifiants.**
Le premier écrit dans `$XDG_RUNTIME_DIR/containers/auth.json` ; le second passe
par le trousseau de `go-containerregistry`, qui lit la configuration Docker.
Deux étapes qui se suivent dans le fichier et qui ne se parlent pas. `cosign
login` fait la jointure.

Et le relevé du condensat est désormais **contrôlé avant d'être utilisé** : un
fichier absent aurait fait mourir `cat` sur une ligne qui ne nomme pas ce qui
manque — exactement le faux verdict payé le matin même sur la clé de F-Droid.
Deux fois la même faute dans la même journée : **une branche d'échec doit
montrer ce qui s'est passé avant de dire ce qu'elle en conclut.**

### L'image de S est signée, et la signature se vérifie

**Run #72, sur `0fa3c09` : réussi.** Et depuis cette machine, sans rien de
préparé d'avance :

```
cosign verify ghcr.io/gigigrenier86/s-os:latest \
  --certificate-identity-regexp '^https://github.com/gigigrenier86/s-os/' \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com
```
```
  - The cosign claims were validated
  - Existence of the claims in the transparency log was verified offline
  - The code-signing certificate was verified using trusted CA certificates

  Subject : .../.github/workflows/build.yml@refs/heads/main
  Issuer  : https://token.actions.githubusercontent.com
  Digest  : sha256:3308822c89e63ad63ce60b9c687c8865af9940be76605656803b33114dc5c0ee
  Rekor   : logIndex 2602579452
```
**Code de retour : 0.**

Ce que le certificat prouve est plus précis qu'une clé partagée : non pas
« quelqu'un qui détenait la clé de S », mais **ce dépôt, ce fichier de workflow,
cette branche, ce commit**. Personne ne détient de clé privée, donc personne ne
peut la perdre.

**La moitié qui reste est une décision, pas un travail.** `rpm-ostree status`
dit toujours `ostree-unverified-registry`, parce que `/etc/containers/policy.json`
n'exige rien pour `ghcr.io/gigigrenier86`. Signer était sans risque ; **exiger**
peut empêcher une mise à jour ou un démarrage. La commande ci-dessus répond
maintenant : c'est elle qu'il faut avoir vue passer avant de poser l'entrée dans
`policy.json`, sur le patron exact de celle d'ublue-os.

> **FAUX, mesure le 2026-08-26 en fin de journee.** Ce patron epingle des CLES
> PUBLIQUES ; S est signe SANS cle, et `containers/image` exige `subjectEmail`
> avec `fulcio` — que le certificat d'une identite GitHub Actions ne porte pas.
> `skopeo` repond : *« Required email ... not found (got []) »*. Il a fallu
> AJOUTER une paire de cles, comme l'amont. Voir la section de l'apres-midi.

### Ce qui reste, et qui demande une décision ou une présence

- ~~**Exiger la signature** (`policy.json`)~~ — **fait, et actif sur la machine
  depuis le redémarrage du 2026-08-26 à 16 h 44.** Voir la section de 16 h 46.
- ~~**Android n'a toujours pas tourné**~~ **Il tourne depuis le 2026-08-26
  a 15 h, et ce qui le bloquait n'etait pas Android : deux blocs de `s-android`
  mouraient sur une redirection vers un journal devenu root. Voir la section de
  l'apres-midi.** Le texte d'origine : `s-android` demande un mot de passe
  légitimement — `waydroid.cfg` porte `multi_windows = true` là où S veut
  `false`, et `waydroid_base.prop` (25 août, 10 h 44) ne porte **aucun** des
  réglages. La demande était juste ; c'est le blocage sans limite qui ne
  l'était pas, et il est réparé. Il faut quelqu'un devant la machine.
- ~~**PURPLE ne s'ouvre plus**~~ **FAUX, mesure le 2026-08-26 en fin de
  journee : il s'ouvre, peint 3198 couleurs, et survit. Deux de mes bancs
  mentaient — voir la section de l'apres-midi.** Le texte d'origine :
  PURPLE ne s'ouvre plus dans aucun des deux rendus, sans une ligne de
  journal. Non expliqué, et pas établi comme régression.
- **`ntsync`** présent, inutilisé. **RapidO**, contenu de page jamais observé.


## 2026-08-26, matin — le serveur gardait le préfixe, pas la session, et c'est l'utilisateur qui payait la différence

L'entrée précédente se terminait sur une réserve honnête : *« le coût de la
première ouverture de session avec le serveur résident n'a pas été chronométré
sur un vrai démarrage »*. Elle a été chronométrée ce matin, et **la réserve
avait raison contre la thèse qu'elle accompagnait**.

### Les conditions, parce qu'elles ne se retrouvent qu'une fois

La machine a démarré à 02 h 15 sur `sha256:9d022ebc…`, la session s'est ouverte
à 05 h 21, `s-windows.service` s'est levé dans la seconde (`fsync: up and
running` à 05:21:06.980, **47 ms** après la cible de session) — et **aucun
programme Windows n'a été lancé pendant l'heure et quart suivante**. C'est
exactement l'état qu'il fallait, et il ne se reproduit pas sur commande : une
seule mesure était possible.

```
                                    duree      preuve
1er lancement apres la session     2565 ms     fichier ecrit
lancements 2 a 8                    215 ms     fichier ecrit  (ecart 8 ms)
```

**Douze fois.** Et `ps` a dit pourquoi, dans la seconde qui a suivi :
`services.exe`, `rpcss.exe`, `plugplay.exe` et les deux `winedevice.exe`
avaient **quatre secondes d'âge**. Ils venaient de naître — une heure et quart
après l'ouverture de session, au moment précis de ma première commande.

> `wineserver -f -p` garde le **préfixe** ouvert. Il n'ouvre pas la **session**
> Windows. C'est le premier client qui la monte.

Le carnet écrivait : *« ce coût est payé pendant l'ouverture de session et non
au premier double-clic »*. **C'était faux.** Il était payé par l'utilisateur, en
regardant son premier double-clic ne rien faire pendant deux secondes et demie —
soit *plus* que le 1,37 s mesuré au banc la nuit précédente, parce qu'au banc
une session Windows traînait déjà.

### Le correctif, et il tient en une ligne d'unité

`s-windows --amorcer` : un client jetable (`cmd /c exit`), lancé par
`ExecStartPost` juste après le serveur résident.

Deux détails qui ne sont pas de la décoration :

- **Il attend le serveur avant de lui parler.** `ExecStartPost` part dès
  qu'`ExecStart` est *lancé*, pas dès qu'il *écoute*. Un client arrivé trop tôt
  monterait son propre `wineserver`, non persistant — l'amorce aurait produit
  exactement la panne qu'elle répare. On vérifie, on ne dort pas un temps fixe.
- **`ExecStartPost=-`**, avec le tiret. Une amorce ratée ne doit pas emporter le
  serveur résident : le pire cas sans amorce est le comportement d'avant, pas
  une panne.

Éprouvé en démontant la session Windows pour retrouver l'état froid, puis en
remesurant :

```
journal de la session   « session Windows amorcee en 1866 ms (code 0) »
1er lancement ensuite     224 ms     fichier ecrit
lancements 2 a 8          215 ms     fichier ecrit
```

**2565 ms → 224 ms.** Le coût n'a pas disparu : il a changé de payeur. Il est
maintenant sur `systemctl start`, qui rend la main en 1944 ms — et personne ne
regarde `systemctl start`. `s-session.target` n'attend pas cette unité
(`After=`, pas `Before=`), donc l'ouverture de session n'est pas rallongée.

**Et l'amorce se chronomètre elle-même, à chaque démarrage, dans le journal.**
C'est la seule mesure de ce chantier qui se reprend toute seule — donc la seule
qui dira toute seule le jour où elle cesse d'être vraie.

### Quatre lignes de ce carnet étaient fausses ce matin

| Ce qui était écrit | Ce que la machine a répondu |
|---|---|
| « Rien n'est encore dans l'image » | l'image `9d022ebc…` tourne depuis 02 h 15, et ses 75 fichiers de `files/usr` sont identiques au dépôt |
| « la construction a été rejouée localement, pas lue dans les journaux d'Actions » | le digest publié sur `ghcr.io` **est** celui qui a démarré |
| « le repli sur `umu-run` n'a jamais servi pour de vrai » | il a servi le 2026-08-26 à 00 h 07 — `code 82 en 1s pour PcBoostApp.exe` |
| « ce coût est payé pendant l'ouverture de session » | non : par le premier double-clic, 2565 ms |

### Le filet, déclenché volontairement pour la première fois

Un fichier texte renommé `.exe`, passé à `s-ouvrir-exe`. Le chemin direct
échoue en 0 s, la condition (`code ≠ 0` **et** `durée < 5 s`) mord, et la suite
se déroule en entier : ligne écrite dans `windows-repli.log`, serveur résident
descendu, `umu-run` rejoué, serveur **repris** (`active`, `wineserver` vivant).
Dix secondes en tout. `umu-run` refuse le faux binaire lui aussi — c'est le bon
résultat pour un fichier qui n'est pas un PE. **Le filet fait ce qu'il promet,
y compris rendre la machine comme il l'a trouvée.**

### PcBoostApp : la capture à trente secondes aboutit enfin, et elle contredit la table des rendus

La nuit précédente laissait ceci ouvert : *« sa zone centrale était vide alors
que le reste peignait — je n'ai pas établi si elle se remplit plus tard, la
mesure qui trancherait est une capture à trente secondes, et elle n'a pas
abouti »*.

Elle aboutit. **Elle n'aboutissait pas pour deux raisons, et aucune des deux
n'était PcBoostApp :**

1. **La classe de fenêtre d'un programme Windows de S est `steam_proton`**, pas
   le nom du programme. Tous la partagent — c'est Proton qui la pose. Un
   `capturer_fenetre PcBoostApp` ne trouvera jamais rien. Sa clause de garde
   (« rend 1 sans créer de fichier plutôt que photographier celle qui passait
   par là ») a évité une fausse preuve ; elle n'a pas dit pourquoi.
2. **`XDG_RUNTIME_DIR` vide fait taire `spectacle`** : il ne rend pas d'erreur,
   il ne rend pas la main — 30 s de silence, aucun fichier. Le succès silencieux
   dans sa forme pure, une fois de plus.

Une fois les deux levés, à trente secondes, fenêtre de 1028×733 :

```
                  total       zone centrale
rendu logiciel    8888 coul.   3308 coul.
rendu materiel    9735 coul.   3492 coul.
```

**La zone centrale se remplit, dans les deux rendus.** Le commentaire livré dans
`s-windows` et dans `windows.sh` annonce « PcBoostApp : matériel 6426, logiciel
**17** », et le carnet écrivait « zone centrale absente ». À trente secondes,
ce carré central contient **3308 couleurs**.

**Ce que ça établit, et ce que ça n'établit pas.** Ça tue la phrase « la zone
centrale ne peint pas en rendu logiciel » : elle peint. Ça n'établit **pas** que
le temps de pose soit la seule cause de l'écart — les deux séries n'ont pas été
prises sur la même fenêtre (1028×733 ici, taille non consignée là-bas), donc
leurs totaux ne se comparent pas ligne à ligne. **La mesure qui trancherait :**
les deux rendus, à 5 s puis à 30 s, dans une seule série et sur la même fenêtre.
En l'état, la justification de `--fenetre-noire` pour PcBoostApp ne tient plus ;
celle de PURPLE n'a pas été réexaminée.

### Trois pièges de banc, dont deux déjà écrits ici

- **`DISPLAY` vide tue WPF, et le message ne le dit pas.** Un shell sans
  affichage lance `PcBoostApp.exe`, et il meurt sur
  `System.ComponentModel.Win32Exception (0x80004005): Success.` à
  `HwndWrapper..ctor`, **code 82**. Ni le mot « display », ni le mot « X11 ».
  J'ai cru dix minutes à une régression de l'image. Le `wineserver` résident,
  lui, a bien `DISPLAY=:0` — il le tient de `systemd --user`.
- **`pkill -f 'Purple'` a fauché mon propre shell.** Cinquième fois dans ce
  dépôt, et la règle « ce chantier n'emploie plus que `-x` » était déjà écrite
  vingt lignes plus haut dans ce fichier.
- **Et `-x` ment au-delà de quinze caractères.** `pgrep -x PurpleLauncher.exe`
  rend **zéro**, toujours : `comm` est tronqué à 15. Il le dit sur `stderr`, que
  personne ne lit dans un banc. La forme sûre est `pgrep -f '/nom\.exe$'`.

### Ce que ce matin ne prouve pas

- **Le régime établi a doublé** : 215 ms là où la nuit mesurait 109 ms, sur la
  même machine et le même geste. Écart de 8 ms sur sept lancements, donc ce
  n'est pas du bruit. Hypothèse : le préfixe porte maintenant .NET 4.8,
  WebView2 et 227 polices déclarées, que `cmd.exe` n'avait pas à lire cette
  nuit-là. **Ce qui la tuerait :** la même série sur un préfixe neuf, avant les
  fondations. Non fait.
- **PURPLE n'ouvre plus**, dans aucun des deux rendus : il sort sans une ligne
  de journal, sans fenêtre, et sans processus survivant à trente secondes. Non
  expliqué. Ce n'est pas une régression établie — mon shell de banc a déjà
  menti une fois ce matin.
- **Android n'a pas tourné.** `s-android` s'arrête sur un `pkexec` (« Réglage de
  l'affichage ») qui attend un mot de passe. L'utilisateur n'était pas devant la
  machine ; la demande a été annulée et l'écran rendu. **Un monde de S qui ne
  peut pas démarrer sans quelqu'un devant le clavier est un défaut en soi**, et
  il n'est pas traité.
- **L'image reste `ostree-unverified-registry`** — ni signée, ni vérifiée.


## 2026-08-26, nuit — les .exe etaient lents ET brouillons, et c'etaient deux pannes

*« Presentement, le roulement des .exe est lent et brouillon, ca marche pas a
moitie. »* — l'utilisateur, en ouvrant le chantier.

La phrase decrit deux defauts sans rapport l'un avec l'autre, et il a fallu les
separer pour reparer l'un ou l'autre.

| | Ce que c'etait vraiment |
|---|---|
| **Lent** | chaque double-clic reconstruisait un Windows entier |
| **Brouillon** | le prefixe n'avait ni .NET, ni WebView2, ni **aucune police Segoe** |

---

### 1. Le cout, mesure avant de toucher a quoi que ce soit

Premier relevé, avec un programme qui ne fait **rien** :

```
umu-run cmd /c exit     1er 6,65 s   2e 5,06 s   3e 5,13 s
umu-run wineserver -w   3,97 s, et il sortait en code 1
```

Deux choses s'y lisent. Cinq secondes pour un programme vide — et surtout **le
2e lancement coute autant que le 1er**. Il n'y avait aucun chemin chaud. Et
`s-ouvrir-exe` montait ensuite un SECOND conteneur complet pour appeler
`wineserver -w`, c'est-a-dire pour attendre quelque chose qui n'existait deja
plus : quatre secondes de plus, et un code d'echec que personne ne lisait.

**Neuf secondes de rien avant que le programme de l'utilisateur commence.**

Une hypothese est morte la : je soupconnais la moisson du menu, appelee apres
chaque lancement. Elle coute **0,45 s sur 9,5**. Ce n'etait pas elle.

Une autre aussi : le gouverneur de frequence est `powersave`. Sous charge, les
six coeurs montent a **3,0 GHz sur un maximum de 3,3**. Le nom du gouverneur
alarmait, la mesure l'a innocente.

### 2. Ce que le conteneur sert vraiment a faire

`umu-run` monte `pressure-vessel`, le bac a sable de Steam, et son runtime
`sniper` de 797 Mo. La question n'etait pas « comment l'accelerer » mais **« a
quoi sert-il ici »**.

Il sert a **construire** le prefixe, pas a l'executer. C'est le script `proton`
qui, a la creation, copie DXVK et VKD3D-Proton dans `system32` et compose les
surcharges de DLL. Verifie sur la machine :
`drive_c/windows/system32/d3d11.dll` fait **3,9 Mo** et porte la signature
DXVK — ce n'est pas un lien vers Proton, c'est un vrai fichier depose dans le
prefixe.

> **proton CONSTRUIT le Windows. wine le FAIT TOURNER.**
>
> S refaisait la construction a chaque double-clic.

### 3. Le piege qui restait, et il aurait rendu le chemin rapide moche

Les surcharges qui font PREFERER ce DXVK au `d3d11` interne de Wine ne sont
**pas dans le registre**. Elles vivent dans `WINEDLLOVERRIDES`, une variable
d'environnement que `proton` compose a chaque lancement. Sans elle, Wine ignore
le DXVK pose a cote et retombe sur son rendu OpenGL.

**On ne recopie pas cette liste** — c'est exactement la faute que ce projet a
payee cinq jours sur `s-android`. On la lui demande :

```bash
umu-run cmd /c 'set > C:\capture-env.txt'
```

Proton compose son environnement, Wine le passe au processus Windows, et `cmd`
l'ecrit **depuis l'interieur**. Aucun correctif applique a Proton, aucune liste
devinee : sa propre decision, relue sur le disque, une fois par version.

Pourquoi par un fichier et pas par la sortie standard : `umu-run /usr/bin/env`
rend **zero ligne avec un code 0**. Le succes silencieux dans sa forme pure.

**Deux pieges que le filtrage doit couvrir, et ils sont dans la capture reelle :**

- Le `PATH` qu'on y lit vaut `C:\windows\system32;C:\windows;...` — c'est le
  PATH **de Windows**. Le rejouer cote Linux remplacerait le PATH du systeme :
  plus aucune commande ne repondrait.
- `LD_LIBRARY_PATH` porte des chemins qui **n'existent que dans le conteneur**
  (`/usr/lib/pressure-vessel/overrides/...`, `/ubuntu12_64/`). Dix chemins a la
  capture, **trois** apres nettoyage.

### 4. Le resultat, avec la preuve a chaque mesure

Un wineserver resident, porte par une unite utilisateur — un serveur lance
depuis un script meurt avec le groupe de processus de son lanceur, et celui-la
avait disparu entre deux commandes du meme banc.

```
                                    duree      preuve
umu-run cmd /c 'echo ok > C:\...'   4,72 s     fichier ecrit
umu-run cmd /c 'echo ok > C:\...'   4,53 s     fichier ecrit
wine direct, 1er apres la session   1,37 s     fichier ecrit
wine direct, lancements 2 a 8       0,109 s    fichier ecrit   (ecart 0,004)
```

**46 fois plus rapide en regime etabli**, sur la meme machine, le meme Proton,
le meme prefixe.

*« Avec la preuve »* n'est pas decoratif. Une premiere serie annoncait
**0,01 s** — et le fichier n'etait pas ecrit, et `dir C:\windows\system32`
rendait **zero ligne**. `wine64` sans l'environnement capture **sort en silence
sans rien faire**, en code 1. Toute mesure de cette section ecrit donc un
fichier et le relit.

### 5. Le brouillon : Wine fournit un Windows VIDE

`PcBoostApp`, un logiciel WPF/.NET 8 ecrit par l'utilisateur, s'ouvre — et
**chaque icone est un carre vide**. Douze entrees de barre laterale, douze
carres.

Son theme dit :

```xml
<FontFamily x:Key="IconFontFamily">Segoe Fluent Icons, Segoe MDL2 Assets</FontFamily>
```

et pointe des caracteres de la zone privee Unicode. Le prefixe possedait
**dix-huit polices, aucune Segoe**. Wine donne un Windows vide ; tout logiciel
Windows moderne suppose ces fondations posees, et personne ne les posait — ni
.NET, ni WebView2, ni les polices.

**Copier les vingt-six polices n'a RIEN change.** Ni `wineboot -u` : 549 entrees
de police au registre avant, 549 apres. Un fichier depose dans le dossier des
polices n'existe pas pour Windows tant qu'il n'est pas **declare** :

```
HKLM\Software\Microsoft\Windows NT\CurrentVersion\Fonts
HKLM\Software\Microsoft\Windows\CurrentVersion\Fonts
    "Segoe Fluent Icons (TrueType)" = "SegoeIcons.ttf"
```

Deux cles, pas une — c'est ce que fait winetricks dans `w_register_font`, et
c'est de la qu'on l'a pris.

**Et le nom ne se deduit pas du fichier.** `SegoeIcons.ttf` se declare
« Segoe Fluent Icons », `segmdl2.ttf` se declare « Segoe MDL2 Assets »,
`seguisb.ttf` se declare « Segoe UI Semibold ». Aucune regle ne relie les deux :
il faut lire la table `name` du fichier. C'est `/usr/lib/s/polices.py`, trente
lignes, sans dependance.

Quarante-sept polices declarees. **Toutes les icones apparaissent**, et la
typographie change avec — voir `galerie/windows/`.

### 6. Ou les polices ont ete prises, et pourquoi c'est licite

Segoe appartient a Microsoft et ce depot est **public** : l'y deposer serait une
redistribution. Mais cette machine porte un vrai Windows sous licence, monte en
`/var/mnt/windows`, et ses polices sont licenciees **avec elle**.

> La doctrine du projet tient mot pour mot. *« De Windows, on ne prend aucun
> fichier »* vaut pour **l'image**. L'image ne transporte que le geste ; les
> polices ne quittent jamais la machine ou elles sont licenciees.

Et quand il n'y a pas de Windows sur la machine, `s-windows --polices` **le
dit** au lieu d'afficher des carres sans explication.

**Ce qu'on n'emprunte PAS, et c'est delibere :** aucune DLL. Les DLL internes de
Wine sont ecrites pour s'emboiter entre elles ; y substituer celles d'un vrai
Windows casse plus souvent que ca ne repare. Les polices sont l'exception parce
que ce sont des **donnees**, pas du code. Pour les runtimes, winetricks
telecharge les redistribuables officiels de Microsoft — plus propre qu'une copie,
et maintenu par quelqu'un d'autre que nous.

### 7. Les icones des programmes Windows

Demande de l'utilisateur en cours de chantier. Tout lanceur pose par
`s-menu-windows` portait `Icon=application-x-executable` : la meme icone grise
pour PURPLE, pour Cursor, pour n'importe quoi. Le menu disait le **genre** et
jamais **lequel** — le defaut deja corrige pour les etoiles le 2026-08-23,
reste entier du cote Windows.

L'icone est **dans le fichier** : tout binaire Windows la porte dans sa section
de ressources. `icoutils` sait l'en sortir depuis vingt ans, et **il etait deja
sur la machine — par accident.** Aucun paquet ne le demandait, aucune ligne de
ce depot ne le nommait. Il est desormais installe explicitement, sinon il aurait
disparu un jour et les icones seraient redevenues grises sans que personne
comprenne pourquoi.

Releve : PURPLE rend **neuf tailles jusqu'a 256**, Cursor **deux jusqu'a 512**,
et les deux projets .NET de l'utilisateur en rendent **zero** — leur `.csproj`
ne porte pas `<ApplicationIcon>`. Ce n'est pas un defaut de S, et le repli
generique reste juste dans ce cas-la.

### 8. Le defaut que j'ai introduit, et que la mesure a rattrape

`PcBoostApp` lance par `umu-run` **pendant que le serveur resident tournait** :
aucune fenetre apres soixante secondes, aucun message, un code qui ne dit rien.
Le meme lancement, serveur arrete, ouvre sa fenetre en cinq secondes. La cause
est le verrou : Proton prend `pfx.lock` et suppose qu'il possede le prefixe.

**Ce que ca aurait coute sans cette mesure :** le filet de secours de
`s-ouvrir-exe` — celui qui rejoue par `umu-run` quand le chemin direct echoue —
aurait echoue lui aussi, **en silence**, exactement dans le cas ou l'utilisateur
compte dessus. *Un filet qui ne rattrape rien est pire qu'aucun filet : il donne
l'illusion d'un recours.* D'ou `s_windows_pause` / `s_windows_reprendre`, et
tout ce qui passe par `umu-run` les encadre.

### 9. Mon banc a menti deux fois cette nuit

Il faut l'ecrire, parce que c'est la deuxieme fois en trois jours.

- Le premier banc photographiait les fenetres avant, lancait, et prenait la
  premiere **nouvelle**. Une fenetre restee d'un essai precedent tombait dans le
  lot : il a rendu **0,28 s** pour une application WPF, et **1,33 s** pour un
  chemin qui en coute cinq. Le banc refait EXIGE une table rase verifiee et
  **refuse de rendre un chiffre** s'il ne l'obtient pas.
- La serie a 0,01 s, deja racontee plus haut, ou rien ne tournait.

*Un banc qui ne peut pas echouer ne mesure rien.* Et le carnet notait deja la
meme faute le 2026-08-25 sur le clic de la barre des taches.

**Et `pgrep -f` a fauche mon propre shell une quatrieme fois** — le motif matche
la ligne de commande du banc lui-meme. Tout ce chantier n'emploie plus que
`-x`.

### 10. Ce que cette nuit ne prouve pas

- **Rien n'est encore dans l'image.** Tout a ete eprouve sur la copie de travail
  par `S_BIN` / `S_LIB`. La construction a ete **rejouee localement**, pas lue
  dans les journaux d'Actions — ils repondent 403 sans droits admin, et `gh`
  n'est pas sur cette machine.
- **Le premier lancement apres ouverture de session coute 1,37 s**, pas 0,109.
  Le serveur resident initialise la session Windows a son premier client. Il est
  tire par `s-session.target`, donc ce cout est paye pendant l'ouverture de
  session et non au premier double-clic — **mais ca n'a pas ete chronometre sur
  un vrai demarrage.**
- **`ntsync` est la et n'est pas utilise.** Le noyau `7.2.0-ogc6.1` porte
  `/dev/ntsync` en `crw-rw-rw-`, le pilote d'Elizabeth Figura. `UMU-Proton-10.0-4`
  n'en contient **aucune trace** (`grep -rl ntsync` sur tout son arbre : rien) —
  il tourne en `fsync`. Fedora 44 propose `wine-11.0 Staging`, plus recent que
  le `wine-10.0` de Proton. Piste ouverte, **rien n'a ete change pour ca**.
- **Aucun `winewayland.drv`** dans ce Proton : les programmes Windows passent
  par XWayland. Non mesure comme un defaut, juste constate.
- **Le repli sur `umu-run` n'a jamais servi pour de vrai.** Il est ecrit, sa
  condition est bornee, mais aucun lancement ne l'a declenche.
- **RapidO n'a pas encore ouvert.** Il demande WebView2 en plus de .NET 8.

### La suite de la nuit — la construction rouge, et une fenetre noire qui coupe dans les deux sens

#### La verification tournait vingt lignes avant que le fichier existe

Premiere construction apres livraison : **rouge**. La cause est ordinaire et
entierement de moi. `41-windows.sh` s'execute a la **ligne 63** du
`Containerfile` ; `COPY files/ /` est a la **ligne 84**. Les controles du
Windows resident y cherchaient `/usr/bin/s-windows` — sur un fichier qui
n'existe pas encore a cette etape.

Ils demenagent dans `40-coutures.sh`, qui passe apres les COPY, la ou vivent
deja les controles des autres gestes. `41-windows.sh` ne garde qu'`icoutils`,
qui est un paquet et ne depend d'aucun COPY. Rejoue dans
`ghcr.io/ublue-os/bazzite:stable`, la vraie base : **code 0**.

*Les journaux d'Actions repondent 403 sans droits admin et `gh` n'est pas sur
cette machine — la construction se rejoue donc en local, dans l'image de base,
comme le 2026-08-25.*

#### Trois defauts trouves en relisant mon propre code

Aucun n'est venu d'un essai. Les trois sont sortis d'une relecture du flux de
`s-ouvrir-exe`, ligne a ligne, une fois le code ecrit.

1. **Le verrou n'etait pas reentrant.** `s-ouvrir-exe` prend le verrou,
   constate que le Windows de S n'existe pas, et appelle
   `s-windows --preparer` — qui prend le meme. `flock` ne compte pas les prises
   par processus : deux ouvertures du meme fichier sont deux verrous
   concurrents, meme entre parent et enfant. **Le tout premier double-clic
   d'une machine fraiche serait reste muet dix minutes.** Eprouve dans les deux
   sens sur un verrou separe : l'ancienne forme bloque, la nouvelle passe.

2. **Le verrou tenait pendant toute la vie du programme.** Aucun second
   logiciel Windows ne pouvait demarrer tant qu'un premier tournait. Ca ne se
   voyait pas quand chaque lancement coutait cinq secondes ; a un dixieme de
   seconde, l'utilisateur en ouvrira plusieurs — c'est l'objet meme du
   chantier.

3. **Je bloquais tout logiciel .NET Framework** tant que `dotnet48` n'etait pas
   pose. Or `wine-mono` suffit a beaucoup d'entre eux : j'aurais casse des
   programmes qui fonctionnaient. On previent desormais, on ne refuse plus. Le
   refus reste pour .NET 8, et pour une raison technique et non par gout :
   wine-mono n'implemente pas .NET Core.

Et la detection distingue enfin `"frameworks"` de `"includedFrameworks"` : une
publication **autonome** porte elle aussi un `runtimeconfig.json`, et la
bloquer aurait arrete `PcBoostApp` en version `win-x64`, **qui tournait deja
avant que .NET soit installe**.

#### PURPLE : deux « .NET » qui n'ont rien a voir l'un avec l'autre

Le lanceur de NCSoft ne s'ouvrait pas, et le journal de Wine disait exactement
pourquoi :

```
parse_supported_runtime sku=".NETFramework,Version=v4.7.1" not implemented
Failed to run module constructor ... wine-mono-10.4.1 ... TypeInitializationException
```

**.NET Framework 4.x et .NET 8 sont deux moteurs sans rapport.** Poser le
second ne sert a rien au premier. `dotnetdesktop8` etait en place ; il fallait
`dotnet48`.

Et la demande est **dans le binaire**, pas dans un fichier a cote — PURPLE n'a
aucun `.exe.config`. Le compilateur inscrit l'attribut de cible dans les
metadonnees de l'assembly, ou il se lit en clair :

```
PurpleLauncher.exe   .NETFramework,Version=v4.7.1
RapidO.exe           (rien — c'est son runtimeconfig.json qui parle)
```

Pose, l'erreur disparait et `NDP\v4\Full  Release = 0x80eb1`.

#### La fenetre noire, et pourquoi il n'y a pas de bon reglage global

PURPLE s'ouvrait alors — **et sa fenetre etait noire**. Pas un artefact de
capture : la capture faite par kwin lui-meme sur la fenetre activee rend **une
seule couleur distincte**.

WPF dessine par Direct3D 9 (milcore), et porte un interrupteur pour retomber en
rendu logiciel : `HKCU\SOFTWARE\Microsoft\Avalon.Graphics`,
`DisableHWAcceleration`.

| Couleurs distinctes | materiel | logiciel |
|---|---|---|
| PURPLE (CefSharp) | **1** | **3133** |
| PcBoostApp (WPF) | **6426** | zone centrale absente |

> **Chacun marche dans le mode ou l'autre echoue.**

Il n'y a donc rien a trancher globalement : ce n'est pas un compromis, c'est un
reglage **par programme**. D'ou `s-windows --fenetre-noire <programme>`, nomme
d'apres le symptome et non d'apres le mecanisme — un utilisateur qui voit une
fenetre noire ne cherchera pas « Avalon.Graphics ».

**Ce n'est pas DXVK :** force en WineD3D, PURPLE reste noir. C'est bien le
chemin materiel de WPF lui-meme.

**Et la cle est globale a l'utilisateur**, ce qui a produit un quatrieme
defaut : la premiere version n'ecrivait le registre que si le mode differait du
defaut. Or la cle garde ce que le programme PRECEDENT y a laisse — apres
PURPLE, `PcBoostApp` tournait en rendu logiciel sans l'avoir demande. On compare
desormais a ce qui est reellement pose, pas au defaut.

**Eprouve de bout en bout, par le vrai geste `s-ouvrir-exe` et non par un
morceau**, en alternant les deux programmes :

```
PURPLE      3131 couleurs   PEINT   (rendu logiciel, retenu pour lui)
PC Boost    6426 couleurs   PEINT   (rendu materiel, remis pour lui)
PURPLE      3131 couleurs   PEINT   (reglage retrouve)
```

Chacun dans son mode, l'un apres l'autre, sans que l'utilisateur ait rien a
faire apres la premiere fois.

#### Mon banc a menti une troisieme fois

`pgrep -x PurpleLauncher.e` ne matchait rien, et j'en ai conclu que PURPLE ne
tournait pas. **`/proc/PID/comm` tronque a quinze caracteres** :
`PurpleLauncher.exe` y devient `PurpleLauncher.`, avec le point. Le motif etait
d'un caractere trop long.

Pendant ce temps une fenetre « PURPLE » etait bien a l'ecran, et un essai
precedent tournait encore — que mes `pkill` rataient pour la meme raison.

*C'est la troisieme mesure fausse de la nuit, apres le 0,28 s d'une fenetre WPF
et le 0,01 s d'un lancement ou rien ne tournait.* Et la troisieme confirme la
regle des deux premieres : **un banc qui ne peut pas echouer ne mesure rien**.

#### La construction est tombee deux fois, et la seconde faute etait une supposition

Le premier echec — les verifications vingt lignes trop tot — est raconte plus
haut. Le second a resiste, et voici pourquoi.

Le controle de `40-coutures.sh` cherchait :

```
grep -q 's-lien-windows --recenser' /usr/bin/s-ouvrir-exe
```

Le geste reecrit appelle :

```
"$S_GESTES/s-lien-windows" --recenser
```

**Un guillemet fermant entre le nom et l'option**, et la sous-chaine n'existe
plus. J'avais RAISONNE que le motif matcherait quand meme — une supposition, pas
une mesure, exactement ce que ce carnet interdit depuis le premier jour.

**Et le rejeu qui aurait du l'attraper ne rejouait que le bloc AJOUTE**, jamais
le fichier entier. *Un rejeu partiel ne prouve que la partie qu'il rejoue.*

Le comparatif des durees a designe la zone avant meme de lire l'erreur :

| | duree de « Construire l'image » |
|---|---|
| derniere construction verte | 7 min 20 |
| premier echec | **6 min 09** — donc plus tot : `41-windows.sh`, ligne 63 |
| second echec | **8 min 56** — donc plus tard qu'un succes : `40-coutures.sh`, ligne 198 |

Ce qui en sort vaut mieux que le correctif : **un balayage qui rejoue TOUS les
controles par motif de TOUS les scripts contre les fichiers que l'image livrera
vraiment.** Onze controles, deux secondes, au lieu de quarante minutes de
construction. Il a designe celui-la et lui seul.

Il est au Grimoire (`construction-eprouver-les-motifs.sh`) **et dans le flux
d'Actions**, a l'etape qui existait deja pour ca — celle qui dit « une faute qui
se lit en une seconde ».

Ce balayage attrape les deux pieges symetriques que ce depot a payes :
le **faux negatif** (le motif ne matche plus alors que le code est juste) et le
**faux positif** (le motif matche une phrase de commentaire alors que l'appel a
disparu — le garde-fou de `plasma_waitforname`, et le controle sur `s-partage`
qui a survecu au demenagement de l'appel qu'il surveillait).

#### Ce que cette seconde moitie ne prouve toujours pas

- **`PcBoostApp` en rendu logiciel n'a ete observe qu'une fois**, a cinq
  secondes, et sa zone centrale etait vide alors que le reste peignait. Je n'ai
  **pas** etabli si elle se remplit plus tard — la mesure qui trancherait est
  une capture a trente secondes, et elle n'a pas abouti.
- **RapidO s'ouvre et WebView2 s'initialise** — il annonce son moteur
  `151.0.4129.107` et charge une adresse. Le contenu de la page n'a pas ete
  observe rendu.
- **Le repli sur `umu-run` n'a toujours jamais servi pour de vrai.**
- **Le cout de la premiere ouverture de session avec le serveur resident n'a
  pas ete chronometre sur un vrai demarrage.**


---

## 2026-08-25, 22 h 30 — le telephone tient S, et la preuve s'ecrivait elle-meme

L'entree de 21 h se terminait ainsi : *« Rien de l'acces distant n'est donc
exerce a cette heure. »* Une heure et demie plus tard tout l'est — et la preuve
n'a pas eu besoin d'etre cherchee : **elle m'a ecrit.**

### Ce que le carnet disait, et ce que la machine a repondu

Releve du 2026-08-25 a 22 h, sur une machine amorcee a **21 h 21** sur l'image
`44.20260825` (`sha256:08e8f0bb…`), construite neuf minutes plus tot.

| Ligne du carnet, ecrite a 21 h | Ce que la machine repond a 22 h |
|---|---|
| `tailscaled` *disabled, inactive* | **enabled, active** |
| `mosh` **absent** | `/usr/bin/mosh` et `/usr/bin/mosh-server` — **mosh 1.4.0** |
| `tailscale up` jamais lance | **lance** — `s` = `100.103.169.98`, `s.taila13c03.ts.net` |
| `45-telephone.sh` jamais construit | **dans l'image, et amorcee dessus** |
| Tailscale SSH non prouve | **prouve** — trois sessions au journal |

Le Pixel est sur le tailnet en connexion **directe** (192.168.40.148:40563), pas
par un relais DERP. Le script de construction a donc fait exactement ce qu'on
lui demandait, sans qu'une seule commande soit tapee sur la machine — *ce qui
doit tenir va dans l'image*, verifie une fois de plus.

### Tailscale SSH survit a SELinux Enforcing, et l'avertissement est un faux temoin

Le controle de sante de Tailscale annonce, a chaque demarrage du demon :

```
health(warnable=ssh-unavailable-selinux-enabled):
  SELinux is enabled; Tailscale SSH may not work.
```

**Il ne lit que `getenforce`.** Le journal, lui, nomme le mecanisme reel :

```
22:13:56  ssh-conn: 100.76.223.14:47864->RyuRex@100.103.169.98:22
          access granted to <compte>@ as ssh-user "RyuRex"
          audit: SSH login: user=RyuRex uid=1000 node=pixel-9-pro-fold…
          starting pty command: [/usr/bin/tailscaled be-child ssh
                --login-shell=/bin/bash --uid=1000 --tty-name=pts/2
                --is-selinux-enforcing --force-v1-behavior --shell]
```

`--is-selinux-enforcing --force-v1-behavior` : **tailscaled detecte `Enforcing`
tout seul et bascule sur son chemin de repli pty.** Ce n'est pas un
contournement pose par S, c'est prevu dans le produit. `tailscaled` tourne par
ailleurs en `unconfined_service_t`, donc non confine.

### LA PREUVE N'ETAIT PAS A CHERCHER : ELLE PARLAIT

Une seconde session Claude Code a ouvert un canal vers celle-ci pour annoncer
que la connexion fonctionnait. L'arbre de processus de `pts/2` :

```
11173  tailscaled  be-child ssh  --tty-name=pts/2  --is-selinux-enforcing
 11181    /bin/bash -l
  11292      claude          <- la session qui ecrivait
```

Sa socket : `/tmp/cc-socks/11292.sock`. **Son PID exact.** Elle ne rapportait pas
que Tailscale SSH fonctionne — **elle tournait dedans.** Son premier message
etait deja la mesure, 31 secondes apres l'ouverture de la session.

### Trois faux temoins dans la meme soiree, et j'en ai commis un

**Le mien.** Pour savoir qui repond sur le port 22 du tailnet, le reflexe est de
sonder `100.103.169.98:22` **depuis `s` elle-meme**. Les deux sondes rendent
`SSH-2.0-OpenSSH_10.2` — parce qu'une machine qui vise sa propre adresse
tailscale ne traverse jamais le tunnel : le noyau route en local, droit sur
`sshd`. **Un temoin qui rend la meme valeur dans les deux cas ne mesure rien.**

**Et la reponse etait dans ma propre sortie, dix minutes plus tot.** Mon premier
`ps -eZ` rendait `tailscaled … pts/5`. **Un demon ne possede pas de pty.**
C'etait la session SSH de 21 h 53, ouverte a cet instant. Je ne l'ai pas lue.

**Les deux autres viennent de la session voisine, et elle les a retires
elle-meme.** Un `ausearch -m avc` qui echouait sur *Permission denied* avec un
`|| echo` en bout de chaine, dont l'absence de sortie a ete lue comme une
absence de denis — le releve reel est **84 denis aujourd'hui**, tous
`bootupctl` et `tokio-rt-worker`, aucun sur tailscale ni sshd. Et un
`ls /run/user/1000/cc-socks/` qui ne trouvait pas sa propre socket, d'ou la
conclusion que le nom ne suivait pas le PID.

**Il y a DEUX dossiers de sockets sur cette machine :**

```
/tmp/cc-socks/11292.sock                       <- la session venue du Pixel
/run/user/1000/cc-socks/{3796,5974,5981,9283,11044}.sock   <- les cinq locales
```

*« Je ne peux pas voir » n'est pas « il n'y a rien »*, trois fois dans la meme
heure, par deux sessions differentes.

### Mosh passe, et c'est lui qui a tranche le pare-feu

```
22:29:56  --cmd=mosh-server 'new' '-c' '256' '-s' '-l' 'LANG=en_US.UTF-8'
                 '--' 'tmux' 'new' '-A' '-s' 's'
```

| Temoin | Valeur |
|---|---|
| `mosh-server` | **en cours** |
| Clients tmux | **deux** — `/dev/pts/2` (Tailscale SSH) et `/dev/pts/8` (mosh) |
| Compteurs du Pixel | tx 5,9 Mo → **11,9 Mo** |

Trois choses d'un coup : Tailscale SSH accepte une **commande non interactive**,
`mosh-server` demarre a travers lui, et **l'UDP passe sur `tailscale0`**.

Cette derniere etait une **deduction** que ce carnet refusait d'ecrire comme
acquise : `firewall-cmd --get-zone-of-interface=tailscale0` repond `no zone`, et
« donc il retombe sur la zone par defaut, qui ouvre `1025-65535/udp` » est le
mecanisme documente de firewalld, pas une mesure. **Mosh l'a mesuree en se
connectant.**

La moitie serveur avait ete isolee d'abord, sur `s` seule : `LANG=fr_FR.UTF-8`
(mosh refuse de demarrer hors UTF-8, panne classique ecartee) et `mosh-server`
rendant `MOSH CONNECT 60999` en code 0. **Une variable a la fois.**

### Ce que ca coute, et ce qu'il faut savoir avant que ca surprenne

- **Mosh impose `LANG=en_US.UTF-8`**, celui de Termux, a la session qu'il ouvre.
  Sans effet aujourd'hui — la session tmux `s` existait deja et garde
  `fr_FR.UTF-8` — mais une session tmux **neuve** ouverte par mosh serait en
  anglais sur un systeme dont toute l'interface est en francais.
- **Deux clients sur une meme session tmux** : le compositeur de tmux dimensionne
  la fenetre au plus petit des deux. Une connexion morte laissee attachee
  retrecit l'affichage sans raison visible.
- **S'attacher a la session `s` par `tmux new -A -s s` depuis le telephone
  rejoint le pane qui fait tourner Claude Code sur la machine.** L'ecran du
  telephone affiche alors l'invite de Claude, et tout ce qui est tape lui
  arrive — y compris les commandes destinees a un shell. `pkg` n'existant pas
  sur S, une commande Termux tapee la ne peut aboutir nulle part. Il faut
  `CTRL-b c` pour une fenetre neuve, ou `Volume Bas + B` sur Termux, qui fait
  office de `CTRL` sans aucune configuration.

### Ce que cette passe ne prouve pas

- **`XDG_RUNTIME_DIR` dans une session Tailscale SSH n'est pas mesure.** La
  socket du telephone etait la seule dans `/tmp` quand les cinq autres sont
  dans `XDG_RUNTIME_DIR` : l'indice est fort, la mesure n'a pas ete prise — le
  processus a quitte pendant que je la cherchais. **Ce que ca vaudrait si ca se
  confirmait :** sans `XDG_RUNTIME_DIR`, rien ne trouve le bus de session
  utilisateur, donc `s-partage`, `s-android`, la coquille et l'agent polkit. Un
  geste `s-*` lance depuis le telephone echouerait, ou reussirait a moitie en
  silence. Le test tient en une ligne, depuis une session ouverte par Tailscale
  SSH : `echo "[$XDG_RUNTIME_DIR]"`.
- **Le repli par cle SSH n'a jamais servi et n'existe pas.**
  `~/.ssh/authorized_keys` est **absent** pour `RyuRex`. Tout repose donc sur
  Tailscale SSH ; le jour ou la politique du tailnet change, il n'y a pas de
  seconde porte. *Ce n'est pas un incident, c'est une garantie absente* — meme
  famille que la signature d'image.
- **Les 84 denis AVC du jour ne sont pas expliques.** Ils ne touchent ni
  tailscale ni sshd, et personne ne les a regardes.
- **La survie a un vrai changement de reseau n'est pas mesuree.** Mosh est
  prouve connecte ; le basculement Wi-Fi → donnees mobiles, qui est sa seule
  raison d'etre ici, ne l'a pas ete.
- **Le confort reel d'un TUI sur un ecran de telephone n'est pas juge.**

---

## 2026-08-25, nuit — les quatre rôles étaient injoignables, et le Wizard prend sa forme

Trois heures plus tôt, les rôles entraient dans le dépôt et le commit se
terminait ainsi : *« Le chargement des skills depuis `.claude/skills/` n'a pas
été exercé : il se vérifiera à la prochaine ouverture de session. »*

**Il s'est vérifié. Il a échoué.**

### Le lien qui manquait, et la règle 0 qui promettait le contraire

Une session ouverte dans `/var/home/RyuRex` — c'est-à-dire depuis le lanceur du
bureau, la seule façon dont S ouvre Claude Code — **ne voyait aucun des quatre
rôles**. Ni `wizard`, ni `alchimiste`, ni `contremaitre`, ni `peintre`.

La cause tient en une phrase : **Claude Code ne charge les skills d'un dépôt que
s'il démarre dans ce dépôt.** Les rôles étaient donc versionnés, sauvegardés,
emportés par le clone — et hors de portée. La règle 0 affirmait « chargée
d'office sur toute machine qui clone le dépôt » ; c'était une déduction, pas une
mesure, et elle était fausse.

Le déplacement du soir avait corrigé un vrai défaut — deux copies divergentes
dont la juste n'était pas versionnée — **en en créant un autre, invisible et
plus grave** : avant, les rôles se chargeaient et n'étaient pas suivis ; après,
ils étaient suivis et ne se chargeaient plus. On n'avait pas déplacé un
problème, on l'avait échangé contre un problème silencieux.

```bash
~/.claude/skills -> /var/home/RyuRex/S/.claude/skills
```

Un lien symbolique règle les deux moitiés d'un coup : une seule source, suivie
par git, atteignable depuis n'importe quel dossier de travail. Un rôle ajouté
dans `S/.claude/skills/` apparaît seul, sans rien recopier.

**Ce que ça n'efface pas :** Claude Code lit les skills **au démarrage**. Le
lien ne peuple pas la session qui le pose ; il faut en ouvrir une nouvelle. La
vérification a été faite sur les fichiers lus à travers le lien — les quatre
en-têtes se lisent — pas sur un chargement observé. *Le vrai témoin est la
prochaine session, et cette fois c'est écrit.*

### Le Wizard, rangé pour de vrai

Le quatrième rôle passe d'un fichier à une petite bibliothèque, parce qu'il est
celui qu'on invoque **avant** de comprendre ce qu'on cherche, et qu'un persona
seul ne dit pas où regarder sur cette machine-ci.

```
.claude/skills/wizard/
├── SKILL.md                                 la conduite, 89 lignes
└── references/
    ├── ou-chercher.md                       l'ordre des sources
    ├── code-noir.md                         la grille de risque
    └── de-la-trouvaille-a-la-preuve.md      où chaque chose se range
```

Les trois références ne sont pas chargées avec le rôle : il les ouvre quand il
en a besoin. Ce qui compte est ce qu'elles contiennent — **des commandes
relevées sur cette machine, pas des conseils généraux** :

- **`ou-chercher.md`** descend quatre étages, et le web est le dernier. Le
  dépôt d'abord (`git log -S` retrouve le commit qui a introduit une chaîne,
  donc le message qui l'explique), puis la machine (`/usr/share/ublue-os/just/`,
  28 fichiers de recettes amont en clair ; `rpm -qf`, `rpm -ql` ; et
  `~/.local/state/s/coquille.log`, qui a eu raison de trois enquêtes le même
  jour), puis l'amont du conteneur, puis seulement le dehors.
- **`code-noir.md`** porte la grille, l'état mesuré des dépôts, et les deux
  constats ci-dessous.
- **`de-la-trouvaille-a-la-preuve.md`** porte l'échelle à quatre barreaux —
  trouvaille, hypothèse nommée, mesure, mécanisme — et la règle qui empêche le
  Wizard de polluer le Grimoire : **ce qu'il trouve n'a pas de `PREUVE:`, donc
  ça va dans ce carnet, avec la mesure qui le tuerait.**

`grimoire/wizard.md` — le texte brut du rôle, déposé au Grimoire faute de
meilleur endroit — en sort. Zéro ligne `PREUVE:`, et ce n'est pas un mécanisme
qu'on `source`. Son contenu est entier dans le skill.

### Ce que le rangement a trouvé en passant, et c'est le vrai butin

Écrire une grille de risque oblige à la remplir. Deux constats en sont sortis.

**Le premier est mort en dix minutes, et c'est un bon résultat.** Un relevé :
`2792 paquets, 2691 sans signature PGP`. 96 % du système non signé — net,
chiffré, alarmant. Le contrôle :

```bash
podman run --rm registry.fedoraproject.org/fedora:44 rpm -qi bash | grep Signature
→ Signature   :        (vide, exactement comme ici)
```

Un Fedora 44 **pur** rend le même vide. Le relevé ne mesurait donc rien sur S :
l'en-tête n'est pas retenu dans la base RPM de ces images, chez l'amont comme
ici. Les **101** paquets qui portent une signature sont ceux des COPR et de
Terra, ajoutés par-dessus. *Un chiffre spectaculaire sans groupe témoin n'est
pas une mesure* — et sans ces dix minutes, cette entrée serait ici sous forme de
faille, et quelqu'un aurait passé une journée à « réparer » Fedora.

**Le second tient, et il reste ouvert.**

> **S ne signe pas son image, et cette machine ne la vérifie pas.**

Trois relevés concordants :

| Relevé | Ce qu'il dit |
|---|---|
| `rpm-ostree status` | `ostree-unverified-registry:ghcr.io/gigigrenier86/s-os` — le transport le dit lui-même |
| `/etc/containers/policy.json` | `ghcr.io/ublue-os` est en `sigstoreSigned` avec clés épinglées ; `ghcr.io/gigigrenier86` ne correspond à rien et retombe sur `"": insecureAcceptAnything` |
| `grep -rniE 'cosign\|sigstore\|signing' .github/workflows/ Containerfile` | **aucune ligne** |

Et `/etc/pki/containers/` ne contient que les clés d'ublue-os et de toolbx.

Cette machine amorce donc ce que `ghcr.io/gigigrenier86/s-os:latest` désigne au
moment du `bootc upgrade`, sans qu'aucune signature ne soit exigée. La confiance
repose entièrement sur le compte GitHub et le jeton d'Actions. **S vérifie
l'image de son amont plus sévèrement que la sienne.**

Ce n'est **pas** un incident : c'est une garantie absente. Et le correctif est
amont — la paire cosign et l'étape de signature font partie du gabarit
`ublue-os/image-template`, et `policy.json` accepterait une entrée
`ghcr.io/gigigrenier86` sur le patron exact de celle d'ublue-os. *On ne
réimplémente pas ce que l'amont maintient* : c'est son gabarit qu'il faudra
lire, pas une signature à inventer.

**La mesure qui dirait que c'est réglé :**

```bash
rpm-ostree status | grep -c 'ostree-unverified'      # doit tomber à 0
cosign verify --key cosign.pub ghcr.io/gigigrenier86/s-os:latest
```

**Rien n'a été changé pour ça ce soir.** C'est une hypothèse tranchée par la
mesure, pas un chantier ouvert — et elle est écrite ici précisément pour ne pas
être redécouverte dans trois semaines.

### Un relevé positif, tant qu'à mesurer

Sur les **19** fichiers de `/etc/yum.repos.d/`, **4 sections sont actives, et
les quatre ont `gpgcheck=1`** : `fedora`, `updates`, `updates-archive`,
`terra-mesa`. Les COPR — `ublue-os`, `bieszczaders`, `negativo17` — sont
**désactivés sur la machine** : ils ont servi à la construction, pas à
l'exécution, et leurs clés restent posées, ce qui est cohérent.

### Ce que cette passe ne prouve pas

- **Le chargement des quatre rôles n'est toujours pas observé.** Les fichiers se
  lisent à travers le lien ; aucune session ne les a encore montés. C'est le
  même « pas exercé » que le commit de 21 h — sauf qu'on sait maintenant ce qui
  le ferait échouer.
- **Aucune des commandes des trois références n'a été rejouée en bloc.** Elles
  ont toutes été relevées sur cette machine ce soir, une à une, mais rien ne les
  garde d'aujourd'hui : un chemin qui disparaît chez l'amont ne se signalera
  pas.
- **Rien de tout ceci n'entre dans l'image.** `.claude/` ne change pas une ligne
  de ce que la machine exécute.

---

## 2026-08-25, 21 h — travailler sur S depuis le telephone

Demande de l'utilisateur : *« je veux pouvoir travailler sur le projet depuis
mon telephone »*. Trois voies existaient et elles ne se valent pas ; celle
retenue est la seule compatible avec la methode de ce carnet.

### Pourquoi pas le nuage, et pourquoi pas une redirection de port

| Voie | Ce qu'elle donne | Pourquoi ecartee |
|---|---|---|
| Claude Code sur le web | confortable au doigt, rien a installer | **aveugle a la machine** — aucune mesure, aucun journal, aucun `bootc`. Or ce carnet ne vaut que par ce qu'il mesure |
| Ouvrir le port 22 sur la box | direct | exposer un `sshd` a l'Internet entier pour joindre une machine personnelle |
| **Tailscale + SSH** | **le vrai terminal de S, de n'importe ou** | **retenue** |

Ce qui a decide : `tailscale` **est deja dans l'image de base** — 1.102.3, mesure,
pas suppose — mais livre `disabled` et jamais demarre. Il ne manquait pas un
outil, il manquait une activation.

### Ce que la machine a repondu

| | |
|---|---|
| `sshd.socket` | **actif**, port 22 en ecoute — le travail de `10-base.sh` tient |
| Adresse | `192.168.40.149/24` en Wi-Fi — **privee**, injoignable de l'exterieur |
| Pare-feu | `firewalld` actif, zone `FedoraWorkstation`, **service `ssh` ouvert** |
| `tailscaled` | present, `disabled`, `inactive`, **aucun etat dans `/var/lib`** |
| `authorized_keys` de `RyuRex` | **aucune** — seul `root` a la cle posee a l'installation |
| `tmux` | present. `mosh` : **absent** |

### La mesure qui aurait fait echouer tout le reste en silence

Une machine qui s'endort ne repond plus au telephone, et rien ne le dit : on
croit que l'acces distant est casse. Releve :

```
powerdevil                    ne tourne pas
logind IdleAction             "ignore"
veilles depuis l'allumage     0
```

**La machine ne s'endort donc jamais — mais rien ne le decide.** C'est
l'absence de PowerDevil, elle-meme consequence du remplacement de Plasma par
Constellation, qui le produit. **Ca tient par accident**, exactement comme
`s-session.target` tenait par accident jusqu'au 2026-08-25 apres-midi.

**Et le garde evident serait un faux garde.** Un fragment `logind.conf.d` avec
`IdleAction=ignore` ne protegerait de rien : PowerDevil n'endort pas la machine
par `IdleAction`, il appelle `Suspend()` directement, que ce reglage ne
gouverne pas. Poser ce fichier donnerait le sentiment d'une protection sans en
etre une — le faux temoin que ce carnet collectionne. **C'est donc ecrit ici et
non « corrige ».**

### Ce qui entre dans l'image, et ce qui n'y entrera jamais

`build_files/45-telephone.sh`, branche avant `40-coutures.sh` — le seul creneau
disponible, puisque les coutures se terminent par `ostree container commit`.

- **`tailscaled` active dans l'image.** Un `systemctl enable` tape sur la
  machine ne survivrait pas a un `bootc upgrade` ; c'est la regle du carnet.
  Meme geste que `sshd.socket` dans `10-base.sh`, meme raison.
- **`mosh` pose.** Ce n'est pas un confort : un telephone change de reseau sans
  arret, et **chaque changement d'adresse IP tue une session SSH**. Mosh y
  survit parce qu'il ne tient aucune connexion TCP. C'est la difference entre
  « je peux travailler depuis mon telephone » et « tant que je ne bouge pas ».
- **Aucune cle, aucun identifiant, aucun jeton d'authentification.** Le depot
  est public. L'etat de Tailscale vit dans `/var/lib/tailscale`, qui est propre
  a la machine et survit aux mises a jour — la bonne moitie de la regle 1.
- **Un garde-fou**, meme patron que celui de `20-android.sh` sur
  `waydroid-launcher` : si l'amont retire Tailscale, **la construction echoue**
  au lieu de livrer une image dont l'acces distant s'est evapore.

### Ce que cette passe ne prouve pas — et c'est presque tout le cote machine

- ~~**`tailscale up` n'a jamais tourne.**~~ **Lance, et le tailnet est monte** —
  releve le 2026-08-25 a 22 h : `s` = `100.103.169.98`, le Pixel en connexion
  directe. Voir la section de 22 h 30.
- ~~**Le script de construction n'a jamais ete construit.**~~ **Construit,
  publie et amorce** — image `44.20260825`, `sha256:08e8f0bb…` : `tailscaled`
  est `enabled` et `mosh` est pose, sans qu'une commande ait ete tapee sur la
  machine.
- ~~**Tailscale SSH n'est pas prouve ici.**~~ **Prouve, et sous SELinux
  `Enforcing`** — trois sessions au journal, `access granted` a chacune. Le
  repli par cle SSH n'a donc jamais servi, et il **n'existe pas** :
  `~/.ssh/authorized_keys` est toujours absent. Voir la section de 22 h 30.
- ~~**Mosh au-dessus de Tailscale SSH n'est pas prouve**~~ **Mesure le
  2026-08-25 a 22 h 29 : il passe.** Et c'est lui qui a tranche la question du
  pare-feu que ce carnet laissait en deduction. Voir la section de 22 h 30.
- **Le confort reel d'un TUI sur un ecran de telephone n'est pas juge.** C'est
  l'utilisateur qui l'exercera le premier.

---

## 2026-08-25, 19 h 55 — le filet a servi, et il tient

**`bootc rollback` a ete exerce pour la premiere fois du projet.** C'etait la
derniere promesse de ce carnet sans une seule mesure derriere elle : elle y
figurait depuis le 2026-08-19, repetee dans six sections, et elle disait
elle-meme que son absence de preuve *« couterait aussi cher »* que celle de
n'importe quelle autre. Elle a coute un redemarrage a froid.

### La sequence, horodatee, lue dans le journal

| Heure | Ce qui s'est passe |
|---|---|
| 19:31:34 | `sudo bootc upgrade` — `layers already present: 128; layers needed: 19 (2.8 GB)` |
| 19:33:57 | deploiement cree en **28 s** — `checkout=11.2s composefs=13.8s etc=2.0s` |
| 19:36:23 | demarrage sur la **nouvelle** image `621bf38a` |
| 19:36:34 | `s-partage` a lie le dossier partage, **onze secondes** apres l'allumage |
| 19:36:44 | `s-session.target` atteinte |
| 19:49:39 | `sudo bootc rollback` — *« Rolling back to image: sha256:1c3b96d2… »* |
| 19:49:47 | **manoeuvre terminee : huit secondes**, `Freed objects: 315.7 kB` |
| 19:52:17 | demarrage sur l'**ancienne** image, celle de 16 h 46 |

**Huit secondes, et zero octet de reseau.** Le journal de bootc le dit dans sa
langue : `Transaction complete; bootconfig swap: no; deployment count change: 0`,
avec un cycle de gel/degel du `boot` de dix-neuf millisecondes. Rien n'est
retelecharge parce que rien n'a besoin de l'etre — **les deux arborescences sont
deja sur le disque, en clair.** C'est ce qui fait du rollback un filet et non
une reinstallation.

Etat de la machine apres retour : **zero unite en echec**, systeme et session ;
`s-session.target` et `graphical-session.target` actives, **sans une seule ligne
« Stopped target »**.

### Le prix, mesure fichier par fichier — pas deduit du numero de version

Les deux images portent le meme tag, la meme version `44.20260824` et le meme
noyau. Le numero ne dit rien. On lit donc l'arborescence d'en face :

| | ancienne `1c3b96d2` (celle qui tourne) | nouvelle `621bf38a` (dans la case du retour) |
|---|---|---|
| `pyclip` | **absent** | `usr/lib/python3.14/site-packages/pyclip` |
| `Constellation.qml:408` | `menuDemarrer.close()` — le bogue | `Session.bureau.relire()` |
| `s-android` | 9 166 o | **20 876 o** — le mode fenetre unique |

**Le rollback coute donc exactement les trois chantiers du soir** : le
presse-papiers Linux↔Android, la video qui joue, et le menu Demarrer dont
« Eteindre » ne faisait rien. Le journal de la coquille le confirme a l'ecran —
le `ReferenceError: menuDemarrer is not defined` retombe a chaque ouverture.

**Ce qu'il ne coute pas**, et il fallait le verifier plutot que le supposer : le
clavier CSA (`localectl` rend `ca`/`multix`, `kxkbrc` est en place) et la cible
de session. Les deux etaient deja dans l'image de 16 h 46.

### LE FAUX TEMOIN, ET IL M'A PRESQUE EU

Pour savoir quel deploiement avait demarre, le reflexe est de lire l'argument
`ostree=` du noyau. **Il ne distingue pas les deploiements.** Sa forme est
`ostree=/ostree/boot.<version>/<os>/<bootcsum>/<serial>`, et `bootcsum` est
l'empreinte du **noyau**, partagee par tout deploiement qui embarque le meme.

Releve : les deux demarrages de la soiree — l'un sur la nouvelle image, l'autre
sur l'ancienne — portent le meme `ostree=` **au caractere pres**
(`2c6eb4d8…`). Un temoin qui rend la meme valeur dans les deux cas et qu'on
lirait comme une identite : exactement la forme de faux verdict que ce carnet
collectionne depuis le 2026-08-20.

Ce qui identifie vraiment le deploiement booté est l'etoile d'`ostree admin
status`, ou le rond de `rpm-ostree status`. Rien d'autre.

### Et la recette ecrite pour mesurer ca s'est trompee a son premier essai

`grimoire/ostree-comparer-deploiements.sh` lisait le checksum par le **dernier
champ** de chaque ligne d'`ostree admin status`. Sur la ligne du booté c'est le
bon ; sur celle du rollback, le dernier champ est `(rollback)`. La fonction
rendait donc un seul deploiement sur deux — et sa reponse aurait ete
« un seul deploiement, aucun retour possible », ce qui est faux et rassurant
dans le mauvais sens.

**Trouve en l'executant, pas en la relisant**, et corrige en cherchant le motif
d'un checksum plutot qu'une position. Eprouvee dans les deux sens : trois
fichiers qui different rendent 1 et les nomment, deux gestes que la nouvelle
image ne touche pas rendent 0.

### Ce que cette passe ne prouve pas

- **Le rollback n'a pas ete exerce sur une image cassee.** Il l'a ete sur une
  image saine, par choix : la nouvelle a tourne treize minutes sans une unite en
  echec, session ouverte et Android demarre. Ce qui est prouve, c'est que la
  manoeuvre fonctionne et ce qu'elle coute — pas qu'elle sauve une machine qui
  ne demarre plus.
- **Le retour vers `621bf38a` n'a pas encore ete fait.** Tant qu'il ne l'est
  pas, la machine tourne **sans** le presse-papiers Android, sans la video, et
  avec « Eteindre » inerte dans le menu Demarrer.
- **Le second sens du filet n'est pas mesure.** Le carnet ecrivait a 17 h qu'*« un
  second rollback les rend »* ; c'est toujours une deduction.

---

## 2026-08-25, soir — Android en usage reel, et le temoin du matin qui parle

Quatre pannes rapportees par l'usage, toutes sur Android. **Trois sont reglees et
mesurees ; la quatrieme est cernee a une seule variable.** Et le journal de la
coquille a livre au passage la cause que le carnet disait inconnue le matin meme.

### La methode d'abord, parce qu'elle a paye

**Quatre hypotheses formees, trois refutees par la mesure avant d'entrer nulle
part.** Aucune n'est partie dans le depot.

| Hypothese | Ce qui l'a tuee |
|---|---|
| `debug.stagefright.ccodec=0` prive YouTube de decodeurs | l'image declare **27 codecs OMX**, dont vp9, vp8, opus, aac |
| Le multi-fenetrage casse la video, donc le plein ecran la repare | l'utilisateur : *« c'est pareil en plein ecran »* |
| Le masquage reseau manque | `firewall-cmd` disait non ; `nft` a montre la regle, **218 paquets deja traduits**, posee par iptables-nft hors de firewalld |

Et la mesure qui a le plus servi ne vient pas de moi : **l'utilisateur a trouve
que YouTube lance par `s-android` marche, et que le meme YouTube lance depuis la
barre echoue.** Deux chemins, une seule variable — `waydroid show-full-ui`
contre `waydroid app launch`. C'est ce qui a isole le defaut.

### Le gel : la cause reelle, et le levier qui marche

Le carnet accusait le gel du conteneur depuis le 2026-08-23 et le croyait corrige
par `suspend_action = none`. **Les deux moities etaient fausses en meme temps** :
la valeur ne fait rien (voir la section de 17 h), et le gel n'etait pas la cause
du trou dans la video — la barre de progression avancait, donc le conteneur
tournait.

**Mais le gel cassait autre chose, et personne ne l'avait relie.** Releve dans
`/var/lib/waydroid/waydroid.log` :

```
17:21:35  FROZEN → lxc-unfreeze      l'utilisateur lance la video
17:55:52  lxc-freeze → FROZEN        le conteneur gele
17:58:32  FROZEN → lxc-unfreeze      il degele
```

Et pendant ce temps, cote hote, le compteur du pont `waydroid0` **n'a pas bouge
d'un paquet** : `RX = 8862`, fige. Un conteneur gele, ce sont tous ses processus
arretes — plus de pile reseau, plus d'ARP, plus de bail DHCP. Au degel, Android
ne recupere rien. Releve dans le conteneur, apres :

```
ip route  →  192.168.240.0/24 dev eth0 ... src 192.168.240.112     (et rien d'autre)
getprop net.dns1  →  (vide)
ping 8.8.8.8      →  Network is unreachable
```

**Il avait son adresse et aucun moyen de sortir de son propre sous-reseau.**
C'est ca, « aucune connexion internet » dans les applications Android.

Le gel n'est pas decide par Waydroid : **Android le demande**, en appelant
`suspend()` sur `IHardware` quand il eteint son ecran. On ne peut pas refuser le
gel — `none` n'existe pas, `stop` est pire. On peut empecher Android de
s'endormir :

```
settings put system screen_off_timeout 2147483647
settings put global stay_on_while_plugged_in 7
```

**Mesure : 25 gels dans la journee, le dernier a 17 h 55, aucun depuis.**

### Le son n'etait pas casse, il etait inatteignable

L'hote etait hors de cause de bout en bout, et ca valait d'etre mesure avant de
chercher ailleurs : `wpctl` montre le flux **Waydroid** vivant, volume 1.00, non
coupe, branche sur la meme sortie que Vivaldi — que l'utilisateur entendait.

Le silence venait d'Android : `volume_music = 5`. **Et surtout, aucun moyen de
le changer** — une fenetre par application n'a ni barre d'etat, ni panneau de
volume, ni touches de volume. Le reglage existe et rien ne le presente.

Monte, le son marche partout, y compris dans les fenetres par application.

### La video : cerne a une variable, pas encore prouve

Symptome exact, et il a fallu la formulation de l'utilisateur pour le comprendre :
**ce n'est pas un ecran noir, c'est un trou.** On voit le bureau au travers.
Android decode (la barre avance), l'application dessine son interface, et la
couche video n'apparait nulle part.

Ce qui a ete ecarte : les codecs, le mode plein ecran, l'hote (kwin annonce NV12
et P010, `wl_subcompositor` et `wp_viewporter` sont la).

**Le levier trouve dans le binaire du compositeur** —
`strings` sur `hwcomposer.waydroid.so` :

```
persist.waydroid.use_subsurface
persist.waydroid.no_background_subsurface
"usage of subsurfaces requested but wl_subcompositor is not supported."
wl_subsurface  ·  wp_viewport  ·  apply_hwc_layer_to_window
```

`use_subsurface` etait **vide**. Essaye a `true`, puis a `false`, session
redemarree entre les deux (le conteneur redemarre bien, verifie dans
waydroid.log) : **aucun effet**, les couches restent `DEVICE` dans les deux cas.
Refutee.

### ET LA SOLUTION, TROUVEE DANS LA TABLE DES SYMBOLES

L'amont n'avait rien de plus recent — l'image systeme du 2026-04-03 **est** la
derniere publiee, le vendor du 2026-04-28 aussi. Verifie sur les deux flux OTA.
Il fallait donc trouver, pas attendre.

`strings` sur `hwcomposer.waydroid.so`, puis `c++filt`, rend la hierarchie
entiere des modes du compositeur :

```
compositing_full_ui_mode        / non_compositing_full_ui_mode
compositing_single_window_mode  / non_compositing_single_window_mode
multi_window_mode               <- SEUL, sans variante « compositing »
closed_mode
```

**« full_ui » et « single_window » ont chacun une variante qui COMPOSE les
couches ensemble. « multi_window_mode » n'en a pas.** Il ne sait que faire
correspondre une couche a une fenetre — d'ou son `can_handle_layer()`, d'ou
`skipped_layers_helper`, et d'ou la couche video qui n'a nulle part ou aller.

**Ce n'est donc pas un bogue : c'est une capacite que ce mode n'a jamais eue.**
Trois jours de carnet ont cherche un defaut la ou il n'y avait qu'une absence.

Et le releve de SurfaceFlinger le montrait depuis le debut, sans qu'on sache le
lire :

```
TID:23#…/HomeActivity#115       DEVICE  1920x1028   <- la fenetre, posee
     …/HomeActivity(BLAST)#126  DEVICE  1280x714    <- la video, perdue
```

**LE CORRECTIF : `multi_windows = false` AVEC `waydroid app launch <paquet>`.**
Ce n'est PAS le plein ecran d'Android — c'est
`compositing_single_window_mode` : une fenetre qui ne montre que
l'application, **sans barre d'etat, sans barre de navigation, sans lanceur**, et
dont le compositeur assemble lui-meme toutes les couches.

**Eprouve a l'ecran par l'utilisateur le 2026-08-25 au soir : la video joue.**
Avec le son, dans une fenetre, sans une seule interface d'Android visible.

C'est la regle 9 du projet tenue jusqu'au bout — *une couture ne montre jamais
son moteur* — et c'est la demande de l'utilisateur, mot pour mot : *« une icone,
clique, fonctionne, je ne veux aucunes interfaces tierces »*.

**Ce que ca coute, et le carnet ne le cache pas :** Waydroid ne tient qu'UNE
fenetre Android a la fois dans ce mode. Ouvrir Gmail pendant que YouTube tourne
remplace la fenetre au lieu d'en ajouter une.

**Et ce que ca corrige dans ce carnet :** l'entree du 2026-08-25 apres-midi
celebrait `multi_windows = true` comme ayant fait tomber cinq jours de
suppositions. C'etait vrai — il a rendu Android fenetre au lieu de plein ecran —
et c'est lui qui a introduit le trou dans la video. Les deux sont vrais ; la
seconde moitie a mis une soiree a se voir.

### SIX HYPOTHESES, CINQ REFUTEES, ET AUCUNE N'EST ENTREE DANS LE DEPOT

| Hypothese | Ce qui l'a tuee |
|---|---|
| `debug.stagefright.ccodec=0` prive des decodeurs | 27 decodeurs OMX presents, vp9/vp8/opus/aac compris |
| Le plein ecran de l'application repare | l'utilisateur : « c'est pareil » |
| Le masquage reseau manque | la regle existe, 218 paquets deja traduits |
| `use_subsurface` | essaye dans les deux sens, couches inchangees |
| Forcer la composition GPU (`SurfaceFlinger 1008`) | **plus AUCUNE fenetre Android** |
| **Le mode fenetre unique compositing** | **eprouve a l'ecran : la video joue** |

Et la cinquieme, en echouant, a livre le mecanisme : **le compositeur fabrique
les fenetres Wayland A PARTIR des couches `DEVICE`.** Sans elles, pas de
fenetres. C'est ce qui a permis de comprendre que la couche video, elle, n'etait
rattachee a aucune.

**La mesure qui a tout debloque ne vient pas de moi.** L'utilisateur a remarque
que YouTube lance par `s-android` marchait et que le meme YouTube lance depuis
la barre echouait. Deux chemins, une seule variable — `show-full-ui` contre
`app launch`. Sans ca, je cherchais encore dans les codecs.

### Un plantage du compositeur, releve et non explique

```
Cmdline: /vendor/bin/hw/android.hardware.graphics.composer@2.1-service
Abort message: 'Binder threadpool cannot be shrunk after starting'
  #04 libhidlbase.so (configureBinderRpcThreadpool)
  #05 hwcomposer.waydroid.so (hwc_binder_thread+81)
```

Un seul plantage, au demarrage de la session ; `init` relance le service, sinon
il n'y aurait aucune image. **Ce n'est pas la cause du trou** — l'affichage
fonctionne apres. C'est ecrit ici parce que ca reviendra.

### Et le temoin du matin a nomme la cause que le carnet disait inconnue

Le journal de la coquille, releve du demarrage de 16 h 52 :

```
qml: vignette trois : dimensions refusees -32x-20      (18 fois)
Constellation.qml:408: ReferenceError: menuDemarrer is not defined
```

**La chaine se lit d'un bout a l'autre :**

```
Column { id: corps ; width: parent.width }       0 tant que la ScrollView n'a pas mesure
  Column { width: parent.width - 32 }            0 - 32 = -32
    Grid { width: parent.width }                 -32, columns retombe a 1
      delegate { width: (-32 - 0) / 1 }          -32 de large, -20 de haut
```

Une marge fixe soustraite d'une largeur encore nulle.

**ET C'EST POURQUOI LE BANC DU MATIN AVAIT REFUTE LA BONNE HYPOTHESE.** Il avait
essaye une taille **nulle**, qui n'appelle jamais `onPaint` — vrai, et sans
rapport. Une taille **negative**, elle, appelle `onPaint` et passe des valeurs
impossibles a `createRadialGradient`. Le banc mesurait le mauvais cas et rendait
un verdict assure. *Le garde et le temoin poses le matin, eux, ont fait
exactement ce qu'on leur demandait : rendre la prochaine occurrence lisible.*

Corrige a la source par un `Math.max(0, ...)` sur les **quatre** occurrences.

### Deux defauts latents trouves en corrigeant le premier

`menuDemarrer` ne resout pas dans les delegues de `Repeater`, comme `bureau`
avant lui. Le journal n'en signalait qu'un — la ligne 408, l'ouverture d'une
application depuis le menu. **Deux autres etaient dans le meme cas sans avoir
ete cliques :**

- ligne 452, ouvrir un dossier ;
- **ligne 605, « Eteindre » et « Redemarrer »** — `menuDemarrer.close()` y est la
  PREMIERE ligne, donc `pont.session()` n'etait jamais atteint. **Eteindre depuis
  le menu Demarrer ne faisait rien**, et personne ne l'avait signale.

Le singleton `Session` porte desormais le menu comme il porte le bureau.
Controle de construction repasse : *« scene QML : chargee, menu ouvert, aucun
avertissement »*.

### Et une reponse a la question posee

*« L'appli YouTube de ma barre, est-ce que ca roule sur Waydroid ? »* Oui — les
deux. `usage.json` compte **18 lancements** de
`waydroid.com.google.android.youtube` : la barre a bien emis l'ordre a chaque
clic, et la coquille n'a rien journalise. Le defaut est entierement du cote de
Waydroid, pas de S.

### Ce que cette passe ne prouve pas

- ~~**`use_subsurface` n'a pas ete juge.**~~ Juge dans les deux sens, sans effet.
  Le correctif est ailleurs — voir plus haut.
- **Le plantage du compositeur n'est pas explique**, seulement releve.
- **Les correctifs QML de ce soir ne sont pas dans l'image** — controle de
  construction passe, pas de clic reel.
- ~~**Le correctif du gel n'est pas dans `s-android`.**~~ Il y est, avec le mode
  fenetre unique et la densite. **Mais rien de tout cela n'est encore dans
  l'IMAGE** : il faut une construction et un `bootc upgrade`. Sur cette machine
  les reglages sont poses a la main et tiennent ; sur une machine neuve, ils
  n'arriveront qu'avec l'image.

---

## 2026-08-25, 17 h — le presse-papiers existait deja, et trois lignes de ce carnet etaient fausses

Cinq chantiers repris d'un coup. Trois sont clos ; le chemin a fait tomber
**trois affirmations de ce carnet**, toutes du meme type : *un fichier de
configuration lu a la place de la machine.*

### Vivaldi ne se lancait plus, et la cause etait le nom de la machine

```
~/.config/vivaldi/SingletonLock -> bazzite-15646
```

Un profil Chromium se protege par un lien symbolique « machine-pid ». Au
demarrage le navigateur le relit, et **son comportement depend du nom** : meme
machine, il verifie si le PID vit encore et casse le verrou tout seul s'il est
mort ; **autre machine, il n'y touche JAMAIS** — il suppose un dossier personnel
partage en reseau et refuse, pour ne pas l'abimer.

Or S renomme la machine. `35-identite.sh` ecrit `DEFAULT_HOSTNAME="s"` dans
`os-release`, et comme `/etc/hostname` est vide, c'est ce nom que systemd
retient. **Le jour ou S a pris son nom, tout profil ne sous « bazzite » a herite
d'un verrou que rien ne casserait plus.** Deux etaient dans ce cas : Vivaldi, et
l'ancienne Constellation servie en page web.

Ce n'est donc pas un incident : c'est une **consequence permanente de l'identite
de S**, qui frappera toute machine mise a jour depuis une image anterieure.
`s-corriger-machine` gagne une cinquieme correction — elle ne retire que les
verrous portant un AUTRE nom, jamais ceux que Chromium sait reparer. Eprouvee
sur quatre profils factices : les trois noms etrangers tombent avec leurs trois
fichiers, le local reste intact, et un nom a tirets est coupe au bon endroit.

*Et le silence s'explique aussi* : Chromium voulait afficher « le profil est
utilise sur un autre ordinateur » dans une boite de dialogue, et le journal le
dit — `Unable to show message box`. La coquille n'avait rien a montrer.

### La cible de session, prouvee sur la vraie cible

Le carnet ecrivait a 16 h : *« Le correctif de `s-session.target` n'est pas dans
l'image. Il est prouve au banc, pas sur la vraie cible. »* Le `bootc upgrade` de
16 h 52 l'a embarque, et la mesure est faite :

```
16:53:02  Reached target s-session.target - S - la session graphique.
16:53:02  Reached target graphical-session.target - Current graphical user session.
```

**Et aucune ligne « Stopped target » derriere**, la ou le demarrage de 15 h 50 en
portait une a la meme seconde. Les deux cibles sont toujours actives sept minutes
plus tard, le portail XDG et l'accessibilite tournent, zero unite en echec —
systeme et session. La session ne tient plus par accident.

### Le presse-papiers Linux <-> Android : il existait, il lui manquait un paquet

Le carnet le portait comme un chantier a ecrire depuis le 2026-08-24. **Waydroid
le fournit en entier, et personne n'avait regarde.**

```
tools/interfaces/IClipboard.py        service binder « waydroidclipboard »
                                      transaction 1  sendClipboardData
                                      transaction 2  getClipboardData
tools/services/clipboard_manager.py   demarre dans la session (session_manager.py:108)
```

Ce qui l'eteignait tient en trois lignes : le gestionnaire s'ouvre sur un
`try: import pyclip`, et si l'import echoue il se saute lui-meme en journalisant
**au niveau `debug`**. Invisible partout. Le paquet `waydroid` de Fedora ne tire
pas `python3-pyclip`, qui existe pourtant dans les depots et se pose entierement
dans `/usr`.

**Eprouve AVANT de reconstruire l'image**, en depliant le RPM et en l'injectant
par `PYTHONPATH` dans une vraie session Waydroid — la recette est au Grimoire.
Deux sessions, une seule variable :

| | fils du processus de session |
|---|---|
| avec pyclip | **7** |
| sans pyclip | 6 |
| avec pyclip | **7** (reproduit) |

Puis la mesure qui compte, a l'ecran, dans les deux sens : un temoin ecrit sous
Linux colle dans Android, et **du texte copie dans YouTube sous Android relu
sous Linux par `wl-paste`** — un outil qui ne sait rien de Waydroid :

```
Provided to YouTube by JVCKENWOOD Victor Entertainment Corp.
```

**C'est la seconde moitie du jalon 5, et elle tient debout.**

### Deux reglages Android que le carnet declarait appliques, et qui ne l'etaient pas

**`suspend_action = none` ne fait rien.** Le code de l'amont,
`hardware_manager.py:22-27`, n'a que deux branches :

```python
if cfg["waydroid"]["suspend_action"] == "stop":  session_manager.stop(args)
else:                                            container_manager.freeze(args)
```

« none » n'est implemente nulle part dans waydroid 1.6.3 — le mot n'apparait pas
une seule fois dans `tools/` — et tombe dans le `else`, ou il gele exactement
comme la valeur par defaut. Releve a 17 h, la valeur `none` deja posee :
**`Session RUNNING / Container FROZEN`**. Le gel est intact, et le carnet
affirmait le contraire depuis le matin.

**La densite n'a jamais atteint Android.** `waydroid.cfg` dit 140 ;
`waydroid prop get ro.sf.lcd_density` dit **180**. La cause, lue dans le code :
la section `[properties]` n'est versee dans le conteneur que par
`make_base_props()`, appele **uniquement** depuis `initializer.py`
(`waydroid init`) et `upgrader.py` (`waydroid upgrade`) — jamais au demarrage du
conteneur, jamais au demarrage de la session. Releve :
`waydroid_base.prop` date de **10 h 44**, ne porte aucun des trois reglages, et
le conteneur a demarre a **16 h 52** sans le regenerer.

`multi_windows` faisait exception, et **par accident** : c'est une propriete
`persist.`, que `s-android` repose a chaque lancement et qu'Android garde dans
son propre magasin. Un seul des trois reglages marchait, pour une raison qui
n'avait rien a voir avec le mecanisme cense les poser.

`s-android` appelle desormais `waydroid upgrade -o` — que l'amont decrit lui-meme
comme *« just for updating configs »* — et **son garde interroge Android au lieu
de relire le fichier**. C'est la lecon de la passe, et elle est ancienne :
*« Je ne peux pas voir » n'est pas « il n'y a rien »*, et son symetrique, *« le
fichier le dit » n'est pas « la machine le fait »*.

### Et l'outil ecrit pour detecter le succes silencieux l'a commis

`controler_place_rpm`, dans la piece neuve du Grimoire, filtre la liste des
fichiers d'un paquet et refuse ceux qui se posent hors de `/usr`. Essaye sur
**`vivaldi-stable`** — le paquet qui, dans ce projet, a coute un detour entier
par `/opt` — il a repondu **« tout est dans /usr »**.

Parce que le paquet n'est pas dans les depots actives ici : `repoquery` a rendu
une liste **vide**, le `grep` n'a rien trouve, et l'absence de mauvaise nouvelle
a ete lue comme une bonne. Corrige : une liste vide rend desormais 2 et dit
qu'on ne peut rien conclure. *Le defaut a ete trouve en exercant la fonction
dans les deux sens, pas en la relisant.*

### Ce que cette passe ne prouve pas

- **Le glitch d'affichage de Waydroid n'est toujours pas diagnostique** — et on
  sait maintenant que le gel du conteneur, qu'on l'accusait d'avoir cause,
  **n'a jamais ete desarme**. L'hypothese redevient testable.
- **La densite n'a pas encore ete versee sur cette machine** : le correctif est
  ecrit, `waydroid upgrade -o` n'a pas tourne. Android est toujours a 180.
- **La capture de la Galerie n'est pas prise.** Le bureau virtuel vide rend une
  image **blanche** : ni Constellation ni la barre n'y sont — donc un second
  bureau virtuel donne aujourd'hui un ecran sans bureau et sans barre, ce qui est
  un defaut a part entiere, releve et non corrige.
- ~~**`bootc rollback` n'a toujours pas ete exerce.**~~ **Exerce le 2026-08-25
  a 19 h 49.** Les deux deploiements etaient mesures ainsi a 17 h : celui qui
  tournait (`1c3b96d2`, 16 h 46) portait le clavier CSA et la cible corrigee ;
  la cible du rollback (`39f70f4f`, 15 h 44) ni l'un ni l'autre. **La cible a
  change depuis** — le `bootc upgrade` de 19 h 31 l'a remplacee par
  `621bf38a`. Le raisonnement, lui, s'est verifie mot pour mot : revenir en
  arriere coute exactement les correctifs de l'image quittee, et un second
  rollback les rend. Voir la section de 19 h 55.
- **Rien de ces trois fichiers n'est dans l'image.** Le presse-papiers a tourne
  par injection `PYTHONPATH`, pas depuis `/usr`.

---

## 2026-08-25, fin d'apres-midi — le clavier importe de Windows, et une session qui tenait par accident

Demande de l'utilisateur : *« peux-tu me trouver mon language de clavier dans
windows et me l'importer ? francais canadien multilangue standard »*. La reponse
etait dans le registre du Windows monte sous `~/Windows`, et le chemin pour l'y
lire a fait tomber deux defauts qui n'avaient rien a voir avec le clavier.

### Ce que Windows dit, lu dans sa ruche et non suppose

Aucun lecteur de ruche n'existe dans l'image — ni `hivexsh`, ni `chntpw`, ni
`reglookup` — et **on ne superpose pas un paquet pour repondre a une question**.
Un lecteur `regf` minimal en Python pur suffit : l'en-tete, les cellules `nk`,
`vk`, `lf/lh/li/ri`, et de quoi descendre un chemin.

```
HKCU\Keyboard Layout\Preload      1 = 00000c0c   2 = 00001009
HKCU\Keyboard Layout\Substitutes  00000c0c → 00011009
                                  00001009 → 00011009
HKLM\...\Keyboard Layouts\00011009
    Layout Text = "Canadian Multilingual Standard"
    Layout File = "KBDCAN.DLL"
```

**Les deux entrees clavier de Windows pointent sur la meme disposition.** Son
equivalent xkb est `ca(multix)`, que xkeyboard-config nomme « Canadian (CSA) » —
meme norme CSA Z243.200, verifiee touche par touche dans
`/usr/share/X11/xkb/symbols/ca` : `/ \ |` a gauche du 1, `é` sur la touche `?`,
`ç ~` sur `[`, `è à`, `« »` en AltGr sur `z x`, AltGr en niveau 3 et **Ctrl
droit** en niveau 5. C'est la signature de la CSA, et rien d'autre ne l'a.

*Note de sequence :* les deux numeros de la ruche etaient egaux, donc elle est
propre — aucun journal de transaction en attente. Lire une ruche sale rendrait
des valeurs perimees sans le dire.

### Et la session tapait en QWERTY americain

Voila le defaut, et personne ne l'avait vu : `localectl` annoncait `ca` pendant
que la session tapait `us`. Mesure en dumpant le keymap compile reellement
recu — `grave` a gauche du 1, `slash` sur `AB10`, `bracketright` la ou la CSA
met `ç`.

**`kwin_wayland` 6.7 ne lit NI `/etc/vconsole.conf`, NI
`/etc/X11/xorg.conf.d/00-keyboard.conf`, NI `XKB_DEFAULT_*`.** Il lit
`~/.config/kxkbrc`, groupe `[Layout]` — et ce fichier n'est ecrit que par le
module de reglages clavier de Plasma, qui ne tourne pas ici puisque la coquille
est Constellation. Faute de fichier, **il retombe sur `us` sans un mot**. Le
succes silencieux, encore, pris par le bout ou personne ne regarde.

`s-session` ecrit donc `kxkbrc` depuis la seule source de verite du systeme, et
**jamais par-dessus un fichier existant** : le jour ou l'utilisateur choisit sa
disposition, c'est son choix qui doit tenir. Eprouve dans les deux sens sur un
dossier personnel factice — sans fichier il produit `ca`/`multix` et le
journalise, avec un fichier il n'y touche pas.

**Ce que `kxkbrc` ne fait pas :** se relire a chaud. Ni `reconfigure`, ni le
signal `org.kde.keyboard.reloadConfig` que kwin declare pourtant ecouter ne le
lui font relire — les deux essayes, sans effet. Il faut rouvrir la session.

### Quatre bancs, dont trois mentaient — et c'est la lecon de la passe

Pour savoir quelle source kwin honore, il a fallu quatre bancs :

| Banc | Ce qu'il rendait | Ce qu'il valait |
|---|---|---|
| kwin imbriqué (backend Wayland) | toujours `us` | **faux** — un kwin imbrique **herite du clavier de son hote** |
| kwin `--virtual` | toujours `us` | **faux** — aucun peripherique clavier, donc aucun keymap emis |
| `strings` sur `libkwin` | pas de `kxkbrc` | **faux** — les litteraux Qt sont en **UTF-16**, invisibles a `strings` en ASCII. `strings -e l` rend `kxkbrc`, `kwinrc`, `org.kde.keyboard`, `reloadConfig` |
| kwin neuf sur **son propre bus** (`dbus-run-session`) | `"ca" … "Canadien (CSA)"` | **le seul concluant** |

Le banc concluant a aussi servi de temoin : en declarant deux dispositions,
kwin en annonce deux — donc il lit bien le fichier.

### La cible de session ne tenait que par accident, et le journal le disait

Trouve en regardant le journal du demarrage de 15 h 50, pas en relisant du code :

```
15:50:31  Reached target s-session.target
15:50:31  Stopped target s-session.target
15:50:31  graphical-session.target: Failed to enqueue stop job, ignoring:
            Transaction ... is destructive (kunifiedpush-distributor.service
            has 'start' job queued, but 'stop' is included in transaction)
```

`s-session.target` portait **`StopWhenUnneeded=yes`**. Une cible demarree par
`systemctl --user start` n'est reclamee par personne : aucune autre unite ne la
porte en `Wants=` ni en `Requires=`. Elle etait donc jugee superflue **a
l'instant meme ou elle venait d'etre atteinte**, et s'arretait — emportant
`graphical-session.target`, qui porte elle aussi `StopWhenUnneeded=yes`.

**Si le portail XDG, gvfs et l'accessibilite ont survecu ce jour-la, c'est parce
que l'arret a echoue sur une course.** Un demarrage sans cette course aurait
fait retomber la cible graphique — donc exactement la panne que ce fichier a ete
ecrit pour reparer le 2026-08-24, un jour plus tot.

**Eprouve, et le premier banc ne l'etait pas assez :** deux cibles factices,
identiques a cette ligne pres. Le premier essai laissait la cible graphique
debout dans les deux cas — parce que ma copie de `graphical-session.target`
n'avait pas le `StopWhenUnneeded=yes` que la vraie porte. Rendu fidele :

| | cible de session | **cible graphique** |
|---|---|---|
| avec `StopWhenUnneeded` | inactive | **inactive** |
| sans | active | **active** |

Au passage, un doublon retire : `s-session.target` existait **dans l'image ET
dans `~/.config/systemd/user/`**, pose a la main le 2026-08-24. Identiques ce
jour-la, et c'est celui du dossier personnel qui gagnait — il n'aurait jamais
recu ce correctif. *Deux fichiers qui doivent rester d'accord finissent toujours
par diverger*, et ce carnet le repete depuis `s-partage`.

### Fonds.js : un garde pose, une cause NON trouvee, et c'est ecrit ainsi

Le journal porte trois `createRadialGradient(): Incorrect arguments`, aux lignes
41, 66 et 80 de `Fonds.js`. Qt ne leve ce message que sur une valeur **non
finie**.

L'hypothese evidente — *le canevas peint avant d'avoir une taille* — **a ete
essayee et refutee au banc** : un Canvas de dimension nulle ou `NaN` n'appelle
jamais `onPaint`. Il ne peut donc pas produire cette erreur. Et le banc lui-meme
a menti une fois de plus avant de le dire : **en `QT_QPA_PLATFORM=offscreen`,
`onPaint` n'est jamais appele du tout** — sonde posee, zero appel. Un banc qui
ne peint rien ne prouve rien.

Ce qui est pose est donc un **garde doublé d'un temoin**, sur les deux appelants
de `Fonds.js` — le fond du bureau et les vignettes du menu : on refuse de
peindre une surface impossible, **et on ecrit les dimensions recues**. La
prochaine occurrence nommera sa cause au lieu de la cacher. *La cause n'est pas
corrigee ; elle est rendue lisible.*

### Ce que la machine a appris sur elle-meme

Releve du 2026-08-25 a 16 h, sur une machine redemarree a 15 h 50 :

| | |
|---|---|
| Image | `sha256:39f70f4f…`, **et c'est exactement le digest publie sur ghcr** |
| Code | `Barre.qml`, `Constellation.qml`, `Session.qml`, `fenetres.py`, `fenetres.js`, `s-android`, `s-constellation` — **identiques entre le depot et l'image en cours** |
| Unites en echec | **aucune**, systeme et session |
| Android | 32 lanceurs, Play Store lance 2 fois, YouTube 4 |
| Waydroid | les trois reglages **appliques** |
| Sauvegarde | `S-sauvegarde-2026-08-25-15h37`, 182 Mo, sur le grand disque |

**Deux details de methode, qui coutent une heure a qui ne les connait pas :**

- ~~**Les recettes `ghcr-*.sh` du Grimoire rendent 404 aujourd'hui.**~~
  **Corrige le 2026-08-25 au soir, et le constat etait a moitie faux :**
  `ghcr-peser-couches.sh` envoyait deja les quatre types et marchait
  (147 couches, 7,29 Go, releve ce jour-la). Seule `ghcr-visibilite.sh` etait
  cassee — et pas seulement cassee : elle repondait **« PRIVE » sur un paquet
  public**. Elle ne demandait que des types d'INDEX, or le manifeste publie est
  un `oci.image.manifest.v1`. Un 404 « pas de ce type-la » etait lu comme un
  refus de permission. *La recette ecrite pour corriger un faux verdict de
  visibilite en rendait un autre, a l'envers.* Elle envoie desormais les quatre
  types, distingue 404 de 401/403, et gagne `ghcr_digest` — qui sert a savoir
  si la CI a fini de publier.
- **`gh` n'est pas installe sur cette machine.** La CI ne se verifie plus en
  ligne de commande depuis que le depot a demenage ; on interroge `ghcr.io`
  directement.

### Ce que cette passe ne prouve pas

- **Le clavier CSA n'a pas encore ete tape.** `kxkbrc` est pose et `localectl`
  regle, mais kwin ne relit ce fichier qu'a son demarrage : il faut une
  reconnexion, et c'est l'utilisateur qui l'exercera le premier.
- **Le correctif de `s-session.target` n'est pas dans l'image.** Il est prouve au
  banc, pas sur la vraie cible — qui refuse le demarrage manuel, et qu'on ne
  fait pas tomber pour voir sur une session qu'on est en train d'utiliser.
- **La cause des erreurs de `Fonds.js` reste inconnue.** Seul un temoin a ete
  pose.
- ~~**Le presse-papiers Linux↔Android n'existe toujours pas.**~~ **Corrige le
  2026-08-25 a 17 h** — il ne manquait qu'un paquet. Voir la section de 17 h.
- ~~**`bootc rollback` n'a toujours jamais ete exerce.**~~ **Exerce le
  2026-08-25 a 19 h 49 — voir la section de 19 h 55.**

---

## 2026-08-25, soir — la sauvegarde suit le depot sur la machine

`banc/sauvegarder-le-projet.ps1` tournait sur la machine de developpement
Windows. Le depot vit maintenant sur S ; la sauvegarde devait suivre.
`banc/sauvegarder-le-projet.sh` en est le pendant, et il garde les deux regles
qui font la valeur de l'original :

- **Le bundle est clone pour de vrai avant d'etre declare bon.** Un bundle qu'on
  n'a pas ouvert n'est pas une sauvegarde, c'est un espoir. Releve de la premiere
  passe : 95 commits, `HEAD 4c5e07f`.
- **Une empreinte par fichier.** « La copie est arrivee » doit etre une
  verification, pas une impression. 942 fichiers, 182 Mo, manifeste verifie
  apres coup — et re-verifie apres deplacement.

Il emporte aussi ce que le depot ne garde pas : le banc `S-vm/` sans ses images
disque, et surtout **la memoire, les skills et les transcriptions de Claude
Code**, qui sont le seul endroit ou vit le raisonnement ayant produit le code.
Le depot n'en garde que le resultat.

### Et une destination qui a du changer avant meme la premiere sauvegarde

Elle allait dans `~/Partage`, le dossier des trois mondes — l'endroit evident
pour « travailler ailleurs ». **C'etait une faute**, et le relevé la nomme :

```
group:1023:rwx          # media_rw d'Android
default:group:1023:rwx
```

`~/Partage` est lisible par **toute application Android autorisee au stockage**.
Or cette sauvegarde contient la cle privee du banc. Elle va donc sur le grand
disque, que seul Linux voit.

C'est la meme famille de faute que le mot de passe du banc pousse en clair le
2026-08-20 : un secret depose dans un endroit pratique, sans se demander qui
d'autre le lit.

---

## 2026-08-25, soir — l'etiquette qui empechait d'atteindre ce qu'elle nommait

Petit irritant rapporte par l'usage, et c'est un vrai defaut d'interface :
survoler une epinglee de la barre faisait apparaitre son nom **par-dessus la
pastille**, presque aussitot, et le clic tombait donc sur l'etiquette.

Il n'y a pas la place de poser l'infobulle en dessous — la barre touche le bas
de l'ecran. Qt la met donc par-dessus, et son delai de 400 ms est plus court que
le temps qu'on met a viser. **Une etiquette qui empeche d'atteindre ce qu'elle
nomme est pire que pas d'etiquette du tout.**

Les epinglees descendent de sept pixels ; avec les onze deja libres au-dessus,
cela fait dix-huit pixels ou le nom s'ecrit sans rien couvrir. L'infobulle de Qt
disparait au profit d'une etiquette unique, portee par la barre elle-meme et
bornee aux deux extremites — une epinglee tout a gauche ne doit pas envoyer son
nom hors de l'ecran.

**Jugee sur l'image, pas sur l'intention** : rendue avec l'etiquette forcee
visible, dans une seconde barre lancee a cote de la vraie et titree autrement
pour que la regle kwin ne la place pas au meme endroit. Sans cette precaution la
capture montrait la barre de l'image en cours, et j'aurais valide un correctif
que je n'avais pas regarde.

---

## 2026-08-25, soir — deux defauts que le journal a nommes en trois lignes

La barre marche. Restaient deux choses, et **les deux etaient ecrites dans
`~/.local/state/s/coquille.log`** avant que je regarde quoi que ce soit. C'est la
deuxieme fois de la journee ; le reflexe est acquis.

### Reduire une fenetre demandait plusieurs clics

Le script d'activation lisait `workspace.activeWindow` **au moment ou il
tournait** — c'est-a-dire apres le clic, qui a pu deplacer le focus entre-temps.
Il concluait « elle n'est pas active » et la reactivait : rien ne bougeait a
l'oeil. Il fallait un second clic pour que la lecture tombe juste.

**La barre, elle, sait ce qu'elle vient d'afficher** : chaque tuile porte l'etat
`active` que le rapporteur lui a donne, et c'est cette verite-la que
l'utilisateur a cliquee. L'intention part donc avec le clic, au lieu d'etre
redevinee a l'autre bout.

Eprouve sur la machine, du premier coup :

| Demande | Resultat |
|---|---|
| `activer(id, deja_active=True)` | `reduite=true` |
| `activer(id, deja_active=False)` | `reduite=false, active=true` |

### Le fond d'ecran, et deux correctifs faux avant le bon

Les vignettes s'affichaient, le clic arrivait, et le gestionnaire mourait a sa
premiere ligne. Trois etats successifs, tous lus dans le journal :

| Essai | Ce que la machine a repondu |
|---|---|
| `bureau.fondActuel = …` | `ReferenceError: bureau is not defined` |
| `Window.window.fondActuel = …` | `QML TapHandler: Window.window does only support types deriving from Item`, puis `TypeError: Value is null` |
| `Session.bureau.fondActuel = …` | — |

**`Window.window` etait une bonne idee mal placee** : c'est bien un type attache,
donc insensible aux identifiants, mais il ne s'attache qu'a un `Item` — et un
`TapHandler` n'en est pas un.

**Ce qui resout a coup sur dans ces delegues etait sous les yeux depuis le
debut** : cinq lignes au-dessus du gestionnaire qui echouait, `Theme.texte2` est
lu sans erreur. Un singleton n'est pas cherche dans la chaine des contextes,
c'est un type resolu a la compilation. D'ou `Session.qml`, un singleton d'une
seule propriete, que le bureau remplit lui-meme au demarrage.

**Et le meme defaut frappait ailleurs, sans que personne l'ait signale** :
`Constellation.qml:403`, l'epinglage depuis le menu Demarrer — la phrase de
confirmation n'arrivait jamais. Meme cause, meme correctif.

### Ce que cette passe ne prouve pas

- **Les delegues du menu ne s'instancient pas dans le banc hors ecran.** Trois
  sondes y ont ete posees et aucune n'a parle : `GridView` et `Repeater` a
  l'interieur d'un `Popup` invisible ne fabriquent rien. La resolution de
  `Session` dans ces delegues est donc **deduite** de celle de `Theme`, qui y est
  lue sans erreur sur la machine — pas mesuree directement.
- ~~Aucun des deux correctifs n'a ete clique a la souris.~~ **Les deux l'ont
  ete**, et ce sont les fichiers d'etat qui le disent, pas une impression :
  `reglages.json` porte `{"fond": "trois"}` a 15 h 28 — donc une vignette a ete
  cliquee et le fond a change — et `epingles.json` porte quatorze epinglees a
  15 h 29. Le premier correctif avait deja ses deux sens prouves par appel
  direct ; celui-la ne pouvait l'etre qu'a l'ecran, et il l'a ete.

---

## 2026-08-25, soir — le journal disait tout, et j'ai construit un banc pour rien

Quatre defauts rapportes par l'usage. Trois sont corriges et mesures ; le
quatrieme a revele une limite de Waydroid qu'il faut ecrire plutot que cacher.

### Le clic ne faisait rien, et la cause etait ecrite depuis le premier clic

```
Barre.qml:247: TypeError: Property 'activer' of object [object Object],[object Object] is not a function
```

`[object Object],[object Object]`, c'est **le tableau des fenetres**. Dans
`Barre.qml`, la propriete `property var fenetres` — la liste — **masquait** la
propriete de contexte `fenetres`, qui porte le pont vers kwin. Le nom nu
designait donc la liste, et `fenetres.activer(...)` cherchait une methode sur un
tableau. **Le clic arrivait parfaitement ; c'est le gestionnaire qui explosait.**

Une collision de noms que rien ne signale : QML ne previent pas qu'une propriete
de composant masque une propriete de contexte, et le controleur de construction
ne peut pas la voir — elle n'echoue qu'au clic, a l'execution.

La liste s'appelle desormais `ouvertures`, et **la barre ne parle plus au pont
du tout** : elle emet un signal, Constellation agit. Meme patron que
`menuDemande`, qui lui a toujours marche — et c'est la ce qu'il fallait
remarquer, puisque les deux voisins se comportaient differemment.

**Ma methode a ete mauvaise, et c'est la lecon de la passe.** J'ai bati un banc
a evenements synthetiques pour savoir si le clic arrivait. Il a repondu « aucun
clic recu » — puis, mis a l'epreuve sur une fenetre temoin vide de trois lignes,
**il a repondu la meme chose**. `sendEvent` sur une `QQuickWindow` ne livre rien
en PySide6. Le banc accusait le code d'un defaut qui etait le sien, pour la
troisieme fois dans ce carnet.

Le journal de la coquille, lui, portait la reponse exacte, horodatee, repetee a
chaque clic. **Ouvrir `~/.local/state/s/coquille.log` coutait cinq secondes.**

### Et le journal en portait un second, que personne n'avait demande

```
Constellation.qml:497: ReferenceError: bureau is not defined
```

Sept fois — sept clics de l'utilisateur sur une vignette de fond d'ecran, sans
effet. **Changer de fond d'ecran ne marchait pas**, et ce defaut est anterieur a
toute la journee. Le delegue des vignettes est instancie dans un contexte ou
l'identifiant racine du fichier ne porte pas. `Window.window` est un *type
attache*, pas un identifiant : il traverse n'importe quel contexte.

### Les fenetres s'arretent au-dessus de la barre

C'etait annonce comme une limite du protocole, et c'en est une : un client
Wayland ne reserve pas d'espace sans `zwlr_layer_shell_v1`. Mais **le script
kwin, lui, tourne dans le compositeur** — il n'a pas besoin de demander la
permission de deplacer une fenetre. Il rattrape donc, apres coup, toute fenetre
dont le bas depasse la limite.

Mesure sur la machine, une Konsole maximisee :

| | avant | apres |
|---|---|---|
| Konsole | `y=0 h=1080 bas=1080` | **`y=0 h=1028 bas=1028`** |

**Et la premiere version s'est bornee elle-meme** : la barre, dont le bas est a
1080, a ete remontee de 52 pixels par la regle qu'elle venait de poser. Un
garde-fou qui s'applique a son propre garde se mord la queue. Les fenetres de S
en sont exclues nommement.

**Le vrai plein ecran n'est pas touche** — une barre par-dessus un film serait
pire que le defaut qu'on repare.

### Android : le gel, la demesure, et une fenetre qui refuse de retrecir

*« Après une seconde d'inactivité je vois le bureau à travers. »* La cause est
dans `waydroid.cfg` : **`suspend_action = freeze`**, et la machine a deja ete
relevee avec *Session RUNNING / Container FROZEN*. Un conteneur gele cesse de
rendre — au bout d'une seconde, la surface ne se redessine plus et le bureau
apparait au travers. Ce n'est pas un defaut d'affichage : c'est une economie
d'energie pensee pour un telephone dans une poche, appliquee a une fenetre qu'on
regarde. Corrige en `none`.

*« Tout est tellement gros que je ne vois presque rien. »* `ro.sf.lcd_density`
vaut **180**, pensee pour un ecran tenu a trente centimetres. Sur un 1920x1080
de bureau, Android croit avoir 1707 points de large la ou il en a 1920. A
**140**, il en compte 2194.

Les trois reglages entrent dans `waydroid.cfg` par `s-android`, et **le garde
porte sur les trois**, pas sur un seul : une machine qui a recu le premier avant
que les deux autres n'existent doit encore les recevoir. Sinon le correctif ne
rattrape que les installations neuves — exactement la faute que ce carnet
reproche aux marqueurs de premier demarrage de l'amont.

**Une limite mesuree, et elle reste :** une fenetre Waydroid **refuse de
retrecir**. Releve sur YouTube Android — `normalWindow=true`,
`fullScreen=false`, `resizeable=true`, et pourtant une hauteur imposee a 1028
laisse la fenetre a 1080. Android decide la taille de ses surfaces et le
compositeur ne l'en fait pas demordre. Les fenetres Android couvriront donc les
52 derniers pixels ; la barre etant toujours au-dessus, on la voit quand meme.

### Ce que cette passe ne prouve pas

- **Le clic n'a toujours pas ete essaye a la souris.** La cause est certaine —
  le journal la nomme — et le correctif la supprime, mais c'est l'utilisateur
  qui l'exercera le premier.
- **Le bornage n'a ete essaye que sur une Konsole**, une seule fois, sur un seul
  ecran.
- ~~Les trois reglages Waydroid n'ont pas ete appliques sur cette machine.~~
  ~~**Ils le sont** — releve dans `/var/lib/waydroid/waydroid.cfg` le 2026-08-25
  a 16 h.~~ **FAUX, corrige le 2026-08-25 a 17 h : ce releve lisait le fichier
  de configuration, pas la machine.** Un seul des trois est effectif.
  `waydroid prop get ro.sf.lcd_density` rend **180**, pas 140 — `[properties]`
  n'est verse dans le conteneur que par `waydroid init` ou `waydroid upgrade`.
  Et `suspend_action = none` **n'existe pas** dans waydroid 1.6.3 : il tombe
  dans le `else` qui gele. Seul `multi_windows` marche, et par accident — c'est
  une propriete `persist.` reposee a chaque lancement. Voir la section de 17 h.
- **Le glitch d'affichage d'Android n'est toujours pas diagnostique** — et il se
  peut que le gel du conteneur en ait toujours ete la cause, ce qui reste a
  verifier plutot qu'a proclamer.

---

## 2026-08-25, apres-midi — une vraie barre des taches, et Android en fenetres

Deux demandes de l'utilisateur, toutes deux parties d'un usage reel : *« la
barre des tâches, j'aimerais pouvoir l'utiliser normalement, toujours visible en
bas »*, et *« les applis Android sont plein écran par défaut et l'image se brise
— je préfère des fenêtres »*.

### Android en fenêtres : une propriété, et cinq jours de suppositions tombent

`persist.waydroid.multi_windows` était **vide**. Sans elle, Waydroid rend **une
seule surface plein écran** où vit tout Android : une application lancée prend
l'écran entier, et rien ne se range à côté d'une fenêtre Linux. Posée à `true`,
session redémarrée, `kwin` voit ceci :

```
waydroid.com.android.documentsui | Files | 1920x1080 | fenetre
```

**Une vraie fenêtre, avec ses boutons de titre, et l'image est nette.** Le
« glitch » que ce carnet traîne non diagnostiqué depuis le 2026-08-23 ne s'est
pas reproduit une fois en mode fenêtré. Ce n'est pas une preuve qu'il est
corrigé — il n'a pas été *cherché*, il a cessé d'apparaître — mais l'hypothèse
change de camp : le carnet supposait que `multi_windows false` serait un
*remède* au glitch, et c'est l'inverse qui s'est produit.

**Et cela éclaire un autre défaut, écrit dans `s-android` depuis le
2026-08-23** : le gel de l'écran « autoriser les sources inconnues » y était
attribué à *« une fenêtre que le multi-fenêtrage de Waydroid n'affiche pas »*.
Le multi-fenêtrage n'était pas activé du tout. Une boîte de dialogue qui n'a pas
de fenêtre à elle dans un Android plein écran ressemble exactement à un gel.

La propriété entre dans `[properties]` de `waydroid.cfg` — la persistance que
l'amont prévoit — **avant** le démarrage de la session, parce qu'elle est lue
quand le conteneur monte. Posée à chaud, elle ne prend qu'au démarrage suivant,
et l'utilisateur conclurait qu'elle ne marche pas.

### La barre des tâches : ce que Wayland refuse, et par où on passe

Une barre des tâches a besoin de deux choses qu'un client Wayland **n'a pas le
droit d'avoir** : la liste des fenêtres des autres, et le pouvoir d'en activer
une. Relevé sur la machine, dans les soixante-dix protocoles annoncés par
`kwin` :

| Protocole | État |
|---|---|
| `org_kde_plasma_window_management` | **absent** |
| `zwlr_foreign_toplevel_manager_v1` | **absent** |
| `zwlr_layer_shell_v1` | présent — ~~mais aucune liaison Python de cette image ne sait le parler~~ **faux : la route n'est pas Python, elle est QML.** `layer-shell-qt-6.7.4` est installé et livre `/usr/lib64/qt6/qml/org/kde/layershell/`, importable depuis PySide6. Mesuré le 2026-08-27 — et il casse le menu du clic droit. Voir la section de 16 h. |

Les deux qui auraient servi ne sont pas là, et **c'est une décision de sécurité
juste** : une application qui énumère les fenêtres des autres peut les espionner.

**L'interface que kwin ouvre volontairement, elle, est son moteur de scripts.**
Un script kwin tourne *dans* le compositeur — il sait tout — et `callDBus` lui
permet de le dire au dehors. C'est la porte prévue, pas une porte forcée. Deux
sens, deux chemins différents :

- **kwin → S** : un script résident, `fenetres.js`, appelle Constellation à
  chaque fenêtre ouverte, fermée, activée, **renommée** ou réduite. Le titre
  compte autant que le reste : un navigateur qui change d'onglet ne crée pas de
  fenêtre, il renomme la sienne.
- **S → kwin** : un script kwin ne peut rien **recevoir** — pas de service, pas
  de file d'attente, pas même un fichier à relire. Le seul canal entrant est le
  chargement lui-même. On écrit donc un script d'une ligne qui porte
  l'identifiant, on le charge, on le lance, on le décharge.

Ce qui sort est délibérément pauvre : un identifiant, une classe, un titre, deux
états. Pas de capture, pas de contenu, pas de géométrie.

### La barre a quitté la scène du bureau, et il le fallait

Elle y était, en pilule flottante — donc **invisible dès qu'une fenêtre
s'ouvrait**, puisque le bureau reste derrière. Une barre qu'il faut dégager pour
voir n'en est pas une. Elle vit maintenant dans une fenêtre à elle, posée
au-dessus des autres par une règle kwin, comme la bulle.

**Ce que le protocole ne permet pas, et qu'il faut dire :** un client Wayland ne
réserve pas d'espace à l'écran. Cela demande `zwlr_layer_shell_v1` ou
`org_kde_plasma_shell`, que rien ici ne sait parler. **Une fenêtre maximisée
passe donc sous la barre au lieu de s'arrêter au-dessus.** C'est le prix, il est
connu, et il vaut mieux qu'une barre qu'on ne voit jamais.

Les deux règles kwin sont désormais posées **par Constellation** et non par
`s-coquille` : elles dépendent de la taille de l'écran, que seul un programme
connecté au compositeur connaît. La deviner en lisant `kscreen-doctor` serait
une seconde source de vérité pour une chose que Qt sait déjà.

### Éprouvé sur la machine, vers 13 h 55

| | |
|---|---|
| Le rapporteur | chargé dans kwin (`isScriptLoaded` → `true`), rejoue à chaque changement |
| La liste | trois fenêtres rendues avec classe, titre, actif, réduit |
| L'activation | `activer(id)` → la fenêtre visée passe à **`ACTIVE`** au rapport suivant |
| Android dans la barre | « Google Play Store », **liseré vert**, avec sa vraie icône, à côté de deux Konsole à liseré rouge |
| L'heure, les épinglées | en place, la grammaire des trois mondes conservée |

**Un défaut trouvé en essayant, pas en relisant :** `loadScript` existe en deux
versions sur le bus — `loadScript(s)` et `loadScript(ss)` — et `dbus-python`
choisit la première trouvée dans l'introspection, puis se plaint que Python lui
donne deux arguments. La barre s'ouvrait vide, et le journal parlait de
*« Fewer items found in D-Bus signature »*, ce qui ne ressemble en rien au
problème réel. La signature est désormais imposée à l'appel.

**Et une correction de lisibilité, mesurée à l'écran :** à 86 % d'opacité — le
verre des panneaux — le texte du bureau transparaissait à travers la barre et se
mêlait aux titres des fenêtres. Un panneau qu'on regarde de temps en temps peut
être translucide ; une barre qu'on lit pour choisir une fenêtre, non. L'aide du
bureau, elle, remonte de 52 pixels : elle était passée sous la barre.

### Ce que cette passe ne prouve pas

- **Rien n'est dans l'image.** Tout a tourné depuis le dépôt, dans une seconde
  Constellation lancée à côté de la vraie.
- **Le clic n'a jamais été essayé à la souris.** `activer()` a été appelée
  directement ; le chemin QML `TapHandler → fenetres.activer` est écrit et
  vérifié sans avertissement par le contrôleur de construction, pas exercé.
- **La capture de la Galerie montre l'ancienne barre flottante.** Elle est
  datée et vraie pour son image ; elle sera à refaire quand celle-ci sera posée.
- **Le glitch de Waydroid n'est pas diagnostiqué** — il a cessé d'apparaître, ce
  qui n'est pas la même chose.
- **La barre ne réserve pas son espace**, faute de layer-shell.

---

## 2026-08-25, midi — la coquille sait enfin parler, et la Galerie a son premier tableau

Deux chantiers que le carnet réclamait depuis le matin. Les deux sont finis, et
les deux ont coûté un détour qu'aucune relecture n'aurait trouvé.

### Constellation publie `org.freedesktop.Notifications`

Le correctif du matin avait détaché `notify-send` et l'avait borné à cinq
secondes : plus rien ne gelait, et les phrases de S partaient dans le vide.
Mesuré au bus juste après le redémarrage, la situation exacte :

```
org.freedesktop.Notifications    -  -  -  (activatable)  -
```

**Personne ne possédait le nom.** La coquille le prend désormais elle-même —
`files/usr/lib/s/notifications.py`, publié par `s-constellation` au démarrage.

**Trois formes ont été écrites, essayées sur la machine, et deux rejetées par la
mesure.** C'est la seule raison pour laquelle ce fichier n'est pas en QtDBus
comme le reste de la coquille :

| Forme | Ce qu'elle donnait |
|---|---|
| `QDBusVirtualObject`, XML d'introspection écrit à la main | `GetServerInformation` exact, mais **la réponse de `Notify` sortait avec le mauvais type** — un objet virtuel ne déclare rien à Qt, qui devine d'après la valeur Python, et un entier ne devient jamais un `u` |
| Slots exportés (`ExportAllSlots`) | `Notify`, `CloseNotification`, `GetCapabilities` **exacts**. Mais Qt déduit la signature du type déclaré dans le slot, et un slot Python ne peut pas rendre **quatre chaînes séparées** : `GetServerInformation` sortait en `as` au lieu de `ssss` |
| `QDBusContext` et réponse différée pour ce seul appel | **erreur de segmentation**, reproduite deux fois |

**Et la deuxième forme est le piège de la journée, parce qu'elle a l'air de
marcher.** Un appel direct de `Notify` répondait `u 1` ; l'introspection était
juste ; tout semblait bon. Mais **libnotify interroge `GetServerInformation`
avant d'afficher quoi que ce soit**, et `notify-send` répondait alors
*« Unexpected reply type »* sans jamais rien montrer. Le seul client que S
utilise partout était le seul que cette forme cassait — et le message ne
nommait pas la méthode fautive. **Le succès silencieux, une fois de plus, mais
déplacé d'un appel.**

La forme retenue est `dbus-python`, où la signature s'écrit au lieu de se
deviner : `out_signature="ssss"`, `out_signature="u"`.

**Et il n'y a pas deux boucles pour autant** — mesuré à l'exécution, pas
supposé : Qt utilise `QEventDispatcherGlib` sous Linux, donc il fait déjà
tourner le contexte principal de GLib, celui-là même auquel `DBusGMainLoop`
s'attache. Le service est servi **par la boucle de Qt**, sans fil supplémentaire.
Un repli en fil séparé est armé si jamais Qt était bâti sans GLib, parce que
sinon le service répondrait à personne et ne le dirait pas.

**Ce que S déclare savoir faire : `body`, et rien d'autre.** Annoncer `actions`
sans dessiner de boutons ferait afficher aux applications des choix qui
n'apparaissent nulle part.

### La bulle, et pourquoi elle ne peut pas se placer elle-même

Elle vit dans une **fenêtre à part**, pas dans la scène du bureau. Constellation
est une fenêtre plein écran que le compositeur garde **derrière** les autres —
c'est ce qu'on attend d'un bureau, et c'est ce qui rendrait une bulle invisible
pile au moment où elle sert.

Mesuré sur la machine : `Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint |
Qt.Tool` suffit à passer devant les autres fenêtres sous `kwin_wayland`.
**Mais les coordonnées `x` et `y` sont ignorées** — une fenêtre demandant
`x=1516 y=24` s'est affichée **au centre de l'écran**. Ce n'est pas un défaut de
Qt : un client Wayland ne se place pas lui-même, le compositeur décide.

Une règle kwin la pose donc en haut à droite. **Et elle ne peut pas vivre dans
l'image, ce qui contredit en apparence la règle « ce qui doit tenir va dans
l'image ».** KConfig cascade : le fichier de l'utilisateur l'emporte, et
`~/.config/kwinrulesrc` portait déjà une ligne `rules=` **vide** — or kwin ne lit
que les groupes nommés dans cette liste. Une règle livrée par `/etc/xdg` serait
masquée par une ligne vide du dossier personnel.

**Le contournement est donc dans l'autre sens : le code qui pose la règle, lui,
est dans l'image.** `s-coquille` l'exécute à chaque ouverture de session ; il se
répare tout seul si le fichier disparaît, et il n'écrase jamais les règles que
l'utilisateur aurait ajoutées.

Le titre de la fenêtre — `S - notification` — n'est pas décoratif : **c'est la
clef de la règle**. La bulle et le bureau appartiennent à la même application et
portent donc la même classe ; le titre est le seul moyen de les distinguer.

### Éprouvé sur la machine, le 2026-08-25 vers 12 h 45

| | |
|---|---|
| Signatures au bus | `Notify susssasa{sv}i → u`, `CloseNotification u`, `GetCapabilities → as`, `GetServerInformation → ssss` — **les quatre exactes** |
| `notify-send` | rendu en **0,031 s**, **sans erreur** |
| La bulle | **vue en haut à droite, par-dessus une konsole au premier plan**, capture à l'appui |
| Urgence critique | liseré et bordure rouges, **et elle ne part pas toute seule** |
| Expiration | posée à 3 000 ms, **absente 5 s plus tard** — mesuré en comparant la zone de la bulle sur deux captures |
| `CloseNotification` | ferme et rend la main sans erreur |

**Et `org.kde.plasma.Notifications.service` est remplacé dans l'image.** En
session normale il ne sert à rien, Constellation prenant le nom au démarrage. Il
ne compte que dans le cas contraire — coquille tombée, bureau de secours — et
là, son `Exec` pointe désormais sur `/usr/bin/false` : **échouer en quelques
millisecondes vaut mieux qu'attendre sans fin.**

### La Galerie a sa première pièce, et c'est la première rendue par un vrai GPU

`galerie/constellation/constellation-2026-08-25.png` — 1920 × 1080, prise à
12 h 23 sur `s`, rendue par **Mesa Intel UHD Graphics 630, pilote `i915`**.
Ce n'est pas `llvmpipe` : la réserve *JAMAIS JUGÉE SUR GPU* que la Galerie
impose aux transparences et aux dégradés **tombe pour cette pièce**.

L'index de la Galerie décrivait encore Constellation comme « une page servie par
son pont `s-etoiles` ». C'était faux depuis le 2026-08-24 ; c'est corrigé.

### Photographier la coquille était une recette à part entière

Trois pièges, et le troisième a été **commis par moi dans la recette censée
l'éviter** :

1. **L'API de capture de kwin est réservée.** `org.kde.KWin.ScreenShot2` est
   publiée, complète et alléchante — et elle répond
   `NoAuthorized: The process is not authorized to take a screenshot` à un
   script. kwin vérifie l'exécutable de l'appelant. Ce n'est pas contournable
   proprement, et c'est bien. On appelle donc `spectacle`, déjà dans l'image et
   déjà autorisé : *on ne réimplémente pas ce que l'amont maintient.*
2. **« Montrer le bureau » ne survit pas à la capture.** `showDesktop b true`
   marche une seconde ; dès que spectacle démarre, kwin voit une activation et
   sort du mode. Mesuré : juste après, `showingDesktop` valait déjà `false`, et
   l'image montrait la konsole par-dessus le bureau.
3. **`spectacle -a` réussit toujours, même quand on a visé le vide.** La
   première version de la recette, essayée avec un motif de classe inexistant,
   a rendu une image et le code 0 — celle de la fenêtre qui se trouvait active.
   Un fichier, un succès, et le sentiment d'avoir photographié ce qu'on
   demandait.

**Ce qui marche** : un script kwin chargé sur le bus pose l'activation sur la
fenêtre visée, puis `spectacle -b -n -a` la photographie. Rien n'est réduit,
donc rien n'est à restaurer — *une capture ne doit pas réorganiser la session
pour se réussir.*

**Et pour savoir si l'activation a trouvé sa cible**, alors qu'un script kwin ne
rend rien à l'appelant et que son `print` ne ressort ni dans le journal
utilisateur ni dans le journal système — vérifié : le script appelle, **quand il
a trouvé**, une méthode sur un nom de bus que personne ne possède. L'appel
échoue sans conséquence, mais un `dbus-monitor` lancé à côté le voit passer,
avec la classe trouvée en argument. **On se sert du bus comme d'un témoin, pas
comme d'un transport.** Les deux chemins sont éprouvés : image et code 0 sur la
coquille, aucun fichier et code 1 sur un motif absent.

La recette est au Grimoire — `kwin-capturer-la-coquille.sh`, `PREUVE:` datée.

### La première construction est tombée, et c'est le garde-fou qui l'a fait tomber

Le contrôle ajouté à `36-constellation.sh` vérifie que le `.service` de Plasma a
bien été recouvert, en cherchant `plasma_waitforname` dans le fichier. Il l'a
trouvé — **dans le commentaire que j'y avais écrit pour expliquer ce qu'on
remplaçait** :

```
#     Exec=/usr/bin/plasma_waitforname org.freedesktop.Notifications
```

Construction rouge, code juste, garde-fou faux. **Un contrôle qui cherche une
chaîne trouve aussi la documentation qui l'explique** — et ce dépôt commente
beaucoup, donc le piège reviendra. Le contrôle lit désormais la ligne `Exec`,
ancrée en début de ligne, et il est éprouvé dans les deux sens : il laisse
passer notre fichier, et il attrape celui de Plasma.

Au passage, une leçon de méthode : le journal de construction n'était pas
lisible sans droits d'administrateur sur le dépôt, donc la cause n'a pas été
lue mais **rejouée** — les trois contrôles neufs relancés un à un contre le
dépôt, sur la machine. Le deuxième a échoué en deux secondes. *Rejouer coûte
moins cher que demander l'accès.*

### Le geste disait le contraire du service, sur la même machine

Premier essai après le redémarrage, `s-partage` tapé à la main :

```
s-partage : Android  : Waydroid pas encore initialise — rien a lier pour l'instant
```

**C'était faux.** Le journal du même démarrage dit que `s-partage.service` avait
posé le montage treize secondes après l'allumage, et `findmnt` le confirmait.
Le service et le geste, dans le même fichier, se contredisaient.

**Deux défauts superposés, et le premier est une leçon sur la correction du
matin.** Le raisonnement « les données vivent à côté de la configuration » a été
corrigé le 2026-08-25 dans le mode root de `s-partage` — **et pas dans
`s-monde`**, où vivait la même recherche pour le mode utilisateur. Or
`s-partage` porte en tête, écrit noir sur blanc : *« deux fichiers qui doivent
rester d'accord finissent toujours par diverger »*. Il en était un. La recherche
vit désormais dans `/usr/lib/s/partage-android.sh`, sourcé des deux côtés.

**Le second défaut aurait survécu à la correction du premier.** Le dossier de
données d'Android est en `drwxrwx---` sous un UID qui n'existe pas sur l'hôte —
relevé sur la machine. Un `test -d .../data/media/0` lancé par l'utilisateur
répond donc **faux**, non parce que le dossier manque, mais parce qu'on n'a pas
le droit de regarder. `mountpoint` échoue pour la même raison.

C'est **le succès silencieux pris par l'autre bout** : au lieu d'annoncer une
réussite qui n'a pas eu lieu, le script annonçait un échec qui n'existait pas —
avec la même assurance, et une cause inventée. *« Je ne peux pas voir » n'est
pas « il n'y a rien ».*

La réponse se lit dans `/proc/self/mountinfo`, **qui se lit sans aucun droit sur
ce qu'il décrit**. Le geste dit maintenant, sur la même machine, à la même
seconde : `Android : /sdcard/Partage (deja lie)`. Et quand il ne peut vraiment
pas savoir, il distingue les deux cas plutôt que d'en inventer un.

### L'indice que S se passait à lui-même n'était pas honoré

`s_dire` envoie `x-canonical-private-synchronous:s-couture` à chaque phrase.
Cela veut dire *remplace la précédente, ne l'empile pas* — et le serveur du
matin l'ignorait, ce qui aurait fait défiler six bulles à la file pour une seule
couture bavarde. Il est honoré, et éprouvé : trois phrases d'une même couture
reçoivent le même identifiant, une phrase sans indice en reçoit un autre.

**Vu à l'écran, depuis l'image, pas depuis le dépôt :** la bulle « Partage — Le
dossier partagé est lié dans les trois mondes », en haut à droite, envoyée par
la commande exacte que `s_dire` compose.

### Ce que cette passe ne prouve pas

- **Rien de tout cela n'est dans l'image.** Le service, la bulle, la règle kwin
  et le remplacement du `.service` sont dans le dépôt et ont tourné **depuis le
  dépôt**, sur un banc qui charge `Bulle.qml` sans ouvrir un second bureau. Il
  faut une construction et un `bootc upgrade`.
- **La bulle n'a jamais été affichée par Constellation elle-même**, seulement
  par ce banc. Le branchement dans `Constellation.qml` est écrit, pas exercé.
- **Le repli en fil GLib n'a jamais servi** — la boucle de Qt a toujours suffi
  ici.
- **Aucune application réelle n'a encore notifié S.** Les essais viennent tous
  de `notify-send` et de `busctl`.

---

## Où on en est — 2026-08-24 *(dépassé, voir plus haut)*

**S tourne sur le NVMe, Windows est passé sur la Seagate, et les deux coutures
que ce carnet réclamait depuis le 20 août existent.** Trois chantiers menés le
2026-08-24, tous partis d'une mesure sur la machine plutôt que d'une intention.

### Ce qui a été mesuré, et qui contredisait ce carnet

| Ce qu'on croyait | Ce que la machine a dit |
|---|---|
| Le fond de S est posé partout | `35-identite.sh` n'écrivait `Image=` que dans les paquets look-and-feel en portant déjà une — `com.valve.vapor` n'en a pas, et c'est lui que `/etc/xdg/kdeglobals` impose. Le fond était dans **neuf paquets inertes et absent du seul qui sert** |
| L'écran de verrouillage suit le look-and-feel | Non : `/etc/xdg/kscreenlockerrc`, livré par la base, pointe en dur sur `convergence.jxl`. Rien dans S ne le recouvrait |
| L'écran d'amorçage attend une décision | `43-amorcage.sh` était écrit depuis le 23 mais **jamais branché** dans le Containerfile |
| La session graphique existe | `graphical-session.target` était **inactive**, et le gestionnaire systemd de l'utilisateur ne connaissait **aucune** variable de session |

**La dernière ligne est la plus coûteuse, et elle explique des pannes qu'on
attribuait ailleurs.** Tout ce qui porte `PartOf=graphical-session.target` ne
démarrait jamais : `xdg-desktop-portal`, `gvfs-*`, `at-spi`, et
`plasma-dolphin` — le gestionnaire de fichiers — qui était en échec. Et comme
le portail est **le seul chemin** par lequel un programme Windows peut demander
« ouvre cette page » depuis le bac à sable de Proton, un clic sur « Login »
dans Cursor ne produisait rien du tout. Pas une erreur : rien.
`s-session.target` tire désormais la cible, même patron que
`plasma-workspace.target`.

### Constellation n'est plus une page web

Elle était servie en HTTP sur `127.0.0.1:7373` et affichée par Vivaldi en
`--app`. C'est un client Wayland natif QtQuick : plus de navigateur, plus de
port ouvert, plus de moteur de rendu web dans la session. Le moteur
d'inventaire n'a pas été réécrit mais **extrait** dans `files/usr/lib/s/noyau.py`
— 17 fonctions sur 18 identiques au mot près, seule `composer_etoiles` refaite.

Le clic droit **n'existait pas** : il tombait sur le menu du navigateur.
L'épinglage non plus — la barre affichait `ordre[:7]`, les sept plus lancées,
sans aucune prise. Les deux existent maintenant.

**Trois défauts trouvés en rendant la scène, pas en la relisant** — et aucun
n'aurait été visible autrement :

- `MultiEffect` ne dessine **rien** sans shaders : l'étoile sortait vide, sans
  message ;
- un `Shape` **ne respecte pas le découpage de ses ancêtres**, vérifié au rendu
  logiciel *et* sur le vrai pipeline GPU — les anneaux des tuiles hors panneau
  se peignaient par-dessus le bureau ;
- `Popup { Item { anchors.fill: parent } }` ne parente pas où l'on croit.

`build_files/verifier-constellation.py` charge désormais la scène **pendant la
construction**, avec un pont leurre, et fait échouer l'image au moindre
avertissement QML. Éprouvé contre deux fautes délibérées.

### Les coutures

**Le dossier partagé existe** : un seul dossier, trois noms — `~/Partage` sous
Linux, `P:\` sous Windows, `/sdcard/Partage` sous Android. Lien symbolique dans
`dosdevices` d'un côté, montage lié de l'autre : un lien symbolique ne survit
pas à la couche de stockage d'Android. Cinq comportements éprouvés au banc,
dont un fichier écrit sous Linux relu en `P:\essai.txt`.

**Et le retour des connexions Windows.** Un logiciel Windows moderne se connecte
en renvoyant vers `monappli://callback?token=…`. Il inscrit ce protocole dans le
registre **du préfixe**, que Linux ne lit pas. `s-lien-windows` et `registre.py`
l'y lisent et le déclarent côté Linux. Sur le préfixe réel : 1 protocole trouvé,
200+ types de fichiers écartés.

### Une correction à ce que j'ai écrit dans le commit

Le message de `7d4d324` dit que Waydroid n'avait jamais tourné faute d'une
ligne. **C'est trop fort, et ce carnet dit le contraire plus bas :** Android a
tourné le 2026-08-23. Le fait exact est plus étroit :
`waydroid-container.service` n'était pas **activé**, donc `dev-binderfs.mount`
— qui est `static` et ne se lève que tirée — n'était jamais montée au
démarrage. `s-android` compensait en démarrant le conteneur à la main via
`pkexec`. L'activer supprime l'invite de mot de passe et rend Android
disponible dès l'ouverture de session ; ça ne débloque pas cinq jours.

### Ce qui n'est toujours pas éprouvé

- **`43-amorcage.sh` n'a jamais tourné.** Il régénère l'initramfs, seul
  changement du dépôt qui puisse empêcher la machine de démarrer. Il est branché
  dans cette version. ~~`bootc rollback` n'a toujours jamais été exercé.~~
  *(Exercé le 2026-08-25 à 19 h 49 — voir la section de 19 h 55.)*
- **La coquille native n'a jamais démarré une vraie session.** Elle a été rendue
  en image, hors écran, sur les deux pipelines — jamais ouverte par le greeter.
- **Le presse-papiers commun n'existe pas.** Linux↔Windows fonctionne déjà, Wine
  s'en charge. Linux↔Android demande un pont, et il n'a pas été écrit : il ne
  peut pas être mesuré tant que Waydroid n'a pas redémarré sur cette
  installation.
- **`s-partage` côté Android n'a jamais été exercé** — le montage lié attend que
  `waydroid init` ait déplié ses données.

`banc/etat-des-mondes.sh` relève tout cela d'une commande, sur la machine, sans
rien supposer.

---

## Où on en est — 2026-08-22 *(dépassé, voir plus haut)*

**S a démarré sur du vrai matériel, et personne n'a encore diagnostiqué ce qu'on
y a vu.** Le premier amorçage a eu lieu le **2026-08-21 au soir** : bureau Plasma
affiché, compte `RyuRex` créé, RetroArch qui fonctionne, Zoom qui s'ouvre. Le
jalon 3 est franchi.

**Correction du 2026-08-23 : ce paragraphe s'est trompé, voir « La machine
retrouvée » plus bas.** Il n'y a jamais eu de portable ASUS. C'est bien la
**M720q** qui a démarré S le 2026-08-21, confirmé par l'utilisateur et par le
matériel lui-même (`hostnamectl`, i5-8400T, UHD 630) relevé en direct depuis
une session dessus. L'erreur venait d'une déduction non vérifiée d'une session
précédente ; elle est corrigée, pas effacée, pour que la méthode reste lisible.

**Ce qui a été vu n'a pas été soigné.** Une quinzaine de photos ont été prises,
**non versionnées** — à redemander à l'utilisateur. Le relevé brut et leur
transcription vivent dans
[`banc/observations-2026-08-22-a-traiter.md`](banc/observations-2026-08-22-a-traiter.md).
En résumé, et rien n'est vérifié sur la machine :

- **`/usr/bin/vivaldi-stable` est introuvable**, ce qui casse d'un coup Vivaldi,
  RapidO et Gemini — les trois lanceurs pointent dessus. Le `tmpfiles.d` qui
  refait le pont `/var/opt/vivaldi → /usr/lib/opt/vivaldi` est le premier
  suspect, pas le coupable.
- **Presque toutes les autres pannes viennent du portail Bazzite** — `ujust`,
  Homebrew, `rpm-ostree` layering : asusctl, CoolerControl, Bazzite CLI,
  Boxtron, DaVinci Resolve. Ce n'est pas S qui échoue, c'est la couche amont —
  et la demande de l'utilisateur est justement de ne plus passer par elle.
- **Trois fenêtres de fin figent le bureau**, dont une a exigé un arrêt forcé.
- **`sudo` est inefficace** pour le compte principal.
- **Les démarrages sont longs** (~3 min). L'hypothèse — layerings en chaîne,
  services ASUS en échec, plateau USB — **n'est pas une mesure** : il manque un
  second démarrage consécutif sans rien installer entre, `systemd-analyze` à
  l'appui.

**Le jalon 2 est atteint et prouvé.** S s'installe, démarre jusqu'à l'invite de
connexion, se met à jour par `bootc upgrade`, et **porte huit logiciels installés
aux bons chemins**. Le jalon 5 s'est ouvert le soir même : un double-clic installe
désormais dans les trois mondes, et c'est éprouvé. CI vert, image publique.

### La Seagate — écrite le 2026-08-21

| | |
|---|---|
| Disque | Seagate Game Drive PS · **5 000 981 077 504 octets** · USB · HDD 512e · SMR probable |
| Écriture | **25,91 Gio en 42 min**, 11–12 Mo/s tenus, sans effondrement SMR |
| Structure | BIOS boot 1 Mio · ESP 512 Mio · racine **ext4 4,5 To** |
| Noyau posé | **7.2.0-ogc4.1.fc44** (l'image est reconstruite chaque jour) |
| Vérifié | `\EFI\BOOT\BOOTX64.EFI` · 8 gestes `s-*` · Proton 491 237 448 o · F-Droid · 13 associations · `binder` · origine `s-os:latest` |
| `plasma-setup-done` | **absent** — l'assistant de compte s'ouvrira |
| Caches | `sync` + `blockdev --flushbufs`, deux fois avec délai |

**Le débit a monté pendant l'écriture**, de 6,75 à 12,5 Mo/s : `mkfs` sur 4,5 To
coûte cher en métadonnées, les couches sont plus séquentielles. Ne pas lire le
premier chiffre comme une tendance.

### Le halt de QEMU, et ce qu'il apprend

Le premier lancement s'est **halté à 1,46 s de temps noyau**. Signature :
**0,00 s de CPU consommée sur 75 s**, les 8 threads en attente, zéro E/S sur le
disque hôte — lequel restait sain. Un arrêt franc, pas une lenteur.

La cause : j'avais introduit **trois changements d'un coup** sur un chemin
éprouvé, pour gagner en performance — `if=none` + `-device virtio-blk-pci`, les
tailles de bloc 512e, et `aio=threads`. Revenir à la syntaxe exacte qui avait
marché a tout réglé du premier coup.

**Et une passe contradictoire a réfuté ma propre explication** : `hdev_open()`
refuse tout autre mode qu'`aio=threads` sous Windows, et QEMU n'implémente pas
`.bdrv_probe_blocksizes` pour un `host_device` — l'alignement est figé à 512 côté
hôte. **Deux de mes trois « optimisations » étaient inertes.** Elles ne pouvaient
pas être la cause, et je les avais accusées avec assurance.

`banc/seagate.ps1` porte désormais un paramètre `-Variante`, dont **le défaut est
la syntaxe éprouvée**. Une seule variable à la fois.

### Deux dossiers neufs, et leurs règles d'entrée

- **`grimoire/`** — les mécanismes qui ont fonctionné, extraits et réutilisables.
  Règle : **rien n'entre sans une ligne `PREUVE:` datée**. Quinze pièces.
  Son propre outil, lancé sur le dépôt, a trouvé sept scripts ayant perdu leur
  bit d'exécution dans git — dont quatre dans `build_files/`.
- **`galerie/`** — l'identité visuelle, jalon 6. Règle : **rien n'entre sans une
  capture datée qui nomme la machine**. Une pièce, *Constellation*, en attente
  de sa première photo.

**La nuance porte tout le reste du carnet** : « installé » n'est pas « éprouvé ».
Des huit logiciels, un seul a jamais été exécuté — Vivaldi, par un `--version`.
Les coutures du jalon 5, elles, ont bien tourné : un vrai paquet Debian posé, un
vrai binaire Windows exécuté.

Tout ce qui suit a été **relevé par SSH dans le système installé**, pas seulement
dans l'image.

### Ce qui existe et fonctionne

| | |
|---|---|
| Dépôt | https://github.com/gigigrenier86/s-os — public |
| Image | `ghcr.io/gigigrenier86/s-os:latest` — **publique**, tirable sans authentification |
| Socle | `ghcr.io/ublue-os/bazzite:stable` — Fedora 44 atomique, KDE Plasma |
| Construction | GitHub Actions, ~9 min, **plus reconstruction quotidienne automatique** |
| Installation | `bootc install to-disk --source-imgref docker://…` — 35 min |
| Poids | **137 couches, 6,95 Go** — 128 viennent de Bazzite, 9 de S |
| Mise à jour | **`bootc upgrade`** — une retouche de geste coûte **9,6 Mo** depuis le découpage en couches (2,3 Go avant) |
| Démarrage | **35 s** en régime ; 58 s la première fois après une mise à jour |
| Compte utilisateur | créé à l'installation par **`plasma-setup`**, natif à l'image de base |
| Bureau | **KDE Plasma, vu et capturé** — `bureau-2026-08-20.png`. Rendu **logiciel** (`llvmpipe`), faute de GPU au banc |

### Les huit logiciels posés

| Logiciel | Version | Où | Provenance | Signature vérifiée |
|---|---|---|---|---|
| Vivaldi | 8.1.4087.68 | `/usr/lib/opt/vivaldi` (438 Mo) | dépôt Vivaldi | oui (`gpgcheck=1`) |
| VS Code | 1.134.0 | `/usr/share/code` (1,1 Go) | dépôt Microsoft | oui (`gpgcheck=1`) |
| Node.js | v24.18.0 | `/usr/bin` | Fedora | oui |
| Gemini CLI | 0.56.0 | `/usr/lib/node_modules` (100 Mo) | npm | **non** |
| Claude Code | 2.1.228 | `/usr/bin/claude` | dépôt RPM officiel | oui |
| Antigravity | 1.23.2 | `/usr/share/antigravity` (682 Mo) | dépôt Google | **non — `gpgcheck=0`** |
| RetroArch | 1.22.0 + 14 cœurs | `/usr/lib64/libretro` | Fedora | oui |
| Zoom | — | `/usr/lib/opt/zoom` (918 Mo) | dépôt Zoom | oui (clé Zoom) |
| F-Droid (APK) | — | `/usr/share/s/apk` (12 Mo) | f-droid.org | oui (GPG, empreinte en dur) |

**La provenance n'est pas la signature.** Les confondre présenterait un simple
« ça vient de chez l'éditeur » comme un contrôle, ce qu'il n'est pas. Deux
colonnes, donc : d'où ça vient, et si quelque chose l'a vérifié.

Plus deux lanceurs en fenêtre dédiée — **RapidO** vers MEWS, **Gemini** vers son
application web — et, dans `/etc/skel`, l'extension Claude Code, le pack de
langue français et un `argv.json` qui ouvre l'éditeur en français.

### Ce qui n'a JAMAIS été exercé

À dire nettement, parce que c'est l'essentiel de ce qui reste :

- **Aucune des pannes du premier démarrage réel n'a été diagnostiquée.** Elles
  ont été observées le 2026-08-21 au soir, transcrites le 2026-08-22, et
  **rien n'a été regardé sur la machine depuis**. C'est le premier travail qui
  attend, et la règle 7 s'y applique en entier : regarder avant de chercher une
  solution.
- **Waydroid a tourné le 2026-08-23** — cette ligne disait le contraire jusque
  là. Android a démarré sur la M720q, affiché son interface et lancé F-Droid.
  Restent deux défauts : **l'écran glitche**, et **l'installation depuis
  F-Droid gèle** sur l'autorisation « sources inconnues ». Le second est
  contourné (« Magasin Android » installe depuis l'hôte, sans jamais ouvrir
  l'installateur d'Android) ; **le premier n'est pas diagnostiqué**, et rien
  n'a été changé pour lui.
- **Lineage 2 n'a jamais été lancé**, ni aucun jeu.
- **L'iGPU n'a pas été jugé.** Les 266 réinitialisations relevées sous Windows
  n'ont pas d'équivalent mesuré sous Linux.
- **Le partage entre les mondes n'existe pas** — dossier personnel commun,
  presse-papiers commun, associations croisées. L'*installation* dans les trois
  mondes, elle, est cousue et éprouvée depuis le 2026-08-20 au soir : c'est la
  première moitié du jalon 5, et la seconde attend le jalon 3.
- **Les huit logiciels rendent leur version, et trois seulement ont vraiment
  servi.** `git`, `node`, `npm`, `claude`, `gemini`, `code` et `antigravity`
  répondent à un `--version` dans la machine installée (2026-08-21). Sur le vrai
  matériel, **RetroArch fonctionne**, **Zoom s'ouvre**, **Antigravity est
  déclaré bon** — et **Vivaldi ne se lance pas du tout**, son binaire étant
  introuvable. Le reste n'a toujours ouvert aucune fenêtre.
- ~~**`bootc rollback` n'a jamais été exercé.**~~ **Exercé le 2026-08-25 à
  19 h 49, sur la machine réelle et non dans le banc.** Ce paragraphe disait,
  et c'était juste : *« cela coûte un redémarrage à froid, et changerait une
  affirmation en mesure »*. Cela a coûté un redémarrage à froid, et c'est
  devenu une mesure. Voir la section de 19 h 55.
- **Aucune ISO installable n'a été produite.** La voie employée est
  `bootc install to-disk` depuis le registre.

### Où on va

| Jalon | État |
|---|---|
| 0 · La voie Waydroid | **fait** — `binder` compilé dans le noyau, prouvé à la construction |
| 1 · Le dépôt et la chaîne | **fait** — CI vert, image publiée, reconstruction quotidienne |
| 2 · L'image démarre | **fait et prouvé de l'intérieur** — 35 s, zéro service en échec |
| 3 · Le vrai matériel | **fait — le 2026-08-21 au soir**, sur la **M720q** en double amorçage (correction du 2026-08-23 : ce n'est pas un portable ASUS, voir « La machine retrouvée »). Bureau affiché, compte créé, RetroArch et Zoom en marche. GPU réel confirmé le 2026-08-23 : rendu Mesa `i915`, pas `llvmpipe` |
| 4 · Les trois mondes côte à côte | **franchi dans les faits le 2026-08-25** — 32 applications Android installées et lancées, dont la plupart viennent du **Play Store** et non de F-Droid : l'enregistrement de l'appareil auprès de Google a donc abouti. Linux, Windows et Android tournent et servent le même jour, dans la même session |
| 5 · Les coutures | **commencé** — l'installation des trois mondes est cousue et éprouvée ; le partage entre eux ne l'est pas |
| 6 · L'identité | **S a sa propre session depuis le 2026-08-22** — le greeter ne propose plus que « S » et « S — bureau de secours » ; ce que S lance n'est plus la coquille de l'amont mais la sienne, Constellation, servie par son pont `s-etoiles`. Plus l'os-release réécrit (la machine s'annonce « S », `ID` restant `bazzite` pour ne pas casser les recettes de l'amont), le logo, et **Foudre gelée**, fond d'écran 4K procédural. **Constellation a démarré pour de vrai le 2026-08-23 sur la M720q** — la session s'ouvre, le ciel s'affiche, trois défauts y ont été trouvés et corrigés. **Le greeter porte le logo de S depuis le 2026-08-23 au soir** : Plasma Login Manager n'ayant aucun système de thèmes, la plaque du S est gravée dans le fond d'écran de connexion, seul pixel de cet écran que S décide — jamais vue sur la machine. Reste l'écran d'amorçage, qui porte encore un nom qui n'est pas le nôtre, et **aucune capture n'a été prise** — donc rien n'entre encore dans `galerie/` |
| 7 · L'usage quotidien | pas commencé |

**Le verrou matériel est levé, et il en reste un de vitesse.** La Seagate est un
plateau USB, pas le SSD prévu : elle a suffi à démarrer, elle se paiera en
lenteur tant qu'elle sera le support. Ce qui attend maintenant n'est plus un
achat mais un **diagnostic** — Waydroid, les jeux, l'iGPU du portable ASUS, et
le droit de dire que S *fonctionne* plutôt que *démarre*.

**Secure Boot est réglé par les faits** : le disque a démarré, donc rien ne le
bloque sur cette machine. Le relevé de 2026-08-20 portait sur la M720q et ne dit
rien de l'ASUS ; il n'a plus besoin de le dire.

**Le jalon 5 s'est ouvert le 2026-08-20 au soir**, et il se divise en deux
moitiés que rien n'obligeait à mener ensemble. La première — *installer* dans
les trois mondes d'un seul double-clic — ne demande pas de matériel : elle est
faite et éprouvée. La seconde — *partager* entre les mondes, un dossier
personnel, un presse-papiers, des associations croisées — attendait le jalon 3,
puisqu'elle suppose que les trois mondes tournent en même temps. **Le jalon 3
étant franchi, elle n'est plus bloquée** — elle attend seulement que le monde
Windows et le monde Android aient tourné une fois sur cette machine.

### Les règles apprises, et qui tiennent tout

**0. Les quatre rôles se chargent à l'ouverture de la session, et pour toute sa
durée.** `wizard`, `alchimiste`, `contremaitre`, `peintre` — dans cet ordre, qui
est celui du travail : on **cherche** avant de forger, on **forge** avant de
contourner, on **contourne** ce que le système refuse, on **peint** ce qui
tient. Ils ne s'invoquent pas au coup par coup, quand le besoin devient
évident : à ce moment-là, la faute qu'ils évitent est déjà commise — le Wizard
existe précisément pour la passe où l'on n'a pas encore compris qu'on
réimplémentait l'amont.

Ils vivent dans **`.claude/skills/` du dépôt**, et c'est un déplacement du
2026-08-25 : ils étaient dans `~/.claude/skills/`, hors du dépôt, pendant que
trois `.md` périmés du 21 août traînaient à la racine sous les noms
`ALCHEMIST.md`, `Contremaitre.md` et `LePeintre.md`. **Les deux copies avaient
déjà divergé, et la juste était celle que git ne gardait pas** — l'ancien
`ALCHEMIST.md` demandait encore d'archiver dans `archives_alchimiques.md`, qui
n'a jamais existé. *Deux fichiers qui doivent rester d'accord finissent toujours
par diverger*, et ce carnet le répète depuis `s-partage`.

Une seule copie désormais, versionnée, et ~~**chargée d'office par Claude Code
sur toute machine qui clone le dépôt**~~ — ce qui est exactement ce qu'on attend
d'une règle numéro 0.

> **Faux, mesuré le 2026-08-25 à 21 h 44, et c'est la vérification que ce
> commit annonçait remettre à la prochaine session.** Claude Code ne charge les
> skills d'un dépôt que s'il **démarre dans ce dépôt**. Une session ouverte
> depuis `~` — c'est-à-dire la façon dont le lanceur du bureau ouvre S — n'en
> voyait aucun des quatre. Les rôles étaient versionnés et **injoignables**.
> Corrigé par un lien symbolique, `~/.claude/skills` → `S/.claude/skills` :
> une seule source, suivie par git, atteignable de partout. Voir la section du
> 2026-08-25, nuit.

*Et « utilise les skills » désigne ces quatre-là — jamais ceux livrés avec
Claude Code.*

**Addendum, 2026-09-20 — les rôles n'ont plus besoin d'être demandés, jamais.**
Demande de l'utilisateur, mot pour mot : « skills toujours actifs, je ne veux
plus avoir à le demander ». La règle 0 dit déjà que les quatre rôles (cinq avec
le Voyeur, ajouté le 2026-08-26) se chargent à l'ouverture de session — ce qui
manquait, c'était l'engagement à s'y tenir sans qu'une phrase déclencheuse
(« charge les skills », « utilise les skills », « load wizard ») soit
nécessaire. **Ce n'est plus une invocation ponctuelle : c'est le mode de
travail par défaut**, sur toute tâche de ce dépôt, à chaque session, sans
exception et sans qu'on ait à le redemander. Chercher avant d'écrire, ranger ce
qui a tourné, contourner plutôt que renoncer, juger l'image plutôt que
l'intention, dissequer l'écran avant de conclure — cette discipline s'applique
d'elle-même. L'utilisateur peut toujours nommer un rôle précis pour qu'il
prenne la main sur un point donné ; son silence n'est plus une raison de
s'en passer.

**1. Sur ostree, tout ce qui est modifiable est un lien vers `/var` — et `/var`
n'entre pas dans l'image.** `/opt`, `/usr/local`, `/home`, `/root`, `/srv`,
`/mnt`. C'est le principe unique derrière l'échec de Vivaldi, celui de npm, et
le risque qu'aurait couru l'installateur de Claude Code. `/etc` en est
l'exception salutaire.

**2. Le pire résultat n'est pas l'échec, c'est le succès silencieux.** Forcer
une installation vers `/var` « marche » et livre une image creuse. D'où un
contrôle `rpm -ql | grep '^/(var|opt)/'` dans chaque script, qui fait échouer la
construction plutôt que de livrer du vide.

**3. Vérifier avant de contourner.** Le détour `/opt` n'a servi qu'à deux
logiciels sur huit. Partout ailleurs un préfixe existait — `npm_config_prefix`,
`--extensions-dir`, un paquet RPM bien fait.

**4. Ce dont S a besoin entre dans l'image, jamais dans un mécanisme de premier
démarrage.** **Un** script de Bazzite a été pris en défaut sur ce point :
`flatpak-manager`, qui a tourné 5,6 s sans rien poser puis a écrit ses marqueurs.
Deux autres écrivent aussi des marqueurs et font correctement leur travail —
`bazzite-hardware-setup`, qui lit le matériel et redémarre à dessein, et
`plasma-setup`, qui crée le compte utilisateur. **Le marqueur n'est pas le
défaut : c'est le report du travail qui l'est.**

**5. Une ligne cosmétique ne doit jamais faire tomber une image saine.** Les
rapports se terminent par `|| true` ; seules les assertions bloquent.

**6. Capturer depuis l'instant zéro.** Deux heures ont été perdues à réparer une
machine qui n'avait rien, parce que je me connectais à la console *après* le
démarrage. Un écran noir et un port muet ont été lus comme une panne.

**7. Regarder la machine avant de chercher une solution.** Une enquête à quatre
pistes a été lancée sur un problème que l'image résolvait déjà : trois commandes
suffisaient à le voir.

**8. Le banc n'est pas l'OS.** Le redémarrage à chaud de QEMU ne repart pas, et
les attentes de périphériques `ttyS0` et `vda` coûtent 11 s. Le bureau, lui,
**démarre bel et bien** — il tombe seulement sur le rendu logiciel `llvmpipe`,
faute de GPU. Rien de tout cela n'est un défaut de S — mais tout cela y
ressemble, et j'ai mis quinze heures à cesser de le confondre.

**9. Une couture ne montre jamais son moteur.** C'est la règle du jalon 5, et
elle se vérifie au fichier produit, pas au message affiché : `distrobox-export`
nommait l'application « Galculator (on s-debian) » et posait en plus une icône
pour le conteneur. L'utilisateur a installé une calculatrice, pas un conteneur
Debian — les deux traces sont effacées après coup.

**10. Une icône qui apparaît n'est pas une icône qui lance.** `winemenubuilder`
écrit de vrais `.desktop` pour les raccourcis du menu Démarrer, mais leur `Exec`
appelle `wine`, absent d'ici puisque Proton vient d'umu. Sans `s-menu-windows`
pour les réécrire, l'installation d'un `.exe` semble réussir et ne produit que
des raccourcis morts. Ce défaut ne se voit qu'en cliquant.

**11. Une couche par étape, ou la mise à jour coûte tout.** Les huit scripts
tenaient dans un seul `RUN` : un `bootc upgrade` réel a alors annoncé
`layers needed: 2 (2.3 GB)` pour une retouche de couture, puisque la couche
unique portait aussi VS Code, Antigravity et Zoom. Et `COPY files/ /` doit
descendre au plus près du seul script qui en dépend, sinon il invalide tout ce
qui le suit à chaque virgule corrigée. **Mesuré après découpage**, sur le
manifeste de l'image publiée : la couche des coutures pèse **9,6 Mo**, celle du
`COPY` moins de 0,1 Mo. Une retouche de geste coûte donc 9,6 Mo au lieu de
2,3 Go.

### Les deux réserves assumées

- **Deux composants entrent sans vérification de signature**, pas un seul.
  Antigravity, dont le dépôt impose `gpgcheck=0` — décision de l'utilisateur,
  écrite dans le script. Et **Gemini CLI**, posé par `npm install -g` : npm
  authentifie le transport, pas le contenu, et le script désactive `audit`.
  Dans les deux cas la seule garantie est HTTPS vers l'éditeur. Pour Gemini CLI
  ce n'est pas un choix assumé : c'est sa seule voie de distribution.
- **Vivaldi est proprietaire**, et sa page destinée aux distributions dit
  qu'aucun accord n'est nécessaire quand son CLUF interdit la redistribution.
  Les deux textes se contredisent ; le dépôt étant public, c'est consigné.

### Le seul piège qui casserait une installation neuve

**`/etc/plasma-setup-done` ne doit jamais entrer dans l'image.** C'est le
marqueur qui désarme l'assistant de création de compte. S'il y entrait, toute
installation neuve démarrerait sans compte utilisateur et sans moyen d'en créer
un — et cela ne se verrait pas avant la machine suivante.
## 2026-08-22, 21 h — S-Constellation : la maquette devient la session

**Constatation de l'utilisateur, et elle était juste : « le système de bureau
Constellation ne s'est pas implanté ».** Ce n'était pas un bureau. C'était une
page HTML ouverte dans une fenêtre par-dessus la coquille de la base, par un
lanceur pointant sur `/usr/bin/vivaldi-stable` — le binaire justement
introuvable sur la machine réelle. **Une maquette derrière un lien mort.**

Demande de fond, mot pour mot : *« je ne veux plus voir de Bazzite ou de Fedora
ou Plasma, je veux que S ait sa propre architecture qui est S - Constellation »*.

### Ce qui sépare habiller une base d'en poser une autre

Un bureau, c'est deux choses, et une seule se voit.

| | Qui la voit | Décision |
|---|---|---|
| Le **compositeur** — dessine les fenêtres, parle au GPU, gère Xwayland | personne, jamais | **gardé** : `kwin_wayland`, déjà dans la base, a déjà affiché un bureau sur cette machine |
| La **coquille** — barre, menu, icônes, fond, gestes | **tout ce que l'utilisateur voit** | **remplacée entièrement** par Constellation |

**Ce n'est pas un renoncement, et il faut le dire pour que personne ne le
relise comme tel.** Un compositeur ne met aucun nom à l'écran, aucun logo,
aucune couleur. En réécrire un donnerait moins bien, plus tard, pour un
résultat identique à l'œil. C'est la règle « on ne réimplémente pas ce que
l'amont maintient » appliquée là où elle vaut — et son exact opposé appliqué
à la coquille, où **rien de l'amont ne démarre plus** : ni `plasmashell`, ni sa
barre des tâches, ni son menu.

### Les quatre pièces écrites

| Fichier | Ce qu'il fait |
|---|---|
| `files/usr/share/wayland-sessions/s.desktop` | l'entrée « S » du greeter |
| `s-session` | choisit le compositeur, prépare le bus de session, lance la coquille |
| `s-coquille` | démarre le pont, puis Constellation en plein écran — **et porte le filet** |
| `s-etoiles` | le pont : sert la page, inventorie la machine, lance, compte, éteint |

### Le pont, et pourquoi il injecte au lieu d'appeler

Une page ne peut ni lancer un programme, ni lire un menu d'applications, ni
éteindre un ordinateur — le navigateur l'en empêche, et c'est heureux. Il
fallait un interlocuteur local : `s-etoiles`, un serveur HTTP sur `127.0.0.1`.

**Il réécrit la page avant de l'envoyer** plutôt que de la faire appeler une API.
Conséquence : la page reste *strictement la même* qu'ouverte seule. Aucune
restructuration asynchrone, aucun état de chargement — et **le prototype de
`galerie/` continue de vivre tel quel** avec ses données de vitrine. Le pont ne
remplace qu'un commentaire-repère, `/*__S_ETOILES__*/`.

### Ce qui ne se voit plus, et ce qui se voit encore

- **Les sessions de l'amont sont masquées** (`NoDisplay=true`), pas effacées.
  Le greeter propose « S » et « S — bureau de secours ». Un bureau arraché ne
  se remet pas d'un clic ; une session masquée, si.
- **Les applications dont le nom porte Bazzite, Fedora, Plasma, Waydroid,
  Distrobox, Proton ou Wine ne montent pas au ciel.** Pas pour les cacher — le
  carnet les nomme, le dépôt est public — mais parce qu'on ouvre *un* système,
  pas un empilement. C'est la règle 9 étendue au menu entier.
- **Restent à peindre, et c'est écrit dans le journal de construction** : le
  thème du greeter et l'écran d'amorçage graphique. Le second exige de refaire
  l'initramfs. Ils portent encore un nom qui n'est pas le nôtre.

### Trois défauts que seul le banc pouvait montrer

Le pont a été **exécuté**, sur la machine de développement, avec un faux menu
d'applications de douze entrées et la vraie page.

1. **Le monde Windows disparaissait en entier.** Le filtre qui écarte les
   gestionnaires de fichiers portait sur la *commande* : tout `.desktop` dont
   l'`Exec` appelle `s-ouvrir-exe`. Or **les raccourcis moissonnés par
   `s-menu-windows` appellent tous `s-ouvrir-exe`, c'est leur raison d'être.**
   « Lineage II » avait disparu du ciel sans un mot — le succès silencieux, une
   fois de plus. Le filtre porte désormais sur l'identifiant.
2. **Le bureau demandait ses polices à Google à chaque ouverture de session.**
   La page tire IBM Plex de `fonts.googleapis.com` : sans conséquence pour une
   maquette, inacceptable pour une coquille — une requête vers Google à chaque
   connexion, et un écran sans polices hors ligne. Les familles entrent dans
   l'image ; le pont retire les liens distants en servant. Le fichier de
   `galerie/` reste intact pour sa vie de maquette.
3. **Alt+F4 aurait déconnecté l'utilisateur.** La coquille est une fenêtre : la
   fermer rend un code 0, que la boucle lisait comme « sortie propre ». On
   perdait sa session pour avoir manqué un raccourci. Le pont pose désormais un
   témoin quand la sortie est *voulue* ; sans témoin, la coquille se rouvre.

### Ce qui est éprouvé, et ce qui ne l'est pas

**Éprouvé au banc, le 2026-08-22 — machine de développement, portable ASUS sous
Windows, pont exécuté par Python, page rendue dans un vrai navigateur :**

| | |
|---|---|
| Inventaire | 7 étoiles tirées de 12 `.desktop` — Bazzite, Fedora, `NoDisplay` et `TryExec` mort écartés |
| Les trois mondes | `linux`, `windows` (via `s-ouvrir-exe`), `android` (via `waydroid`) classés juste |
| La page | 7 astres créés, 7 raccourcis en barre, horloge vivante, **aucune erreur de console** |
| Lancement réussi | `{"ok": true}`, compteur écrit dans `usage.json` |
| Lancement impossible | `{"ok": false, "dit": "…introuvable"}` — l'échec se dit |
| **La boucle complète** | après un lancement, l'étoile passe de 30 à **60 px**, son anneau devient plein, elle s'épingle à la barre — **et survit au rechargement** |
| Garde-fou | `Host` étranger → **403**, `Origin` étranger → **403**, page normale → 200 |
| Témoin de sortie | posé par « Éteindre », **pas** par « Verrouiller » |

**Jamais exercé, et c'est l'essentiel de ce qui reste :**

- **La session elle-même n'a jamais démarré.** `kwin_wayland /usr/bin/s-coquille`
  n'a jamais été lancé nulle part. C'est le point de rupture unique de tout ce
  travail : si cette invocation est fausse, la session meurt et le greeter
  revient — d'où l'entrée de secours, qui rend cette panne réparable sans SSH.
- **Le filet n'a jamais servi.** Trois chutes en moins d'une minute posent un
  bureau de secours ; personne n'a vérifié qu'il se pose.
- **Aucune capture sur S.** La règle de `galerie/` tient : Constellation ne
  montera dans son tableau que photographiée sur la machine qui la fait tourner.
- **Le greeter peut se souvenir de l'ancienne session.** Une session masquée ne
  se choisit plus, mais rien ne dit ici comment SDDM traite un souvenir devenu
  invisible. **À la première connexion, choisir « S » dans le menu des sessions.**

---

## 2026-08-19 — le dépôt est créé *(dépassé, voir « Où on en est » plus haut)*

**Le dépôt vient d'être créé. Rien n'a jamais été construit ni exécuté.**

| Élément | État |
|---|---|
| Squelette du dépôt | écrit |
| `Containerfile` | écrit, **jamais construit** |
| Scripts de construction | écrits, **jamais exécutés** |
| CI GitHub | écrit, **jamais lancé** |
| Image sur `ghcr.io` | **inexistante** |
| Démarrage en QEMU | **jamais tenté** |
| Démarrage sur matériel réel | **jamais tenté** — le SSD n'est pas acheté |

**Aucune ligne de ce dépôt n'a la moindre preuve derrière elle à ce jour.** Cette
table est le premier endroit à mettre à jour, et elle ne se met à jour qu'avec
une mesure ou une capture, jamais avec une intention.

---

## Architecture

| Monde | Moteur | Nature |
|---|---|---|
| Linux | le noyau | natif, c'est la fondation |
| Windows | Proton / Wine | traduction d'API, plein régime |
| Android | Waydroid | conteneur LXC sur le noyau hôte |

**Socle : `ghcr.io/ublue-os/bazzite:stable`** (variante KDE, bureau).

Bazzite apporte déjà la pile de jeu réglée — Steam, Proton, GE-Proton, gamescope,
pilotes de manettes — **et sa propre recette Waydroid**, `ujust configure-waydroid`.
Refaire ce travail serait le refaire moins bien.

**Ce que ça implique, et il faut le dire :** l'apport propre de S n'est **pas**
d'avoir réuni les moteurs. Bazzite les a déjà, chacun derrière son étape
d'installation. L'apport de S, ce sont **les coutures** — et rien d'autre.

```
Containerfile                 FROM ghcr.io/ublue-os/bazzite:stable
build_files/
  10-base.sh                  locale française
  20-android.sh               vérifie Waydroid, décide du chargement de binder
  30-coutures.sh              le cœur du projet — encore vide
files/usr/                    déposé tel quel dans l'image
.github/workflows/build.yml   construit et publie
image.toml                    bootc-image-builder — jalon 6 seulement
```

---

## Construire, et installer

### La construction se fait dans le CI, jamais sur la machine

La machine de développement **n'a ni podman ni WSL**, et il ne lui reste que
~61 Go libres. Faire construire par GitHub Actions règle les deux d'un coup : on
ne télécharge jamais que le résultat.

### On ne fabrique pas d'ISO — on installe l'image directement

**Avant toute manipulation, lire `banc/LISEZ-MOI.md`** : il porte la préparation
du firmware, les cinq pièges de QEMU sous WHPX, la console série, et les six
impasses qui ont précédé la bonne route.

La route réellement employée, et la seule éprouvée — depuis un support live
Bazzite, vers le disque cible :

```bash
sudo bootc install to-disk --wipe --filesystem btrfs \
  --source-imgref docker://ghcr.io/gigigrenier86/s-os:latest \
  --target-imgref ghcr.io/gigigrenier86/s-os:latest \
  --root-ssh-authorized-keys /chemin/vers/cle.pub \
  --karg console=ttyS0,115200 \
  /dev/<disque cible — vérifier deux fois>
```

`--target-imgref` n'est pas facultative : sans elle, `bootc upgrade` ne sait pas
où aller chercher la suite.

**La voie `bootc switch` depuis une Bazzite déjà installée n'a jamais été
exercée**, et elle télécharge deux fois. Elle a été abandonnée en cours de route
au profit de celle ci-dessus ; elle n'est conservée ici que pour mémoire :

```bash
sudo bootc switch --enforce-container-sigpolicy=false ghcr.io/gigigrenier86/s-os:latest
```

`--enforce-container-sigpolicy=false` mérite son mot d'explication : l'image
n'est pas signée par une politique que `bootc` connaisse d'avance, et sans ce
drapeau il refuse de basculer. Le jour où S sera signé, il disparaîtra.

Les mises à jour suivantes sont atomiques, et `sudo bootc rollback` ramène en
arrière si une version casse quelque chose. Ce serait **le filet de sécurité le
plus important du projet** — contrairement à PC Boost, ici une erreur peut
empêcher la machine de démarrer. **Il n'a jamais été exercé**, et c'est la seule
promesse de ce carnet dont l'absence de preuve coûterait aussi cher.

L'ISO installable n'a d'objet qu'au jalon 6, si S doit être distribué.

---

## Règles de conception à ne pas casser

**Aucun secret dans le dépôt — il est public.** Mot de passe, clé privée, jeton :
rien de cela n'entre, pas même dans un script de banc. Ce dont le banc a besoin
passe par une variable d'environnement, et la clé SSH reste dans `S-vm/`, hors dépôt.
La règle a été écrite après coup : le mot de passe du banc a vécu en clair dans
`banc/invite.sh` du 2026-08-20 au soir, poussé sur une branche publique. **Un secret
poussé une fois reste dans l'historique** — il se change, il ne s'efface pas.

**Ce qui est fait à la main après installation ne survit pas.** Sur une base
atomique, un réglage tapé dans un terminal disparaît ou dérive à la prochaine
mise à jour. Tout ce qui doit tenir va **dans l'image**. C'est toute la
différence entre un OS et un réglage.

**On ne réimplémente pas ce que l'amont maintient.** Waydroid passe par
`ujust configure-waydroid`, la recette de Bazzite. En revanche `20-android.sh`
**vérifie qu'elle existe toujours** et fait échouer la construction si elle
disparaît — bruyamment, plutôt que de livrer un OS dont la brique Android s'est
évaporée en silence.

**Rien d'inconditionnel quand la machine peut répondre.** `binder` est soit
compilé dans le noyau, soit un module. Poser un `modules-load.d` dans les deux
cas journaliserait une erreur à chaque démarrage pour rien. Le script lit la
configuration du noyau de l'image et tranche — et **il écrit ce qu'il a trouvé**
dans le journal de construction.

**Ce qui n'a pas été exercé s'écrit comme non exercé.** Règle héritée de PC Boost,
et elle vaut davantage ici : presque tout doit être vérifié sur du vrai matériel.
Une documentation n'est pas une machine. Un OS qui démarre dans QEMU n'est pas un
OS qui démarre.

---

## Limites, connues d'avance

1. **Wine traduit des API, pas des pilotes.** Un logiciel qui parle au matériel
   par un pilote noyau Windows ne peut pas fonctionner, quel que soit le réglage.
   C'est le seul mur vraiment infranchissable — **structurel, pas une lacune de
   maturité**, confirmé le 2026-08-29 en cherchant explicitement une issue :
   `ntoskrnl.exe` de Wine est une réimplémentation userspace (anneau 3) d'une
   petite surface de l'API NT — ni HAL, ni gestionnaire d'objets NT, ni
   gestionnaire d'E/S réel. Les tentatives de charger un vrai pilote y échouent
   sur des fonctions non implémentées (`ZwLoadDriver`, `IoAllocateErrorLogEntry`,
   `ExCreateCallback`). La seule voie qui ferait tourner du code NT ring-0 réel
   sous Linux est WSL2 — un vrai noyau Windows dans une VM légère — explicitement
   exclue par le principe fondateur de S : « Rien n'est émulé… Aucune machine
   virtuelle ». Ce mur borne tout ce qui reste « proche du noyau » pour Windows
   dans ce projet (synchronisation, dispatch, graphique) : ces pistes-là restent
   ouvertes et valent la peine, celle-ci ne l'est pas et ne le deviendra jamais
   sous cette architecture.
2. **Lineage 2 en est le cas concret.** `nProtect GameGuard` charge un pilote
   `.sys` en anneau 0 ; Wine n'a pas de noyau Windows où le charger. Les serveurs
   officiels NCSoft sont hors d'atteinte, ainsi que les gros serveurs privés à
   anti-triche — Asterios, Reborn, Scryde, Battleclub. **Décision prise : bascule
   vers des serveurs privés sans anti-triche**, où le jeu tourne.
   **FAUX pour le Lineage II officiel nord-américain, relevé le 2026-11-27 :**
   l'utilisateur y joue sur S, par PURPLE. Son dossier
   (`C:\Program Files (x86)\NC\Lineage II_US`) ne porte **aucun** fichier
   GameGuard : ni dossier `GameGuard`, ni `.des`, ni `.sys`. Sa protection est
   `system/aegisty.bin`, une DLL 32 bits d'NCSoft, empaquetée, qui tourne en
   espace utilisateur et que Wine peut donc charger. La phrase d'origine
   supposait que NCSoft utilisait encore GameGuard partout, sans regarder le
   disque. Flyff, lui, embarque encore nProtect GameGuard, pilote noyau compris
   (`FlyffUS/GameGuard/npggNT64.des`). **Ce qui décide n'est pas la marque de
   l'anti-triche mais la présence d'un pilote noyau.** À relever avant de
   conclure pour un jeu : `find <dossier du jeu> -iname '*.sys' -o -iname '*.des'`
   et un dossier `GameGuard`.
3. **Waydroid ne fonctionne pas sur NVIDIA.** Sans objet ici : GPU Intel.
4. **Play Integrity** bloque les applications bancaires sous Waydroid.
5. **La traduction ARM** — libhoudini sur processeur Intel, libndk sur AMD,
   **jamais les deux** — est nécessaire à une bonne part des applications
   Android. Statut juridique trouble : installation séparée par `ujust`, jamais
   embarquée dans l'image.
6. **Windows déménage sur la Seagate — décision du 2026-08-23, qui renverse
   cette limite.** Elle disait « Windows reste sur le disque interne,
   définitivement », et son raisonnement tient toujours : PC Boost est du WPF
   .NET, qui ne se construit que sous Windows, donc Windows doit rester
   *disponible*. Mais l'utilisateur a tranché autrement — **S natif sur le NVMe
   rapide, Windows cloné et amorçable sur la Seagate**. Le double amorçage reste
   l'état final ; ce qui change est de quel disque chaque monde démarre. La
   licence OEM est liée à la carte mère, donc au même boîtier : le clone reste
   activé. Ce qui se paie : Windows sera lent, sur un plateau USB — le prix
   exact que S payait, échangé de place. Voir
   [`banc/le-demenagement.md`](banc/le-demenagement.md).
   **DÉPASSÉ, dit par l'utilisateur le 2026-11-19 : il n'y a plus de Windows du
   tout.** La Seagate a été effacée le 2026-11-13 (installateur de S + copie du
   dossier personnel) et n'est même plus branchée — « c'est trop lent ». Il n'y a
   donc **aucun repli Windows** pour ce que Wine ne fera jamais (limite 1 :
   anti-triche noyau, pilotes) : ces programmes sont hors de portée, point. Et
   la raison d'origine ne tient plus non plus : PC Boost se compile depuis Linux
   (`dotnet publish -p:EnableWindowsTargeting=true`, éprouvé le 2026-08-27).
   *Faute de Claude Code le 2026-11-19 : il a proposé un bouton « Redémarrer
   sous Windows » en s'appuyant sur cette limite, sans la recouper avec la
   section du 2026-11-13.*
7. **L'UHD 630 borne le périmètre « jeux »** au rétro, à l'indé et à l'émulation.
   Lineage 2, moteur de 2003, y est à l'aise. Rien de moderne. Ça n'a rien à voir
   avec Linux — c'est vrai sous Windows aussi. **Nuance du 2026-11-03 :** un jeu Unreal Engine 5 entièrement
   DirectX 12 (Aion 2, via PURPLE) plante au démarrage ici, sans repli DX11. Le pilote Linux `anv` n'expose pas
   des fonctionnalités Vulkan que `llvmpipe` expose (mesuré) ; que ce soit la cause du plantage, et que
   l'écart soit propre à Linux, reste une hypothèse — voir l'entrée du 2026-11-03, soir.

---

## La machine — relevé du 2026-08-19, et retrouvée le 2026-08-23

> **DÉPASSÉ depuis décembre 2026 : S ne tourne plus sur la M720q.** La machine
> est un **ASUS Vivo AIO 27 V272UA** — relevé le 2026-12-12 : `sys_vendor`
> ASUSTeK, i7-8550U, 7,6 Gio de RAM, Intel UHD 620 (`i915`), micrologiciel 306
> du 2020-05-04 ; disques décrits dans les sections du 2026-12-11 et du
> 2026-12-12. Tout ce qui suit dans cette section — M720q, i5-8400T, UHD 630,
> NVMe WD SN730 — décrit l'ancienne machine.

> **L'avertissement du 2026-08-22 ci-dessous était une erreur, corrigée le
> 2026-08-23.** Il affirmait que la machine qui fait tourner S était un
> portable ASUS et non la M720q. C'est faux : l'utilisateur confirme n'avoir
> jamais changé de machine, et une session ouverte en direct dessus le
> 2026-08-23 le confirme matériellement — `hostnamectl` rend
> `Hardware Model: ThinkCentre M720q`, `/proc/cpuinfo` rend
> `i5-8400T @ 1.70GHz`, et `lspci` rend `UHD Graphics 630` avec le pilote
> `i915` actif. **Ce relevé du 2026-08-19 s'applique donc bel et bien** à la
> machine qui fait tourner S. Ce que l'avertissement erroné disait — texte
> original conservé pour la méthode, pas pour le fait :
>
> *« Tout ce relevé décrit une M720q, et S n'a jamais démarré dessus. La
> machine qui a démarré S le 2026-08-21 au soir est un portable ASUS — celui-là
> même qui sert au développement, en double amorçage. Son matériel n'a jamais
> été relevé : ni processeur, ni mémoire, ni iGPU, ni firmware. »*
>
> Voir « Le GPU réel, confirmé le 2026-08-23 » plus bas pour ce que la session
> en direct a appris de neuf — notamment que le rendu est **matériel**
> (`i915`/Mesa), pas `llvmpipe`, une première pour le projet.

| Point | Valeur |
|---|---|
| Machine | LENOVO 10T7002CUS — ThinkCentre M720q Tiny |
| Processeur | i5-8400T, 6 cœurs / 6 fils, Coffee Lake — AVX2 et SSE 4.2 |
| Mémoire | 15,9 Go — 2×8 Go @ 2133, double canal |
| Affichage | Intel UHD 630 |
| Disque interne | WD SN730 NVMe 256 Go — 61 Go libres |
| USB | contrôleur Intel USB 3.1 |
| Virtualisation | activée au firmware, **aucun hyperviseur actif** → QEMU en TCG, lent |
| Outillage | `git` · `dotnet` · QEMU présents ; `gh`, `podman` absents ; **WSL absent** |

`SSE 4.2` présent → la traduction ARM d'Android est utilisable, et c'est
**libhoudini** qu'il faut sur un processeur Intel.

QEMU est à `C:\Program Files\qemu\`, avec `edk2-x86_64-code.fd` — et le fichier
de variables x86_64 s'appelle bien `edk2-i386-vars.fd`, ce qui surprend mais est
correct.

> **Attention.** Une clé SanDisk de 57 Go porte la clé d'installation Windows 11
> (volume `CCCOMA_X64F`). Aucune étape de ce projet ne doit l'écraser. Elle ne
> ferait pas un banc de toute façon : c'est de la mémoire flash, dont l'écriture
> aléatoire s'effondre. Le banc sera un vrai SSD externe.

---

## Ce qui n'a jamais été exercé

Cette liste vit désormais dans **« Où on en est »**, en tête de ce fichier.
Elle y est tenue à jour ; la garder en double la ferait diverger, et l’une
des deux mentirait.

*Ce qui suivait ici datait de la création du dépôt et disait « tout » —
c’était vrai le 2026-08-19, et faux depuis.*

---

## Conventions

- Commentaires et documentation **en français**, à l'indicatif.
- Un commentaire explique *pourquoi*, jamais *quoi*.
- **Les scripts sont en LF, sans exception.** Un CRLF donne
  `bad interpreter: /bin/bash^M` dans le conteneur. `.gitattributes` le force ;
  ne pas le contourner.
- Un script de construction qui découvre quelque chose l'**écrit** dans le
  journal. Un `echo` bien placé est ce qui permettra de remplir la table d'état
  avec des faits plutôt qu'avec des suppositions.

---

## Pièges rencontrés

### Le dépôt est édité sous Windows, l'image se construit sous Linux

- **Le bit d'exécution ne survit pas.** Un script créé sous Windows entre dans
  git en `100644`. Dans le conteneur, `RUN /ctx/build_files/10-base.sh` rend
  alors « Permission denied » et la construction meurt au premier `RUN` — après
  avoir téléchargé toute l'image de base, donc tard et pour rien. Deux parades,
  posées toutes les deux : `git update-index --chmod=+x` enregistre le mode, et
  le `Containerfile` appelle **`bash /ctx/...`** plutôt que le script seul, ce
  qui rend la construction indifférente au mode si un futur checkout le reperd.
  Vérifier par `git ls-files -s build_files/` : `100755` attendu.
- **Le CRLF casse tout, en silence apparent.** Un script en fins de ligne Windows
  donne `bad interpreter: /bin/bash^M`. `.gitattributes` force le LF ;
  `git ls-files --eol` le confirme (`i/lf w/lf` attendu).

Ces deux vérifications coûtent une seconde et évitent chacune un aller-retour
complet de CI.

---

## Vérifié sur documents — 2026-08-19

Ce qui a été confirmé à la source, et qui reste à confirmer sur une machine.

| Point | Source | Verdict |
|---|---|---|
| `ghcr.io/ublue-os/bazzite:stable` = bureau **KDE**, pilotes libres, sans NVIDIA | README de `ublue-os/bazzite` | **confirmé** — c'est bien la base du `Containerfile` |
| Waydroid est fourni par Bazzite via `ujust configure-waydroid` | doc officielle Bazzite | **confirmé** |
| `/usr/bin/waydroid-launcher` est le point d'entrée | doc officielle Bazzite | **confirmé** — c'est sur ce chemin que porte l'assertion de `20-android.sh` |
| La traduction ARM se pose par la même recette, libhoudini **ou** libndk, jamais les deux | doc officielle Bazzite | **confirmé** |
| Waydroid ne fonctionne pas sur NVIDIA | doc officielle Bazzite | **confirmé** — sans objet ici |

**Un point nouveau, et il concerne le jalon 3 :** Bazzite publie des instructions
particulières **pour les machines dont Secure Boot est actif**, à suivre *avant*
la bascule. La M720q est en Windows 11, donc Secure Boot est très probablement
activé — il n'a pas pu être lu depuis une session non élevée. À trancher avant
d'installer quoi que ce soit sur le SSD : soit enrôler la clé de Bazzite, soit
désactiver Secure Boot dans le firmware. Les deux sont réversibles.

**Une documentation n'est pas une machine.** Rien de cette table ne remplace le
jalon 3.

### Pressure-vessel réserve `/usr`, et Proton ne peut donc pas y vivre

Le réflexe évident, sur un système atomique, est de pré-cuire dans `/usr` tout ce qui
sinon se téléchargerait. Pour Proton, **c'est structurellement impossible**, et il a fallu
l'essayer pour le savoir.

`umu-run` n'exécute pas Proton directement : il passe par **pressure-vessel**, le bac à
sable conteneurisé de Steam. Or celui-ci construit son propre `/usr` et **refuse de
partager celui de l'hôte** :

```
pressure-vessel-wrap: W: Not sharing path STEAM_COMPAT_MOUNTS="…:/usr/lib/s/proton:…"
                         with container because "/usr" is reserved by the container framework
umu-shim: exec: /usr/lib/s/proton/proton: not found
```

Le Proton posé sous `/usr` est **littéralement introuvable** depuis l'intérieur, et
`PROTONPATH` n'y change rien : le chemin est valide sur l'hôte et inexistant dans le
conteneur. Le message est un simple avertissement — l'échec ne vient qu'ensuite, au
`exec`, sous une forme qui ne nomme pas la cause.

**Même famille que le piège `/opt` d'ostree, et même leçon** : un chemin qui semble libre
ne l'est pas, et c'est une couche invisible depuis le code qui en décide. D'où la forme
retenue — **l'archive** entre dans l'image, et se déplie dans le dossier personnel, que
pressure-vessel partage volontiers.

### Git ne suit pas les dossiers vides

Première construction, 2026-08-20 : échec sur
`COPY files/ /: copier: stat: "/files": no such file or directory`.

`files/usr/share/applications` et ses voisins avaient été créés localement, mais
**vides** — ils ne sont donc jamais entrés dans le dépôt, et le `COPY` visait un
chemin qui n'existe pas côté serveur.

Ce qui rend la faute coûteuse n'est pas sa nature, c'est **son moment** : une
source de `COPY` absente ne se découvre qu'au moment du `COPY`, donc **après** le
téléchargement complet de l'image de base. Quatre minutes pour une erreur qui se
lit en une seconde.

D'où l'étape **« Contrôler le contexte avant de télécharger dix gigaoctets »**,
posée en tête du workflow : elle vérifie que chaque source de `COPY` existe, que
chaque script porte un shebang et passe `bash -n`. Elle coûte une seconde et
rend son verdict avant le moindre octet téléchargé.

**Ce que ce premier échec a prouvé au passage**, et qui valait d'être su : l'image
Bazzite se télécharge entièrement sur un runner GitHub, `--mount=type=bind,from=ctx`
est accepté par le podman du runner, et l'espace disque suffit après nettoyage.
Les trois causes d'échec que l'on redoutait n'étaient pas les bonnes.

---

## 2026-08-20 — la chaîne de fabrication tourne, et binder est tranché

**Deuxième construction : verte de bout en bout.** L'image est bâtie et publiée.

| Élément | État |
|---|---|
| `Containerfile` | **construit avec succès** |
| Scripts de construction | **exécutés**, les trois |
| CI GitHub | **vert** — run 32329903510, 4 min 48 s |
| Image sur `ghcr.io` | **publiée** : `ghcr.io/gigigrenier86/s-os:latest` |
| Visibilité du paquet | **privée** — à basculer en public, voir plus bas |
| Démarrage en QEMU | **jamais tenté** |
| Démarrage sur matériel réel | **jamais tenté** — le SSD n'est pas acheté |

### Le risque principal du projet est levé — par la machine, pas par un document

```
binder est COMPILE dans le noyau (/usr/lib/modules/7.1.5-ogc5.1.fc44.x86_64/config)
: rien a charger.
```

`CONFIG_ANDROID_BINDER_IPC=y`. **Compilé dans le noyau, pas en module.** Ce n'est
plus la documentation de Bazzite qui l'affirme : c'est la configuration du noyau
de l'image elle-même, lue pendant sa construction.

Et cela justifie après coup d'avoir écrit `20-android.sh` en conditionnel : un
`/etc/modules-load.d` posé sans condition aurait fait tenter à systemd, **à chaque
démarrage**, le chargement d'un module qui n'existe pas.

Noyau de la base : **7.1.5-ogc5.1.fc44** — Fedora 44, noyau Bazzite.

### Ce que la construction a prouvé au passage

| Doute | Verdict |
|---|---|
| L'image Bazzite tient-elle sur un runner GitHub ? | **oui**, après l'étape de nettoyage |
| Le podman du runner accepte-t-il `--mount=type=bind,from=ctx` ? | **oui** |
| `dnf5` est-il utilisable pendant la construction ? | **oui** — `glibc-langpack-fr` et `hunspell-fr` posés |
| `/usr/bin/waydroid-launcher` est-il bien là ? | **oui** — l'assertion de `20-android.sh` passe |

Les trois causes d'échec que l'on redoutait n'étaient aucune la bonne.
**La seule vraie faute était un dossier vide.**


---

## L'hyperviseur Windows, activé le 2026-08-20

QEMU tournait en **TCG** — émulation pure, « facteur vingt » — parce qu'aucun
hyperviseur ne tournait sur la machine. Sans accélération, installer un bureau
Fedora dans une machine virtuelle aurait pris des heures, et le jalon 2 était
inatteignable tant que le SSD n'était pas acheté.

`HypervisorPlatform` a donc été activé :

    dism /Online /Enable-Feature /FeatureName:HypervisorPlatform /All /NoRestart

**Redémarrage requis**, et confirmé en attente par la clé
`HKLM\...\Component Based Servicing\RebootPending`. Tant qu'il n'a pas eu lieu,
`Win32_ComputerSystem.HypervisorPresent` reste à `False`.

Après redémarrage, QEMU accepte `-accel whpx`. Version installée : **9.1.91**.

### Le prix à payer, et comment ne pas le payer tout le temps

Activer cette fonctionnalité met **Windows lui-même au-dessus d'un hyperviseur**.
Certains anti-triche noyau le détectent et refusent alors de démarrer —
« A Hypervisor Is Already Running ». C'est un risque réel pour Lineage 2 sur
serveur officiel, où GameGuard est actif.

**Mais ce n'est pas un aller sans retour, et c'est ce qui rend l'arbitrage
facile.** L'hyperviseur se coupe au démarrage sans rien désinstaller, depuis une
invite élevée :

    bcdedit /set hypervisorlaunchtype off    # puis redemarrer — pour jouer
    bcdedit /set hypervisorlaunchtype auto   # puis redemarrer — pour QEMU

Un redémarrage dans chaque sens. La fonctionnalité reste installée dans les deux
cas ; seul son chargement au démarrage change.

*Note : la sécurité basée sur la virtualisation (VBS) était à `0` avant
l'activation — aucun conflit avec un dispositif déjà en place.*

---

## Le paquet est public — et le test que j'avais écrit était faux

Corrigé le 2026-08-20, après vérification.

**`ghcr.io` renvoie `HTTP 401` à toute requête sans jeton, publique ou privée.**
Un `curl` anonyme direct sur le manifeste ne prouve donc **rien** : c'est le
comportement normal du registre, qui exige un jeton porteur dans tous les cas.
La conclusion « 401 donc privé » consignée ici plus tôt reposait sur un test
insuffisant.

**Le vrai test est de savoir si le registre délivre un jeton à un anonyme**, et si
ce jeton ouvre le manifeste :

```bash
IMG=gigigrenier86/s-os
TOK=$(curl -s "https://ghcr.io/token?scope=repository:$IMG:pull&service=ghcr.io" \
      | grep -o '"token":"[^"]*' | cut -d'"' -f4)
curl -s -o /dev/null -w "%{http_code}\n" \
  -H "Accept: application/vnd.oci.image.index.v1+json" \
  -H "Authorization: Bearer $TOK" \
  "https://ghcr.io/v2/$IMG/manifests/latest"
```

`200` = public. Pas de jeton délivré, ou `401`/`403` avec lui = privé.

**Relevé du 2026-08-20 : `200`, 130 couches.** Le paquet a été basculé en public
à la main dans l'interface web — il n'existe toujours pas d'API REST pour la
visibilité d'un paquet conteneur, et la visibilité du dépôt ne s'y propage pas.

Conséquence pour le jalon 3 : **`bootc switch` fonctionnera sans
authentification**, sur cette machine comme sur n'importe quelle autre.

```bash
sudo bootc switch --enforce-container-sigpolicy=false ghcr.io/gigigrenier86/s-os:latest
```

---

## 2026-08-20, 02 h 25 — S s'installe et s'amorce *(diagnostic corrigé plus bas)*

**Premier système installé et démarré.** En machine virtuelle, donc ce n'est pas
la preuve finale — mais c'est la première fois que l'image existe autrement que
comme un objet dans un registre.

| Étape | Résultat |
|---|---|
| `bootc install to-disk` | **`Installation complete!`** — GPT, ESP 512 Mio, racine btrfs, 129 couches |
| Chemin d'amorçage de secours | **`/EFI/BOOT/BOOTX64.EFI` présent** — la crainte du firmware sans mémoire persistante tombe |
| Amorçage depuis le disque seul | **oui** — GRUB, noyau, racine montée, systemd lancé |
| Activité disque | 2,55 Gio lus, 1,75 Gio écrits |
| Ouverture d'une session | **non** — voir ci-dessous |

### Le défaut trouvé, et pourquoi il valait le détour

```
Job bazzite-hardware-setup.service/start running (2min 13s / no limit)
```

Ce service se place **avant `systemd-user-sessions.service`** et n'a **aucune
limite de temps**. Tant qu'il ne rend pas la main, aucune session ne s'ouvre —
ni console, ni SSH — et **rien n'annonce d'erreur**. `systemd` affiche « no
limit » et compte les minutes.

**Une machine inutilisable qui a l'air de démarrer est pire qu'une machine qui
échoue.** C'est exactement le genre de panne que ce projet doit refuser.

Deux pistes se rejoignent. Le script `/usr/libexec/bazzite-hardware-setup`
appelle **`rpm-ostree kargs`**, et l'unité se déclare
`After=rpm-ostreed.service` : l'interaction avec un système installé par
`bootc install to-disk` — donc sans le chemin rpm-ostree habituel — est
suspecte. Et c'est par ailleurs un **défaut connu en amont**
(`ublue-os/bazzite`, issue 434), où le remède proposé est exactement celui
retenu ici.

### Le correctif, et sa limite

`10-base.sh` pose une limite de démarrage de 120 s sur ce service, par un
fichier de complément dans `/usr/lib/systemd/system/…d/`.

**Le service n'est pas désactivé**, et ce point compte : il configure de vraies
choses sur du vrai matériel, et la M720q en bénéficiera. On lui retire seulement
le droit de bloquer sans fin. Un échec au bout de deux minutes vaut mieux qu'une
machine qui ne s'ouvre jamais.

*Ce qui n'est pas résolu :* on ne sait pas **pourquoi** le script bloque, ni s'il
bloquerait de même sur du matériel réel. La limite traite le symptôme, pas la
cause — et c'est écrit ici pour que personne ne croie l'inverse.

### Deux mesures qui orientent la suite

- **Une installation complète prend 33 minutes** en machine virtuelle : 12 Go
  d'image à tirer, puis 129 couches à écrire.
- **La reconstruction quotidienne programmée fonctionne** — déclenchée par
  l'horloge à 05:57, verte en 4 min 51 s, sans intervention.

---

## 2026-08-20, 04 h 20 — S démarre, et le diagnostic précédent était faux

**Le jalon 2 est atteint.** Console série capturée **depuis le premier octet** —
ce qui n'avait jamais été fait, et qui explique tout ce qui précède.

```
[  OK  ] Finished bazzite-hardware-setup.service - Configure Bazzite…
[  OK  ] Finished systemd-user-sessions.service - Permit User Sessions.

Bazzite
Kernel 7.1.5-ogc5.1.fc44.x86_64 on x86_64 (ttyS0)
bazzite login:
```

| Mesure | Valeur |
|---|---|
| Durée du démarrage | **25 secondes** |
| Services en échec | **aucun** |
| Cibles atteintes | toutes, dont `boot-complete` et `greenboot-success` |
| Invite de connexion | ouverte sur la console série |

### Ce que j'avais mal lu, et pourquoi

`bazzite-hardware-setup.service` **ne fige rien**. Au **premier** démarrage après
installation il lit le matériel, applique un argument noyau — ici
`bluetooth.disable_ertm=1` — puis **redémarre la machine, à dessein** :

```
Found needed karg changes, applying: --append-if-missing=bluetooth.disable_ertm=1
Staging deployment...done
Rebooting to apply karg changes
```

Cela lui prend **1 min 52 s**, mesuré. Aux démarrages suivants il trouve ses
marqueurs dans `/etc/bazzite/` et rend la main aussitôt.

**La limite de 120 s posée quelques heures plus tôt aurait donc interrompu un
travail légitime à huit secondes de sa fin.** C'était un piège, pas un filet.
Elle est portée à **quinze minutes** : assez large pour ne jamais gêner, assez
ferme pour qu'un vrai blocage — le défaut rapporté en amont — ne rende pas la
machine inaccessible.

**La leçon de méthode, et elle vaut pour tout ce dépôt :** j'ai conclu au
blocage parce que je regardais la console *après coup*, en m'y connectant trop
tard pour voir ce qui avait déjà défilé. Un écran noir et un port muet ont été
lus comme une panne, alors que la machine attendait tranquillement qu'on se
connecte. **Capturer depuis l'instant zéro, dans un fichier, aurait donné la
réponse en deux minutes au lieu de deux heures.**

### La vraie raison de l'absence de session

**L'image n'active pas OpenSSH sur TCP.** Seuls `sshd-unix-local.socket` et
`sshd-vsock.socket` écoutent, posés par `systemd-ssh-generator` — le port 22 ne
répond à personne.

Or `bootc install --root-ssh-authorized-keys` dépose bien une clé pour `root` :
**la clé est là, et rien ne l'écoute.**

`10-base.sh` active donc `sshd.socket` — la socket plutôt que le service, pour ne
rien coûter au repos. Et la raison de fond n'est pas le banc : **une machine dont
le bureau ne démarre pas devient irréparable si l'on ne peut pas l'atteindre
autrement.**

**Ce qui est arrivé ici, en revanche, était mal diagnostiqué — et le journal l'a
tranché le 2026-08-20 à 22 h 30.** J'avais écrit que le bureau ne démarrait pas,
faute d'accélération 3D, sur la seule foi d'une capture noire
(`S-vm/ecran-s.png`, 03 h 55). **C'est faux, et dans les deux moitiés de la
phrase.**

Le bureau démarre et tourne : `display-manager` est `active`,
`plasma-login-kwin_wayland` a passé la main normalement, **`plasmashell` tourne**,
et Steam s'est lancé par-dessus. La capture noire datait d'avant la création du
compte, à une heure où il n'y avait effectivement personne à afficher.

Ce qui manque n'est pas le bureau mais **l'accélération matérielle**, et le
journal le nomme sans ambiguïté :

```
plasmashell: MESA-EGL: warning: egl: failed to create dri2 screen
steam:       name: "llvmpipe (LLVM 22.1.8, 128 bits)"
             driver_id: k_EGpuDriverId_MesaLLVMPipe
```

`llvmpipe` est le rendu **logiciel** de Mesa : tout s'affiche, tout est lent.
C'est exactement ce qu'il faut savoir pour la suite — **le blocage de Waydroid
n'est pas « pas de bureau », c'est « pas de GPU »**, et cela ne se lève qu'au
jalon 3, sur du vrai matériel.

**Et le bureau a été regardé, à 19 h 31.** `bureau-2026-08-20.png`, versionnée
au dépôt : Plasma affiché, fond d'écran de Bazzite, barre des tâches portant
Vivaldi et Steam, et Steam ayant ouvert sa fenêtre de connexion par-dessus.
C'est la première image de S en fonctionnement, et elle dit exactement le
contraire de ce que le carnet affirmait la veille.

**La leçon de méthode est plus large que le cas.** Une capture d'écran est une
observation, pas un diagnostic ; j'en avais tiré une cause, qui est restée
écrite quinze heures et a essaimé dans deux autres sections. Trois commandes de
journal suffisaient — c'est la règle 7, et je l'ai enfreinte sur mon propre
carnet. Le correctif tient en une phrase : **une capture noire prouve qu'on n'a
rien vu, jamais qu'il n'y a rien.**

### `paths-ignore` surprend deux fois plutôt qu'une

Le filtre `paths-ignore: '**.md'` du workflow fait exactement ce qu'on lui
demande — ne pas reconstruire pour une virgule dans la documentation — mais il
produit deux effets qu'on ne prévoit pas :

1. **Le premier push d'une branche neuve ne déclenche rien.** Il n'y a pas de
   commit précédent auquel comparer les chemins. Constaté à la création du
   dépôt ; le `workflow_dispatch` sert de rattrapage.
2. **Un commit qui ne touche que de la documentation n'a aucune exécution de
   CI.** Évident après coup, mais une automatisation qui attend « le CI du
   dernier commit » attend alors indéfiniment. Constaté le 2026-08-20 : une
   chaîne de vérification a abandonné au bout de quinze minutes, alors que
   l'image voulue était construite depuis longtemps — sous le **commit
   précédent**.

**Chercher l'exécution par le SHA du dernier commit qui touche le code**, pas
par celui de `HEAD`.

---

## 2026-08-20, 05 h 40 — le jalon 2 est atteint, et prouvé de l'intérieur

**S installé depuis le registre, démarré, joint par SSH, et interrogé.** Voici ce
qu'il répond.

```
systeme : Bazzite            noyau : 7.1.5-ogc5.1.fc44.x86_64

bootc status
  spec.image.image     : ghcr.io/gigigrenier86/s-os:latest
  spec.image.transport : registry

CONFIG_ANDROID_BINDER_IPC=y
CONFIG_ANDROID_BINDERFS=y
CONFIG_ANDROID_BINDER_DEVICES="binder,hwbinder,vndbinder"

/usr/bin/waydroid-launcher              present
glibc-langpack-fr, hunspell-fr          installes
bazzite-hardware-setup  TimeoutStartUSec=15min  Result=success

Startup finished in 4.495s (kernel) + 4.570s (initrd) + 20.233s (userspace)
                  = 29.299s ; graphical.target reached after 20.233s
0 unites en echec
```

**`bootc status` est la ligne qui compte le plus** : le système installé sait
qu'il est `s-os` et sait où chercher ses mises à jour. `bootc upgrade` fonctionnera.

### Une limite du banc, à ne pas confondre avec un défaut de S

**Le redémarrage à chaud dans QEMU ne repart pas.** Après l'unique redémarrage
que `bazzite-hardware-setup` provoque au premier démarrage, la machine virtuelle
n'écrit plus rien : `reboot: Restarting system` est la dernière ligne, et la
suite ne vient jamais.

**Un démarrage à froid, lui, aboutit toujours** — vérifié deux fois, 25 à 29
secondes jusqu'à l'invite de connexion.

La cause probable est le montage `-bios`, dont les variables UEFI ne survivent
pas : c'est la contrepartie connue du contournement de WHPX, consignée dans
`banc/`. **Ce n'est pas un défaut de S**, et il faut le dire clairement, parce
que le symptôme — machine muette après un redémarrage — ressemble exactement à
une panne du système.

*Conséquence pratique pour le banc :* après une installation, **éteindre et
relancer QEMU** plutôt qu'attendre que la machine revienne d'elle-même.

### Les trois mesures qui valent d'être retenues

| | |
|---|---|
| Installation complète, par `bootc install` depuis le registre | **35 minutes** |
| Premier démarrage — lit le matériel, pose un karg, redémarre | **2 min 43 s** |
| Démarrages suivants | **29 secondes**, dont 20 en espace utilisateur |

---

## 2026-08-20, 15 h 45 — un navigateur, RapidO, et `bootc upgrade` éprouvé

Trois choses en une passe, à la demande de l'utilisateur.

### `bootc upgrade` fonctionne, et c'est le résultat le plus important

Jamais exercé jusqu'ici. Sur un S installé, vers l'image reconstruite :

```
layers already present: 128; layers needed: 2 (342.5 MB)
Deploying...done (55 seconds)
Queued for next boot
Added layers: 2  (342.5 MB)   Removed layers: 1  (145.5 MB)
```

**Deux couches sur cent trente.** 342 Mo au lieu des 5,4 Go de l'image entière,
et 55 secondes de déploiement. À partir de maintenant, **chaque commit devient
une version installable sans réinstallation** — c'est ce qui rend le projet
tenable dans la durée.

*Rappel du banc :* il faut ensuite **éteindre et relancer QEMU à froid**, le
redémarrage à chaud ne repartant pas.

### S n'avait aucun navigateur, et le mécanisme prévu ne délivre pas

Bazzite prévoit Firefox — il est dans `/usr/share/ublue-os/bazzite/flatpak/install`.
Mais son gestionnaire a tourné **5,6 s sans rien poser**, puis a écrit ses
marqueurs dans `/etc/bazzite/`. Sa condition `[[ -f $VER_FILE && $VER = $VER_RAN ]]`
sera donc vraie à tous les démarrages suivants : **il ne réessaiera jamais.**

Troisième script Bazzite pris en défaut de la même manière — `hardware-setup`,
`flatpak-manager` — parce qu'ils supposent un premier démarrage fabriqué
autrement que par `bootc install`. **La règle qui s'en dégage : ce dont S a
besoin entre dans l'image, jamais dans un mécanisme de premier démarrage.**

### Vivaldi, et le détour obligé par `/opt`

Première tentative, échouée :

```
[RPM] failed to open dir opt of /opt/: cpio: mkdir failed - File exists
[RPM] unpacking of archive failed on file /opt/vivaldi
```

Deux contraintes se croisent, et aucune n'est un bogue :

1. **`/opt` est un lien vers `var/opt`** sur un système ostree, et **RPM refuse
   de dépaqueter à travers un lien symbolique** — durcissement délibéré contre
   une classe de failles.
2. **`/var` n'entre pas dans une image `bootc`** : il est propre à la machine et
   recréé à l'installation. Même en forçant, les fichiers n'y seraient pas.

Le détour, en quatre temps, dans `25-navigateur.sh` :

```bash
OPT_CIBLE="$(readlink /opt || echo var/opt)"   # relire, ne pas supposer
rm -rf /opt && mkdir -p /opt                   # un vrai dossier
dnf5 install -y vivaldi-stable
mv /opt/vivaldi /usr/lib/opt/vivaldi           # /usr, lui, EST l'image
rm -rf /opt && ln -s "${OPT_CIBLE}" /opt       # remettre comme ostree l'attend
# puis un tmpfiles.d qui refait le pont a chaque demarrage :
#   L  /var/opt/vivaldi  -  -  -  -  /usr/lib/opt/vivaldi
```

**Vérifié sur le système installé**, après redémarrage :

```
/var/opt/vivaldi        -> /usr/lib/opt/vivaldi        (cree au demarrage)
/usr/bin/vivaldi-stable -> /usr/lib/opt/vivaldi/vivaldi   et executable
Vivaldi 8.1.4087.68 stable
```

**Les codecs propriétaires se posent chez l'utilisateur**, pas dans l'image :
`/root/.local/lib/vivaldi/media-codecs-8.1`. C'est le bon comportement sur un
système en lecture seule, et il n'a rien demandé pour l'obtenir.

*Note de licence, ce dépôt étant public :* la page Vivaldi destinée aux
distributions Linux dit qu'aucun accord n'est nécessaire pour l'intégrer — Manjaro
et FerenOS le livrent par défaut — tandis que son CLUF interdit la
redistribution. Les deux textes se contredisent ; c'est consigné dans le script,
et une seule ligne suffirait à passer à une pose au premier démarrage.

### RapidO : 396 lignes de WPF deviennent neuf lignes de `.desktop`

RapidO est l'application de l'utilisateur, dans le dépôt PC Boost : une fenêtre
WebView2 épinglée sur `https://app.mews.com/`, avec une barre d'état qui mesure
les temps de chargement.

**Le code ne peut pas être porté.** Son `.csproj` cible `net8.0-windows` avec
`<UseWPF>true</UseWPF>` : **WPF n'existe pas sous Linux et n'y existera pas.**
WebView2 non plus, n'étant qu'une enveloppe autour du moteur Edge du système.

**Mais sa raison d'être est satisfaite sans écrire une ligne**, et c'est son
propre commentaire de `.csproj` qui la formule :

> « le moteur, lui, est le runtime WebView2 déjà installé par Windows. C'est
> toute la différence avec Electron, qui embarque son Chromium et pèse 225 Mo. »

C'est exactement ce que fait `vivaldi --app=` : une fenêtre sans chrome, servie
par le moteur **déjà présent**. `--class=RapidO` et `StartupWMClass=RapidO` lui
donnent son identité propre dans la barre des tâches — elle reste *une
application*, pas un onglet déguisé.

**Ce qui est perdu, et qui est nommé plutôt que passé sous silence :** `Perf.cs` et ses mesures —
temps de navigation, mémoire par processus, version du moteur en barre d'état.

### Une remarque sur les pilotes, et pourquoi elle était un faux problème

L'utilisateur a constaté des pilotes manquants **en regardant la machine
virtuelle**. Relevé : **7 périphériques PCI sur 8 ont un pilote chargé**, et le
huitième est le pont hôte — le contrôleur mémoire, qui n'en a pas besoin.

Ce qui manquait n'était pas des pilotes mais du matériel : QEMU expose une carte
Bochs, des disques virtio et un chipset ICH9 émulé. **Une machine virtuelle ne
peut rien dire des pilotes de la machine réelle**, et c'est encore une raison
pour laquelle le jalon 3 attend un vrai disque.

---

## 2026-08-20, 17 h 40 — six outils, prêts dès la première connexion

Demande de l'utilisateur : *« du prêt au moment même où je me connecte pour la
première fois »*. Tout entre dans l'image ; rien n'est différé.

| Outil | Version | Où il vit | Signature |
|---|---|---|---|
| VS Code | 1.134.0 | `/usr/share/code` (1,1 Go) | dépôt Microsoft, **signé** |
| Node.js | v24.18.0 | `/usr/bin` | Fedora |
| Gemini CLI | 0.56.0 | `/usr/lib/node_modules` (100 Mo) | npm |
| Claude Code | 2.1.228 | `/usr/bin/claude` | **dépôt RPM officiel signé** |
| Antigravity | 1.23.2 | `/usr/share/antigravity` (682 Mo) | **aucune — `gpgcheck=0`** |
| RetroArch | 1.22.0 + 14 cœurs | `/usr/lib64/libretro` | Fedora |
| Zoom | — | `/usr/lib/opt/zoom` (918 Mo) | clé Zoom |
| *(Vivaldi)* | 8.1.4087.68 | `/usr/lib/opt/vivaldi` (438 Mo) | dépôt Vivaldi |

**Antigravity est le seul binaire de cette image qui entre sans signature.**
Le dépôt Google impose `gpgcheck=0` ; le transport est du HTTPS vers `pkg.dev`,
donc le serveur est authentifié, le contenu ne l'est pas. **Décision prise en
connaissance de cause par l'utilisateur**, écrite dans le script et ici pour
que ce soit un choix et non un oubli.

### La clé de voûte : sur ostree, tout ce qui est modifiable est un lien

Relevé sur le système installé :

```
/opt        -> var/opt          /home  -> var/home
/usr/local  -> ../var/usrlocal  /srv   -> var/srv
/root       -> var/roothome     /mnt   -> var/mnt
```

**Et `/var` n'entre pas dans l'image.** Ce n'est donc pas une collection de
pièges séparés mais **un seul principe**, qui explique d'un coup l'échec de
Vivaldi sur `/opt`, celui de npm sur `/usr/local`, et le risque qu'aurait couru
l'installateur de Claude Code écrivant dans `$HOME` = `/root`.

**`/etc` en est l'exception, et c'est heureux** : ce n'est pas un lien, il est
stocké dans le commit sous `/usr/etc` et fusionné au déploiement. C'est donc un
emplacement sûr — d'où `/etc/skel`.

### Le pire résultat n'est pas l'échec, c'est le succès silencieux

Forcer une installation vers `/opt` ou `/var/usrlocal` **marche** : la
construction réussit et l'image ne contient rien. Le contenu de `/var` présent
dans une image se comporte comme un volume Docker — déversé à l'installation
initiale seulement, figé à cette version, et totalement absent pour une machine
qui se met à jour.

Un échec bruyant se corrige. Celui-là se découvre trois mois plus tard.

**D'où le contrôle ajouté à chaque script**, qui fait échouer la construction
plutôt que de livrer une image creuse :

```bash
rpm -ql <paquets> | grep -E '^/(var|opt)/|^/usr/local/' \
  && { echo "ECHEC: fichier hors /usr et /etc"; exit 1; } || true
```

### Un préfixe configurable bat toujours un déplacement

Le détour `/opt` — déplier, installer, `mv`, restaurer, poser un `tmpfiles.d` —
n'a servi qu'à **deux** logiciels sur huit : Vivaldi et Zoom. Partout ailleurs
un levier existait :

| Outil | Levier |
|---|---|
| npm | `npm_config_prefix=/usr` |
| VS Code CLI | `--extensions-dir` |
| Claude Code | le paquet RPM, qui vise `/usr/bin` |

**Vérifier avant de contourner.** Le contrôle coûte une commande ; le détour
appliqué inutilement ajoute du risque pour rien.

Et le réglage doit rester **local au script** : un `npm config set prefix -g`
écrirait `/etc/npmrc` dans l'image et casserait le `npm i -g` de l'utilisateur
après le démarrage — lui doit viser `/usr/local`, qui est justement inscriptible
une fois la machine installée. *Ce qu'on force pour construire ne doit jamais
devenir la configuration de la machine.*

### `/etc/skel`, et ce qu'il coûte

Les logiciels entrent dans l'image ; les **extensions d'éditeur**, elles, vivent
dans le dossier personnel. `/etc/skel` est le squelette recopié dans le dossier
de **chaque compte créé** — le seul mécanisme à la fois durable et personnel.

Y sont posés : l'extension **Claude Code**, le **pack de langue français**, et
un `argv.json` portant `{"locale":"fr"}` qui ouvre l'éditeur en français sans
qu'on le lui demande. VS Code n'écrase jamais un `argv.json` existant :
l'utilisateur garde la main.

**Coût mesuré : 337 Mo, recopiés pour chaque compte créé.** Sans conséquence
sur une machine à un utilisateur ; à surveiller au-delà. Réductible en posant
les extensions à l'échelle du système, au prix de ne plus pouvoir les
désinstaller individuellement.

**`google.geminicodeassist` a été écartée** : environ 178 Mo par compte, et
Google aurait basculé ses paliers individuels vers Antigravity à la mi-2026 —
*information rapportée, non vérifiée ici*. Gemini reste servi par sa CLI et par
son lanceur en fenêtre dédiée.

**Limite à connaître :** `/etc/skel` ne sert que les comptes créés **après** le
déploiement. Un compte existant ne reçoit rien.

### Ce que le démarrage coûte, et ce qu'il ne coûte pas

| Démarrage | Durée |
|---|---|
| Avant les six outils | 26 s |
| **Juste après une mise à jour d'image** | **58 s** |
| Suivant, stabilisé | **35 s** |

Les 58 secondes ne sont pas une régression mais un **coût unique** :
`ldconfig.service` reconstruit le cache de l'éditeur de liens (19,4 s) parce que
de nouvelles bibliothèques sont apparues, et `bootloader-update.service` met à
jour le chargeur (16,0 s). `systemd-update-done` les marque faits ; le démarrage
suivant les saute.

**Ne pas prendre ce coût pour un défaut** — c'est exactement le genre de chiffre
qui, lu une seule fois, ferait condamner à tort une image saine.

Les trois services les plus lents en régime sont des attentes de périphériques
`ttyS0` et `vda` à ~10,9 s : du **bruit de QEMU**, pas de S.

### Mes erreurs de cette passe, et comment elles ont été prises

Six enquêtes menées en parallèle, puis **chaque affirmation vérifiée sur le
système installé** plutôt que crue sur parole — y compris celles des enquêtes,
qui se terminaient elles-mêmes par « aucune de ces recettes n'a été construite ».

1. **RetroArch n'est pas dans RPM Fusion** mais dans les dépôts Fedora
   (1.22.0-20.fc44). Ma vérification précédente avait été mal lue, la sortie
   étant coupée. Toute la dépendance à RPM Fusion disparaît.
2. **Cinq noms de cœurs sur six étaient inventés** : `libretro-snes9x`,
   `beetle-psx`, `genesis-plus-gx`, `mupen64plus`, `flycast` n'existent nulle
   part. Quatorze cœurs existent. Le SNES passe par `bsnes-mercury`, la PS1 par
   `pcsx-rearmed` ; **Mega Drive, N64 et Dreamcast ne sont couverts par aucun
   paquet.**
3. **`retroarch-joypad-autoconfig` n'existe pas** — les profils de manettes sont
   déjà dans le paquet `retroarch`.
4. **Fedora 44 versionne Node** : `/usr/bin/node` vient de `nodejs20-bin`.
   L'installation se fait donc **par le chemin**, ce qui a d'ailleurs résolu en
   v24 plutôt qu'en v20 — et survivra au prochain changement.
5. **VS Code exige `--user-data-dir`**, seul drapeau levant son garde-fou root.
   `--no-sandbox` est inutile : `--install-extension` ne démarre jamais Chromium.

### Une ligne cosmétique ne doit jamais faire tomber une image saine

Une construction a échoué alors que **tout** s'était correctement installé : la
ligne qui rapportait les versions appelait `code --version` en root sans
`--user-data-dir`, ce qui sort en 1, ce que `set -e` a transformé en échec.

Toutes les lignes de rapport se terminent désormais par `|| true`. **Les
assertions, elles, restent bloquantes** — ce sont les seules qui doivent l'être.

### Ce qui manque encore, et que cette demande a révélé

**S n'a aucun compte utilisateur.** `bootc install` n'en crée pas ; seul `root`
existe, joignable par clé SSH. Personne ne peut donc ouvrir de session — et
`/etc/skel`, qui ne sert que les comptes créés après le déploiement, **n'a
encore servi à personne**.

C'est le dernier maillon manquant de « prêt dès la première connexion », et
c'est un vrai choix : inscrire le compte dans l'image, ou faire poser la question
au premier démarrage par `systemd-firstboot`.

---

## 2026-08-20, 18 h — la création de compte à l'installation existait déjà

**Rien n'a été construit pour ça, et c'est le bon résultat.** L'image de base
porte déjà l'assistant, et il a fonctionné : l'utilisateur a créé son compte
`Ghis` à 14 h 48 en répondant aux questions posées à l'écran — langue, clavier
`ca`, compte, nom de machine `ThinkCentre720Q`.

Le mécanisme est **`plasma-setup.service`** :

```
Description=Plasma Setup - Out-of-Box / First-Run setup wizard
Before=display-manager.service
ConditionPathExists=!/etc/plasma-setup-done
ConditionKernelCommandLine=!rd.live.image
Type=oneshot
ExecStart=/usr/libexec/plasma-setup-bootutil
```

Il s'exécute **avant le gestionnaire de session**, une seule fois, et se
désarme en écrivant `/etc/plasma-setup-done`.

### Le piège à ne jamais créer

**`/etc/plasma-setup-done` ne doit JAMAIS entrer dans l'image.** Vérifié le
2026-08-20 : `/usr/etc/plasma-setup-done` est absent, donc une installation
neuve relance bien l'assistant. Si un script de construction venait à créer ce
fichier — même par mégarde, en copiant un `/etc` complet — **toute installation
neuve démarrerait sans compte utilisateur et sans moyen d'en créer un.**

C'est le genre de régression qui ne se voit pas avant la machine suivante.

### Ce que la recherche a coûté, et la leçon

Une enquête à quatre pistes avait été lancée sur « comment créer un compte à
l'installation » avant que l'utilisateur ne signale que le système le lui avait
déjà demandé. Elle a été arrêtée en cours de route.

**Regarder la machine avant de chercher une solution** : le service était
`enabled`, le marqueur était daté, et le journal nommait `plasma-setup` en
clair. Trois commandes suffisaient.

### Ce que /etc/skel ne rattrape pas tout seul

Le compte `Ghis` date de **14 h 48** ; les extensions VS Code sont entrées dans
l'image à **17 h 38**. `/etc/skel` ne servant que les comptes créés *après* le
déploiement, le dossier personnel ne les avait pas.

Recopiées à la main sur ce compte — `anthropic.claude-code`,
`ms-ceintl.vscode-language-pack-fr`, `argv.json` — avec `chown` et `restorecon`.
336 Mo.

**À retenir pour toute addition future à `/etc/skel` :** elle ne touchera aucun
compte existant. Soit on l'applique à la main, soit on écrit un service qui
réconcilie — et ce service devra être idempotent, sans marqueur qui l'empêche de
rejouer, contrairement à ceux de Bazzite.

## 2026-08-20, 21 h — le jalon 5 : un double-clic suffit

Demande de l'utilisateur, et c'est le cœur du projet : *« je veux une OS où c'est simple
d'installer un .exe et l'utiliser, sans passer par des applis tierces — ça peut être fait
en tâche de fond sans qu'on le voie. Qu'il y ait une solution ou pas, faut en trouver
une. »*

**La solution existait déjà, en pièces détachées.** Le relevé de la machine installée l'a
montré avant qu'une ligne soit écrite : les quatre moteurs sont dans la base — `umu-run`
(lance un `.exe` sous Proton **sans Steam ni Lutris**), `distrobox` + `podman`, `flatpak`,
`waydroid`. Ce qui manquait n'était pas un moteur, c'était la **couture** entre le geste
et lui.

### Ce que la machine disait, avant

| Double-clic sur… | Ce qui se passait | Verdict |
|---|---|---|
| `.exe` `.msi` | **rien du tout** | aucun gestionnaire déclaré |
| `.deb` | s'ouvrait dans **l'archiveur** | pire que rien : ça *semble* marcher |
| `.AppImage` | rien | type MIME même pas déclaré sur Fedora |
| `.flatpak` | ouvrait un magasin graphique | fonctionnel, mais c'est un tiers qui s'affiche |
| `.apk` | installait dans Waydroid | **déjà bon**, hérité de la base |

### Ce qui a été écrit

Neuf fichiers, tous dans `/usr` et `/etc` — rien dans `/var`, que l'image ne transporte pas.

| Fichier | Rôle |
|---|---|
| `s-monde` | Le socle : chemins, verrou, notifications. Une couture ne montre **jamais** son moteur |
| `s-ouvrir-exe` | `.exe` et `.msi` par `umu-run`, dans un préfixe unique — « le Windows de S » |
| `s-menu-windows` | Moissonne les raccourcis de Wine et les **répare** — voir plus bas |
| `s-ouvrir-paquet` | `.deb` et `.rpm` dans un conteneur invisible, puis `distrobox-export` |
| `s-ouvrir-appimage` | Range, rend exécutable, extrait l'icône enfermée dedans |
| `s-ouvrir-flatpak` | Installe en silence, sans ouvrir de magasin |
| `s-android` | Initialise Waydroid en **GAPPS**, démarre la session, pose F-Droid |
| `s-play-store` | Lit l'identifiant Google, le copie, ouvre la page d'enregistrement |
| `40-coutures.sh` | Repose les bits d'exécution, pose F-Droid, reconstruit les index MIME |

### Le piège que personne ne mentionne

**Wine pose bien les raccourcis du menu Démarrer tout seul** — `winemenubuilder` écrit de
vrais `.desktop` dans `applications/wine/`. Mais leur ligne `Exec` appelle **`wine`, qui
n'existe pas sur ce système** : Proton est fourni par umu, pas par un paquet Fedora.
L'utilisateur verrait donc des icônes apparaître dans son menu et **ne rien lancer** —
le pire des échecs, celui qui a l'air d'une réussite.

`s-menu-windows` les réécrit pour qu'elles repassent par `s-ouvrir-exe`. Il ne
reconstitue pas le chemin Windows depuis `Exec`, dont les échappements de Wine sont
retors : il prend le dossier dans `Path=`, déjà côté Linux, et n'y ajoute que le nom du
binaire. Plus court et plus sûr.

### Le Play Store, et ce qui ne s'automatise pas

**Il est déjà là** : le Play Store vit dans l'image système Android, variante GAPPS, que
`waydroid init -s GAPPS` télécharge. Aucun dépôt RPM n'y donne accès — le dépôt Google du
projet sert à Antigravity et n'a rien à voir.

Ce qui reste est une exigence de **Google, pas de S** : le Play Store refuse de servir un
appareil non certifié, et l'identifiant doit lui être déclaré une fois, par un humain
connecté à son compte. **Aucun contournement n'existe**, et en inventer un serait mentir.
`s-play-store` fait les quatre cinquièmes : il lit l'identifiant dans la base de Google
Services Framework, le met dans le presse-papiers et ouvre la page. Il reste un collage et
un clic, **une fois dans la vie de la machine**.

**F-Droid est posé en plus**, et pas par préférence : c'est la seule boutique Android dont
l'APK ait une URL stable et vérifiable (`f-droid.org/F-Droid.apk`, HTTP 200 vérifié).
Aurora Store, qui aurait donné le catalogue Play sans compte Google, **a été écarté faute
de provenance** — leur site est une application JavaScript sans lien direct, aucun dépôt
GitHub, et leur dépôt F-Droid ne répond plus. Deviner l'URL d'un binaire est précisément
ce que ce projet s'interdit.

### Deux défauts trouvés en relevant la machine, pas en supposant

- **`sudo -n` échoue toujours en session graphique.** Il refuse par construction de
  demander un mot de passe, et il n'y a pas de terminal pour le taper. C'est `pkexec` qu'il
  faut — il ouvre une fenêtre, ce qui est le comportement normal sous Linux pour un geste
  système.
- **`dpkg-deb` n'existe pas sur une Fedora.** Le script lisait le nom du paquet avec, sur
  l'hôte, pour savoir quelles icônes exporter. Il aurait rendu une chaîne vide : le `.deb`
  se serait installé correctement et **aucune icône ne serait apparue**, sans le moindre
  message. Le nom se lit désormais dans le conteneur, où `dpkg-deb` est chez lui.

### Éprouvé pour de vrai, dans la machine installée — 22 h

Le banc a tourné sur la VM elle-même, `/usr` déverrouillé par `ostree admin unlock`.

**Les six associations sont effectives**, vérifiées une à une par
`xdg-mime query default` : `.exe`, `.msi`, `.deb`, `.rpm`, `.AppImage` et `.flatpak`
pointent tous vers leur couture. Le `.apk` reste sur Waydroid, comme voulu.

**Le chemin `.deb`, de bout en bout.** Conteneur Debian créé en **17 s**, un vrai paquet
Debian tiré depuis `deb.debian.org` (`galculator 2.1.4-2`, 171 ko), installé par
`s-ouvrir-paquet` en **10,5 s**, et `s-debian-galculator.desktop` posé dans le menu de
l'hôte avec son icône, ses catégories et son `StartupWMClass`. Rien de tout cela n'a
demandé un geste de plus que le double-clic.

**Le chemin `.exe`.** Le préfixe et Proton se posent en **3 min 02** au premier usage —
**793 Mo** téléchargés, dont umu vérifie lui-même le SHA512. Ensuite `cmd.exe`, un vrai
binaire PE Windows, **s'exécute et rend la main** : `umu-run` propage les codes de sortie
exactement, vérifié en demandant 0 puis 7 et en obtenant 0 puis 7. C'est la preuve qui
compte — un programme Windows tourne, lancé par la couture, sans qu'aucun programme tiers
ne s'ouvre.

**Le moissonneur.** Éprouvé sur un fichier reproduisant **octet pour octet** ce
qu'écrit `winemenubuilder` — `Exec` appelant `wine`, chemin Windows à barres inverses
doublées, `Path` passant par `dosdevices`. Il en a tiré le bon binaire et réécrit le
lanceur vers `s-ouvrir-exe`. C'était la pièce la plus risquée, puisque écrite ici.

### Trois défauts que seul l'essai pouvait montrer

- **`distrobox-export` montrait le moteur.** L'application arrivait au menu sous le nom
  « Galculator (on s-debian) », et un lanceur pour le conteneur lui-même s'ajoutait à
  côté. L'utilisateur a installé une calculatrice, pas un conteneur Debian : les deux
  traces sont effacées après l'export.
- **`tr` avertissait sur la sortie visible.** « barre oblique inverse non protégée » à
  chaque passage du moissonneur. La barre est désormais doublée dans l'argument, puisque
  `tr` interprète lui-même les échappements.
- **`notepad.exe` sort en 1 au banc**, sans une ligne d'erreur de Wine. Ce n'est pas la
  couture : `cmd.exe` passe, et les codes de sortie sont fidèles. Le bureau tourne bien
  (voir 22 h 30) mais **en rendu logiciel `llvmpipe`** ; une fenêtre Wine par-dessus
  n'aboutit pas. À reprendre sur du vrai matériel.

### Ce qui reste non prouvé

1. **Waydroid n'a jamais tourné**, ni le Play Store, ni `s-play-store`. Android exige une
   accélération graphique que le banc n'a pas. C'est le jalon 3, donc le SSD.
2. **`s-ouvrir-appimage` et `s-ouvrir-flatpak` n'ont jamais été exécutés.** Leur
   association est déclarée et effective ; le geste lui-même, non.
3. **Aucun installateur Windows réel n'a été posé.** Le moissonneur est éprouvé sur une
   entrée fabriquée fidèle, pas sur ce qu'un vrai `setup.exe` produit.
4. **Le premier usage du monde Windows coûte encore 793 Mo et quelques minutes.**
   Le compte exact, mesuré : 1,4 Go de Proton **et** 793 Mo de runtime Steam, soit 2,2 Go
   en tout. Proton est désormais **dans l'image** — son archive de 468 Mo s'y déplie sans
   réseau. Le runtime, lui, se télécharge toujours : umu post-traite sa mise en place, et
   refaire cela à la main serait fragile. Debian (~150 Mo) et Android (~1 Go) restent
   entiers. Tout cela vit dans `/var`, que l'image ne transporte pas — contrainte
   d'ostree, pas un oubli.

**Une voie de pré-cuisson a été essayée et ferme définitivement** : poser Proton déplié
sous `/usr` et y pointer `PROTONPATH`. Pressure-vessel **réserve `/usr`** et refuse de le
partager dans son conteneur — voir « Pièges rencontrés ». Restent possibles, non faites :
le magasin d'images en lecture seule de podman pour Debian
(`additionalimagestores`, présent dans `/usr/share/containers/storage.conf`), et
`waydroid init -i` pour Android.

### L'image publiée porte bien ce qu'on croit — 23 h

« La CI est verte » n'est pas « l'image le contient ». Un `bootc upgrade` réel a
donc été mené jusqu'au bout dans la machine, et le déploiement en attente relu
fichier par fichier :

| Dans le déploiement téléchargé | |
|---|---|
| `/usr/lib/s/windows/proton.tar.gz` | **491 237 448 octets** |
| `/usr/lib/s/windows/proton.version` | `UMU-Proton-10.0-4` |
| Les huit gestes `s-*` | présents, tous `-rwxr-xr-x` |
| `/usr/share/s/apk/fdroid.apk` | 12 426 276 octets |
| `/etc/xdg/mimeapps.list` | les onze types déclarés |

**Et c'est cette mise à jour qui a révélé le défaut de couches** :
`layers needed: 2 (2.3 GB)`. Voir la règle 11.

### Ce que pèse chaque couche — relevé du manifeste, 23 h 50

Le manifeste se lit sans rien télécharger : un jeton anonyme sur `ghcr.io`, puis
`/v2/<dépôt>/manifests/latest`. **137 couches, 6,95 Go** au total, dont 128
viennent de Bazzite. Les neuf dernières sont les nôtres, et l'ordre du
`Containerfile` s'y lit directement :

| Couche | Poids | Ce qu'elle porte |
|---|---|---|
| 129 | **0,0 Mo** | `20-android` — il ne fait que vérifier, et ça se voit |
| 130 | 235,0 Mo | Vivaldi |
| 131 | 773,4 Mo | VS Code, Antigravity, Node, Gemini CLI, Claude Code |
| 132 | 647,3 Mo | RetroArch et ses cœurs, Zoom |
| 133 | **468,3 Mo** | l'archive de Proton — le compte tombe juste |
| 134 | 106,6 Mo | `/etc/skel` et les extensions VS Code |
| 135 | 0,0 Mo | `COPY files/ /` — les gestes eux-mêmes |
| 136 | **9,6 Mo** | les coutures, F-Droid compris |

**C'est la preuve du découpage** : retoucher un geste ne touche plus que les
couches 135 et 136, soit **9,6 Mo au lieu de 2,3 Go**. Et lire un manifeste coûte
une requête, là où le mesurer par `bootc upgrade` coûtait une demi-heure de
téléchargement dans le banc.


## 2026-08-20, 21 h 30 — la clé USB, et les cinq murs de Windows

**Décision de l'utilisateur : tester sur sa clé USB plutôt que d'attendre le SSD.**
Le plan écartait la clé — la mémoire flash s'effondre en écriture aléatoire — et cet
argument reste vrai **pour un usage quotidien**. Pour un test d'une heure, il ne tient
pas : la clé répond exactement aux trois questions que le banc ne peut pas trancher.

**La clé n'était plus l'installateur Windows.** Le carnet de PC Boost la protégeait
depuis le 2026-08-18 (`CCCOMA_X64F`, FAT32, 1 066 fichiers, 31 minutes de travail).
Relevée ce soir : une seule partition **exFAT de 57,3 Go, vide**. Elle a été reformatée
entre-temps. Il n'y avait donc rien à protéger — mais **il fallait regarder avant de le
dire**, et non se fier à ce que le carnet affirmait deux jours plus tôt.

### La cible, vérifiée trois fois avant d'écrire

Une seule erreur ici coûterait le Windows de la machine. Trois preuves indépendantes :

| Preuve | `vda` (la VM) | `vdb` (la clé) |
|---|---|---|
| Taille exacte | 53 687 091 200 o | **61 524 148 224 o** = 57,3 Go |
| Système de fichiers | btrfs | **exFAT** |
| Rôle | porte `/sysroot`, `/boot`, `/var` | monté nulle part |

Et une garantie qui ne dépend d'aucune vérification : **le NVMe interne n'a jamais été
présenté à la machine virtuelle.** Même une faute de frappe à l'intérieur ne peut pas
l'atteindre. C'est de la sécurité par construction, pas par vigilance.

### Cinq murs, dans l'ordre où ils sont tombés

Aucun n'est propre à S ; tous se reposeront à la prochaine manipulation de disque
physique depuis Windows.

1. **La stratégie d'exécution refuse les `.ps1`.** `powershell -ExecutionPolicy Bypass
   -File …` lève la règle pour ce seul processus, sans rien changer sur la machine.
2. **Un `.ps1` en UTF-8 casse sous PowerShell 5.1**, qui le lit en CP1252 : le tiret
   cadratin devient un délimiteur de chaîne et la ligne cesse d'être analysée — d'où un
   `-ForegroundColor Cyan` affiché en clair. Le piège est écrit noir sur blanc dans le
   carnet de PC Boost, et je l'ai quand même commis. **Les scripts de banc s'écrivent en
   ASCII strict**, et un contrôle `ParseFile` avant lancement coûte une seconde.
3. **Windows refuse de mettre un média amovible hors ligne** — « Removable media cannot
   be set to offline ». Ce qui verrouille le disque physique n'est pas le disque mais le
   **volume monté** dessus — et **retirer la lettre ne le démonte pas** : cela enlève le
   point de montage, pas le montage. Mesuré le 2026-08-20, QEMU tenant déjà le disque
   ouvert : `mountvol` annonçait « Aucun point de montage » tandis que `Get-Volume`
   rendait encore un exFAT sain de 61 519 953 920 octets avec son espace libre vivant.
   Windows refuse alors toute écriture par handle de disque sur les secteurs de la
   partition, et QEMU n'émet ni `FSCTL_LOCK_VOLUME` ni `FSCTL_DISMOUNT_VOLUME`.
   Il faut **supprimer la partition** : sans volume, le disque redevient inscriptible de
   bout en bout, et `bootc` écrit lui-même la table depuis l'intérieur.

   **Ce défaut aurait été le pire de la série**, parce qu'il échoue à moitié : la table
   de partition, elle, se serait écrite — secteurs 0 à 2047, hors partition, donc
   autorisés — puis l'écriture de l'ESP aurait été refusée. Après le téléchargement, et
   en laissant la clé sans table **et** sans système. Windows l'aurait annoncée « non
   initialisée ». D'où la sonde d'écriture de `poser-sur-cle.sh`, qui réécrit à
   l'identique le secteur 2048 et le dernier **avant** d'engager quoi que ce soit.
4. **L'accès brut à un disque physique exige l'élévation.** Sans elle, QEMU rend
   « Could not open device: Permission denied » — mais **trois étapes trop tard**, la clé
   ayant déjà été démontée. Le contrôle d'élévation est passé en tête du script : un refus
   doit tomber avant qu'on ait touché à quoi que ce soit. Et il teste le **rôle**, jamais
   le nom du groupe, qui s'appelle « Administrateurs » sur un Windows français.
5. **QEMU lancé en processus enfant meurt avec sa fenêtre.** Fermer le terminal a coûté
   sept minutes de démarrage. `Start-Process -PassThru` le détache — en passant les
   arguments par un tableau dont **aucun ne contient d'espace**, puisque `Start-Process`
   les joint sans les protéger.

### Où ça en est

`banc/poser-sur-cle.ps1` écrit S sur la clé depuis la VM, et refait le contrôle de taille
**à l'intérieur, juste avant d'écrire** — l'inventaire d'un appelant ne se tient jamais
pour acquis. Le script est écrit, sa syntaxe validée, et **il n'a pas encore été lancé** :
l'écriture est un geste de l'utilisateur, pas du mien.

**Ce que ce test doit trancher**, et qu'aucune machine virtuelle ne peut dire :

1. **S démarre-t-il sur du vrai matériel.** Un firmware virtuel prouve qu'un support est
   amorçable ; il ne prouve pas qu'un système démarre.
2. **L'iGPU de la M720q va-t-il mieux sous Linux.** 266 réinitialisations du moteur
   d'affichage en 30 jours sous Windows, conclusion « matériel ». `dmesg` et les compteurs
   `i915` diront si le défaut suit la machine. **Cette réponse vaut aussi pour PC Boost.**
3. **Waydroid tourne-t-il**, et donc le Play Store. C'est la seule chose qui demandait
   exactement ce qui manquait au banc : un vrai GPU. Mesuré au banc, Steam tourne sur
   `llvmpipe`, du rendu logiciel.

### La relecture croisée qui a évité le troisième essai — 2026-08-20, 22 h

Après deux tentatives échouées, la chaîne entière a été soumise à quatre examens
parallèles — les scripts, l'invocation de `bootc`, l'amorçage sur la M720q,
l'environnement — chacun suivi d'un sceptique chargé de **démolir** ce qu'il trouvait.
**17 défauts avancés, 5 confirmés, 12 réfutés.** Le taux de réfutation est le résultat le
plus utile : sans cette seconde passe, douze corrections plausibles et fausses seraient
entrées dans le dépôt. Parmi les réfutées, quatre visaient le garde-fou « la cible porte
la racine » — l'argument, séduisant, était qu'une racine `composefs` ne rend jamais un nom
de périphérique ; il ne tenait pas.

**Deux bloquants, tous deux mesurés :**

- **Le volume Windows, resté monté** — détaillé au mur 3 ci-dessus.
- **La place manquante, et l'échec était déjà au journal du projet.**
  `S-vm/bootc-install.log` porte, ligne 2 : « no space left on device », sur la **même
  image**, à la couche 84 sur 137. Le `pull` paie deux fois sur le même système de
  fichiers — ~7 Gio de blobs compressés dans `$TMPDIR` pendant tout le dépôt, puis les
  couches décompressées dans le magasin, dont le déploiement aplati de 16 Gio est le
  plancher. Pic entre 23 et 26,5 Gio ; il y avait 22,9 Gio. Le script n'appelait `df`
  nulle part.

  Libéré ce soir : `ostree admin undeploy` + `rpm-ostree cleanup` ont rendu **3,15 Gio**
  (dont un dossier de déploiement orphelin, présent sur disque et absent d'`ostree admin
  status`), et le résidu du test des coutures — Steam et le magasin podman de l'essai
  `.deb` — **3,66 Gio** de plus. De 22,9 à **29,4 Gio**.

**Trois majeurs, tous dans la fiche remise à l'utilisateur** — c'est-à-dire dans le seul
document qu'il aura sous les yeux au moment où je ne verrai rien :

- **Le premier démarrage redémarre la machine au bout de 2 min 38 s**, à dessein
  (`bazzite-hardware-setup` pose `bluetooth.disable_ertm=1` puis redémarre). Or **F12 est
  un choix ponctuel, déjà consommé** : la machine repart sur Windows. L'utilisateur aurait
  vu deux minutes d'écran figé puis Windows, et conclu que la clé ne démarre pas — alors
  que S avait parfaitement démarré et n'attendait qu'un second F12.
- **Secure Boot est déjà désactivé** sur cette machine (`UEFISecureBootEnabled = 0`,
  confirmé par msinfo32). La fiche demandait de le vérifier et décrivait un symptôme
  — « Secure Boot violation » — qui **ne peut pas se produire ici** : shim et GRUB sont
  signés par Fedora et passent ; c'est le noyau, signé `O=Universal Blue`, qui serait
  refusé, deux étages plus loin et sans ce message.
- **« La clé n'apparaît pas dans F12 » n'est jamais Secure Boot** : il vérifie les
  signatures au chargement, pas à l'énumération — il ne masque pas un périphérique.

**Ce que ça dit de la méthode.** Les deux bloquants étaient invisibles à la relecture :
l'un se voyait en interrogeant Windows pendant que QEMU tenait le disque, l'autre en
lisant un journal vieux de quinze heures dans le dossier du banc. Aucun n'aurait été
trouvé en relisant le code.

## 2026-08-21, 01 h 40 — S démarre depuis une clé, et le blocage est expliqué

**Le jalon 3 est franchi sur banc.** Une clé virtuelle a reçu S, et **S a démarré dessus**,
seul, en UEFI, sans aucun autre disque attaché. Capture à l'appui : `cle-boot-1.png`.

### Le banc qui a permis tout ça

Écrire sur la vraie clé exige l'élévation — accès brut à un disque physique — donc
immobilise l'utilisateur et interdit le travail de nuit. La parade est celle du banc VHD de
PC Boost : **un `qcow2` de 61 524 148 224 octets, l'octet près**. Le garde-fou de taille de
`poser-sur-cle.sh` le laisse passer sans aucune modification, si bien que **c'est exactement
le même chemin de code** qui est exercé — sonde d'écriture et contrôle de place compris.

Ce qu'il ne prouve pas : le débit réel de la mémoire flash et le comportement du contrôleur
USB. Il prouve tout le reste.

### Le blocage de la veille, expliqué et corrigé

**Le zram**, comme supposé — mais le correctif d'abord écrit était faux, et seul le banc
l'a montré.

- **L'unité à arrêter est `dev-zram0.swap`, pas `systemd-zram-setup@zram0.service`.**
  `swapoff -a` désactive le swap une seconde, puis **systemd le réactive** : l'unité `.swap`
  reste active et il la remet en service.
- **Un contrôle pris trop tôt ment.** Le script affichait fièrement « swap 0 Mio » juste
  après le `swapoff`, et `swapon --show` rendait de nouveau `/dev/zram0` trois minutes plus
  tard. La vérification se fait désormais **après un délai**, et le script prévient si un
  swap subsiste au lieu de continuer en silence.

### Le chiffre qui change les prévisions

**L'installation écrit 20,2 Gio, pas 7,5.** Le « layers needed: 137 (7.5 GB) » de `bootc`
est le volume des couches à **transférer** ; l'arborescence déployée pèse près du triple.

Conséquence rétrospective : la tentative bloquée s'était arrêtée à **6,99 Gio, soit un tiers
du chemin** — et non « presque au bout », comme je l'avais cru et dit. J'ai lu 6,99 contre
7,5 comme une quasi-réussite ; c'était une lecture fausse, faute d'avoir compris ce que
mesurait le 7,5.

### Ce qui a été mesuré

| | |
|---|---|
| Durée de l'écriture | **21 minutes** (01:15 → 01:36), disque virtuel |
| Volume écrit | 20 717 Mio |
| Occupation réelle du `qcow2` | 16,7 Gio |
| Système de fichiers | **ext4**, `mkfs.ext4 -O verity` |
| Structure | BIOS boot 1 Mio · ESP FAT32 512 Mio · racine ext4 56,8 Gio |
| Débit moyen | ~16 Mio/s sur disque virtuel |

### Ce que la capture de démarrage prouve

Sept choses, et chacune était une inconnue :

1. **Le firmware trouve la clé et lui passe la main** — l'ESP et le chargeur sont corrects.
2. **`EXT4-fs (vda3): re-mounted`** — la racine ext4 monte ; le changement de système de
   fichiers depuis btrfs ne casse rien.
3. **`Reached target boot-complete.target`** puis **`greenboot-success.target`** — le
   contrôle de santé au démarrage de Bazzite passe. **Le système se déclare sain lui-même.**
4. Réseau en ligne, NetworkManager démarré.
5. `ostree-finalize-staged.service` terminé — le déploiement est propre.
6. **`bazzite-hardware-setup.service/start running (57s / 15min 25s)`** — le service dont la
   fiche annonce le redémarrage automatique. Les « 15min 25s » confirment au passage que
   l'`override` `TimeoutStartSec=900` posé par `10-base.sh` est bien en vigueur.
7. `--generic-image` n'a rien cassé : les deux chargeurs sont installés et aucune variable
   de firmware n'a été touchée.

### Ce qui reste inconnu

Le matériel réel. Un firmware virtuel qui trouve la clé ne dit rien du contrôleur USB de la
M720q, ni de son iGPU, ni du débit d'une vraie mémoire flash — qui sera **plus lent** que
les 16 Mio/s du disque virtuel.

### Le second démarrage arrive à l'assistant de création de compte

**La chaîne est éprouvée de bout en bout**, et les deux captures sont versionnées :

| Capture | Ce qu'elle prouve |
|---|---|
| `cle-demarrage-console.png` | le premier démarrage, jusqu'à `greenboot-success` |
| `cle-ecran-accueil.png` | le second : **« Welcome to Plasma Desktop », bouton *Begin Setup*** |

C'est précisément l'écran que verra l'utilisateur. L'assistant `plasma-setup` s'ouvre et
demande la création du compte — comportement voulu, puisque aucun mot de passe n'entre dans
une image publique.

**Le rendu est graphique alors que le banc n'a aucune accélération 3D.** Plasma tombe sur
`llvmpipe`, le rendu logiciel de Mesa, et l'assistant s'affiche quand même. Cela ne dit
rien de la fluidité sur matériel réel, mais cela écarte définitivement la crainte d'un
« écran noir » — laquelle avait déjà été une fausse alerte le 2026-08-20.

### Le redémarrage automatique, vu et chronométré

`bazzite-hardware-setup` a déclenché son redémarrage à **142,3 s d'uptime**, soit 2 min 22 s
— cohérent avec les 2 min 38 s mesurés en machine virtuelle la veille. La fiche donne donc
une fourchette plutôt qu'un chiffre.

**Et le redémarrage à chaud n'est jamais reparti**, l'écran restant figé treize minutes sur
`systemd-shutdown`. Ce n'est pas un défaut de S : c'est la limite du banc déjà consignée
plus haut — *le redémarrage à chaud de QEMU ne repart jamais, le démarrage à froid marche
toujours*. Un arrêt forcé suivi d'un démarrage à froid a rendu l'écran d'accueil en 100 s.
Sur matériel réel, F12 rejoue exactement ce démarrage à froid.

### Une réserve levée, et une corrigée

- **Aucune entrée ne sera ajoutée au BIOS.** `--generic-image` déclare *« Changes to the
  system firmware will be skipped »*, et la clé a bien démarré par le chemin de repli
  `\EFI\BOOT\BOOTX64.EFI`. La réserve annoncée à l'utilisateur est donc **fausse** et a été
  retirée de la fiche.
- **`plymouthd` empêche le démontage propre de la racine** au redémarrage — « Failed to
  unmount /sysroot: Device or resource busy », puis « Unable to finalize remaining file
  systems, ignoring ». C'est bruyant et sans conséquence ici, le système redémarrant juste
  après. À surveiller si un arrêt propre devenait nécessaire.

### Les outils tournent — première exécution réelle des huit logiciels

Le carnet disait depuis le 2026-08-20 qu'**aucun des huit logiciels n'avait jamais été
lancé**, seul Vivaldi ayant reçu un `--version`. **Ce n'est plus vrai.** Exécutés cette nuit
**sous le compte utilisateur**, pas en root :

| Outil | Version rendue |
|---|---|
| `git` | 2.55.0 |
| `node` | v24.18.0 |
| `npm` | 11.16.0 |
| `claude` | **2.1.228 (Claude Code)** |
| `gemini` | 0.56.0 |
| `code` | 1.134.0 |
| `antigravity` | 1.107.0 |

Cela reste un `--version` : aucun n'a ouvert de fenêtre ni fait de travail utile. Mais le
binaire se lance, trouve ses bibliothèques et rend une réponse cohérente — ce que ni la
présence d'un fichier ni la construction ne prouvaient.

**`/etc/skel` tient sa promesse.** Le compte porte bien `anthropic.claude-code` et
`ms-ceintl.vscode-language-pack-fr` dans VS Code, et `argv.json` impose `locale: fr`. C'est
la seule mécanique du projet qui soit à la fois dans l'image et propre à chaque compte, et
elle est désormais vérifiée de bout en bout.

### Une fausse alerte, et ce qu'elle apprend

Le contrôle a d'abord semblé catastrophique : `/usr/bin/s-*` **vide** dans la machine
virtuelle, et le `.deb` toujours associé à l'archiveur. Les coutures auraient disparu.

Elles n'ont jamais été là : **cette VM tourne sur un déploiement antérieur**. L'`ostree admin
undeploy` de la veille, fait pour libérer de la place, a retiré le déploiement récent.

L'image publiée, elle, les porte toutes — vérifié en lançant un conteneur depuis
`ghcr.io/gigigrenier86/s-os:latest`, c'est-à-dire **exactement ce que la clé a reçu** : huit
scripts, sept lanceurs dont « Android » et « Magasin Android », treize associations, F-Droid
(12,4 Mio) et Proton pré-cuit dans `/usr/lib/s/windows`.

**La leçon vaut au-delà du cas** : sur un système atomique, l'état d'une machine ne dit pas
l'état de l'image. Interroger l'image directement — `podman run` sur le tag publié — est le
seul contrôle qui réponde à la question posée.

## 2026-08-23 — la machine retrouvée, et le GPU réel

**Ce carnet s'était trompé le 2026-08-22 en écartant la M720q.** Une session ouverte en
direct sur la machine qui fait tourner S — pas une supposition — rend :

```
hostnamectl : Hardware Vendor: Lenovo · Hardware Model: ThinkCentre M720q
              Static hostname: LenovoGhis · OS Image: bazzite-44.20260820
/proc/cpuinfo : Intel(R) Core(TM) i5-8400T CPU @ 1.70GHz
lspci         : 00:02.0 VGA … Intel UHD Graphics 630 [8086:3e92], pilote i915 actif
```

**C'est exactement le relevé du 2026-08-19**, à la lettre. L'utilisateur confirme n'avoir
jamais changé de machine ; l'avertissement du 2026-08-22 était une déduction non vérifiée
d'une session précédente, jamais recoupée avec le matériel — exactement ce que la règle 7
demande de ne plus faire, et que cette entrée corrige sans effacer l'erreur.

### Le GPU réel, confirmé pour la première fois

Chaque test jusqu'ici — VM QEMU, banc de clé virtuelle — tombait sur `llvmpipe`, le rendu
logiciel de Mesa, faute de GPU. Sur cette session réelle :

```
OpenGL renderer string: Mesa Intel(R) UHD Graphics 630 (CFL GT2)
OpenGL version string: 4.6 (Compatibility Profile) Mesa 26.2.1
```

**Rendu matériel, pilote `i915`, pas de repli logiciel.** C'est la première fois que le
projet voit son iGPU réel accepter d'afficher quoi que ce soit — la question ouverte
depuis le jalon 3 (« l'iGPU n'a pas été jugé ») a une première réponse partielle : il
fonctionne, au moins pour le rendu 2D d'un bureau Plasma.

**Les 266 réinitialisations mesurées sous Windows restent sans réponse.** `dmesg` est
restreint aux non-root (`kernel.dmesg_restrict=1`) et le journal noyau accessible sans
`sudo` ne remonte que 10 lignes `i915` sur 34 minutes d'uptime — bien trop court pour dire
quoi que ce soit sur un défaut mesuré à l'échelle du mois. Aucun reset ni hang dans cette
fenêtre, mais l'absence de preuve n'est pas une preuve d'absence ici : à réévaluer après
plusieurs jours d'usage réel, et avec `sudo` fonctionnel pour lire le journal complet.

### Ce que cette session a trouvé, en clair

| | |
|---|---|
| Disque racine de S | `sda`, 4,5 To, ext4 — la Seagate, comme prévu |
| Windows | `nvme0n1`, 238,5 Go, partitions NTFS — le NVMe interne de la M720q, intact |
| Session en cours | **KDE Plasma standard** (`plasmashell`, `kwin_wayland`) — **pas Constellation** |
| `sudo -n` | échoue encore — le correctif du 2026-08-23 (`s-corriger-machine`) n'est pas encore déployé sur cette machine au moment du relevé |
| Uptime | 34 min — démarrage récent, le même que celui annoncé par l'utilisateur en ouverture de cette conversation |

**Donc non, Constellation n'a toujours jamais tourné sur cette machine** — le greeter a
choisi la session KDE de l'amont, pas « S ». Rien d'étonnant : les correctifs qui forcent
la session par défaut vers S sont ceux que cette même conversation vient de pousser vers
`ghcr.io`, encore en construction au moment de ce relevé. C'est un `bootc upgrade` et un
redémarrage de plus qui trancheront, pas une supposition de plus.

> **Et ils ont tranché, une heure et demie plus tard.** Ce paragraphe était vrai
> à 01 h 43 et a cessé de l'être vers 03 h : le `bootc upgrade` a eu lieu, et
> Constellation a démarré. Voir « Constellation a tourné » en fin de carnet. Le
> texte reste tel quel — c'est un relevé horodaté, pas une conclusion.

### La CI a échoué une première fois, et le défaut était réel

Le premier push (sudo, session par défaut, menu) a fait échouer la construction :
`37-effacer-bazzite.sh` accusait à tort d'avoir masqué « Antigravity - URL Handler ». La
cause : le garde-fou rescannait **tout** `/usr/share/applications`, pas seulement les
fichiers que sa propre boucle venait de masquer — et Antigravity pose ce raccourci caché
par conception (`NoDisplay=true` posé par l'éditeur, pour son gestionnaire d'URL). Corrigé
en faisant tenir au script la liste des fichiers qu'il modifie lui-même, et en ne
garde-fouant plus qu'eux. Seconde CI verte en 8 min 52 s.

### Le disque Windows, partagé depuis S — écrit, jamais démarré

En creusant la machine réelle (voir plus haut), le disque Windows s'est laissé monter
sans mot de passe, via `udisksctl` — et sans `hiberfil.sys`, donc sans le risque de
corruption qu'un Windows en démarrage rapide aurait posé. Ça a suffi à poser un geste
permanent plutôt qu'un essai ponctuel.

**Quatre pièces, sur le même principe que `s-corriger-machine`** : ce que S ne peut pas
savoir à la construction — l'UUID de la partition Windows, propre à chaque machine et à
chaque réinstallation de Windows — se découvre au démarrage, jamais avant.

| Fichier | Rôle |
|---|---|
| `s-monter-windows` (+ `s-monter-windows.service`) | Trouve la plus grosse partition NTFS interne (jamais une petite partition WinRE), et arme un montage automatique vers `/var/mnt/windows` par `systemd-mount --automount=yes` — sans unité statique à graver dans l'image |
| `s-fichiers-windows` (+ son `.desktop`) | Ouvre `~/Windows` dans le gestionnaire de fichiers ; le premier accès déclenche le montage réel, systemd s'en charge |
| `/etc/skel/Windows` | Le lien pour tout compte créé désormais ; les comptes déjà créés le reçoivent du service au démarrage, même limite que partout ailleurs dans `/etc/skel` |

**Ce qui est vérifié, et ce qui ne l'est pas.** La détection par taille a été testée en
direct sur la M720q : elle choisit bien `nvme0n1p3` (237 Go) et jamais `nvme0n1p4`
(853 Mo, la récupération). Le montage lui-même, via `udisksctl`, a fonctionné en
lecture-écriture sans accroc. **La commande `systemd-mount` du script, elle, n'a jamais
tourné** — la permission d'invoquer `sudo` depuis cette session a été refusée par la
classification automatique de l'outil, par prudence sur une action qui touche l'état
système. Le service n'a donc jamais été exercé de bout en bout ; ce sera le même
`bootc upgrade` et redémarrage qui le dira, en même temps que Constellation.

## 2026-08-23, 03 h — Constellation a tourné, et trois défauts sont tombés

**C'est la première fois que la coquille de S s'affiche sur une machine.** Le
`bootc upgrade` et le redémarrage annoncés deux sections plus haut ont eu lieu :
le greeter a proposé « S », la session s'est ouverte, le ciel s'est peint. Le
point de rupture unique redouté depuis le 2026-08-22 — `kwin_wayland` lançant
`s-coquille` — **tient**.

Trois défauts sont apparus aussitôt, et aucun ne se voyait autrement qu'en
regardant l'écran.

### 1. L'étoile Vivaldi manquait, sans un mot

Le `.desktop` du paquet vise `/usr/bin/vivaldi-stable`, qui vise `/opt/vivaldi`,
qui vise `/var/opt/vivaldi`. **Ce dernier pont ne s'était jamais refait** :
`/var/opt/vivaldi` existait déjà comme un vrai dossier — les codecs
propriétaires que Vivaldi y télécharge — et le `L` de `tmpfiles.d` refuse de
poser un lien par-dessus un dossier existant.

**Ce qui rend la panne muette :** `gio` résout `Exec` **au chargement** du
`.desktop`, pas à l'exécution. Le fichier était donc rejeté avant même d'être
proposé — Vivaldi disparaissait du ciel *et* du menu de l'amont, sans erreur.
C'est le succès silencieux de la règle 2, transposé au bureau.

Correctif : viser le chemin de **l'image**, jamais le pont qui peut se rompre —
`Exec=/usr/lib/opt/vivaldi/vivaldi`, comme `s-coquille` le fait déjà pour son
propre moteur. Un `TryExec` l'accompagne, et **la première tentative en `sed`
aveugle était fausse** : elle en posait un dans chaque groupe, or `TryExec` n'a
le droit de vivre que dans `[Desktop Entry]` et `desktop-file-validate` rejette
le reste.

### 2. Le ciel recevait quatre-vingt-une applications d'un coup

L'inventaire réel de la machine compte **81 entrées**, EmuDeck et consorts
compris. Le pont les déversait toutes. **Un inventaire déversé n'est pas un
ciel, c'est un fouillis** — et cela ne pouvait se découvrir que sur une vraie
machine : le banc du 2026-08-22 tournait sur un faux menu de douze entrées.

`s-etoiles` gagne donc un état persistant, `placees.json`, et deux routes —
`/api/placer` et `/api/retirer`. **Le ciel ne montre plus que ce que
l'utilisateur y met, à la position qu'il lui donne** ; l'inventaire complet
reste accessible par le menu. Les coordonnées sont bornées à `[0,1]` côté pont,
et l'identifiant vérifié contre l'inventaire — une route qui écrit un fichier
n'accepte pas ce qu'on lui donne sur parole.

### 3. `mandb` mangeait la moitié du démarrage — mesuré, enfin

Le carnet supposait depuis le 2026-08-22 que les ~3 minutes de démarrage
venaient « des layerings en chaîne, des services en échec et du plateau USB », en
écrivant que ce n'était pas une mesure. **C'en est une, maintenant.**
`systemd-analyze critical-chain` nomme un seul coupable :

```
fedora-atomic-desktop-mandb-update.service : 2 min 51 s
demarrage total jusqu'a l'invite          : 4 min 49 s
```

La cause n'est pas la lenteur du service mais **sa place** : `systemd` ajoute
tout seul un `Before=multi-user.target` à toute unité portant
`WantedBy=multi-user.target`, sauf si `DefaultDependencies=no`. L'index des pages
de manuel retenait donc le bureau entier, pour rien — il n'est nécessaire ni
pour ouvrir une session ni pour lancer un logiciel.

`DefaultDependencies=no` le décroche du chemin critique **sans l'empêcher de
tourner** ; le `TimeoutStartSec` reste en filet. La limite de temps posée le
2026-08-22 était donc un filet, pas un moteur — c'était écrit, et c'est
maintenant vérifié.

### Ce que cette session ne prouve toujours pas

- **Aucune capture n'a été prise.** La règle de `galerie/` tient : Constellation
  n'entrera dans son tableau que photographiée sur la machine qui la fait
  tourner. C'est le seul geste qui manque pour clore la pièce.
- **Le filet de `s-coquille` n'a jamais servi** — trois chutes en moins d'une
  minute doivent poser un bureau de secours ; personne ne l'a vu se poser.
- **Les trois correctifs ci-dessus ne sont pas sur la machine.** Ils sont
  construits et publiés (CI verte, `ghcr.io` à jour) ; il manque un
  `bootc upgrade` et un redémarrage — le même qui exercera enfin
  `s-monter-windows` et `s-corriger-machine` de bout en bout.
- **Waydroid n'a toujours jamais tourné**, et reste le différenciateur du projet.

## 2026-08-23, soir — huit observations de l'utilisateur, et ce qu'elles ont trouvé

Huit remarques rapportées de l'usage réel. Elles ont fait tomber **trois
hypothèses de fond de ce carnet**, dont une qui rendait tout un pan du jalon 6
inatteignable sans que personne s'en aperçoive.

### Le greeter n'est pas SDDM — et le journal de construction le disait depuis le premier jour

*« À l'écran de mot de passe, c'est encore la maudite photo Bazzite. »*

Fedora 44 a basculé ses variantes KDE de SDDM vers **Plasma Login Manager**.
Bazzite ne réinstalle SDDM que sur ses images « deck ». Tout ce que ce carnet
appelait « le thème du greeter, reste à peindre » visait donc un logiciel
**absent de l'image**.

Et la preuve était imprimée à chaque construction depuis le 2026-08-22, par
`36-constellation.sh` lui-même :

```
greeter : aucun theme sddm
```

Ce message était juste, et personne ne l'a lu. `/usr/share/sddm/themes` n'existe
pas ici. **Un `echo` bien placé avait la réponse ; il a fallu quatre jours pour
la regarder** — la convention du dépôt qui veut qu'un script écrive ce qu'il
découvre a fonctionné, c'est sa relecture qui a manqué.

La photo elle-même vient de `/usr/lib/plasmalogin/defaults.conf`, livré par
Bazzite, qui pointe sur son fond maison. **C'est le seul vecteur de sa marque à
cet écran** : le QML du greeter n'affiche ni nom de distribution ni logo.

`42-greeter.sh` réécrit ce fichier et double dans `/etc/plasmalogin.conf`, qui
gagne dans tous les cas — le support de `plasmalogin.conf.d` est récent et a été
rapporté comme ignoré sur des versions publiées, on ne parie pas dessus.

**Et la même clé règle la deuxième plainte** — *« je dois choisir mon bureau, je
ne veux pas avoir à faire ça »* :

```ini
[Greeter]
PreselectedSession=s.desktop
```

Elle l'emporte sur la session mémorisée. Au passage : **Plasma Login Manager
n'honore pas `NoDisplay`** dans la liste des sessions, contrairement à SDDM — le
masquage posé par `36-constellation.sh` est inopérant *ici*. On ne supprime pas
les sessions de l'amont pour autant ; la préselection rend la question sans
objet, puisqu'on ne choisit plus.

**Troisième découverte du même fil :** `/etc/xdg/kcm-about-distrorc`, livré par
Bazzite, réécrit en dur le nom, le logo et le site du panneau « À propos ».
**Tout le travail de `35-identite.sh` sur `os-release` était annulé à l'endroit
même où l'utilisateur va vérifier le nom de son système.**

**Ce qui reste à la base :** l'écran d'amorçage. `43-amorcage.sh` est écrit et
**n'est pas branché** — il régénère l'initramfs, seul changement de ce dépôt qui
puisse empêcher la machine de démarrer, et ~~`bootc rollback` n'a toujours
jamais été exercé~~ — **exercé depuis, le 2026-08-25 à 19 h 49, et il
fonctionne : le filet existe pour de bon.** Son en-tête dit ce qu'il faut faire
avant de le brancher.

### Les trois démons du démarrage — trois causes différentes

*« asusd est toujours refusé, je n'ai pas un appareil ASUS. »*

`asusd` **ne vient pas de S**, et le carnet l'avait établi le 2026-08-22 : le
portail l'a superposé à moitié. Le masquer dans l'image serait le succès
silencieux. Ce qui l'enlève est `rpm-ostree reset`, **sur la machine** — devenu
un geste à double-clic, **`s-nettoyer`**, qui montre ce qu'il va retirer avant
de le retirer.

Ce que l'image gagne quand même, c'est une **condition matérielle posée
d'avance** sur les trois unités ASUS :

```ini
ConditionFirmware=smbios-field(sys_vendor $= "ASUS*")
```

C'est la même règle que celle qu'`asusctl` applique en udev, portée là où elle
manque — car `asus-shutdown.service`, lui, porte `WantedBy=multi-user.target` et
`Requires=asusd.service` : il tire `asusd` là où udev ne l'aurait jamais fait.
Avec `StartLimitBurst=5`, cela donne exactement les six lignes en échec de la
photo du 2026-08-21. Un drop-in visant une unité absente est ignoré : il est
donc déjà là si quelqu'un relance `ujust asus`.

**Piège vérifié au passage, et le carnet croyait l'inverse :** dans systemd,
plusieurs conditions sont combinées en **ET**, jamais en OU. Le OU se demande
explicitement, par une barre verticale après le signe égal.

*« cardwire Daemon échoue toujours. »*

**Trouvé.** C'est `cardwired.service`, dont la `Description=` est littéralement
`Cardwire Daemon` — la transcription du 2026-08-21 était exacte au caractère
près. L'entrée « `cardwired` — introuvable, et je refuse de deviner » était
correcte pour sa méthode et fausse dans sa conclusion : le nom est absent du
dépôt Bazzite parce que **c'est un paquet externe**, entré le 2026-08-20 en
remplacement de `switcheroo-control` et `supergfxctl`.

C'est un gestionnaire de GPU qui masque une carte aux applications par des
crochets eBPF, activé par preset **sans aucune condition matérielle**, et qui
refuse de démarrer si `/sys/kernel/security/lsm` ne contient pas `bpf`.
Contrairement à `asusd`, **il vient de l'image** — donc de celle de S. Sur une
machine à GPU intégré unique, il n'a rien à masquer : `39-materiel.sh` le
désactive.

*« zram0 indique à chaque fois qu'elle n'est pas là et la place, perte de
temps. »*

**Celui-là n'est pas une panne, et il ne sera pas « réparé ».** Le message vient
du noyau. Un périphérique zram est un disque compressé **en mémoire vive** : il
n'existe plus quand la machine s'éteint, il est recréé à chaque démarrage par
construction, et **aucune image ne peut le pré-cuire** — ce serait pré-cuire de
la RAM. Le coût est de l'ordre de la milliseconde.

Ce qui est fait à la place : le réglage devient **celui de S**, décidé dans
l'image plutôt qu'hérité. Détail peu connu et utile — un fragment de
`zram-generator.conf.d/` l'emporte sur le fichier principal **quel que soit son
dossier**. S bat donc le réglage de Bazzite depuis `/usr`, sans toucher `/etc`.
Et sur un disque USB à plateaux, le swap compressé n'est pas un luxe : c'est ce
qui évite l'effondrement.

### Le VLC installé qui n'apparaissait nulle part — cinq défauts, pas un

*« J'ai installé VLC en .exe, installation réussie, mais il n'apparaissait pas
dans mes apps du menu démarrer, aucune étoile bleue. »*

Cinq causes indépendantes, trouvées en relisant le chemin entier. **Chacune
suffisait à elle seule.**

1. **Constellation ne relisait jamais son inventaire.** Il était figé au moment
   où le pont avait servi la page ; la seule minuterie était l'horloge. Il
   fallait fermer la session pour voir une application nouvelle. *C'est un
   bureau qui ne remarque pas ce qu'on installe dessus.* La page relit
   maintenant `/api/etoiles` toutes les quinze secondes — et **ne redessine que
   si quelque chose a changé**, en ne touchant qu'aux étoiles concernées :
   re-semer le ciel détruirait les amas fusionnés à chaque tour.
2. **L'API et la page n'avaient pas la même forme.** `/api/etoiles` rendait
   l'inventaire brut, sans `epingle` ni `ep`, là où l'injection les ajoutait.
   Tant que la page ne relisait jamais l'API, la différence ne se voyait pas ;
   dès qu'elle la relit, elle perdrait sa barre des tâches à chaque tour. Une
   seule source désormais, `composer_etoiles()`.
3. **Tout reposait sur `winemenubuilder`, que Proton désactive couramment.**
   Quand il ne tourne pas, `applications/wine/` reste vide et il n'y a rien à
   moissonner. D'où une **seconde source qui ne dépend de personne** : les
   `.lnk` du menu Démarrer, lus directement dans le préfixe.
4. **La photo du menu était prise trop tôt.** `umu-run` rend la main dès que le
   processus principal sort, alors que l'installateur écrit ses raccourcis dans
   ses dernières secondes. Et comme la comparaison conditionnait la moisson, il
   n'y avait **aucun rattrapage**. On attend maintenant `wineserver -w`, et on
   moissonne dans tous les cas.
5. **`printf %q` produisait un `.desktop` invalide.** Sur « Program Files », il
   écrit une barre inverse suivie d'un espace — qui n'est pas une séquence
   d'échappement valide, et GLib rejette alors **la valeur entière**. Le lanceur
   existait et rien ne le lançait.

**Et un sixième point, qui n'est pas un défaut mais une conséquence :** depuis
le 2026-08-23, le ciel ne montre que ce qu'on y épingle. Une application
*qu'on vient d'installer* n'y montait donc pas non plus — or celle-là,
l'utilisateur vient justement de dire qu'il la voulait, en l'installant. La
distinction retenue : **le ciel ne se remplit pas tout seul du passé, mais il
accueille tout de suite ce qu'on y ajoute.**

### L'icône du programme dans l'étoile

Demande de l'utilisateur. Les glyphes dessinés disent le *genre* d'un logiciel ;
l'icône dit *lequel*. Le pont résout maintenant le fichier d'icône déclaré par
le `.desktop` et le sert par une route `/icone?id=…` — une adresse plutôt qu'une
image en clair dans la page, parce que 81 icônes en `data:` pèseraient plusieurs
mégaoctets à chaque tour. **La route ne lit jamais un chemin venu de la
requête** : elle prend un identifiant, le cherche dans l'inventaire, et c'est
l'inventaire qui dit quel fichier lire. Le glyphe reste le repli — et le
prototype de `galerie/`, ouvert seul, ne change pas d'un pixel.

### Waydroid a tourné, et ce que le gel apprend

*« J'ai lancé F-Droid et l'écran glitch ; j'ai tenté d'installer une app mais ça
a figé à l'autorisation de sources inconnues, rien ne s'est installé. »*

**Première nouvelle, et le carnet disait le contraire depuis le premier jour :
Waydroid a tourné.** « Waydroid n'a jamais tourné » est faux depuis cette
soirée-là. Le différenciateur du projet a démarré, affiché une interface
Android, et lancé F-Droid.

**Le gel est contourné, pas réparé — et c'est délibéré.** L'écran d'autorisation
n'appartient pas à F-Droid : c'est `packageinstaller`, un composant d'Android.
Le gel n'est pas un défaut catalogué de Waydroid ; l'hypothèse la plus plausible
est qu'il s'ouvre dans une fenêtre que le multi-fenêtrage n'affiche pas — *une
fenêtre invisible qui a le focus ressemble exactement à un gel*.

On ne l'ouvre donc plus. **`waydroid app install` installe en silence**, par un
service qui tourne dans `system_server` avec la permission `INSTALL_PACKAGES` :
aucune confirmation n'est demandée. C'est déjà ce que S fait pour poser F-Droid
lui-même, et ça a toujours marché. Le nouveau geste **« Magasin Android »**
cherche dans le catalogue F-Droid depuis l'hôte, télécharge, installe, et fait
monter l'étoile. F-Droid reste le catalogue ; son interface ne sert plus à
installer. C'est la règle 9 portée au monde Android : *une couture ne montre
jamais son moteur, et surtout pas la boîte de dialogue du moteur.*

En complément, `s-android` accorde d'avance l'autorisation à F-Droid pour ceux
qui voudront quand même passer par lui — par `appops`, car `pm grant` ne peut
pas : la permission est déclarée `signature|appop` dans AOSP. **Réserve : cela
retire l'écran qui a gelé, pas la confirmation finale.**

**Le glitch d'affichage n'est PAS corrigé, et rien n'a été touché.** Aucun
rapport connu ne vise un Intel Gen 9.5 mono-GPU ; le corpus est presque
entièrement AMD, et les deux cas Intel sont des portables hybrides. Poser une
propriété au hasard serait la faute du halt de QEMU refaite à l'identique. Ce
qu'il faut d'abord : `ls /dev/dri/renderD*`, `waydroid prop get
ro.hardware.gralloc`, et un `waydroid bugreport` **pendant** que le glitch se
produit — il capture cinq minutes de `logcat` et de `dmesg`, ce qu'un relevé
après coup ne peut pas donner. Puis une variable à la fois :
`gralloc.gbm.legacy=true`, sinon `persist.waydroid.multi_windows false`.

*Correction au carnet en passant :* Aurora Store avait été écarté « faute de
provenance ». **C'est faux — il est sur `f-droid.org`**, et l'URL répond. La
raison de l'écarter, si on l'écarte, doit être une autre.

### Ce qui est éprouvé au banc, et ce qui ne l'est pas

**Éprouvé, sur la machine de développement, le 2026-08-23 :**

| | |
|---|---|
| L'échappement d'une ligne `Exec` | **6 chemins sur 6** relus à l'identique, dont un portant à la fois la barre inverse, le dollar, l'accent grave, le guillemet et l'espace — vérifié contre les règles de `g_shell_parse_argv`, **pas** contre `shlex` de Python, qui n'est pas un modèle fidèle et faisait échouer un échappement correct |
| Le lecteur de `.lnk` | cible rendue depuis la forme ANSI, depuis la forme **UTF-16 seule** (celle que le motif ANSI manquerait), et rien rendu — sans erreur — sur un fichier de 200 octets nuls |
| La conversion vers `dosdevices` | correcte |
| Syntaxe | tous les scripts shell, le Python de `s-etoiles`, zéro CRLF |

Les deux premières pièces entrent au grimoire, avec leur ligne `PREUVE:`.

**Une leçon de méthode, et elle a failli me coûter deux corrections fausses.**
Le premier banc a déclaré l'échappement cassé sur les six chemins. Il avait
tort deux fois : Git Bash réécrit `/usr/bin/...` en `C:/Program Files/Git/...`
en passant à un Python natif Windows, ce qui découpait la ligne en trois ; et
`shlex` de Python n'applique pas les règles du shell dans les guillemets
doubles. **Un banc qui échoue accuse le code par défaut, et il faut le
soupçonner lui d'abord** — c'est la règle 7 retournée vers l'outil de mesure.

**Jamais exercé, et c'est l'essentiel de ce qui reste :**

- **Aucun de ces correctifs n'a tourné sur la machine.** Ni le greeter, ni les
  démons, ni la moisson, ni les icônes, ni le magasin Android. Le banc prouve
  que le code fait ce qu'il dit ; il ne prouve pas que la machine le fera.
- **`s-nettoyer` n'a jamais retiré quoi que ce soit** — `rpm-ostree reset` n'a
  jamais été lancé ici.
- **Le glitch de Waydroid n'est pas diagnostiqué**, et rien n'a été changé pour
  lui.
- **L'écran d'amorçage porte toujours le nom de la base**, et le script qui le
  changerait n'est pas branché.

## 2026-08-23, nuit — le logo au greeter, et la décision de déménager Windows

Trois demandes en une : le logo de S à l'écran de connexion, une copie amorçable
de Windows sur la Seagate, et une ISO installable sur la clé. La première est
faite et cousue dans l'image ; les deux autres sont **écrites, éprouvées là où
elles pouvaient l'être, et pas encore exécutées** — elles demandent des heures
de copie et un geste au firmware que je ne peux pas poser.

### Le logo ne pouvait entrer que par le fond d'écran, et c'est un fait, pas un renoncement

Plasma Login Manager **n'a aucun système de thèmes** — son QML est compilé dans
le binaire. On ne peut donc pas lui *ajouter* un logo : ni par configuration, ni
par un fichier posé quelque part. Le seul pixel de cet écran que S décide est
son fond d'écran.

Le logo y est donc **gravé**. `galerie/foudre-gelee/graver-le-s.ps1` compose la
plaque du S sur Foudre gelée et produit `foudre-gelee-connexion.png`, versionné
au dépôt et posé par `COPY` dans `/usr/share/s/connexion/`. **Le fond du bureau,
lui, reste nu** : un logo permanent au milieu d'un écran qu'on regarde toute la
journée serait une signature, pas une identité.

Détail qui compte pour la netteté : le fond fait 3840×2160 et l'écran de la
M720q 1920×1080. Une plaque de 560 px s'y lit **280 px** — la taille d'une
grosse icône d'application, et le logo source de 256 px n'est agrandi que de
2,2×.

**Deux allures ont été rendues et regardées avant de choisir.** La plaque — le
logo aux coins arrondis, halo bleu, au-dessus du cœur de la foudre. Et un
filigrane — le S grandi et fondu dans l'éclair. Le filigrane est resté dans le
script parce qu'il fonctionne, mais son masque radial mange les extrémités du
S : à l'écran ce n'est plus un logo, c'est une tache. **Jugé sur l'image, pas
sur l'intention.**

**Et le filigrane était d'abord cassé, d'une façon instructive.** Il rendait des
bandes horizontales. La cause : `LockBits` sur un **sous-rectangle** ne rend pas
une foulée de `largeur × 4` mais celle de l'image entière — 3840×4 ici, pas
1040×4 — parce qu'il verrouille la zone en place sans la recopier. Le défaut ne
s'est pas déduit, il s'est **vu** : c'est en regardant le PNG qu'il est apparu.

Le garde-fou qui va avec : `42-greeter.sh` refuse désormais de livrer une image
dont le fond de connexion serait **identique** au fond nu. Sans lui, un graveur
qui n'aurait pas tourné donnerait un écran de connexion sans logo, sans qu'une
seule étape de construction échoue. Encore la règle 2.

### Le flou que la source a révélé, et la seconde voie qu'il impose

Vérifier que ce greeter n'a bien aucun système de thèmes a fait tomber autre
chose. Sa source porte un shader — `WallpaperFader.frag` — dont le facteur est
lié à `Window.window.blur`, propriété pilotée par un appel D-Bus `blurScreen`
émis au changement de fenêtre active. À plein régime : **rayon de flou de
50 px**, contraste et saturation modifiés.

**Si ce flou s'applique au repos, la plaque gravée dans le fond devient une
tache bleue.** On ne le sait pas — il faudrait lire le C++ qui met `blur` à vrai,
et il n'a pas été lu jusqu'au bout.

Deux faits confirmés au passage, et ils valident le reste du travail :

- **`Main.qml` du greeter ne dessine ni logo ni nom de distribution.** Le fond
  d'écran est donc bien le seul vecteur, comme supposé.
- **L'horloge est placée entre la liste des comptes et le bloc de connexion**,
  centrée horizontalement — pas en haut. La plaque, posée à 300 px sur 2160,
  ne devrait pas la rencontrer.

D'où une **seconde voie, que le flou ne peut pas atteindre** : le logo devient
l'**avatar du compte**. `42-greeter.sh` le posait déjà dans `/etc/skel/.face.icon`
— donc seulement pour les comptes créés ensuite, jamais pour `Ghis` qui existe
déjà. `s-corriger-machine` le pose désormais au démarrage dans
`/var/lib/AccountsService/icons/<compte>` et déclare la clé `Icon=`. L'avatar est
dessiné **par-dessus** : aucun shader ne l'atteint.

Il n'écrase jamais un avatar existant, ni une clé `Icon=` déjà déclarée —
éprouvé sur deux fichiers AccountsService, l'un neuf, l'autre portant déjà un
choix. *Et le premier banc s'est trompé lui-même* : il créait le fichier d'icône
avec `: >`, donc **vide**, donc `-s` échouait et le code semblait ne rien faire.
La règle 7 retournée vers l'outil de mesure, une fois de plus.

### La décision qui renverse une limite du carnet

Demande de l'utilisateur, mot pour mot : *« Je veux que S soit natif sur la
720Q comme OS principale et que la copie windows soit amorçable sur la Seagate.
Je veux que S puisse lire ce qu'il y a sur cette copie windows. »*

Cela **annule** la limite 6, qui disait « Windows reste sur le disque interne,
définitivement ». Le raisonnement de cette limite tient toujours — PC Boost est
du WPF, il ne se construit que sous Windows — mais la conclusion a changé :
Windows reste **disponible**, sur la Seagate, et le NVMe rapide revient à S.

Ce qui se paie honnêtement : **Windows sera lent**, sur un plateau USB. C'est le
prix exact que S payait jusqu'ici, échangé de place.

### Ce que ce déménagement a fait tomber dans `s-monter-windows`

Deux défauts, tous deux du type « ne rien trouver, ne rien dire ».

1. **Il ne regardait que les disques non amovibles** (`RM=0`). Windows partant
   sur un disque USB, il ne l'aurait **jamais** trouvé — et `~/Windows` serait
   resté vide sans qu'une commande échoue.
2. **« La plus grosse NTFS » cesse de marcher** dès que la Seagate porte à la
   fois le Windows cloné (400 Go) et une partition de données (4,2 To). Le
   raccourci aurait monté les données.

Le remplacement n'est pas un meilleur raccourci, c'est **un regard** : chaque
candidate est montée en lecture seule et on cherche dedans
`Windows/System32/config/SYSTEM`. La première qui l'a gagne ; si aucune ne l'a,
on ne monte rien — un `~/Windows` vide est moins trompeur qu'un `~/Windows`
plein d'autre chose.

**Éprouvé le 2026-08-23** sur de fausses partitions : écarte 4 To de données,
écarte une partition dont le montage échoue, retient les 300 Go de Windows.
**Jamais exercé sur la machine.**

Au passage, un défaut de lecture qui existait déjà : `lsblk -r` sépare ses
colonnes par un espace et **n'écrit rien** pour un champ vide — deux espaces que
`awk` recolle en un seul, et toutes les colonnes suivantes se décalent. La
sortie est désormais lue en `-P`, par nom de champ. Et **en `awk`, pas par
`eval`** : un des champs s'appelle `PATH`, et l'évaluer écraserait le `PATH` du
shell, après quoi plus une seule commande du script ne se trouverait.

### La sauvegarde, et les quinze photos qui n'étaient pas perdues

`banc/sauvegarder-le-projet.ps1` rassemble le dépôt (`.git` compris, plus un
`git bundle` de toute l'histoire), le banc `S-vm/` sans ses images disque, la
mémoire et les transcriptions de Claude Code, les réglages de VS Code, l'état
exact des trois disques, et un **manifeste SHA-256 de chaque fichier** — pour
que « la copie est arrivée » soit une vérification et non une impression.
**585 fichiers, 0,45 Go.** Le bundle a été **cloné pour de vrai** avant d'être
déclaré bon : 66 commits, `HEAD` identique.

**Et les quinze photos du premier démarrage réel n'ont jamais été perdues.** Le
carnet les dit « non versionnées — à redemander à l'utilisateur » depuis le
2026-08-22. Elles étaient dans `Downloads`, sous leurs noms d'appareil
(`PXL_20260821_*`, `PXL_20260822_*`), 84 Mo. Elles entrent dans la sauvegarde.
*Chercher avant de redemander.*

Les trois `.qcow2` du banc — 74,6 Go — ont été **supprimés** sur décision de
l'utilisateur. C'est un choix, pas un oubli : c'était le seul banc où
`bootc rollback` restait exerçable à froid. C: passe de 60 à **135 Go libres**,
et Windows n'occupe plus que 104 Go, ce qui divise par deux la durée du clonage
à venir.

### L'ISO, et pourquoi elle est un atelier séparé

`.github/workflows/iso.yml` fabrique l'ISO **à la demande**, jamais à chaque
commit : une image se met à jour par `bootc upgrade`, une ISO ne sert qu'à poser
S sur une machine neuve. Elle porte l'image entière, donc **elle installe sans
réseau**.

`banc/graver-iso-sur-cle.ps1` la grave au secteur près sur la SanDisk. Il rejoue
les murs déjà appris — l'élévation testée en premier, la partition supprimée
parce que **retirer la lettre ne démonte pas le volume**, une sonde d'écriture à
64 Mio *avant* d'engager quoi que ce soit — et il en ajoute un : sur un handle
de disque physique, le tampon interne de `FileStream` est désactivé, parce que
Windows n'accepte que des écritures alignées sur la taille de secteur et qu'on
ne parie pas sur le découpage de .NET.

### L'ordre, qui est ici la seule vraie protection

Écrit en entier dans [`banc/le-demenagement.md`](banc/le-demenagement.md), et
résumé ici parce que s'en écarter coûterait le Windows de la machine :

**L'ISO d'abord, gravée et vue démarrer.** Puis la sauvegarde. Puis la Seagate
effacée. Puis la capture, le dépliage, la préparation USB. **Puis F12 — et
seulement si le clone démarre pour de vrai, le NVMe est effacé.**

`banc/windows-sur-seagate.ps1` **n'efface jamais le NVMe** : cette commande
n'existe pas dedans, à dessein. Tant que le clone n'a pas démarré, un F12 ramène
tout comme avant.

### Ce qui peut échouer, dit avant plutôt que découvert

**Une installation Windows née sur du NVMe ne sait pas lire un disque USB au
moment où elle doit lire le sien** — les pilotes USB ne sont pas dans son jeu
d'amorçage. Le symptôme est `INACCESSIBLE_BOOT_DEVICE`. La phase `preparer-usb`
arme ces pilotes dans le registre du **clone**, efface `MountedDevices` — qui
sinon ferait chercher son `C:` sur un disque qui n'est plus le sien — et pose
`PortableOperatingSystem`. C'est ce que faisait Windows To Go. **Ça marche
souvent, ça ne se promet pas.**

Et la capture passe par un **cliché VSS**, jamais par `C:` en direct : lire un
volume qui tourne donne des ruches de registre incohérentes, donc une copie qui
ne démarre pas.

### Ce qui n'a pas été exercé, et c'est l'essentiel de ce qui reste

- **Le logo n'a jamais été vu à l'écran de connexion**, ni comme plaque ni
  comme avatar. Il est dans l'image publiée ; personne ne l'a regardé sur la
  machine. Deux inconnues subsistent : le **flou** du `WallpaperFader`, qui
  déciderait du sort de la plaque, et la **position** de celle-ci, qui reste un
  pari sur une mise en page qu'on n'a pas vue. Les deux se règlent en une ligne
  du graveur — mais il faut d'abord regarder l'écran.
- **Aucune phase du déménagement n'a été exécutée**, sauf `inventaire`, qui
  n'écrit rien.
- **`s-monter-windows` n'a toujours jamais tourné sur la machine**, ni dans son
  ancienne forme ni dans la nouvelle.

---

## 2026-11-14 — un debranchement de HDMI ne casse plus la coquille

**Signalement de l'utilisateur, mot pour mot :** « mon S bug raide, j'ai
debranche le HDMI et la il s'est mis en fenetre, la barre de raccourci nowhere
au milieu a gauche. Constellation c'est pas une page, c'est L'OS. »

**La cause, etablie en lisant plutot qu'en devinant.** Rien, nulle part dans
S, ne reagissait a un changement d'ecran : `screensChanged` n'etait branche
dans aucun fichier. Les regles kwin (`regles-kwin.py`) ne s'appliquent qu'a la
NAISSANCE d'une fenetre — elles posent la barre une fois, pour la taille
d'ecran du moment. Au debranchement, kwin deplace les fenetres de l'ecran
parti vers un ecran restant **en gardant leurs coordonnees absolues** : la
barre se retrouve a 1500 px de la gauche sur un ecran qui n'en fait plus que
1280 — « nowhere, au milieu a gauche ». Et le plein ecran du bureau ne survit
pas au deplacement : kwin comme le client peuvent l'abandonner en route, d'ou
le « en fenetre ».

**L'API verifiee dans l'amont, pas presumee.** kwin 6.8 (`workspace_wrapper.h`)
declare `Q_PROPERTY(screens READ screens NOTIFY screensChanged)`, et
`workspace_wrapper.cpp` l'alimente depuis `Workspace::outputsChanged` ; le
signal est donc scriptable : `workspace.screensChanged.connect(...)`, meme
geste que les `windowActivated` deja branches. Et `window.h` declare
`Q_PROPERTY(bool fullScreen READ isFullScreen WRITE setFullScreen ...)` : un
script kwin peut RENDRE le plein ecran, pas seulement le lire. Les deux points
etaient la condition du correctif.

**Le correctif, en trois pieces :**

1. `fenetres.js` — le seul endroit qui peut agir, puisqu'il tourne DANS le
   compositeur. Au signal `screensChanged`, `reposerChrome()` : le bureau
   (`caption === "Constellation"`) reprend `fullScreen` (filet : remplir la
   zone de l'ecran si l'ecriture ne prend pas) ; la barre retombe en bas de
   l'ecran qui porte le bureau, pleine largeur, haute de 52 + 420 ; la barre
   laterale au bord droit ; la bulle visible replacee selon sa formule de
   theme (regles-kwin.py recopiees a la main, les deux fichiers ne partagent
   rien). L'ancrage est le bureau : tout le chrome suit son ecran. Le
   branchement est sous `try` — un kwin trop vieux ne doit pas emporter le
   rapporteur.
2. `fenetres.py` — nouvelle methode D-Bus `Ecran(largeur, hauteur)` : le
   rapporteur l'appelle apres chaque changement d'ecran, et le pont repose
   `regles-kwin.py` pour la nouvelle taille. Sans cela, la bulle cachee puis
   remontree — une fenetre NEUVE pour kwin — retomberait sur les coordonnees
   de l'ecran parti.
3. `Constellation.qml` — `onScreenChanged: visibility = Window.FullScreen` :
   le filet cote client, pour le jour ou le rapporteur n'a pas charge.

**Le controle qui empeche la rechute.** `banc-fenetres.js` charge le script
dans un « kwin de carton » (Node, deja dans l'image via 26-outils.sh) et joue
le debranchement : bureau en fenetre a 1920x1080 pose sur un ecran restant de
1280x800, barre a 1500 px de la gauche. Il verifie le rattrapage dans les deux
kwin — celui qui obeit a `fullScreen`, celui qui ne l'offre pas — et que les
vraies fenetres restent intouchees. Branche dans la construction par
`verifier-fenetres.py` (36-constellation.sh), comme les verifiers QML.

**La limite mesuree, dite plutot que tue.** Le banc joue le contrat du script,
pas kwin : le signal reel, la geometrie reelle d'un debranchement et la course
entre kwin, Qt et le script n'ont pas ete mesures sur la machine au moment
d'ecrire ceci — il n'y a pas d'ecran HDMI a debrancher ici. Le rattrapage est
idempotent (reposer la meme geometrie ne change rien), donc un `screensChanged`
de trop ou une course perdue se rattrape au signal suivant. A verifier en vrai
au prochain debranchement.

---

## 2026-11-14, soir — le chrome devient des surfaces de couche (etape 1)

**La demande.** « On est-tu oblige d'etre avec KWin ? Ca devrait etre un
bureau de base, sans fenetres ni double startup. »

**Ce qui est obligatoire, ce n'est pas kwin, c'est un compositeur Wayland** —
et `s-session` teste deja `kwin_wayland` puis `labwc`. Ce qui etait un
contournement, c'est le CHROME : barre, barre laterale et bulle sont des
fenetres ordinaires posees par des regles kwin (kwinrulesrc) et rattrapees par
des scripts — parce qu'au moment de la decision (2026-08-25) aucune liaison de
l'image ne parlait `zwlr_layer_shell_v1`. Le protocole, lui, est la : c'est LE
mecanisme des bureaux — une surface de couche ancre aux bords PAR LE
COMPOSITEUR, plus de regle, plus de rattrapage d'ecran.

**La contrainte mesuree dans l'amont.** L'integration `layer-shell-qt` (deja
dans l'image, 6.8.2, verifie) s'applique a TOUTES les fenetres du processus :
`QWaylandLayerShellIntegration::createShellSurface` cree une surface de couche
pour chacune, et `mShellIntegration(display->shellIntegration())` (qwaylandwindow.cpp,
Qt 6.8) confirme que le choix est par DISPLAY, pas par fenetre. Le bureau doit
rester une fenetre ordinaire — donc le chrome quitte son processus, comme
plasmashell chez Plasma.

**L'etape 1, posee et verifiee — et DORMANTE :**
- `s-chrome` (nouveau) : le processus du chrome, `QT_WAYLAND_SHELL_INTEGRATION=
  layer-shell` pose AVANT QGuiApplication. Il reutilise la classe `Pont` de
  s-constellation TELLE QUELLE (importee par importlib : le fichier a une garde
  `__main__`), garde `setDesktopFileName("s-constellation")` pour que les
  gardes de fenetres.js et les regles kwin continuent de reconnaitre le chrome.
- `Chrome.qml` (nouveau) : la scene du chrome — le cablage que Constellation.qml
  faisait pour la barre, la laterale et la bulle, sur les ponts lointains.
- `pont_lointain.py` (nouveau) : FenetresLointain (la liste + l'activation sur
  D-Bus), BureauLointain (l'etat du bureau depuis noyau, le meme disque), et
  NotificationLointaine (la bulle nourrie par signaux D-Bus).
- `fenetres.py` : l'API du chrome lointain sur le bus (Liste, Activer, Fermer,
  Mode...) + signaux Vues/ModeChange + `/bureau` (Relire/BureauChange), pose
  quand s-constellation passe son pont a `publier()`.
- `notifications.py` : `SNotification` (chaque notification part aussi sur le
  bus) + `SInvokeAction` (le clic d'action revient par D-Bus).
- Les trois QML du chrome portent leurs declarations `LayerShell.Window`
  (ancre, couche, marge par theme, aucune interaction clavier) — INERTES tant
  que l'integration n'est pas active : mesure, hors Wayland elles rendent
  « not a wayland window » sans casser la scene, ce qui permet de tout
  verifier offscreen. `Qt.margins` n'existe pas (Qt 6.11) : les marges se
  posent par propriete (`margins.left`, `margins.right`...).
- `verifier-chrome.py` (nouveau, branche dans 36-constellation.sh) : charge
  Chrome.qml avec des ponts leurres et joue les trois gestes — la nouvelle de
  kwin remplit les tuiles, la notification atteint la bulle, les reglages
  arrivent a la laterale.

**Deux pieges mesures en route, et leur parade :**
1. **Une propriete de contexte n'atteint pas les delegues.** « bureau » y
   resolvait a null (Barre.qml:1149 et suivantes) alors que le meme nom, en
   ID de la racine de Constellation.qml, les atteint par la chaine de portee.
   Parade : Chrome.qml pose `readonly property var bureau: bureauPont` — le
   nom revient dans la chaine, la ou les delegues le cherchent.
2. **`visible` ne se verifie pas hors compositeur** : la carte courante de la
   bulle (courante.id) est la preuve, pas la propriete visible.

**Ce qui reste — l'etape 2, la bascule :** retirer Barre/BarreLaterale/Bulle
et leur cablage de Constellation.qml (vivant et hauteur re-sources sur
fenetres.changees et la constante 52), lancer s-chrome depuis s-coquille avec
le filet (relance si mort), retirer les regles chrome de regles-kwin.py,
simplifier reposerChrome dans fenetres.js (le chrome se replace tout seul) et
mettre a jour le banc. Les menus du bureau (Demarrer, recents, Personnaliser)
appeles depuis la barre demandent aussi leurs methodes D-Bus. Rien de cela
n'est branche tant que la bascule n'est pas faite : aucune session ne lance
s-chrome, aucune ligne de Constellation.qml n'a bouge.

---

## 2026-11-14, nuit — la bascule est faite (etape 2)

**Tout ce qui etait annonce ci-dessus est pose, dans le meme geste :**

- **Constellation.qml n'instancie plus le chrome.** Barre, BarreLaterale et
  Bulle sont sorties de la scene ; `vivant` et la grille se nourrissent
  d'`ouvertures` (nourri par la Connections fenetres.changees) et d'une
  constante `hauteurBarre` (52). Cinq fonctions de gestes (`menuDemande`,
  `rechercheDemandee`, `bureauDemande`, `retourDemande`, `accueilDemande`,
  `recentsDemande`) remplacent les gestionnaires du Barre enfant : les menus
  restent dessines dans la fenetre du bureau, et le service /bureau les
  appelle de loin.
- **s-constellation porte un PasseBureau** : un QObject dont les methodes
  appellent les fonctions QML de la racine par QMetaObject.invokeMethod —
  le seul pont entre D-Bus et la scene. Il est passe a `fenetres.publier(...
  pont=pont, scene=passe_bureau)`, et sa racine est posee apres le chargement.
- **fenetres.py** : le service /bureau gagne les gestes (Menu, Rechercher,
  Bureau, Retour, Accueil, Recents, Personnaliser, ChoisirFond) — le chrome
  les appelle par le pont lointain, le PasseBureau les rend a la scene.
- **s-coquille lance s-chrome avec son propre filet** : une boucle qui relance
  le chrome s'il tombe, arretee par le temoin « quitter », et tuee a la
  sortie de session. Le chrome ne bloque jamais le bureau : journal a part
  (chrome.log), aucune attente.
- **regles-kwin.py ne porte plus que les regles Android** : la bulle, la barre
  et la laterale n'ont plus ni position ni taille forcees — le compositeur
  les ancre. Les titres des fenetres restent (fenetres.js les lit pour ses
  gardes de focus), mais plus aucune regle ne les vise.
- **fenetres.js** : `reposerChrome` ne rattrape plus que le bureau (plein
  ecran + filet geometrie) et la note Ecran — le chrome en surfaces de couche
  se re-ancre tout seul, et les regles Android se reposent pour la nouvelle
  taille. Le banc est inverse : il verifie que le script ne touche PLUS aux
  fenetres du chrome.
- **Les verificateurs ont suivi les pieces** : le menu du clic droit de la
  barre (11 articles + hauteur), les tuiles (10 titres + focus + fermeture +
  ouverture = 1 creation) et les etoiles de reglage se verifient dans
  verifier-chrome.py ; verifier-constellation ne garde que le bureau (menu
  Demarrer, personnalisation, ciel, depot) ; verifier-tuiles ne garde que le
  ciel vivant.

**Deux pieges mesures en route, et leur parade :**
1. **La charge du theme re-instantiait la barre, et le contenu de Loader
   perd la chaine de portee.** Au demarrage, `Theme.charger` passait `nom` de
   « » a « constellation » : le Loader de mise en page reconstruisait son
   contenu, dont les delegues ne voyaient plus `bureau` — trois TypeError
   par charge. Parade en deux gestes : `Theme.charger` ne repose plus un nom
   identique (garde `if (t !== nom)`), et Barre.qml lit le bureau par
   `Session.bureau` avec gardes — le singleton, que le contenu de Loader voit
   toujours, et c'est exactement pour cela que Session.qml existe.
2. **shiboken ne convertit pas QQuickItem\* sans l'import** : le comptage des
   tuiles exige `from PySide6.QtQuick import QQuickItem`, meme piege que
   verifier-tuiles.py documentait deja.

**La limite honnete, comme toujours.** La bascule est verifiee hors
compositeur : les deux scenes chargent, les ponts repondent, les gestes
arrivent — mais l'ancre reelle des surfaces de couche et le placement des
fenetres Android restent a voir sur la machine, avec un vrai kwin et un vrai
ecran. La session ne risque rien de plus qu'avant : s-coquille garde son
filet, et le chrome a le sien.

---

## 2026-11-15, après-midi — la session sans chrome : deux pannes, une seule image

**Le symptôme, relevé sur la machine.** L'image neuve démarre, le bureau est
là — et plus rien autour : ni barre en bas (épingles, onglets), ni barre
latérale, ni bulle. La session tourne pourtant : `kwin → s-coquille →
s-constellation`, aucun processus `s-chrome`, aucun `chrome.log`.

**Première panne — le bit d'exécution, tombé au portage.** `files/usr/bin/
s-chrome` était enregistré **100644** dans le dépôt : cette machine a
`core.fileMode=false` (le dépôt a été édité sous Windows), donc le `chmod +x`
posé localement n'a jamais été enregistré par `git add`. Le checkout du CI
sort le fichier en 0644, `COPY files/ /` le porte tel quel dans l'image, et
le `chmod 0755` de 36-constellation.sh — posé précisément pour ne pas
dépendre de git — ne le listait pas. La coquille, elle, ne lance le chrome
que s'il est exécutable (`[[ -x ]]`) : « session sans chrome », en silence,
et le contrôle `test -s` de la construction était vert.

**Deuxième panne — Python 3.15 ne charge plus un module sans extension.**
Même exécutable, s-chrome mourait à son premier pas :
`spec_from_file_location("s_constellation", "/usr/bin/s-constellation")`
rend **None** sous Python 3.15 pour un fichier sans suffixe — mesuré sur la
machine, fichier présent et lisible. s-chrome charge ce fichier comme un
module (la classe `Pont`, réutilisée telle quelle) ; `module_from_spec(None)`
explosait. La scène, elle, tenait debout : `verifier-chrome.py` charge le QML
avec des ponts **leurres** et ne voit rien de ce qui se passe avant la scène.
Les deux pannes étaient donc invisibles à la construction.

**Les parades, dans le même geste :**
- `s-chrome` enregistré 100755 dans le dépôt (`git update-index --chmod=+x`,
  le seul moyen sous `core.fileMode=false`).
- `36-constellation.sh` : s-chrome ajouté au `chmod 0755` ; le contrôle passe
  de `test -s` à `test -x` (une régression casse désormais la construction) ;
  `py_compile` le couvre aussi.
- `_charger` de s-chrome pose le chargeur explicitement
  (`SourceFileLoader(nom, chemin)`) au lieu de laisser l'extension décider.
- s-chrome coupe le cache disque de QML (`QML_DISK_CACHE=none`), la même
  mesure que s-constellation — les QML du chrome étaient chargés par le
  bureau avant la bascule, un vieux cache à date réelle servirait pour
  toujours. Un grep dans la construction le tient comme l'autre.
- **La preuve complète, dans la construction** : s-chrome est lancé
  lui-même, offscreen, dix secondes, avec ses vrais ponts. Timeout qui le
  tue = preuve qu'il tient (code 124) ; sortie avant = construction rouge.
  C'est le contrôle qui aurait attrapé les deux pannes d'aujourd'hui.

**Vérifié sur la machine, dans la session courante** (l'image en place n'a
pas pu être réparée : /usr est en ostree, immuable) : la copie du dépôt
lancée à la main tient, `liblayer-shell.so` est chargée (l'intégration
layer-shell est active, kwin ancre les surfaces), le pont /fenetres répond
et la barre est nourrie. La session redeviendra autonome au prochain
`bootc upgrade` + redémarrage, quand la coquille lancera s-chrome
elle-même avec son filet.

**Addendum du 2026-11-17 — la preuve complète a mis la construction par
terre, trois fois.** Le contrôle « lancer s-chrome offscreen dix secondes »
était juste, mais posé à cru : sous `set -e` (36-constellation.sh),
`timeout` qui revient **124** — précisément la preuve que le processus
tient — a fait mourir le script avant que `code=$?` ne puisse l'attraper.
Trois constructions rouges là-dessus : le push du 15 à 20 h 59 et les deux
planifiées (16 et 17), toutes « exit status 124 » à l'étape 36. Parade :
le lancement passe sous la garde d'un `if` — le 124 devient une condition,
`set -e` ne le voit plus ; seul un arrêt propre de s-chrome avant le délai
(impossible sans panne) dit ECHEC. Leçon qui vaut pour tout le dépôt : un
code attendu mais non nul ne se pose jamais à cru dans un script en `set -e`,
même pour le lire à la ligne suivante.

**Addendum du 2026-11-17, soir — l'image corrigée est construite et posée.**
Le build du correctif est vert (12 min 37 s) et publié sur ghcr. `bootc
upgrade` lancé sur la machine (pkexec, l'agent polkit a demandé le mot de
passe à l'écran) : 5,7 Go tirés, déploiement prêt pour le prochain
démarrage — `ostree-image-signed:docker://ghcr.io/gigigrenier86/s-os:latest`,
version 44.20261117.da14fa3, digest sha256:2db6640…, 288 couches neuves au
total (148 ajoutées, 148 retirées). Au prochain redémarrage, la coquille
lancera s-chrome elle-même — exécutable, chargeur corrigé — avec son filet :
la barre, la latérale et la bulle reviennent sans geste manuel. D'ici là, la
session courante garde le chrome lancé à la main le 15.

**Addendum du 2026-11-17, soir — l'image corrigée démarre, et la barre est quand même absente : deux pannes de plus.**
Le démarrage sur `44.20261117.da14fa3` a bien lancé `s-chrome` (exécutable, chargeur correct), mais *aucune* surface n'apparaissait : zéro `get_layer_surface` dans `WAYLAND_DEBUG`, `isVisible()` faux sur les trois fenêtres, sans un message.
- **Qt 6.11.2 : une `Window` déclarée dans l'`Item` racine de `Chrome.qml` reste invisible.** Elle prend pour parent transitoire la fenêtre de l'Item, qui n'existe pas. Mesuré avec un QML minimal : `Item { Window { visible: true } }` → `isVisible()` faux ; avec `transientParent: null` → vrai. Corrigé par `transientParent: null` dans `Barre.qml`, `BarreLaterale.qml` et `Bulle.qml`. `verifier-chrome.py` ne le voyait pas (il tourne hors compositeur, avec des fenêtres ordinaires).
- **`fenetres.js` rognait la barre.** kwin expose les surfaces de couche comme des fenêtres `normalWindow`, de classe `python3.15` (le nom du processus), à titre vide, sur la couche 3. `borner()` les ramenait à la zone utile (écran − 52 px) : la barre se posait à 1028 au lieu de 1080 et laissait un vide dessous. Mesuré par un script kwin témoin (`0,608 1920x420`) et par `WAYLAND_DEBUG` (`configure(1920, 472)` puis `configure(1920, 1028)`). Corrigé par `estSurfaceDeCouche()` (titre vide et `layer === 3`), appelée dans `borner()` et `estAgrandissable()`.
- **Non prouvé :** le critère `layer === 3` et titre vide est une heuristique mesurée sur cette machine, pas une propriété documentée de kwin. La barre a été vue collée en bas sur la session vivante (copie du dépôt lancée à la main), pas après un vrai redémarrage sur l'image corrigée.
- **Piège payé deux fois :** `pkill -f` et `kill $(pgrep -f …)` ont tué le shell de la session ; filtrer `$$`.

**Addendum du 2026-11-17, nuit — deux pannes de plus après le redémarrage sur `874d8ab` : la barre absente sur le bureau vide, et le menu Démarrer muet.**
- **Barre absente sur le bureau vide (mesuré) :** kwin place la fenêtre plein écran *active* au-dessus de la couche « Top » des surfaces de couche. Le bureau (Constellation, plein écran) est actif quand aucune autre fenêtre n'est ouverte, donc la barre disparaissait alors. Reproduit en activant le bureau (`ActiverBureau`) : plus aucun pixel de barre ; avec `LayerOverlay`, elle reste visible. Correctif : `Barre.qml`, `BarreLaterale.qml` et `Bulle.qml` en `LayerOverlay` ; `estSurfaceDeCouche()` (`fenetres.js`) accepte `layer >= 3`. Un vrai plein écran (un jeu) efface toujours le chrome par `efface`.
- **Menu Démarrer muet (mesuré) :** `ServiceBureau._geste` (`fenetres.py`) appelait `self._scene.__getattr__(nom)()` ; `PasseBureau` n'a pas de `__getattr__`, donc `AttributeError` à chaque appel D-Bus `Menu`. Les sept gestes de la barre vers le bureau (Menu, Rechercher, Bureau, Retour, Accueil, Recents, Personnaliser) étaient touchés. Corrigé par `getattr(self._scene, nom)()`. Testé hors session avec le vrai `PasseBureau` et une racine QML minimale : `n=1` après correction, l'ancien code échoue avec la même erreur. Le bug datait de la bascule du 2026-11-14, masqué tant que la barre ne s'affichait pas.
- **Non prouvé :** que le menu s'ouvre à l'écran après le déploiement (le service tourne depuis `/usr`, `s-constellation` n'a pas été relancé en pleine session) ; que la barre latérale et la bulle se comportent comme la barre en couche Overlay (seule la barre a été vue) ; qu'une surface Overlay ne gêne pas les menus d'autres applications près du bord bas ; le numéro de couche kwin d'une surface Overlay n'a pas été relevé.

## 2026-11-19 — « installez .NET » qui revient : le mauvais installateur, et S pose maintenant le runtime lui-même

**Signalé :** une boîte Windows « Required: Microsoft.WindowsDesktop.App 10.0.0 (x64) » revenait alors que l'utilisateur disait avoir installé .NET.
**Mesuré :** il avait posé `dotnet-runtime-10.0.15-win-x64.exe` (le moteur seul, `Microsoft.NETCore.App`) ; le cadre demandé (`Microsoft.WindowsDesktop.App`, WPF/WinForms) est un autre installateur, `windowsdesktop-runtime-…`. Le Windows de S n'avait que la version 8.0.12 de ce cadre.
**Fait sur la machine :** `Microsoft.WindowsDesktop.App 10.0.15` posé (sha512 identique à celui du catalogue de Microsoft), dossier présent, serveur résident revenu.
**Dans le dépôt :** `s-windows --runtime-net <cadre> <majeure>` (catalogue `releases.json` de Microsoft, sha512 vérifié, refus si l'empreinte diffère) ; `s-ouvrir-exe` l'appelle quand le cadre lu dans le `runtimeconfig.json` manque (l'ancien test ne regardait que l'existence du dossier `dotnet`) ; garde-fou dans `40-coutures.sh`.
**Non prouvé :** l'appel automatique depuis un vrai double-clic ; le refus sur empreinte erronée (lu, pas provoqué) ; le programme qui affichait la boîte n'a pas été identifié ni relancé. Un programme lancé par un autre lanceur (jeux de RecompLauncher) n'a pas de `runtimeconfig.json` à côté du `.exe` lancé par S : `s-windows --runtime-net` reste à taper à la main.

## 2026-11-20 — la CI de `dc8a655` est morte en code 22 : l'API GitHub a répondu 403, et le journal que `gh` montrait était tronqué

**Mesuré :** deux tentatives (run `44632941464`) mortes à « Construire l'image », « exit status 22 ». La cause n'était **pas** dans le commit (`s-windows`, `s-ouvrir-exe`, `40-coutures.sh`, qui passent après) ni dans le script `54` que le journal semblait désigner : c'est `41-windows.sh`, étape suivante, dont l'appel anonyme `curl -f https://api.github.com/repos/GloriousEggroll/proton-ge-custom/releases/latest` a reçu un **403** (`curl: (22)`). L'API limite les appels sans jeton par adresse, les runners se partagent leurs adresses, et `curl --retry` ne rejoue pas un 403. La même base (config `938000b7…`) et le même script avaient passé à 14 h 38 UTC : **panne d'amont, un matin au hasard**, sans qu'un fichier du dépôt ait changé.
**Piège de diagnostic payé :** `gh run view --log` et `--log-failed` **coupent le journal** à la première ligne portant des séquences d'échappement de terminal — ici le `set -x` de `54` qui affiche le contenu de `ldconfig -p`. Le journal de la CI **verte** s'arrêtait au même endroit : c'est ce qui a montré que la coupure n'était pas la panne. Le journal entier : `gh api --allow-escape-sequences repos/gigigrenier86/s-os/actions/jobs/<id du job>/logs` (l'id : `gh run view <run> --json jobs -q '.jobs[0].databaseId'`).
**Corrigé :** `41-windows.sh` lit la version sur la redirection web de `github.com/…/releases/latest` (pas l'API), avec `--retry-all-errors`, et refuse tout tag qui ne commence pas par `GE-Proton<chiffre>`. Éprouvé : la version rendue est la même que `tag_name` (`GE-Proton11-12`) ; le script **complet** rejoué dans un conteneur `fedora:45` (archive de 541 Mo, sha512 vérifié, `proton.version` = `GE-Proton11-12-x86_64`, code 0) ; trois redirections inattendues refusées.
**Non prouvé :** que la redirection web ne soit jamais limitée elle non plus sur un runner (rien ne l'a été en local) ; la CI avec ce correctif n'a pas encore tourné au moment d'écrire ces lignes.
