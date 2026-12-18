//! Depose un message dans la boite aux lettres de la bulle.
//!
//! Codes de sortie : 0 le fichier est ecrit, 1 l'ecriture a echoue, 2 la demande
//! est mal formee. « Ecrit » ne veut pas dire « montre » : sans Constellation,
//! le message expire.

use std::process::ExitCode;

use s_proto::{Message, Urgence};

const USAGE: &str = "usage : s-deposer [--app NOM] [--urgence 1|2] [--] TITRE [CORPS]";

#[derive(Debug, PartialEq)]
enum Demande {
    Aide,
    Deposer(Message),
}

fn lire(mut arguments: impl Iterator<Item = String>) -> Result<Demande, String> {
    let mut app = String::from("S");
    let mut urgence = Urgence::Normale;
    let mut textes: Vec<String> = Vec::new();
    let mut options = true;
    while let Some(a) = arguments.next() {
        if !options || !a.starts_with('-') {
            textes.push(a);
            continue;
        }
        match a.as_str() {
            "--" => options = false,
            "-h" | "--aide" | "--help" => return Ok(Demande::Aide),
            "--app" => app = arguments.next().ok_or("--app attend un nom")?,
            "--urgence" => {
                urgence = match arguments.next().as_deref() {
                    Some("1") => Urgence::Normale,
                    Some("2") => Urgence::Critique,
                    _ => return Err("--urgence attend 1 ou 2".into()),
                }
            }
            autre => return Err(format!("option inconnue : {autre}")),
        }
    }
    let (titre, corps) = match textes.as_slice() {
        [titre] => (titre.as_str(), ""),
        [titre, corps] => (titre.as_str(), corps.as_str()),
        _ => return Err("il faut un titre, et au plus un corps".into()),
    };
    let mut message = Message::nouveau(&app, titre, corps);
    message.urgence = urgence;
    Ok(Demande::Deposer(message))
}

fn main() -> ExitCode {
    let arguments = std::env::args_os()
        .skip(1)
        .map(|a| a.to_string_lossy().into_owned());
    let message = match lire(arguments) {
        Ok(Demande::Deposer(message)) => message,
        Ok(Demande::Aide) => {
            println!("{USAGE}");
            return ExitCode::SUCCESS;
        }
        Err(erreur) => {
            eprintln!("s-deposer : {erreur}\n{USAGE}");
            return ExitCode::from(2);
        }
    };
    if message.est_vide() {
        eprintln!("s-deposer : message sans titre ni corps\n{USAGE}");
        return ExitCode::from(2);
    }
    let Some(place) = s_boite::dossier() else {
        eprintln!("s-deposer : LOCALAPPDATA n'est pas defini");
        return ExitCode::FAILURE;
    };
    match s_boite::deposer_dans(&place, &message) {
        Ok(_) => ExitCode::SUCCESS,
        Err(erreur) => {
            eprintln!("s-deposer : {erreur}");
            ExitCode::FAILURE
        }
    }
}

#[cfg(test)]
mod essais {
    use super::*;

    fn demande(arguments: &[&str]) -> Result<Demande, String> {
        lire(arguments.iter().map(|a| a.to_string()))
    }

    fn message(app: &str, titre: &str, corps: &str) -> Result<Demande, String> {
        Ok(Demande::Deposer(Message::nouveau(app, titre, corps)))
    }

    #[test]
    fn titre_seul_puis_titre_et_corps() {
        assert_eq!(demande(&["Bonjour"]), message("S", "Bonjour", ""));
        assert_eq!(demande(&["a", "b"]), message("S", "a", "b"));
    }

    #[test]
    fn options_avant_ou_apres() {
        assert_eq!(demande(&["a", "--app", "Linux"]), message("Linux", "a", ""));
    }

    #[test]
    fn double_tiret_permet_un_titre_qui_commence_par_un_tiret() {
        assert_eq!(demande(&["--", "-5 degres"]), message("S", "-5 degres", ""));
    }

    #[test]
    fn refuse_ce_qui_est_mal_forme() {
        for mauvais in [
            &[][..],
            &["a", "b", "c"],
            &["--app"],
            &["--urgence", "3", "a"],
            &["--rien", "a"],
        ] {
            assert!(demande(mauvais).is_err(), "accepte : {mauvais:?}");
        }
    }
}
