# Constellation et Rust : le plan

Écrit le 2026-12-18, avant tout code. Mesures prises ce jour-là sur la machine de
S (Windows 11, écran 1920×1080, Python 3.12.10, PySide6 6.12.1).

**Verdict : ne pas réécrire Constellation en Rust maintenant.** Elle est lourde à
cause du dessin de l'écran, que Qt fait déjà en C++. Deux corrections ciblées
rapportent bien plus ; la seconde est en Rust.

## Où part le travail

Constellation ouverte depuis 26 h, lue sans la toucher :

| Quoi | Mesure |
|---|---|
| Processeur depuis l'ouverture | 6,8 % d'un cœur en moyenne |
| dont le fil de dessin de Qt | **85 %** |
| dont le fil principal (QML et Python ensemble) | 11 % |
| Les ponts Python seuls (fenêtres, plein écran, boîte, notifications) | environ 0,25 % d'un cœur |
| Mémoire privée en RAM | 96 Mo |
| Ouverture | 2,5 s |

Ce qu'une réécriture complète pourrait enlever **au plus** :

| | Part de Python | Comment |
|---|---|---|
| Mémoire | environ 23 Mo sur 96 | Python 8, liaisons PySide6 10, modules de S 5 ; Qt et les écrans restent |
| Processeur | environ 0,25 % d'un cœur | les ponts ci-dessus |
| Ouverture | environ 0,4 s sur 2,5 | chargement de Python, de PySide6 et des modules |

En face : environ 4 600 lignes de Python à refaire, dont la classe `Pont` partagée
avec l'ancienne image Linux, et les 37 fonctions que les écrans appellent.

## Étape 1 : redessiner le ciel 20 fois par seconde (QML, pas Rust)

**En service depuis le 2026-12-18 à 23:50 ; mouvement jugé bon à l'œil.** Sur le vrai
bureau :

| | Processeur (un cœur) | Carte graphique |
|---|---|---|
| ciel caché, 35 s | 0,4 à 2,2 % | 0 % |
| ciel visible et calme | 5 à 9 % | 7 à 9 % |
| ciel visible, moyenne de 32 s avec les pics | 12 % | 11 % |

