//! Rend la barre de Windows, les icones du bureau et les bandeaux de
//! notification quand Constellation s'arrete, plantage compris, et reveille les
//! programmes qu'elle avait figes.
//!
//! Remplacera le garde de `constellation/barre_windows.py` ; celui-ci reste en
//! place. Aucune bibliotheque : les appels de Windows sont declares a la main.

pub mod bandeaux;
pub mod barre;
pub mod entier;
pub mod geles;
pub mod json;
pub mod rapport;

#[cfg(windows)]
pub mod commande;
#[cfg(windows)]
pub mod systeme;
