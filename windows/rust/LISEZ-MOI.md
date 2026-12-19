# Les ponts de S en Rust

Migration progressive des ponts entre Windows, Linux et Android. **Cinq pièces sont en
service : `s-ouvrir` et `s-notifier` dans Ubuntu, `s-garde`, `s-memoire` et
`s-inventaire` dans Windows** (voir plus bas). Écrits : `s-proto`, `s-boite`,
`s-deposer`, `s-ouvrir`, `s-notifier`, `s-garde` (**branché le 2026-12-17**),
`s-memoire` (**branché le 2026-12-18**) et `s-inventaire` (**branché le 2026-12-19**) ;
les deux autres pièces, `s-pont` et `s-win`, sont vides.

## Installer les versions Rust

`windows\tout-installer.ps1` (étapes `ubuntu-liens` et `constellation`) pose ces cinq
programmes **s'ils sont compilés**. Il ne compile rien : sur un PC neuf sans Rust, ce
sont les scripts d'origine qui servent. Pour passer au Rust, compiler depuis
`windows\rust` (ce qu'il faut installer est dans « Compiler »), puis relancer
`tout-installer.ps1` :

    cargo build --release -p s-garde -p s-memoire -p s-inventaire
    rustup target add x86_64-unknown-linux-musl
    cargo build --release --target x86_64-unknown-linux-musl -p s-ouvrir -p s-notifier

| Situation | Ce que fait l'installateur |
|---|---|
| compilé, pas encore posé ou différent | il pose le programme |
| pas compilé, jamais posé | le script d'origine sert |
| pas compilé, déjà posé | le programme reste en service |
| retour en arrière fait avec les lignes de ce fichier | il n'y touche pas |

**Attention :** un programme recompilé pour un essai dans `C:\S-outils\rust-target` sera
posé au prochain passage de l'installateur. Pour un essai, compiler ailleurs
(`CARGO_TARGET_DIR`).

Les scripts d'origine sont toujours posés à côté. Dans Windows, la version précédente d'un
programme remplacé reste en `.avant` ; si le remplacement échoue, l'ancien continue de
servir. Pour revenir au Rust après un retour en arrière : `installer.ps1 -GardeRust`,
`-MemoireRust` ou `-InventaireRust` dans Windows ; dans Ubuntu, effacer `/usr/local/bin/s-ouvrir` ou
`/usr/local/bin/s-notifier-rust`, puis relancer `installer-linux.sh`.

La règle est écrite une fois par monde : `poser.ps1` (ici) et `linux/installer-linux.sh`,
dont l'option `--verifier` dit ce qui manque sans rien changer.

**Essayé le 2026-12-18, sans toucher à la vraie installation** (`essais/essai-installateur.ps1`
dans un dossier temporaire, `essais/essai-installateur-linux.sh` dans des calques en
mémoire), les quatre situations du tableau, et un remplacement pendant que l'ancien
programme tourne. Sans programme compilé, l'installateur d'Ubuntu écrit exactement les mêmes
fichiers qu'avant. Les deux bancs échouent bien sur quatre copies cassées exprès.
**Non vérifié :** un vrai PC neuf, et `tout-installer.ps1` autrement qu'avec `-Verifier`.

## `s-ouvrir`

    s-ouvrir [--dry-run] adresse-ou-fichier...

Les refus de `linux/s-ouvrir-windows`, qui reste en place ; un essai compare la
liste des fichiers exécutables aux deux endroits. `--dry-run` (ou
`S_OUVRIR_ESSAI=1`) dit ce qui serait ouvert sans rien ouvrir.

Deux différences voulues avec le script :

- **Les points et espaces à la fin d'un nom sont retirés avant de juger
  l'extension.** Windows les ignore : `x.exe.` ou un `.ps1` suivi d'un espace y
  désignent `x.exe` et `x.ps1` (lu sur des fichiers texte ; rien n'a été
  exécuté). Le script les laisse passer.
- Un chemin relatif part du dossier où l'on se trouve. Le script change de
  dossier avant de le lire et répond « introuvable ».

Un nom comme `notes.txt.` passe encore : Windows ouvrira alors `notes.txt`, son
voisin sans le point.

**Comparé au script le 2026-12-17 dans WSL2**, binaire `musl` compilé depuis
Windows (642 Ko, lié statiquement), 34 cas : 28 réponses identiques, 6
différentes, toutes dues aux deux points ci-dessus. Essais à blanc sans aucun
appel à `explorer.exe` ; puis le vrai chemin d'ouverture contre un faux
`explorer.exe`, qui a reçu le lien et le fichier permis, et pas le programme.
Puis une ouverture réelle : `https://example.org` s'est ouverte dans Windows.
Aucun fichier n'a été ouvert pour de vrai.

**En service dans Ubuntu depuis le 2026-12-17**, posé à la main en root :
`/usr/local/bin/s-ouvrir`. Trois chemins y mènent : `xdg-open`, `wslview`, et le
raccourci `/usr/share/applications/s-ouvrir-windows.desktop`, qui sert de
navigateur par défaut à `gio` (le raccourci garde son nom, seule sa ligne `Exec`
a changé). Vérifié à blanc par `gio open` : lien, `mailto`, page HTML, et refus
d'une page HTML qui mène à un `.exe`.

`/usr/local/bin/s-ouvrir-windows` reste à côté. Retour en arrière des trois
chemins, depuis PowerShell (essayé, puis la version Rust remise) :

    wsl -d Ubuntu -u root --exec sh -c 'cd /usr/local/bin && ln -sfn s-ouvrir-windows xdg-open && ln -sfn s-ouvrir-windows wslview && sed -i s/^Exec=s-ouvrir[-a-z]*/Exec=s-ouvrir-windows/ /usr/share/applications/s-ouvrir-windows.desktop'

`installer-linux.sh` pose la version Rust si elle est compilée, et respecte ce retour en
arrière (voir « Installer les versions Rust »).

Compiler le binaire :

    rustup target add x86_64-unknown-linux-musl
    cargo build --release -p s-ouvrir --target x86_64-unknown-linux-musl

Depuis `windows/rust` : `.cargo/config.toml` y désigne le lieur.

## `s-notifier`

Dans Ubuntu : prend le nom `org.freedesktop.Notifications` sur le bus de
session, et dépose chaque notification dans la boîte aux lettres de la bulle.
Remplace `linux/s-notifier.py`, qui **reste en place, intact, à côté**. Il
démarre à la première notification (activation D-Bus) et s'arrête après 60 s
sans appel.

    s-notifier --dossier       dit où il déposerait, sans rien écrire

`S_NOTIFIER_DOSSIER=<dossier>` : dépose là et ne demande rien à Windows (pour
les essais).

**Comparé à l'ancien script le 2026-12-17 dans WSL2**, chacun sur son propre bus
privé, qui ne connaît aucun service installé, et dans un dossier d'essai : aucune
bulle. Le binaire `musl` fait 3,2 Mo.

- 64 lignes de réponses (numéros rendus, capacités, erreurs, description
  D-Bus) et 46 fichiers écrits : **identiques**. Cas : balises et codes HTML,
  caractères de contrôle, textes trop longs, application vide, message vide,
  urgences de tous types, remplacement, rafale de 25 (20 montrées, numéros
  rendus aux 5 autres), reprise après la fenêtre de 10 s, nettoyage d'un fichier
  de 5 minutes.
- Le nettoyage du texte (retrait des balises, puis `html.unescape`) : **27 223
  cas** fabriqués par Python, dont les 2 231 noms HTML5, tous identiques. La
  table vient de Python (`generer_entites.py`) : aucun paquet de plus.
- Arrêt seul après 73 s sans appel (Python : 73-74 s). Mémoire : 2,1 Mo contre
  29 Mo.
- Le dossier de Constellation, trouvé par `cmd.exe` et `wslpath` : le même que
  l'ancien script, y compris avec le `PATH` réduit d'un service.
- Activation par D-Bus : un `notify-send` réveille le binaire, et la première
  notification n'est pas perdue.
- Le dépôt réel : le dossier trouvé est le même que l'ancien script, et un
  `notify-send` y dépose ensuite son fichier (voir plus bas).

Une différence : une seconde instance, le nom étant pris, sort sans erreur comme
l'ancienne, mais écrit « name already taken on the bus ».

**En service dans Ubuntu depuis le 2026-12-17**, posé à la main en root :
`/usr/local/bin/s-notifier-rust`. Il est **à côté** de l'ancien script, qui garde
son nom `/usr/local/bin/s-notifier`. Deux fichiers ont changé, d'une seule ligne
chacun :

- `/etc/systemd/user/s-notifier.service` : `ExecStart=/usr/local/bin/s-notifier-rust`
- `/usr/share/dbus-1/services/org.freedesktop.Notifications.service` :
  `Exec=/usr/local/bin/s-notifier-rust`

Vérifié après la bascule : un appel D-Bus sans effet (`GetCapabilities`) réveille
bien `s-notifier-rust` par l'unité `systemd` ; un `notify-send` déposé dans un
dossier d'essai donne le fichier attendu ; un vrai `notify-send` dépose son
fichier dans la boîte de Constellation, qui le consomme aussitôt. La bulle
elle-même a été vue par l'utilisateur lors de l'essai avec le binaire lancé à la
main, avant l'installation.

**Retour en arrière** depuis PowerShell (essayé : les trois fichiers sont
redevenus identiques, au caractère près, à ceux de `installer-linux.sh`, et
l'activation a de nouveau lancé `python3`) :

    wsl -d Ubuntu -u root --exec sh -c 'export XDG_RUNTIME_DIR=/run/user/0; sed -i s,=/usr/local/bin/s-notifier-rust,=/usr/bin/python3\\x20/usr/local/bin/s-notifier, /etc/systemd/user/s-notifier.service /usr/share/dbus-1/services/org.freedesktop.Notifications.service && systemctl --user daemon-reload && systemctl --user stop s-notifier.service'

La ligne arrête le service en route : la prochaine notification réveille
l'ancien script. Pour remettre la version Rust après un retour (essayé aussi) :

    wsl -d Ubuntu -u root --exec sh -c 'export XDG_RUNTIME_DIR=/run/user/0; sed -i s,=/usr/bin/python3\\x20/usr/local/bin/s-notifier$,=/usr/local/bin/s-notifier-rust, /etc/systemd/user/s-notifier.service /usr/share/dbus-1/services/org.freedesktop.Notifications.service && systemctl --user daemon-reload && systemctl --user stop s-notifier.service'

`installer-linux.sh` pose la version Rust si elle est compilée, et respecte ce retour en
arrière (voir « Installer les versions Rust »).

**Non vérifié :** la bulle depuis le binaire installé (le dépôt dans la boîte
l'est, pas l'affichage) ; le comportement après un redémarrage complet de WSL.

**Bibliothèque extérieure : `zbus` 6.7**, la seule du dossier. Cargo en fait
télécharger 21 paquets pour le programme Linux (`Cargo.lock` fige leurs
versions), et d'autres pour Windows, qui ne les compile pas : `s-notifier` n'y
fait que ses vérifications. À mettre à jour à la main.

## `s-garde`

    s-garde PID MEMOIRE_BARRE [MEMOIRE_BANDEAUX]
    s-garde --dry-run [PID [MEMOIRE_BARRE [MEMOIRE_BANDEAUX]]]
    s-garde --rendre-maintenant MEMOIRE_BARRE [MEMOIRE_BANDEAUX]

Le gardien de `constellation/barre_windows.py`, avec les mêmes arguments : il
attend la fin du processus PID (Constellation, plantage compris), puis rend la
barre de Windows, les icônes du bureau et, si le troisième argument est donné,
les bandeaux de notification. Programme Windows, **sans fenêtre de console** (il
tourne en fond comme `pythonw`), sans aucune bibliothèque extérieure : les
vingt-quatre appels de Windows dont il a besoin sont déclarés à la main. 290 Ko.

**Il réveille aussi les programmes figés** (ajouté et posé le 2026-12-18 :
voir « Mettre à jour `s-garde` » plus bas). `constellation/veille.py`
suspend un programme dont les fenêtres sont rangées. Si Constellation plantait, il
restait figé jusqu'à ce qu'on la rouvre. Le garde lit maintenant `gelees.json`, à côté
de MEMOIRE_BARRE, et réveille ces programmes avant de rendre la barre. Il vérifie
l'heure de naissance de chaque processus, et ne modifie pas le fichier. **Le garde
Python ne le fait pas** : s'il prend le relais, le défaut demeure.

- `--dry-run` ne cache ni ne change rien : il dit si Constellation est ouverte
  (le verrou `S.Constellation`, ouvert sans être créé), l'état de la barre et
  des icônes, ce que contient la mémoire, et ce que le garde ferait. Sans
  argument, il lit les fichiers de Constellation dans `LOCALAPPDATA`. Il écrit
  dans la console qui l'a lancé, mais PowerShell n'attend pas un programme sans
  fenêtre : le texte arrive après le retour de l'invite. `| Out-String` règle ça.
- `--rendre-maintenant` rend tout de suite, sans attendre. Refusé (code 3) tant
  que Constellation est ouverte, sauf `--meme-si-ouvert`, réservé aux essais.

**Ce qui est remplacé : le garde seulement.** `barre_windows.py` reste
**intact** et reste la bibliothèque que `constellation.py` et `habillage.py`
importent (`cacher`, `rendre`, `garder_cachee`, `visible`). Tant
que `s-garde.exe` n'est pas posé à côté de `constellation.py`, Constellation lance
le garde Python (voir « Brancher `s-garde` » plus bas).

**Comparé à Python le 2026-12-17**, sans jamais toucher à la vraie barre ni à la
vraie clé des notifications :

- **La barre : 3 078 scénarios**, des faux appels Windows des deux côtés (Python
  joue `rendre()` contre un faux `user32`, le Rust contre sa propre interface) :
  les mêmes appels dans le même ordre, et la mémoire effacée ou gardée de la même
  façon. Cas : plusieurs barres, icônes sous `Progman` ou `WorkerW`, extinction de
  Windows, 39 contenus de mémoire (vide, un seul mot, signes, soulignés, nombres
  qui débordent). Le banc échoue si on casse le Rust (essayé deux fois).
- **Les bandeaux : 1 500 scénarios**, le vrai binaire contre Python dans deux
  clés d'essai du registre (`Software\S-essai\`, effacée ensuite) : mêmes clés,
  mêmes valeurs, même fichier de mémoire. Cas : valeur d'origine ou absente, clés
  créées par S à effacer de la plus basse à la plus haute, clé où Windows a écrit
  depuis, ancien format, fichier invalide, clé répétée, valeurs impossibles (là où
  Python s'arrête, le Rust s'arrête au même endroit, mémoire gardée). Le banc a
  trouvé une vraie différence d'ordre (Python crée la clé avant de lire la
  valeur) : corrigée.
- **L'attente, pour de vrai** : le garde attend un vrai processus et ne rend rien
  avant sa fin ; il rend tout de suite si le processus n'existe plus ; tué avant
  la fin, il ne rend rien ; des arguments faux donnent le code 2.
- **`--dry-run` contre le vrai Constellation**, en lecture seule : mêmes constats
  que Python (1 barre, 0 visible, état 1, icônes masquées), fichiers de mémoire
  et barre inchangés après.

**Différences voulues ou connues :**

- Un nom de programme vide, ou avec `\0 * ? " < > |`, ou qui commence ou finit par
  `\`, est refusé : la mémoire est un fichier ordinaire, il ne doit pas faire
  créer n'importe quelle clé. Ceux que S a notés ont tous passé ce filtre.
- Seuls les chiffres ASCII sont reconnus dans la mémoire de la barre (Python
  accepte aussi d'autres alphabets). Un fichier qui n'est pas de l'UTF-8 est lu
  avec des caractères de remplacement.
- Le garde de Python lit sa mémoire dans l'encodage de la machine, les essais
  dans l'UTF-8 (`-X utf8`) : même résultat tant que le fichier est ASCII, ce que
  Constellation écrit.
- `S_GARDE_RACINE` (essais) ne remplace le registre des bandeaux que par une clé
  sous `Software\S-essai\`.

**Vérifié en réel le 2026-12-17, avec l'utilisateur :** un vrai plantage de
Constellation (tuée de force) avec `s-garde` comme garde (`essais/essai-plantage-garde.ps1`) :
la barre revient, `s-garde` finit. Les appels qui changent la barre (`ShowWindowAsync`,
`ABM_SETSTATE`) ont aussi été joués pour de vrai (voir « Essais réels »). **Non vérifié :**
le message qui bascule les icônes du bureau n'a été joué que sans changement d'état ;
la restauration des bandeaux n'a été comparée à Python que dans des clés d'essai.

**Essais réels faits ensemble le 2026-12-17**, avec `essais/essai-reel-garde.ps1` :
un faux processus que `s-garde` surveille, des appels qui partent pour de vrai,
sur la barre de Windows. Sans changement (la mémoire décrit l'état actuel) puis
avec `-Changement` (le masquage automatique de la barre s'inverse, puis le script
remet l'état d'avant) : tout est bon. **Reste à voir pour de vrai : un plantage de
Constellation** (`essais/essai-plantage-garde.ps1`, voir plus bas).

Compiler : `cargo build --release -p s-garde`, depuis `windows/rust`.

### Brancher `s-garde` (en service depuis le 2026-12-17)

**Ce qui est dans le dépôt.**
- `constellation/garde.py` (nouveau) : lance `s-garde.exe` s'il est posé à côté de
  `constellation.py`, sinon le garde Python de `barre_windows.py`. Le Python prend
  aussi la place si l'exe est bloqué par Windows (erreur au lancement) ou s'il
  sort dans les 0,4 s, ce qui n'arrive qu'en cas d'échec : un garde qui marche
  attend la fin de Constellation. Le Rust n'est donc jamais le seul filet.
- `constellation/constellation.py` : une ligne, `garde.lancer(...)`, remplace le
  lancement direct de `barre_windows.py`. **Sans `s-garde.exe` à côté, le comportement
  est identique à avant.** `barre_windows.py` reste intact : Constellation s'en sert
  toujours pour cacher et rendre la barre.
- `constellation/installer.ps1` : pose `s-garde.exe` dans `C:\S-outils\constellation\app`
  s'il est compilé (depuis le 2026-12-18 ; avant, seulement avec `-GardeRust`, qui sert
  maintenant à le remettre après un retour en arrière).
- Contrôle : `essais/essai_garde_py.py` (huit vérifications, avec de faux processus :
  rien ne démarre pour de vrai).

**Pour activer** (Constellation fermée, depuis le dépôt) :

    Copy-Item windows\constellation\garde.py, windows\constellation\constellation.py C:\S-outils\constellation\app -Force
    Copy-Item C:\S-outils\rust-target\release\s-garde.exe C:\S-outils\constellation\app\s-garde.exe -Force

Puis relancer Constellation. Pour vérifier qui garde : un `s-garde.exe` doit
apparaître dans le gestionnaire des tâches.

**Ligne de retour en arrière** (Constellation fermée) :

    Move-Item C:\S-outils\constellation\app\s-garde.exe C:\S-outils\constellation\app\s-garde.exe.off -Force

Au lancement suivant, Constellation reprend le garde Python. Rien d'autre à défaire :
l'installateur ne le reposera pas tant que `s-garde.exe.off` est là.

**Essai de plantage** (Constellation lancée avec `s-garde.exe`, barre cachée) :
`essais/essai-plantage-garde.ps1` refuse sans rien changer si ce n'est pas le garde
Rust qui est en service ; sinon il tue Constellation de force, attend jusqu'à 20 s
que la barre revienne, vérifie que `s-garde` a fini et que les deux mémoires sont
effacées, et rend la barre lui-même si ce n'est pas le cas.

### Mettre à jour `s-garde` : le réveil (posé le 2026-12-18)

**Essayé de bout en bout le 2026-12-18** avec `essais/essai_reveil.py` : une fausse
Constellation fige un programme factice avec le vrai `veille.py`, puis elle est tuée.

| Garde | Le programme, une fois Constellation tuée |
|---|---|
| `s-garde.exe` du 2026-12-17 | reste figé |
| le garde Python | reste figé |
| le nouveau `s-garde.exe` | se réveille |

Rejoué avec le nouveau : la barre (3 078 scénarios), les bandeaux (600) et l'attente,
sans différence. **Non vérifié :** un vrai plantage de Constellation avec un vrai
programme figé. **Non couvert :** un plantage dans l'instant, très court, où
`veille.py` a suspendu un programme et ne l'a pas encore noté.

Posé ainsi, pendant que Constellation tournait (Windows laisse renommer un programme
ouvert). **En service depuis le lancement de Constellation du 2026-12-18 à 23:50** : le
processus attend bien cette Constellation-là, et son fichier est celui qui a été compilé.
Les deux commandes de la pose :

    Rename-Item C:\S-outils\constellation\app\s-garde.exe s-garde-2026-12-17.exe
    Copy-Item C:\S-outils\rust-target\release\s-garde.exe C:\S-outils\constellation\app\s-garde.exe

**Ligne de retour en arrière** (Constellation fermée) :

    Move-Item C:\S-outils\constellation\app\s-garde-2026-12-17.exe C:\S-outils\constellation\app\s-garde.exe -Force

## `s-memoire`

    s-memoire [--oui] [--verifier | --dry-run]

Le remplaçant de `constellation/liberer_memoire.py` : il éteint Linux (`wsl.exe
--shutdown`) et Android (`WsaClient.exe /shutdown`) pour rendre leur mémoire à
Windows, puis dit combien de mémoire est rendue (bulle de Constellation si elle
tourne, sinon boîte de Windows, sinon la console). Si une fenêtre Linux ou
Android est ouverte, il demande d'abord, et la réponse par défaut est « Non ».
Codes : 0 fait ou rien à faire, 1 refusé, 2 une machine ne s'éteint pas.
Programme Windows sans fenêtre de console, 327 Ko, sans bibliothèque extérieure
(il écrit dans la bulle par `s-boite`).

- `--oui` ne pose pas la question.
- `--dry-run` (ou `--verifier`, le nom de l'ancien script) ne demande rien et
  n'éteint rien : il dit ce qu'il éteindrait, quelles fenêtres sont ouvertes, la
  mémoire libre, et en plus si Constellation est ouverte, si `WsaClient.exe` est là
  et les commandes qui partiraient. Lancé depuis un terminal, il y écrit.

**Ce qui est remplacé : le script seulement.** `liberer_memoire.py` reste **intact**, à
côté. Depuis le 2026-12-18, le raccourci « Libérer la mémoire » du menu Démarrer lance
`s-memoire.exe` (voir « Brancher `s-memoire` » plus bas).

**Comparé à Python le 2026-12-17**, sans rien éteindre :

- **`main()` : 10 096 scénarios**, un faux Windows des deux côtés (processus,
  mémoire, boîtes, arrêts) : mêmes appels dans le même ordre, mêmes textes, même
  code de sortie. Cas : toutes les combinaisons de Linux et Android éteints, allumés
  ou avec fenêtre, tous les drapeaux (`--oui`, `--verifier`), Constellation ouverte
  ou non, console ou non, réponse Oui ou Non, machine qui reste allumée, mémoire
  qui baisse. Le banc échoue bien quand on casse le Rust (trois mutations essayées).
- **La mise en forme des Mo et Go : 205 003 valeurs**, identiques (dont les
  arrondis à mi-chemin, 1,25 Go → « 1,2 Go »).
- **L'attente des arrêts** : essayée avec de vraies petites commandes (une qui finit,
  une qui traîne et qui est tuée à la limite, une qui n'existe pas).
- **`--dry-run` sur la vraie machine**, en lecture seule : mêmes constats que
  `liberer_memoire.py --verifier` (Android allumé avec fenêtre, mémoire libre 1,2 Go).

**Différences voulues :**
- Une option inconnue est refusée (code 2) : l'ancien script l'ignorait, et
  `--verifer` aurait éteint pour de vrai.
- Si une commande d'arrêt ne démarre pas, `s-memoire` continue et dit ensuite que la
  machine ne s'éteint pas (code 2) ; Python s'arrêtait sur une erreur sans rien dire.

**Essayé en réel le 2026-12-18**, avec `essais/essai-reel-memoire.ps1` :

- **Linux, deux fois, réponses données par le script** (`-Auto`, une session `sleep`
  ouverte exprès) : la question s'affiche, son bouton par défaut est « Non » ; « Non »
  rend le code 1 et la session vit encore ; « Oui » éteint Linux en 5 à 6 s, code 0,
  1,2 Go rendus.
- **Android, une fois**, une fenêtre ouverte : éteint, code 0, 625 Mo rendus.
- **Le message** : Constellation prend le fichier déposé en moins d'une demi-seconde.
- **Le raccourci du menu Démarrer**, Linux et Android éteints : la bulle « Rien à
  libérer » s'affiche en 0,3 s, au premier plan, texte lu sur une image de sa fenêtre.
  Elle ne reste que 3 s environ.

**Non vérifié :** la bulle « Mémoire libérée » à l'écran (même chemin, seul le texte
change) ; la réponse « Non » avec Android ; Linux et Android éteints ensemble.

Compiler : `cargo build --release -p s-memoire`, depuis `windows/rust`.

Rejouer la comparaison, depuis la racine du dépôt (rien n'est éteint) :

    python -X utf8 -I windows/rust/crates/s-memoire/essais/cas_memoire.py windows/constellation cas_memoire.txt

puis, depuis `windows/rust`, avec `S_MEMOIRE_CAS` égal au chemin complet de ce fichier :
`cargo test -p s-memoire --lib -- --ignored comme_python`.

### Brancher `s-memoire` (en service depuis le 2026-12-18)

`constellation/installer.ps1` pose `s-memoire.exe` dans `C:\S-outils\constellation\app`
s'il est compilé, et le raccourci « Libérer la mémoire » le lance à la place du script.
Tant que `s-memoire.exe` n'est pas là, le raccourci lance Python, comme avant.
`liberer_memoire.py` reste à côté dans tous les cas. `-MemoireRust` sert à le remettre
après un retour en arrière.

**Ligne de retour en arrière**, dans PowerShell :

    Move-Item C:\S-outils\constellation\app\s-memoire.exe C:\S-outils\constellation\app\s-memoire.exe.off -Force; $r = (New-Object -ComObject WScript.Shell).CreateShortcut((Get-Item "$([Environment]::GetFolderPath('Programs'))\Lib*rer la m*moire.lnk").FullName); $r.TargetPath = 'C:\S-outils\constellation\venv\Scripts\pythonw.exe'; $r.Arguments = '"C:\S-outils\constellation\app\liberer_memoire.py"'; $r.Save()

## `s-inventaire`

    s-inventaire
    s-inventaire --raccourcis DOSSIER...    (pour les essais)

Le remplaçant de `constellation/inventaire.ps1` : la liste des programmes du menu
Démarrer (Windows, Linux, Android), en JSON, mêmes champs et même ordre. Il lit le
dossier des applications de Windows, celui de `Get-StartApps`, et les raccourcis des
deux menus Démarrer. Il ne lance et ne modifie rien. Code 0 : la liste est complète ;
sinon rien n'est écrit sur la sortie. 192 Ko, sans bibliothèque extérieure.

Constellation redemande cette liste toutes les deux minutes. Mesuré le 2026-12-19, six
passages de chaque, en alternance :

| | Durée | Processeur | Soit, en permanence |
|---|---|---|---|
| `inventaire.ps1` | 1,7 s | 1,7 s | 1,4 % d'un cœur |
| `s-inventaire.exe` | 0,54 s | 0,4 s | 0,34 % d'un cœur |

Ce qui reste est le temps de Windows : 3 ms par application pour la nommer, 3 ms par
raccourci pour l'ouvrir.

**Comparé au script le 2026-12-19** avec `essais/comparer_inventaire.py` :

- **la vraie liste** : 106 programmes, mêmes champs, même ordre ;
- **un faux menu Démarrer** de 27 cas (doublons, raccourcis et dossiers cachés, fichiers
  abîmés ou vides, cibles absentes, dossiers, objets sans chemin, accents) : même liste ;
- **chaque raccourci** des vrais menus et du faux, 110 en tout : même lecture ;
- **`noyau.py`, de bout en bout sur une copie** : `apps.json` identique au caractère près,
  et identique à celui de la Constellation ouverte.

Le comparateur refuse trois versions cassées exprès (premier doublon au lieu du dernier,
raccourcis cachés gardés, liste non triée).

**Différence voulue :** `WScript.Shell` remplace par « ? » les lettres hors de la langue
de Windows (日本, émojis) et coupe les arguments très longs ; `s-inventaire` les rend
entiers. Aucun programme de cette machine n'est concerné.

**Non vérifié :** une autre machine, un Windows dans une autre langue, un programme
installé ou retiré pendant que Constellation tourne.

### Brancher `s-inventaire` (en service depuis le 2026-12-19)

Vu sur le vrai bureau : au relevé de 00:18:47, Constellation lance `s-inventaire.exe` et
réécrit `apps.json` dans la même seconde, avec ses 104 programmes.

`constellation/releve.py` (nouveau) lance `s-inventaire.exe` s'il est posé à côté de
`constellation.py`. S'il manque, échoue, ne finit pas en 20 s ou rend autre chose qu'une
liste de programmes, `inventaire.ps1` prend le relais, et le journal le dit une fois.
`noyau.py` passe par lui. Essai : `essais/essai_releve_py.py`.

`constellation/installer.ps1` pose l'exécutable s'il est compilé. À la main, puis
relancer Constellation :

    Copy-Item windows\constellation\releve.py, windows\constellation\noyau.py C:\S-outils\constellation\app -Force
    Copy-Item C:\S-outils\rust-target\release\s-inventaire.exe C:\S-outils\constellation\app\s-inventaire.exe -Force

**Ligne de retour en arrière**, sans rien relancer (le script reprend au relevé suivant) :

    Move-Item C:\S-outils\constellation\app\s-inventaire.exe C:\S-outils\constellation\app\s-inventaire.exe.off -Force

## Les bancs de comparaison

Les scripts qui ont servi à comparer chaque pièce à l'ancienne sont dans le dossier
`essais/` de sa caisse, l'usage en tête de chacun ou dans ses premières lignes. Ils n'y
étaient pas avant le 2026-12-18 : ils ne vivaient que dans un dossier temporaire.

## `s-deposer`

    s-deposer [--app NOM] [--urgence 1|2] [--] TITRE [CORPS]

Il écrit un message dans la boîte aux lettres de la bulle. Code 0 : le fichier
est écrit (pas forcément montré : sans Constellation, il expire après 15 s).
Code 1 : l'écriture a échoué. Code 2 : demande mal formée, ou message sans titre
ni corps — Python l'écrivait et le lecteur le jetait sans le montrer.

**Comparé à `messages_s.py` le 2026-12-17** : onze cas (accents, émojis,
guillemets, barres obliques inverses, caractères de contrôle, blancs, textes
trop longs), mêmes entrées des deux côtés, relus par `messages_s.prendre()` :
aucun écart. **Non vérifié : la bulle à l'écran**, Constellation ne tournait pas.

N'utilise aucune bibliothèque extérieure.

## La règle

Un ancien script reste en place tant que son remplaçant n'a pas été comparé à
lui sur la machine, et le retour en arrière doit tenir en une ligne.

## Les pièces

| Pièce | Genre | Pour | Remplacera |
|---|---|---|---|
| `s-proto` | bibliothèque | types, limites, validation (Windows et Linux) | |
| `s-boite` | bibliothèque | la boîte aux lettres de la bulle | l'écriture de `messages_s.py` |
| `s-win` | bibliothèque | les appels Windows | |
| `s-deposer` | programme Windows | déposer un message | rien (nouveau) |
| `s-ouvrir` | programme Linux | liens et fichiers vers Windows | `linux/s-ouvrir-windows` |
| `s-notifier` | programme Linux | notifications vers la bulle | `linux/s-notifier.py` |
| `s-garde` | programme Windows | rendre la barre de Windows | le gardien de `barre_windows.py` |
| `s-memoire` | programme Windows | libérer la mémoire | `liberer_memoire.py` |
| `s-inventaire` | programme Windows | la liste des programmes installés | `inventaire.ps1` |
| `s-pont` | programme Windows | parler à Constellation | |

L'ordre : `s-deposer`, `s-ouvrir`, `s-notifier`, `s-garde`, `s-memoire`,
`s-inventaire`, `s-pont`. La coordination des fenêtres vient en dernier, et seulement si utile.

**`s-pont` est en attente (2026-12-18).** Il ne remplacerait aucun script, et rien dans
Constellation ne l'attend. Il n'allégerait rien non plus : les ponts Python qui tournent
en boucle (liste des fenêtres, plein écran, boîte aux lettres, base des notifications)
coûtent ensemble environ 0,25 % d'un cœur, mesuré avec 3 fenêtres ouvertes. À reprendre
si un besoin précis apparaît.

**Constellation elle-même** : ce qui passe en Rust, ce qui reste en Python et pourquoi,
dans [`PLAN-CONSTELLATION.md`](PLAN-CONSTELLATION.md).

## Les liaisons prévues

- **Constellation et `s-pont`** : un Named Pipe réservé au compte de
  l'utilisateur (`QLocalSocket` le lit côté Python).
- **Linux vers Windows** : la boîte aux lettres actuelle, ou un `.exe` lancé
  depuis Linux qui reçoit le message. Aucun port réseau. Un Named Pipe n'est pas
  accessible directement depuis WSL2.
- **Android** : rien à construire. Le dossier `Partage` existe déjà, et les
  notifications passent par Windows (non vérifié).
- Les messages : du JSON, avec un numéro de version.

Les programmes Linux se compilent depuis Windows (cible
`x86_64-unknown-linux-musl`). Les commandes `--workspace` sans cible ne les
vérifient que pour Windows : ajouter `--target x86_64-unknown-linux-musl -p
<pièce>` pour leur code Linux.

## Compiler

Il faut Rust (`rustup`, hôte `x86_64-pc-windows-msvc`), et pour produire des
`.exe` les outils C++ de Microsoft (MSVC et le SDK Windows).

    cargo check --workspace --all-targets
    cargo test --workspace
    cargo clippy --workspace --all-targets -- -D warnings
    cargo fmt --all --check
    cargo build --release

Si le dépôt est rangé dans un dossier au chemin très long, sortir les fichiers
de compilation ailleurs avant de compiler :

    $env:CARGO_TARGET_DIR = 'C:\S-outils\rust-target'

**Contrôle intelligent des applications** : activé, il peut bloquer des `.exe`
non signés, y compris ceux que Cargo fabrique pendant la compilation.
