# S sur Windows

Windows 11 comme base : programmes Windows natifs, Linux par WSL, Android par WSABuilds.
Aucun processeur émulé ; WSL et Android tournent dans des machines virtuelles légères.

Essayé sur un Windows 11 Famille, i7-8550U, 8 Go de RAM, Intel UHD 620.

## Scripts

| Fichier | Rôle | Droits |
|---|---|---|
| `alleger.ps1` | Retire les applications préinstallées, Xbox et Copilot (tente Edge) | utilisateur, puis invite admin |
| `alleger-admin.ps1` | Appelé par `alleger.ps1` | admin |
| `installer-s-web.ps1` | S Web : Vivaldi configuré, raccourcis, sauvegarde des favoris | admin |
| `installer-wsa.ps1` | Enregistre Android, déjà décompressé dans `C:\WSA\app` | admin |
| `restauration.ps1` | Crée un point de restauration Windows | admin |
| `deepseek.ps1` | Deuxième avis DeepSeek (clé dans `DEEPSEEK_API_KEY`) | utilisateur |
| `partage.ps1` | Le dossier commun à Windows, Linux et Android | utilisateur |

Lancement :

    powershell -NoProfile -ExecutionPolicy RemoteSigned -File .\nom-du-script.ps1

Des fichiers téléchargés par le navigateur peuvent être bloqués : `Unblock-File .\*.ps1` après les avoir lus.

## Étapes faites à la main

1. **Vivaldi** : l'installer avant `installer-s-web.ps1`, puis le choisir comme navigateur par défaut.
2. **WSL** : `wsl --install`, redémarrer. Limiter la mémoire avec `%USERPROFILE%\.wslconfig` :

       [wsl2]
       memory=3GB
       processors=4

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

## Limites

- WSABuilds est communautaire, basé sur Android 13, sans mises à jour de sécurité de Microsoft.
- Windows bloque la désinstallation d'Edge hors d'Europe ; `alleger.ps1` coupe seulement son démarrage automatique.
- Les scripts n'ont pas été rejoués sur un second PC.
- Les fonctions propres de l'image bootc (lanceurs, menu, outils) ne sont pas encore portées.
