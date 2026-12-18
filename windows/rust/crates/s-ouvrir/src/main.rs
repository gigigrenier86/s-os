//! Dans Linux : ouvre un lien ou un fichier avec le programme que Windows y
//! associe. Sert aussi de `wslview` et de `xdg-open`.
//!
//! `--dry-run` (ou la variable `S_OUVRIR_ESSAI`, comme le script) : dit ce qui
//! serait ouvert, sans rien ouvrir.
//!
//! Une difference voulue avec le script : un chemin relatif part du dossier ou
//! l'on se trouve. Le script changeait de dossier avant, et repondait
//! « introuvable ».

mod regles;

use std::ffi::OsString;
use std::io::{ErrorKind, Write};
use std::path::Path;
use std::process::{Command, ExitCode, Stdio};

use regles::{Systeme, traiter};

struct Linux;

impl Systeme for Linux {
    fn reel(&self, chemin: &[u8]) -> Option<Vec<u8>> {
        let mut reel = std::fs::canonicalize(en_os(chemin))
            .ok()?
            .into_os_string()
            .into_encoded_bytes();
        // Comme le `$( )` du script, puis son « [ -e ] ».
        if reel.last() == Some(&b'\n') {
            while reel.last() == Some(&b'\n') {
                reel.pop();
            }
            if !Path::new(&en_os(&reel)).exists() {
                return None;
            }
        }
        Some(reel)
    }

    fn vers_linux(&self, chemin: &[u8]) -> Option<Vec<u8>> {
        wslpath("-u", chemin)
    }

    fn vers_windows(&self, chemin: &[u8]) -> Option<Vec<u8>> {
        wslpath("-w", chemin)
    }
}

#[cfg(unix)]
fn en_os(octets: &[u8]) -> OsString {
    use std::os::unix::ffi::OsStringExt;
    OsString::from_vec(octets.to_vec())
}

/// Hors de Linux, le programme ne sert qu'aux essais.
#[cfg(not(unix))]
fn en_os(octets: &[u8]) -> OsString {
    String::from_utf8_lossy(octets).into_owned().into()
}

fn wslpath(sens: &str, chemin: &[u8]) -> Option<Vec<u8>> {
    let sortie = Command::new("wslpath")
        .arg(sens)
        .arg(en_os(chemin))
        .stderr(Stdio::null())
        .output()
        .ok()?;
    if !sortie.status.success() {
        return None;
    }
    let mut lu = sortie.stdout;
    while lu.last() == Some(&b'\n') {
        lu.pop();
    }
    Some(lu)
}

/// Le code de sortie d'`explorer.exe` ne veut rien dire (1 meme quand il a
/// reussi). Seul compte qu'il ait pu etre lance.
fn ouvrir(lien: &[u8]) -> std::io::Result<()> {
    let lancer = |programme: &str| {
        let mut commande = Command::new(programme);
        commande
            .arg(en_os(lien))
            .stdout(Stdio::null())
            .stderr(Stdio::null());
        // Un dossier de Windows : explorer.exe refuse les dossiers de Linux.
        if Path::new("/mnt/c").is_dir() {
            commande.current_dir("/mnt/c");
        }
        commande.status()
    };
    match lancer("explorer.exe") {
        Err(e) if e.kind() == ErrorKind::NotFound => lancer("/mnt/c/Windows/explorer.exe"),
        autre => autre,
    }
    .map(|_| ())
}

fn main() -> ExitCode {
    let mut arguments = std::env::args_os();
    // Sous le nom par lequel on l'appelle : s-ouvrir, wslview ou xdg-open.
    let nom = arguments
        .next()
        .and_then(|a| {
            Path::new(&a)
                .file_name()
                .map(|n| n.to_string_lossy().into_owned())
        })
        .unwrap_or_else(|| "s-ouvrir".into());
    let cibles: Vec<Vec<u8>> = arguments.map(OsString::into_encoded_bytes).collect();
    if cibles.is_empty() {
        eprintln!("usage : {nom} [--dry-run] adresse-ou-fichier");
        return ExitCode::from(2);
    }
    let essai = std::env::var_os("S_OUVRIR_ESSAI").is_some_and(|v| !v.is_empty())
        || cibles.iter().any(|a| a == b"--dry-run");

    let mut code = ExitCode::SUCCESS;
    for cible in &cibles {
        let resultat = match traiter(cible, &Linux) {
            None => continue,
            Some(Err(refus)) => Err(format!("refuse ({refus})")),
            Some(Ok(lien)) if essai => {
                let mut sortie = std::io::stdout().lock();
                [b"ouvrirait : ".as_slice(), &lien, b"\n"]
                    .iter()
                    .try_for_each(|morceau| sortie.write_all(morceau))
                    .map_err(|e| e.to_string())
            }
            Some(Ok(lien)) => ouvrir(&lien).map_err(|e| format!("explorer.exe injoignable ({e})")),
        };
        if let Err(erreur) = resultat {
            eprintln!("{nom} : {erreur}");
            code = ExitCode::FAILURE;
        }
    }
    code
}
