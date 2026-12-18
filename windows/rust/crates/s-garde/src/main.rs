//! Rend la barre de Windows si Constellation meurt. Voir la bibliotheque.
//!
//! Sans fenetre de console : Constellation le lance en fond, comme `pythonw`.

#![cfg_attr(windows, windows_subsystem = "windows")]

#[cfg(windows)]
fn main() -> std::process::ExitCode {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let code = s_garde::commande::lancer(&args);
    std::process::ExitCode::from(u8::try_from(code).unwrap_or(1))
}

#[cfg(not(windows))]
fn main() -> std::process::ExitCode {
    eprintln!("s-garde : ne tourne que sous Windows");
    std::process::ExitCode::from(2)
}
