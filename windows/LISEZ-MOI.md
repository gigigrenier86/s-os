# S sur Windows

Windows 11 comme base : programmes Windows natifs, Linux par WSL, Android par WSABuilds.
Aucun processeur émulé ; WSL et Android tournent dans des machines virtuelles légères.

Essayé sur un Windows 11 Famille, i7-8550U, 8 Go de RAM, Intel UHD 620.

## Tout installer en une commande

Sur un Windows neuf, ou pour tout remettre :

    winget install --id Git.Git -e
    git clone --depth 1 https://github.com/gigigrenier86/s-os.git
    cd s-os
    powershell -NoProfile -ExecutionPolicy RemoteSigned -File windows\tout-installer.ps1

`tout-installer.ps1` regarde l'état de chaque étape et ne refait que ce qui manque :
on peut le relancer après un redémarrage ou une panne. Une seule autorisation
(UAC) est demandée, et seulement si une étape qui en a besoin reste à faire ; un
point de restauration est créé avant les changements.

    -Verifier              ne change rien, dit ce qui est fait
    -Oui                   ne demande pas confirmation
    -Seulement a,b         ne traite que ces étapes
    -Sauf a,b              passe ces étapes

Étapes, dans l'ordre : `alleger`, `python`, `vivaldi`, `s-web`, `wsl`, `wslconfig`,
`ubuntu-outils`, `ubuntu-liens`, `android`, `partage`, `constellation`. Journal :
`%LOCALAPPDATA%\S\tout-installer.log`.

Les petits programmes en Rust (`windows\rust`) sont posés à la place de leurs scripts
**s'ils sont compilés** ; sinon, les scripts servent. Voir « Installer les versions Rust »
dans `windows\rust\LISEZ-MOI.md`.

Il ne fait pas, et le dit à la fin : télécharger l'archive d'Android (étape 3 plus
bas), installer F-Droid et Aurora Store, activer « Share user folders ».

## Scripts

| Fichier | Rôle | Droits |
|---|---|---|
| `tout-installer.ps1` | Enchaîne tous les scripts ci-dessous, en sautant ce qui est fait | utilisateur, puis une invite admin |
| `alleger.ps1` | Retire les applications préinstallées, Xbox et Copilot (tente Edge) | utilisateur, puis invite admin |
| `alleger-admin.ps1` | Appelé par `alleger.ps1` | admin |
| `installer-s-web.ps1` | S Web : Vivaldi configuré, raccourcis, sauvegarde des favoris | admin |
| `installer-wsa.ps1` | Enregistre Android, déjà décompressé dans `C:\WSA\app` | admin |
| `restauration.ps1` | Crée un point de restauration Windows | admin |
| `deepseek.ps1` | Deuxième avis DeepSeek (clé dans `DEEPSEEK_API_KEY`) | utilisateur |
| `partage.ps1` | Le dossier commun à Windows, Linux et Android | utilisateur |
| `update-pc.ps1` | **Update PC** : toutes les mises à jour de Windows, Linux et Android en parallèle (voir plus bas) | utilisateur, une invite admin |
| `update-windows.ps1`, `update-android.ps1` | Les couloirs Windows Update et Android d'`update-pc.ps1` | utilisateur |
| `entretien.ps1` | Sauvegarde du bureau de S et d'Ubuntu, mises à jour d'Ubuntu, de WSL et de Windows (voir plus bas) | utilisateur |
| `sauvegarde-auto.ps1` | Pose (ou retire, `-Retirer`) la tâche de Windows qui fait la sauvegarde chaque semaine (voir plus bas) | utilisateur |
| `linux\installer-linux.sh` | Dans Ubuntu : liens et notifications vers Windows | root dans Ubuntu |

Lancement :

    powershell -NoProfile -ExecutionPolicy RemoteSigned -File .\nom-du-script.ps1

Des fichiers téléchargés par le navigateur peuvent être bloqués : `Unblock-File .\*.ps1` après les avoir lus.

## Étapes faites à la main

