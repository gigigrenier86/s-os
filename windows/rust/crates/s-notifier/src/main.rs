//! Dans Linux : les notifications vont vers la bulle. Remplacant de
//! `linux/s-notifier.py`.
//!
//! Un programme Linux envoie sa notification au bus de session, a
//! `org.freedesktop.Notifications`. Sous WSL personne n'y repond : ce service
//! prend ce nom et depose un fichier JSON dans le dossier que Constellation
//! regarde. Aucun port reseau. Il demarre a la premiere notification
//! (activation D-Bus) et s'arrete quand rien ne notifie. Pas de boutons, pas
//! d'images, pas de son : `GetCapabilities` ne promet que « body ».
//!
//! `S_NOTIFIER_DOSSIER` : pour les essais, depose dans ce dossier et ne demande
//! rien a Windows.

#[cfg(unix)]
mod depot;
#[cfg(unix)]
mod service;

#[cfg(unix)]
fn main() -> std::process::ExitCode {
    service::lancer()
}

#[cfg(not(unix))]
fn main() -> std::process::ExitCode {
    eprintln!("s-notifier : ne tourne que dans Linux (WSL)");
    std::process::ExitCode::from(2)
}
