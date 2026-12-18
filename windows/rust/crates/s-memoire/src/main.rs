//! Eteint Linux et Android pour rendre leur memoire. Voir la bibliotheque.
//!
//! Sans fenetre de console : le raccourci du menu Demarrer le lance comme il
//! lancait `pythonw`. Lance depuis un terminal, il y ecrit quand meme.

#![cfg_attr(windows, windows_subsystem = "windows")]

#[cfg(windows)]
fn main() -> std::process::ExitCode {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let code = s_memoire::commande::lancer(&args);
    std::process::ExitCode::from(u8::try_from(code).unwrap_or(1))
}

#[cfg(not(windows))]
fn main() -> std::process::ExitCode {
    eprintln!("s-memoire : ne tourne que sous Windows");
    std::process::ExitCode::from(2)
}