1. **Vivaldi** : l'installer avant `installer-s-web.ps1`, puis le choisir comme navigateur par défaut.
2. **WSL** : `wsl --install`, redémarrer. Limiter la mémoire avec `%USERPROFILE%\.wslconfig`
   (l'étape `wslconfig` de `tout-installer.ps1` le fait, et ajoute la ligne qui manque à un
   fichier existant sans toucher au reste) :

       [wsl2]
       memory=3GB
       processors=4

       [experimental]
       autoMemoryReclaim=gradual

3. **Android** : télécharger dans [WSABuilds](https://github.com/MustardChef/WSABuilds) la version LTS 8
   `WSA_2407.40000.4.0_x64_Release-Nightly-NoGApps-NoAmazon.7z`, vérifier son empreinte, la décompresser
   dans `C:\WSA\app`, lancer `installer-wsa.ps1`, redémarrer. Les versions avec Google Play plantent sur les
   Windows 11 récents.
4. **Boutiques** : activer « Developer mode » dans les réglages d'Android, installer F-Droid et Aurora Store
   avec `adb install`, puis désactiver le mode.

## Le dossier commun aux trois mondes

`partage.ps1` (sans droits d'administrateur) crée le dossier, son raccourci sur
le bureau et le lien Linux ; `-Retirer` les enlève sans toucher aux fichiers.

| Monde | Où |
|---|---|
| Windows | `%USERPROFILE%\Partage` |
| Linux (WSL) | `~/Partage` |
| Android | dossier « Windows » de l'application Fichiers (`/sdcard/Windows`) |

Android se règle à la main, une fois : réglages d'Android, « Advanced settings »,
« Experimental features », activer « Share user folders », puis « Change folder »
et choisir `Partage`. **Sans ce dernier geste, Android voit tout le dossier
personnel.** Redémarrer Android ensuite. Android ne montre pas les fichiers
`.exe`.

## Linux et Windows qui se parlent

L'étape `ubuntu-liens` (`linux\installer-linux.sh`, sans danger à relancer) pose dans
Ubuntu trois petites pièces, pour que Linux ne soit pas un monde à part :

- **Les liens s'ouvrent dans Windows.** Un lien ou un fichier ouvert depuis Linux
  (`xdg-open`, `wslview`, `$BROWSER`) passe par `s-ouvrir-windows` (ou `s-ouvrir`, sa
  version Rust) et s'ouvre avec le
  programme par défaut de Windows (ici, S-Web). Seuls les liens `http`, `https` et
  `mailto` et les fichiers passent ; les autres genres de lien et les programmes
  (`.exe`, `.bat`, `.ps1`, `.lnk`…) sont refusés.
- **Les notifications de Linux arrivent dans la bulle de Constellation** (3 secondes).
  `s-notifier` répond à la place d'un serveur de notifications : `notify-send` et les
  programmes Linux y déposent leur message, que Constellation montre. Le texte est
  montré tel quel (aucune balise n'est interprétée). Il ne s'allume qu'au premier
  message et s'éteint après une minute sans rien.
- **Les notifications d'Android** passent par Windows comme celles de n'importe quel
  programme : elles arrivent dans la bulle si Windows les reçoit. **Pas vérifié en
  direct** : Android y est bien inscrit comme source, mais aucune notification n'a été
  vue (il faudrait le mode développeur, laissé éteint).

Limites : si Constellation ne tourne pas, les messages de Linux sont perdus (ils
expirent après 15 secondes) ; ni boutons, ni images, ni son venant de Linux ; `wslu`
n'existe pas pour Ubuntu 26.04, d'où ces scripts maison.

## La mémoire : Linux et Android sur 8 Go

Mesuré sur cette machine (8 Go) : au repos 3,4 Go libres ; Linux seul ~1,1 Go ; avec
Android démarré, il ne reste que ~0,4 Go libres pendant la première minute (Android
seul en prend 1,7 Go), puis ça redescend (Linux 0,3 Go, Android 0,8 Go, 2 Go libres) grâce
à `autoMemoryReclaim=gradual`, qui rend à Windows la mémoire que Linux n'utilise plus.
Le plafond de 3 Go de Linux n'a pas bougé : il n'a jamais dépassé 1,1 Go. La mémoire
d'Android ne se règle pas depuis `.wslconfig`.

Pour tout rendre d'un coup : **« Libérer la mémoire »** (dans le menu Démarrer). Il éteint Linux et Android ; si l'un d'eux a une fenêtre ouverte, il
demande d'abord (réponse par défaut : Non, ce qui n'est pas enregistré serait perdu).
Mesuré : de 0,7 à 3,8 Go libres avec Linux et Android ouverts. `liberer_memoire.py
--verifier` dit seulement ce qu'il ferait.

## Update PC : tout mettre à jour en même temps

L'icône **« Update PC »** (sur le bureau de Constellation, et au menu Démarrer ; script
`update-pc.ps1`) lance les mises à jour des trois mondes **en parallèle**. Chaque monde a
son couloir, dans son propre processus ; la fenêtre montre où en est chacun, une fois par
seconde, puis un bilan. Rien n'est redémarré : si Windows en veut un, le bilan le dit.

| Couloir | Ce qu'il fait |
|---|---|
| Windows Update | cherche les mises à jour de Windows (qualité, sécurité, .NET, Defender) ; s'il y en a, **une** fenêtre d'autorisation (UAC) à accepter, puis télécharge et installe. Laisse les pilotes, et signale (sans les accepter) les mises à jour qui demandent un contrat ou une question : à faire dans Paramètres |
| Programmes | `winget upgrade --all` : les programmes de Windows et ceux de la boutique Microsoft |
| Linux | `apt update` + `upgrade` dans Ubuntu, puis WSL lui-même (`wsl --update`, noyau et WSLg), ce dernier seulement si aucune fenêtre Linux n'est ouverte |
| Android | démarre Android et ouvre F-Droid, et Aurora Store **seulement s'il y a des applications Google Play installées** (seul, Aurora n'a rien à mettre à jour) : **il reste à toucher « Mises à jour » puis « Tout mettre à jour »** dans chacune. Android n'a pas de commande pour le faire de l'extérieur sans le mode développeur (laissé éteint) ; WSA lui-même ne reçoit plus de mises à jour |

    -Verifier                     chaque couloir dit ce qu'il ferait ; rien n'est installé ni ouvert
    -SansWindows, -SansProgrammes, -SansLinux, -SansAndroid   saute un couloir
    -AvecSauvegarde               sauvegarde d'abord le bureau et Ubuntu (~1,7 Go) ; « Entretien de S » le fait toujours
    -SansPause                    ne demande pas d'appuyer sur Entrée à la fin