Les pics (jusqu'à 35 % pendant quatre secondes) tombent juste après la réduction des
fenêtres et à la fin du relevé. Leur cause n'est pas établie. L'ancienne version n'a
jamais été mesurée ciel visible sur le vrai bureau : la comparaison avant/après reste
celle de la copie, plus bas.

`CielVivant.qml` avançait déjà à 20 images par seconde, exprès. Mais deux autres
animations forçaient l'écran entier à se redessiner à 60 dès que le ciel était visible :

- la dérive des étoiles (`Astre.qml`, `SequentialAnimation on deriveX` et `deriveY`) ;
- la respiration du fond (`Constellation.qml`, `Behavior on opacity` de 2,6 s,
  relancé toutes les 4 s par `pouls`).

L'essai qui a servi à choisir, sur une copie des écrans, fenêtre de 1920×1028 hors de
l'écran, 7 s par passage :

| Ciel visible | Processeur (un cœur) | Images/s | Carte graphique |
|---|---|---|---|
| tel quel (4 passages) | 24 à 30 % | 59 | 27 à 32 % |
| sans la dérive | 13,6 % | 46 | 28 % |
| dérive à 20 images/s (2 passages) | 13,3 % | 48 | 22 % |
| **dérive et respiration à 20 images/s** (2 passages) | **7,5 %** | 26 | **7 à 8 %** |
| caché par une fenêtre | 0,4 % | 0 | 0 % |

**Fait :** une seule horloge de 50 ms dans `Constellation.qml` ; la dérive, la
respiration et le ciel vivant s'y lisent (`Astre.qml`, `CielVivant.qml`).

**Vérifié**, l'ancienne version et la nouvelle côte à côte :

- le vrai code, adapté par `porter()` comme à l'ouverture : 23,0 et 25,9 % d'un cœur
  avant, **7,8 et 8,7 % après** ; 0 % derrière une fenêtre. Carte graphique : 26 % avant,
  7 % après. Les 26 images par seconde qui restent comptent une étoile filante, qui
  garde sa vraie animation ;
- sur 31 s, mêmes amplitudes (2,4 et 1,8 px) et mêmes durées d'aller (8,8 et 12,8 s pour
  l'étoile suivie) ; la respiration ne s'écarte jamais de plus de 0,004 ;
- une étoile glissée à la souris suit le même trajet et garde la même place ;
- ciel caché puis revu : rien ne bouge, puis aucun saut ;
- les quatre thèmes : `verifier-constellation.py` passe, sans avertissement ; l'horloge
  s'arrête en Windows et en Android.

`verifier-tuiles.py` compte maintenant les temps de l'horloge et vérifie que les étoiles la
suivent. Il refuse l'ancienne version, une horloge à 60 et une animation remise à la main.

**Attention :** ces trois fichiers servent aussi à l'ancienne image Linux, où rien n'a
été essayé.

**Ligne de retour en arrière**, sur la machine où les anciens fichiers ont été gardés
(essayée sur une copie), puis relancer Constellation :

```powershell
Copy-Item C:\S-outils\constellation\qml-avant-2026-12-18\*.qml C:\S-outils\constellation\app\qml -Force
```

Ailleurs : annuler le commit, puis relancer `installer.ps1`.

## Étape 2 : `s-inventaire`, en Rust

**En service depuis le 2026-12-19.**
Le détail est dans `LISEZ-MOI.md`, « `s-inventaire` ».

`noyau.relever()` lançait `inventaire.ps1` pour connaître les programmes installés.
`fenetres.py` demande l'inventaire toutes les 0,8 s, donc le relevé repart **toutes les
deux minutes**, sans fin. Chaque passage prend 1,9 à 2,2 s et 1,7 à 1,9 s de processeur :
environ **1,5 % d'un cœur en permanence**, autant que Constellation elle-même quand le
ciel est caché. Ce coût n'apparaît pas dans son processus.

- **Fait :** `s-inventaire` rend la même liste (`nom`, `appid`, `cible`, `args`, `icone`)
  en interrogeant Windows directement : 106 programmes, aucun écart.
- **Gain :** 0,4 s de processeur par passage au lieu de 1,7, donc environ 0,3 % d'un cœur
  au lieu de 1,4.
- **Branchement :** `releve.py`. S'il est posé à côté de `constellation.py`, il sert ;
  sinon, ou s'il échoue, `inventaire.ps1` reprend.
- **Retour :** renommer l'exécutable en `.off`, sans relancer Constellation.

## Étape 3 : rouvrir la question quand Qt et Rust seront prêts

On peut garder les écrans QML et écrire l'arrière en Rust. Les deux outils, au 2026-12-18 :

| | CXX-Qt (KDAB) | Qt Bridge for Rust (Qt) |
|---|---|---|
| État | 0.10.0, « early development », l'API change souvent | aperçu 0.4, l'API peut changer |
| Suite annoncée | aucune 1.0 | sortie de l'aperçu au 1er trimestre 2027 |
| Manque pour Constellation | pas de QtWidgets (icône près de l'horloge, choix d'un fichier) | « not a full binding of Qt API » |
| Il faut en plus | Qt pour développeurs et un compilateur C++ | Qt 6.10 ou plus et un compilateur C++ |

**Rouvrir seulement si** Qt Bridge est stable **et** qu'il y a une raison autre que la
vitesse (par exemple livrer Constellation sans Python). Premier essai alors : un seul
objet, à côté, sans toucher au bureau.

## Ce qui reste en Python

| Pièce | Pourquoi |
|---|---|
| `constellation.py`, `Pont`, `fenetres.py`, `notifications.py` | de la colle entre Qt et Windows ; coût mesuré négligeable |
| `noyau.py`, `win32.py`, `veille.py`, `glisser.py` | 20 listes de fenêtres en 8 ms, 20 compositions du ciel en 39 ms |
| `habillage.py`, `bandeaux_windows.py`, `materiel.py`, `reglages.py`… | servent à l'ouverture ou sur un geste |

Écarté : refaire les écrans (environ 10 800 lignes de QML) dans une interface Rust. Il
faudrait tout redessiner, pour un coût qui vient des animations et non du langage.

## Ce qui n'est pas vérifié

- La part du temps où le ciel est réellement visible n'est pas connue : le gain
  moyen sur une journée non plus.
- La comparaison avant/après a tourné hors de l'écran, sans la barre, avec le thème
  Constellation seulement. La carte graphique est un seul relevé par passage.
- La part de Python dans la mémoire est mesurée dans des processus d'essai, pas en
  démontant la vraie Constellation.
