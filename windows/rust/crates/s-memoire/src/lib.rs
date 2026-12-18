//! Eteint Linux (WSL) et Android (WSA) pour rendre leur memoire a Windows.
//!
//! Remplacera `constellation/liberer_memoire.py` ; celui-ci reste en place. La
//! logique (`liberer`) ne touche pas a Windows : elle parle a un `Monde`, que les
//! essais remplacent par un faux. Les vrais appels sont dans `systeme`.

pub mod etat;
pub mod liberer;

#[cfg(windows)]
pub mod commande;
#[cfg(windows)]
pub mod systeme;
