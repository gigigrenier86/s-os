//! La ligne de commande de `s-memoire`, qui est celle de `liberer_memoire.py` :
//!
//! ```text
//! s-memoire [--oui] [--verifier | --dry-run]
//! ```
//!
//! Une option inconnue est refusee (Python l'ignorait) : `--verifer` pour
//! `--verifier` eteindrait pour de vrai.

use crate::etat::etat;
use crate::liberer::{Monde, Options, executer};
use crate::systeme::{self, Reel};

const AIDE: &str = "\
s-memoire [--oui] [--verifier | --dry-run | --essai]
    Eteint Linux (wsl --shutdown) et Android (WsaClient /shutdown) pour rendre leur
    memoire a Windows. Si une fenetre Linux ou Android est ouverte, demande d'abord
    (la reponse par defaut est « Non »).

    --oui                      ne demande rien
    --verifier, --dry-run      dit ce qui serait fait, n'eteint rien, ne demande rien

Codes : 0 fait ou rien a faire, 1 refuse, 2 une machine ne s'eteint pas ou demande mal formee.";

fn aide(code: i32) -> i32 {
    systeme::console_disponible();
    if code == 0 {
        println!("{AIDE}");
    } else {
        eprintln!("{AIDE}");
    }
    code
}

pub fn lancer(args: &[String]) -> i32 {
    let (mut oui, mut verifier) = (false, false);
    for a in args {
        match a.as_str() {
            "--oui" => oui = true,
            "--verifier" | "--dry-run" | "--essai" => verifier = true,
            "-h" | "--aide" | "--help" => return aide(0),
            _ => return aide(2),
        }
    }
    let console = systeme::console_disponible();
    if verifier {
        println!("s-memoire --dry-run : rien n'est éteint, rien n'est demandé.");
    }
    let code = executer(
        &Reel,
        &Options {
            oui,
            verifier,
            console,
        },
    );
    if verifier {
        rapport_en_plus();
    }
    code
}

/// Ce que l'ancien script ne dit pas : par ou le resultat serait dit, et les
/// commandes qui partiraient.
fn rapport_en_plus() {
    let vus = Reel.processus();
    let e = etat(&vus);
    let constellation = Reel.constellation_tourne();
    println!(
        "Constellation : {}",
        if constellation { "ouverte" } else { "fermée" }
    );
    println!(
        "Le résultat serait dit : {}",
        if constellation {
            "dans la bulle de Constellation"
        } else {
            "dans une boîte de Windows (sauf depuis une console)"
        }
    );
    let wsa = systeme::chemin_wsa();
    println!(
        "WsaClient.exe : {}",
        if wsa.is_some() { "trouvé" } else { "absent" }
    );
    let mut commandes = Vec::new();
    if e.android {
        match &wsa {
            Some(p) => commandes.push(format!("\"{}\" /shutdown", p.display())),
            None => commandes.push(
                "(Android tourne mais WsaClient.exe est absent : rien pour l'éteindre)".to_string(),
            ),
        }
    }
    if e.linux {
        commandes.push("wsl.exe --shutdown".to_string());
    }
    if commandes.is_empty() {
        println!("Commandes qui seraient lancées : aucune");
    } else {
        println!("Commandes qui seraient lancées :");
        for c in commandes {
            println!("  {c}");
        }
    }
}
