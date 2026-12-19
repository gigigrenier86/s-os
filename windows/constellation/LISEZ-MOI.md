# Constellation sous Windows 11

Le bureau de S (ciel, étoiles, barre, panneau des réglages) par-dessus Windows.
Les écrans QML et la classe `Pont` sont ceux de S, repris de `files/usr` sans les
modifier ; seuls le noyau, les fenêtres et les réglages sont réécrits ici.

## Installer

Python 3.12 (`winget install --id Python.Python.3.12 -e --scope user`), puis :

```powershell
powershell -ExecutionPolicy RemoteSigned -File windows\constellation\installer.ps1 -Demarrage
```

Sans `-Demarrage`, elle ne s'ouvre pas toute seule à l'ouverture de session.

## Bureau principal

Avec `-Demarrage`, `habillage.py` met le ciel de S en fond d'écran et sur
l'écran de connexion du compte (`ecran.ps1`), et supprime l'attente que Windows
impose aux programmes du démarrage (ce réglage vaut pour tous). Du logo de
démarrage et des champs de connexion, rien ne change. Tout remettre comme
avant :

```powershell
C:\S-outils\constellation\venv\Scripts\python.exe C:\S-outils\constellation\app\habillage.py --retirer
```

## Le logo et le démarrage

- **À l'ouverture**, `Eclosion.qml` rassemble des éclats de verre en médaillon de
  S pendant que le bureau se charge ; un clic l'écarte.
- **À la connexion**, le médaillon est sous la place du mot de passe, et le flou
  de Windows est retiré (`connexion.ps1`, réglage de machine : une autorisation
  est demandée ; les Paramètres disent alors l'écran « géré par votre
  organisation »). L'image posée pour le compte seul ne se voyait pas après un
  démarrage à froid. Windows n'anime pas cet écran.
- L'animation attend que « Bienvenue » ait découvert le bureau.
- **Raccourcis et icône** près de l'horloge portent le même médaillon.
- **Démarrage allégé** (`demarrage.py`) : OneDrive part 90 secondes après le
  bureau au lieu de démarrer avec Windows ; le lancement d'office d'Edge et le
  panneau graphique Intel sont coupés. Tout se réactive dans le Gestionnaire des
  tâches, ou par `habillage.py --retirer`.

## S-Web et Vivaldi

