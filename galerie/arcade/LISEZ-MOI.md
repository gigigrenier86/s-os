# Arcade — la pièce

![Arcade, rendue par S le 2026-11-30](arcade-2026-11-30.png)

Le quatrième thème de S, demandé le 2026-11-30 : *« pourquoi un OS ne serait pas
un jeu, où tout ce que tu fais c'est sauter sur les programmes, lancer une pomme
sur un point qui ouvre le menu, tirer avec un vaisseau sur ce que tu veux »*.

C'est le ciel de Constellation, au pixel près, avec un vaisseau par-dessus. Un
tir sur une étoile ouvre le programme ; un tir sur la planète S, en bas à
gauche, ouvre le menu. Le double-clic, le menu et la recherche marchent comme
avant : le jeu s'ajoute, il ne remplace rien.

## La capture, et ce qu'elle prouve

**`arcade-2026-11-30.png` — 1920 × 1080, prise le 2026-11-30 à 22 h 41 sur `s`.**

| | |
|---|---|
| Machine | LENOVO ThinkCentre M720q, Intel Core i5-8400T |
| Rendu | **Intel UHD Graphics 630**, pilote `i915` : la fenêtre tenait des tampons `i915.gem` (relevé dans `/proc/<pid>/maps`) |
| Image démarrée | `44.20261129.b1bf0e1`, `sha256:56f2c9ba…` |
| Ce qui tournait | le **dépôt**, pas l'image : une fenêtre d'essai avec les vraies étoiles de la machine |

L'utilisateur jouait au moment de la capture. Le vaisseau survole l'étoile
YouTube, et le viseur affiche « Entrée : YouTube ». La planète S est en bas à
gauche. L'aide du haut a disparu au premier geste de jeu, comme prévu.

**Ce que cette première capture ne montre pas : la barre des tâches.** La
fenêtre d'essai était un programme ordinaire en plein écran, et S efface sa
barre devant un vrai plein écran (c'est le geste prévu pour les jeux). Dans la
vraie session, le bureau garde sa barre.

![Arcade avec la barre, le 2026-11-30 à 22 h 53](arcade-barre-2026-11-30.png)

**`arcade-barre-2026-11-30.png` — même machine, 22 h 53.** C'est la fenêtre
d'essai, agrandie et non plus en plein écran, demandée par l'utilisateur
(« j'aimerais mieux que la barre en bas apparaisse »). Le vaisseau est à sa
place de départ, en bas au centre au-dessus de la barre, et l'aide est en haut.
La barre de titre au-dessus du ciel vient de la fenêtre d'essai : le vrai
bureau n'en a pas.

## La pièce

| Fichier | Rôle |
|---|---|
| `files/usr/share/s/constellation/qml/Arcade.qml` | le vaisseau, les tirs, la planète S, le viseur, l'éclat, l'aide |
| `Theme.qml` | `estArcade` ; `estConstellation` reste vrai : mêmes couleurs, même fond, mêmes étoiles |
| `Constellation.qml` | le chargeur `chargeArcade`, les flèches et Espace au jeu, le clic sur le vide qui tire |
| `CarteTheme.qml` | la vignette : le vaisseau, son tir, l'étoile visée |
| `Personnaliser.qml` | la carte « Arcade » et la liste des commandes |

**Le vaisseau est aux quatre couleurs de S :** aile rouge (Linux), aile bleue
(Windows), verrière verte (Android), flamme jaune (les fichiers). Rien n'est
emprunté à un jeu existant.

**Ce qu'il coûte au repos : rien de plus que Constellation.** La boucle
(`FrameAnimation`) ne tourne que si quelque chose bouge (une touche tenue, une
vitesse, une balle en vol) et que le bureau est visible. Le vaisseau et la
planète sont peints une seule fois, puis seulement déplacés.

## Ce qui n'est pas prouvé

- **Le coût en jeu n'est pas mesuré** : ni le processeur ni la carte graphique
  pendant qu'on pilote.
- **Rien ne tourne encore dans la vraie session.** Il faut une construction, un
  `bootc upgrade`, un redémarrage, puis choisir « Arcade » dans Personnaliser.
- **Le clavier dans la vraie session n'est pas vu** : le bureau doit avoir le
  focus pour recevoir les flèches. La recherche au clavier marche sur le bureau
  depuis août, ce qui le laisse penser sans le prouver.
