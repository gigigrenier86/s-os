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

## Quitter et barre de Windows

La barre des tâches de Windows est cachée tant que Constellation tourne, puis
remise, même après un plantage (`barre_windows.py` monte la garde).

- Quitter : bouton rond près de l'heure, dernier cercle ; ou « Quitter
  Constellation » au menu Démarrer.
- Montrer ou cacher la barre de Windows : avant-dernier cercle.

Explorer reste en dessous : il lance les applications du Store, Android et Linux.

## Les fichiers

| Fichier | Rôle |
|---|---|
| `constellation.py` | ouverture, adaptation des QML, placement |
| `noyau.py` | programmes, icônes, bureau, gestes de fichiers |
| `fenetres.py`, `win32.py` | fenêtres ouvertes et appels à Windows |
| `reglages.py`, `notifications.py` | réglages rapides ; notifications laissées à Windows |
| `inventaire.ps1` | la liste du menu Démarrer |

Journal : `%LOCALAPPDATA%\S\constellation\journal.log`.

## Pas encore porté

Notifications de S, mise en veille des applications, curseurs de son et de
luminosité, fichiers récents, dépôt de fichiers vers Linux et Android.

## État

Essayé sur une seule machine (i7-8550U, UHD 620, 1920×1080, un écran) : environ
260 à 320 Mo de mémoire. Ni un redémarrage réel, ni plusieurs écrans, ni une
mise à l'échelle autre que 100 % n'ont été vérifiés.