Le journal de chaque couloir est dans `%LOCALAPPDATA%\S\mises-a-jour` (écrasé à chaque fois).
À la fin, un message dans la bulle de Constellation. Fermer la fenêtre n'arrête pas les
couloirs déjà partis.

**Aurora Store 4.8.4 se ferme sur « Check for updates »** (vu le 2026-12-15, relevé dans le
logcat d'Android : `Key "<paquet>" was already used`). Google renvoie deux fois le même
paquet et la liste d'Aurora exige des clés uniques. C'est un bug d'Aurora : un correctif est
proposé en amont (merge request !604), mais sa présence dans une version publiée n'est pas
confirmée, et F-Droid n'a pas de version plus récente que la 4.8.4. Sans application Google
Play installée, il n'y a rien à perdre : les mises à jour se font par F-Droid.

**Ne pas installer la 4.8.5 (bêta) d'Aurora : mesuré le 2026-12-15, elle ne sait plus ouvrir
aucune fiche.** Elle ne plantait pas sur « Check for updates », mais chaque fiche répondait
« No app details for package: … » (logcat : `NotFound(code=0, reason=No app details for
package: …)`), donc rien ne s'installait. Changer le profil d'appareil (Spoof manager) et passer
en compte anonyme n'y ont rien changé. Retour à la 4.8.4 (F-Droid, « suggérée ») : les fiches
s'ouvrent, constaté par l'utilisateur. Android refuse de redescendre par-dessus : il a fallu
désinstaller Aurora (Paramètres Windows, Applications installées) puis réinstaller la 4.8.4, ce
qui efface ses comptes. *Non établi :* pourquoi la 4.8.5 échoue (bug de la version ou
changement côté Google), et si la 4.8.4 plante encore sur « Check for updates » : pas
retesté après le retour. Les plantages d'Aurora se comptent dans le logcat d'Android
(`%LOCALAPPDATA%\Packages\MicrosoftCorporationII.WindowsSubsystemForAndroid_*\LocalState\diagnostics\logcat`,
lignes `am_crash` avec `com.aurora.store`).

**Mémoire (8 Go) :** Android (~1,7 Go) et Linux (~1,1 Go) ensemble, avec une mise à jour
de Windows, c'est le pic mesuré (0,4 Go libres pendant la première minute). Si la machine
rame, `-SansAndroid`. « Libérer la mémoire » éteint ensuite Linux et Android.

**Deux installations en même temps** peuvent se gêner (un programme Windows installé par
winget pendant que Windows Update installe aussi) : le bilan montre alors un échec, et
relancer Update PC suffit.

## L'entretien des trois mondes

**« Entretien de S »** (menu Démarrer) ou `entretien.ps1` fait, dans l'ordre :

1. une **sauvegarde**, relue en entier avant d'être gardée :
   - **le bureau de S et les favoris de S-Web** (`Bureau-<date>.zip`, quelques Mo, les dix
     dernières copies) : réglages, places des étoiles, épingles, favoris. Pas les icônes ni
     l'inventaire, que Constellation refait, ni ce qui n'a de sens que pour la session en cours ;
   - **Ubuntu en entier** (`Ubuntu-<date>.tar`, `wsl --export`, les deux dernières), après avoir
     vérifié la place (1,2 fois la taille du disque d'Ubuntu + 1 Go). Sautée si Linux est
     ouvert (sauf `-Forcer`) ;
2. les **mises à jour d'Ubuntu** (`apt update`, puis `upgrade`), puis **WSL lui-même**
   (`wsl --update`, sauté si Linux est ouvert) ;
3. les **mises à jour des programmes Windows** (`winget upgrade --all`).

    -Verifier          ne change rien, dit ce qui serait fait (la liste des paquets d'Ubuntu est rafraîchie)
    -SansSauvegarde, -SansUbuntu, -SansWsl, -SansWinget   saute une étape
    -Garder 2          nombre de sauvegardes gardées
    -Dossier <chemin>  autre dossier de sauvegarde
    -SansUbuntu -SansWsl -SansWinget   la sauvegarde seule (une minute)

**Où vont les sauvegardes.** Dans `Sauvegardes-S`, à la racine d'un **autre disque que celui de
Windows** : interne et NTFS, jamais un disque USB. S'il n'y en a pas, dans
`%USERPROFILE%\Sauvegardes-S`, et le script avertit qu'une panne de ce disque emporterait
aussi les sauvegardes. Le dossier neuf n'est ouvert qu'au compte, au système et aux
administrateurs, parce qu'Ubuntu porte des clés.

**Ce qui n'est pas sauvegardé :** les fichiers personnels de Windows (OneDrive s'en charge
pour le Bureau, Documents et Images), les programmes, Android.

### La sauvegarde automatique

`sauvegarde-auto.ps1` pose une tâche de Windows, « S sauvegarde automatique » : la sauvegarde
seule, sans les mises à jour, **une fois par semaine**, sans fenêtre. Elle passe chaque jour à
12 h 30 (`-Heure`), ou peu après le démarrage si le PC était éteint, et ne copie que ce dont la
dernière copie a 7 jours ou plus ; une sauvegarde faite à la main compte aussi.

- **Linux ouvert :** le bureau est copié, Ubuntu attend le lendemain (la sauvegarde fermerait
  Linux). Si l'attente dépasse deux semaines, la bulle le rappelle chaque jour.
- **La bulle** de Constellation dit quand une copie est faite, ou a échoué. Rien les autres jours.
- **Pendant la copie** (une minute), Ubuntu ne s'ouvre pas.
- Le journal de la dernière copie : `%LOCALAPPDATA%\S\mises-a-jour\sauvegarde-auto.log`.

L'enlever (les copies déjà faites restent) :

```powershell
Unregister-ScheduledTask -TaskName 'S sauvegarde automatique' -Confirm:$false
```

### Restaurer

**Le bureau :** « Quitter Constellation », puis, dans PowerShell (une ligne), et relancer
Constellation :

```powershell
Expand-Archive -Force D:\Sauvegardes-S\Bureau-AAAA-MM-JJ-HHMM.zip "$env:LOCALAPPDATA\S"
```

**Ubuntu, à côté de celui qui existe** (rien n'est perdu, on peut y reprendre un fichier) :

```powershell
wsl --import Ubuntu-rendu C:\S-outils\ubuntu-rendu D:\Sauvegardes-S\Ubuntu-AAAA-MM-JJ-HHMM.tar
```

**Ubuntu, à la place de celui qui existe :** d'abord `wsl --unregister Ubuntu`, qui
**efface l'Ubuntu présent pour de bon**, puis la même commande avec le nom `Ubuntu` (les
scripts de S cherchent ce nom). Sur un Windows neuf, la seconde commande suffit. Un Ubuntu
importé ouvre en `root`, comme celui de ce PC.

Après une réinstallation de Windows, ouvrir `Sauvegardes-S` demande l'accord de
l'administrateur : le dossier appartient à l'ancien compte.

Android n'est ni sauvegardé ni mis à jour par ce script : WSABuilds ne reçoit plus de
mises à jour, et ses applications se mettent à jour par F-Droid et Aurora Store (voir
Update PC). Windows Update non plus : c'est `update-windows.ps1`, lancé par Update PC.

## Limites

- WSABuilds est communautaire, basé sur Android 13, sans mises à jour de sécurité de Microsoft.
- Windows bloque la désinstallation d'Edge hors d'Europe ; `alleger.ps1` coupe seulement son démarrage automatique.
- Les scripts n'ont pas été rejoués sur un second PC.
- `tout-installer.ps1` : la vérification d'état est essayée sur ce PC (tout « fait »
  et cas où il manque quelque chose), et une étape sans droits d'administrateur
  (`partage`) a été refaite pour de vrai. **Jamais essayés** : les installations
  par winget, l'installation de WSL et d'Ubuntu sur un Windows neuf, l'autorisation
  administrateur (UAC) et la reprise après redémarrage.
- La sauvegarde d'`entretien.ps1` : `essais\essai-entretien.ps1` (30 s) la joue avec un faux
  Ubuntu et la met en échec (export raté, archive coupée, fichier bloqué, Linux ouvert, un
  seul disque). Faite et **restaurée pour de vrai le 2026-12-19** : Ubuntu (1,7 Go, 62 s)
  importé sous un autre nom, démarré, puis comparé au vrai : 38 490 fichiers sur 38 501
  identiques, droits et propriétaires compris ; les onze autres sont des journaux, des caches
  et deux réglages qu'Ubuntu réécrit à son démarrage. Les 21 fichiers du bureau, déballés à côté,
  sont lus par le noyau de Constellation. **Jamais essayés** : remettre l'un ou l'autre **à la
  place** du vrai, et sur un Windows neuf.
- La sauvegarde automatique : `essais\essai-sauvegarde-auto.ps1` (30 s) joue les jours (copies
  jeunes ou vieilles, Linux ouvert, export raté, PC sans Ubuntu). Le 2026-12-19, la même commande
  lancée par le Planificateur vers un dossier d'essai : les deux copies en 41 s, aucune fenêtre.
  **Jamais vus** : un déclenchement à l'heure dite, le rattrapage après un PC éteint, et
  Linux ouvert par l'utilisateur pendant la copie.
- Update PC : **lancé pour de vrai le 2026-12-17** (journaux de `%LOCALAPPDATA%\S\mises-a-jour`),
  les quatre couloirs ensemble, en moins d'une minute, aucun en échec : une mise à jour de Windows
  installée (Defender, avec l'autorisation UAC), `apt upgrade` fait (19 paquets), `winget upgrade --all` sans
  rien à mettre à jour, F-Droid ouvert. **Jamais vus** : `wsl --update` (sauté ce jour-là, Linux
  était ouvert), une mise à jour de Windows qui demande un redémarrage, et winget installant
  vraiment quelque chose par ce chemin.
- « Libérer la mémoire » : essayé avec Linux seul et avec Linux + Android (les deux se
  sont éteints), réponses Oui et Non de la boîte comprises.
- Les fonctions propres de l'image bootc (lanceurs, menu, outils) ne sont pas encore portées.