Toutes les 30 s, `vivaldi.py` retire le raccourci « Vivaldi » du bureau s'il
revient (il est mis de côté dans le dossier d'état) et repose le S au menu
Démarrer. Rien ne bouge si S-Web n'est pas installé.

## Quitter, barre et icônes de Windows

La barre des tâches et les icônes du bureau sont cachées tant que Constellation
tourne, puis remises, même après un plantage (`barre_windows.py` monte la
garde). Pas à l'extinction : le démarrage suivant ne doit pas les montrer.

Le garde est `s-garde.exe` (Rust) s'il est posé dans le dossier de
`constellation.py`, sinon celui de `barre_windows.py` (voir `garde.py`). Pour
revenir au garde Python : renommer `s-garde.exe` en `s-garde.exe.off`. Détails
dans `windows/rust/LISEZ-MOI.md`.

- Quitter : bouton rond près de l'heure, dernier cercle ; ou « Quitter
  Constellation » au menu Démarrer.
- Montrer ou cacher la barre de Windows : avant-dernier cercle.

Explorer reste en dessous : il lance les applications du Store, Android et Linux.

## Son, lumière et menu

Le panneau a deux curseurs (`materiel.py`, sans droits d'administrateur) : le
volume de la sortie par défaut, dont le petit haut-parleur coupe le son, et la
luminosité de la dalle intégrée, jamais sous 10 %. Un écran externe n'est pas
réglé.

La liste du menu ne montre pas les outils de Windows (liste `OUTILS` de
`noyau.py`) ; la recherche les trouve toujours.

## Glisser un fichier sur une icône

Une étoile de fichier (ou un fichier de l'Explorateur) lâchée sur une icône de la
barre s'ouvre avec ce programme (`glisser.py`) :

- **Windows** : le programme reçoit le fichier ; ceux du Store passent par la
  liste « Ouvrir avec » et refusent les genres qu'ils ne connaissent pas.
- **Linux** : `wsl.exe --exec`, donc le nom du fichier n'est lu par aucun
  interpréteur.
- **Android** : rien ne peut lui passer un fichier ; il est copié dans `Partage`
  (500 Mo au plus) et l'application s'ouvre.

Lâchée en bas de l'écran hors d'une icône, l'étoile s'épingle, comme dans S. Un
seul fichier à la fois.

## La veille des fenêtres

Un programme dont **toutes** les fenêtres sont rangées depuis 3 secondes est
suspendu (`veille.py`, le geste du Gestionnaire des tâches) et repart
instantanément quand une fenêtre revient (tuile, Alt+Tab). Actif par défaut ;
le menu d'une tuile permet de le couper.

Jamais suspendus : ce qui vit dans le dossier de Windows, Claude, Python, les
terminaux, WSL, WSLg et Android, un programme dont un son sort, et un programme
qui a lancé autre chose que ses propres aides.

La liste des programmes suspendus est écrite dans `gelees.json` (avec leur heure
de naissance) : si Constellation est tuée net, la session suivante relâche tout
au démarrage. Le garde Rust le fait dès le plantage depuis le 2026-12-18 (voir
« Mettre à jour `s-garde` » dans `../rust/LISEZ-MOI.md`).

## Les notifications

La bulle de S (en haut à droite) montre les notifications que Windows reçoit,
et **disparaît après 3 secondes**, urgentes comprises (`DUREE` dans
`notifications.py`). Windows range chaque notification dans sa base
`wpndatabase.db` ; Constellation la lit, en lecture seule, quelques fois par
seconde, sans droit particulier. Le titre, le texte et le nom du programme sont
repris ; un clic sur la bulle ouvre le lien de la notification (ou le programme),
et les boutons de type « lien » sont montrés.

Ne sont pas portés : les boutons « Répondre » et les champs de saisie (ils
s'activent dans le programme, hors de portée), le son, les images, ce qui est
arrivé avant le démarrage de Constellation.

**Les notifications de Linux (WSL) arrivent dans la même bulle.** Dans Ubuntu,
`s-notifier` tient la place d'un serveur de notifications (`notify-send` et les
programmes Linux lui parlent) et dépose chaque message, en petit fichier, dans
`%LOCALAPPDATA%\S\constellation\notifications-recues`. Constellation le lit à chaque
passage de sa minuterie (`messages_s.py`, appelé par `notifications.py`) : même
bulle, mêmes 3 secondes. Un message qui en remplace un autre (même programme, même
identifiant) reprend sa bulle. Le texte est montré tel quel : le titre, le texte et le
nom du programme sont en texte brut (`Text.PlainText`, ajouté par `porter()`), donc
une balise `<b>` ou `<img>` venue de Linux s'affiche en lettres, sans effet. Au plus 20
messages par 10 secondes ; les plus vieux que 15 secondes sont jetés. Si
Constellation ne tourne pas, les messages de Linux sont perdus. Les notifications
d'Android passent par la base de Windows comme les autres (non vues en direct).

Le même dossier sert à d'autres messages de S : « Libérer la mémoire » et l'entretien
y déposent leur bilan.

## Libérer la mémoire, et l'entretien

Trois raccourcis du menu Démarrer sont posés par `installer.ps1`, dont **« Update PC »**,
aussi posé sur le bureau (Constellation le montre avec les autres icônes, avec sa propre
icône `maj.ico`, dessinée par `logo.py`) :

- **Update PC** (`update-pc.ps1`, avec `update-windows.ps1` et `update-android.ps1`)
  lance en parallèle les mises à jour de Windows (Windows Update et winget), de Linux
  (apt et WSL) et d'Android (ouvre F-Droid et Aurora Store). Détail dans
  `windows\LISEZ-MOI.md`.

- **Libérer la mémoire** (`liberer_memoire.py`) éteint Linux (`wsl --shutdown`) et
  Android (`WsaClient /shutdown`). Si une fenêtre de Linux ou d'Android est ouverte, il
  demande d'abord, et la réponse par défaut est « Non ». Il dit ensuite combien de
  mémoire est rendue, par la bulle si Constellation tourne, sinon par une boîte.
  `--oui` ne demande rien, `--verifier` dit seulement ce qu'il ferait. Codes de
  sortie : 0 fait, 1 refusé, 2 n'a pas pu tout éteindre.
- **Entretien de S** (`entretien.ps1`, copié à côté de l'application) : sauvegarde du
  bureau (réglages, places des étoiles, épingles), des favoris de S-Web et d'Ubuntu, puis
  mises à jour d'Ubuntu et de Windows. La sauvegarde se fait aussi seule chaque semaine
  (`windows\sauvegarde-auto.ps1`). Détail, et comment restaurer, dans
  `windows\LISEZ-MOI.md`.

**Les bandeaux de Windows sont cachés pendant que Constellation tourne** : sinon
Windows montrerait le sien, en bas à droite, 5 secondes ou plus, en plus de la
bulle (`bandeaux_windows.py`). C'est la case « Afficher les bannières de
notification » de chaque programme (Paramètres > Système > Notifications), mise
à « non » au démarrage et remise comme elle était à la sortie, plantage compris
(le garde de `barre_windows.py` s'en charge). Les notifications restent dans le
centre de notifications de Windows. La première notification d'un programme
encore inconnu de Windows peut se montrer une fois avant que son bandeau soit
caché. Pour garder les bandeaux de Windows : créer un fichier vide
`%LOCALAPPDATA%\S\constellation\bandeaux_windows_visibles`, puis relancer.

## Les fichiers récents

La zone « Recommandé » du menu Démarrer montre les derniers fichiers ouverts,
avec leur icône et « il y a 18 h ». Constellation ne tient aucun journal : elle
lit les raccourcis que Windows range déjà dans
`%APPDATA%\Microsoft\Windows\Recent` (la date du raccourci est celle de la
dernière ouverture) et en tire le chemin sans rien lancer (`noyau.py`,
`fichiers_recents`). Un clic ouvre le fichier avec le programme que Windows lui
associe.

- **Seul le menu du thème « Windows 11 » a cette zone.** Le menu du thème
  Constellation n'a que les onglets Applications, Dossiers, Réglages et
  Alimentation, comme dans S.
- Des fichiers, pas des dossiers (comme le menu de Windows). Un fichier qui
  n'existe plus n'est pas montré.
- Pas montrés non plus : les éléments sans chemin de fichier (pages des
  Paramètres, appareils), les disques réseau (les tester peut bloquer plusieurs
  secondes) et ce que Windows n'a pas enregistré (si « Afficher les éléments
  récemment ouverts » est coupé dans les Paramètres, Windows n'y ajoute plus
  rien). Sans aucun fichier récent, le menu montre les dossiers à la place.
- L'icône est celle de Windows pour le type de fichier ; pas de miniature d'image.

## Les fichiers

| Fichier | Rôle |
|---|---|
| `constellation.py` | ouverture, adaptation des QML, placement |
| `noyau.py` | programmes, icônes, bureau, fichiers récents, gestes de fichiers |
| `fenetres.py`, `win32.py` | fenêtres ouvertes et appels à Windows |
| `reglages.py` | réglages rapides |
| `notifications.py` | les notifications de Windows, montrées par la bulle de S |
| `messages_s.py` | la boîte aux lettres des messages de Linux et de S (`notifications-recues`) |
| `liberer_memoire.py` | éteint Linux et Android pour rendre leur mémoire |
| `entretien.ps1`, `update-pc.ps1`, `update-windows.ps1`, `update-android.ps1` | (copiés de `windows\`) l'entretien et Update PC |
| `bandeaux_windows.py` | cache les bandeaux de Windows, les rend à la sortie |
| `materiel.py` | son et luminosité |
| `glisser.py` | fichier glissé sur une icône |
| `veille.py` | suspension des programmes rangés |
| `releve.py` | demande la liste du menu Démarrer à `s-inventaire.exe` s'il est posé, sinon à `inventaire.ps1` |
| `inventaire.ps1` | la liste du menu Démarrer |

Journal : `%LOCALAPPDATA%\S\constellation\journal.log`.

## État

Essayé sur une seule machine (i7-8550U, UHD 620, 1920×1080, un écran) : environ
260 à 320 Mo de mémoire. Au premier redémarrage réel, le bureau de Windows
restait visible 13 s avant Constellation ; l'habillage qui corrige ça n'a pas
encore été revu à un redémarrage. Ni plusieurs écrans ni une mise à l'échelle
autre que 100 % n'ont été vérifiés.
