//! La ligne de commande de `s-garde`, qui est celle de `barre_windows.py` :
//!
//! ```text
//! s-garde PID MEMOIRE_BARRE [MEMOIRE_BANDEAUX]
//! ```
//!
//! attend la fin du processus PID (Constellation), puis reveille les programmes
//! notes dans `gelees.json`, a cote de MEMOIRE_BARRE (voir `geles`), rend la
//! barre et, si le troisieme argument est la, les bandeaux de notification.

use std::path::PathBuf;

use crate::bandeaux::{self, RACINE};
use crate::barre;
use crate::geles;
use crate::rapport;
use crate::systeme::{self, Reel};

const AIDE: &str = "\
s-garde PID MEMOIRE_BARRE [MEMOIRE_BANDEAUX]
    Attend la fin du processus PID, puis rend la barre de Windows, les icônes
    du bureau et, si MEMOIRE_BANDEAUX est donné, les bandeaux de notification.
    Réveille d'abord les programmes figés par Constellation, notés dans
    gelees.json à côté de MEMOIRE_BARRE.

s-garde --dry-run [PID [MEMOIRE_BARRE [MEMOIRE_BANDEAUX]]]
    Dit ce que le garde verrait et ferait. Ne cache ni ne change rien.
    Sans arguments : les fichiers de Constellation, dans LOCALAPPDATA.

s-garde --rendre-maintenant MEMOIRE_BARRE [MEMOIRE_BANDEAUX] [--meme-si-ouvert]
    Rend tout de suite, sans attendre. Refusé tant que Constellation est ouverte,
    sauf --meme-si-ouvert (pour les essais).";

/// Les bandeaux se remettent dans `RACINE`, sauf pour les essais : seule une
/// cle sous `Software\\S-essai\\` peut la remplacer.
fn racine() -> String {
    match std::env::var("S_GARDE_RACINE") {
        Ok(r) if r.starts_with(r"Software\S-essai\") => r,
        _ => RACINE.to_string(),
    }
}

fn dossier_de_constellation() -> Option<PathBuf> {
    let base = std::env::var_os("LOCALAPPDATA")?;
    Some(PathBuf::from(base).join("S").join("constellation"))
}

pub fn lancer(args: &[String]) -> i32 {
    let mut essai = false;
    let mut maintenant = false;
    let mut meme_si_ouvert = false;
    let mut positionnels: Vec<&str> = Vec::new();
    for a in args {
        match a.as_str() {
            "--dry-run" | "--essai" => essai = true,
            "--rendre-maintenant" => maintenant = true,
            "--meme-si-ouvert" => meme_si_ouvert = true,
            "-h" | "--aide" | "--help" => return aide(0),
            _ if a.starts_with("--") => return aide(2),
            _ => positionnels.push(a),
        }
    }
    if essai && maintenant {
        return aide(2);
    }
    if essai {
        return dry_run(&positionnels);
    }
    if maintenant {
        return rendre_maintenant(&positionnels, meme_si_ouvert);
    }
    if positionnels.len() < 2 || positionnels.len() > 3 {
        return aide(2);
    }
    let Ok(pid) = positionnels[0].parse::<u32>() else {
        return aide(2);
    };
    systeme::attendre_la_fin(pid);
    tout_rendre(positionnels[1], positionnels.get(2).copied());
    0
}

fn aide(code: i32) -> i32 {
    systeme::rattacher_la_console();
    if code == 0 {
        println!("{AIDE}");
    } else {
        eprintln!("{AIDE}");
    }
    code
}

fn tout_rendre(barre_memoire: &str, bandeaux_memoire: Option<&str>) {
    // D'abord les programmes : un travail non enregistre vaut plus qu'une barre.
    geles::reveiller(&Reel, &geles::fichier(barre_memoire.as_ref()));
    barre::rendre(&Reel, barre_memoire.as_ref());
    if let Some(m) = bandeaux_memoire {
        bandeaux::rendre(&mut Reel, &racine(), m.as_ref());
    }
}

fn rendre_maintenant(pos: &[&str], meme_si_ouvert: bool) -> i32 {
    systeme::rattacher_la_console();
    if pos.is_empty() || pos.len() > 2 {
        return aide(2);
    }
    if systeme::constellation_ouverte() && !meme_si_ouvert {
        eprintln!("s-garde : Constellation est ouverte, rien n'est rendu.");
        return 3;
    }
    tout_rendre(pos[0], pos.get(1).copied());
    0
}

fn dry_run(pos: &[&str]) -> i32 {
    systeme::rattacher_la_console();
    if pos.len() > 3 {
        return aide(2);
    }
    let dossier = dossier_de_constellation();
    let par_defaut = |nom: &str| dossier.as_ref().map(|d| d.join(nom));
    let barre_memoire = pos
        .get(1)
        .map(PathBuf::from)
        .or_else(|| par_defaut("barre_windows_d_origine"));
    let bandeaux_memoire = pos
        .get(2)
        .map(PathBuf::from)
        .or_else(|| par_defaut("bandeaux_windows_d_origine.json"));

    println!("s-garde --dry-run : rien n'est caché, rien n'est modifié.");
    println!(
        "Constellation : {}",
        if systeme::constellation_ouverte() {
            "ouverte (le verrou S.Constellation est pris)"
        } else {
            "fermée"
        }
    );
    match pos.first() {
        None => println!("Processus surveillé : aucun donné."),
        Some(p) => match p.parse::<u32>() {
            Ok(pid) if systeme::processus_en_cours(pid) => {
                println!("Processus surveillé {pid} : en cours — le garde attendrait sa fin.");
            }
            Ok(pid) => {
                println!("Processus surveillé {pid} : absent — le garde rendrait tout de suite.");
            }
            Err(_) => {
                eprintln!("s-garde : PID invalide : {p}");
                return 2;
            }
        },
    }
    for ligne in rapport::geles(
        &Reel,
        &geles::fichier(barre_memoire.as_deref().unwrap_or("introuvable".as_ref())),
    ) {
        println!("{ligne}");
    }
    for ligne in rapport::barre(
        &Reel,
        barre_memoire.as_deref().unwrap_or("introuvable".as_ref()),
    ) {
        println!("{ligne}");
    }
    for ligne in rapport::bandeaux(
        &Reel,
        &racine(),
        bandeaux_memoire
            .as_deref()
            .unwrap_or("introuvable".as_ref()),
    ) {
        println!("{ligne}");
    }
    0
}
