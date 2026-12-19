//! La liste des programmes du menu Demarrer, en JSON, sur la sortie.
//!
//!     s-inventaire                            la liste
//!     s-inventaire --raccourcis DOSSIER...    tous les .lnk de ces dossiers (essais)
//!
//! Code 0 : la liste est complete. Sinon, rien n'est ecrit sur la sortie, et
//! Constellation reprend `inventaire.ps1`.

#[cfg(windows)]
fn main() -> std::process::ExitCode {
    use std::io::Write;
    use std::path::PathBuf;
    use std::process::ExitCode;

    use s_inventaire::{Programme, en_json, systeme};

    let arguments: Vec<_> = std::env::args_os().skip(1).collect();
    if let Err(code) = systeme::preparer() {
        eprintln!("s-inventaire : COM indisponible (0x{code:08X})");
        return ExitCode::from(1);
    }
    let liste = match arguments.split_first() {
        None => match systeme::inventaire() {
            // Un Windows sans aucun programme n'existe pas : c'est un echec muet.
            Ok(l) if l.is_empty() => {
                eprintln!("s-inventaire : Windows n'a rendu aucun programme");
                return ExitCode::from(1);
            }
            Ok(l) => l,
            Err(code) => {
                eprintln!("s-inventaire : liste impossible (0x{code:08X})");
                return ExitCode::from(1);
            }
        },
        Some((option, dossiers)) if option == "--raccourcis" && !dossiers.is_empty() => {
            let dossiers: Vec<PathBuf> = dossiers.iter().map(PathBuf::from).collect();
            systeme::raccourcis_sous(&dossiers)
                .into_iter()
                .map(|(nom, chemin)| Programme {
                    nom,
                    raccourci: Some(systeme::lire_raccourci(&chemin)),
                    appid: chemin.to_string_lossy().into_owned(),
                })
                .collect()
        }
        Some(_) => {
            eprintln!("s-inventaire [--raccourcis DOSSIER...]");
            return ExitCode::from(2);
        }
    };
    match std::io::stdout().write_all(en_json(&liste).as_bytes()) {
        Ok(()) => ExitCode::SUCCESS,
        Err(_) => ExitCode::from(1),
    }
}

#[cfg(not(windows))]
fn main() -> std::process::ExitCode {
    eprintln!("s-inventaire : ne tourne que sous Windows");
    std::process::ExitCode::from(2)
}
