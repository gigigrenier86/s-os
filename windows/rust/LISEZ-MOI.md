# Les ponts de S en Rust

Migration progressive des ponts entre Windows, Linux et Android. **Rien ici ne
remplace encore quoi que ce soit** : les neuf pièces sont vides.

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
| `s-pont` | programme Windows | parler à Constellation | |

L'ordre : `s-deposer`, `s-ouvrir`, `s-notifier`, `s-garde`, `s-memoire`,
`s-pont`. La coordination des fenêtres vient en dernier, et seulement si utile.

## Les liaisons prévues

- **Constellation et `s-pont`** : un Named Pipe réservé au compte de
  l'utilisateur (`QLocalSocket` le lit côté Python).
- **Linux vers Windows** : la boîte aux lettres actuelle, ou un `.exe` lancé
  depuis Linux qui reçoit le message. Aucun port réseau. Un Named Pipe n'est pas
  accessible directement depuis WSL2.
- **Android** : rien à construire. Le dossier `Partage` existe déjà, et les
  notifications passent par Windows (non vérifié).
- Les messages : du JSON, avec un numéro de version.

Les programmes Linux se compileront pour Linux (cible à installer le moment
venu). `cargo check` sous Windows vérifie pour l'instant leur seule enveloppe.

## Compiler

Il faut Rust (`rustup`, hôte `x86_64-pc-windows-msvc`), et pour produire des
`.exe` les outils C++ de Microsoft (MSVC et le SDK Windows).

    cargo check --workspace --all-targets
    cargo clippy --workspace --all-targets -- -D warnings
    cargo fmt --all --check

Si le dépôt est rangé dans un dossier au chemin très long, sortir les fichiers
de compilation ailleurs avant de compiler :

    $env:CARGO_TARGET_DIR = 'C:\S-outils\rust-target'

**Contrôle intelligent des applications** : activé, il peut bloquer des `.exe`
non signés, y compris ceux que Cargo fabrique pendant la compilation.
