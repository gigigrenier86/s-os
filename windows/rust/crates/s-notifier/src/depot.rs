//! Le dossier de Constellation vu depuis Ubuntu, et l'ecriture d'un message.

use std::fs;
use std::io::{self, Read};
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::thread;
use std::time::{Duration, Instant, SystemTime};

use s_proto::Message;

/// Les fichiers plus vieux sont des restes (Constellation arretee).
const RESTE: Duration = Duration::from_secs(120);

#[derive(Default)]
pub struct Depot {
    /// Impose par les essais : on ne demande alors rien a Windows.
    impose: Option<PathBuf>,
    trouve: Option<PathBuf>,
}

impl Depot {
    pub fn nouveau() -> Self {
        Self {
            impose: std::env::var_os("S_NOTIFIER_DOSSIER")
                .filter(|v| !v.is_empty())
                .map(PathBuf::from),
            trouve: None,
        }
    }

    /// Ecrit le message. Sans Constellation, il est perdu, comme avec le script.
    pub fn deposer(&mut self, message: &Message) -> io::Result<()> {
        let Some(dossier) = self.dossier()? else {
            return Ok(());
        };
        s_boite::ecrire_dans(&dossier, message, message.id)?;
        balayer(&dossier);
        Ok(())
    }

    /// Le dossier ou les messages iront, ou `None` sans Constellation.
    pub fn dossier(&mut self) -> io::Result<Option<PathBuf>> {
        if let Some(dossier) = &self.impose {
            return Ok(Some(dossier.clone()));
        }
        if self.trouve.as_deref().is_none_or(|d| !d.is_dir()) {
            self.trouve = chez_windows()?;
        }
        Ok(self.trouve.clone())
    }
}

fn chez_windows() -> io::Result<Option<PathBuf>> {
    // Chemin absolu : sous systemd, le PATH n'a pas les dossiers de Windows. Et
    // cmd.exe refuse de partir d'un dossier de Linux.
    let mut cmd = Command::new("/mnt/c/Windows/System32/cmd.exe");
    cmd.args(["/c", "chcp 65001 >nul & echo %LOCALAPPDATA%"])
        .current_dir("/mnt/c");
    let lu = match sortie(cmd, Duration::from_secs(15)) {
        Ok(lu) => lu,
        Err(erreur) => return Ok(injoignable(&erreur)),
    };
    if lu.is_empty() || lu.contains('%') {
        eprintln!("s-notifier : %LOCALAPPDATA% illisible");
        return Ok(None);
    }
    let mut wslpath = Command::new("/usr/bin/wslpath");
    wslpath.arg("-u").arg(&lu);
    let base = match sortie(wslpath, Duration::from_secs(5)) {
        Ok(base) => base,
        Err(erreur) => return Ok(injoignable(&erreur)),
    };
    let constellation = Path::new(&base).join("S").join("constellation");
    if base.is_empty() || !constellation.is_dir() {
        eprintln!(
            "s-notifier : Constellation n'est pas installee ({})",
            constellation.display()
        );
        return Ok(None);
    }
    let dossier = constellation.join("notifications-recues");
    fs::create_dir_all(&dossier)?;
    Ok(Some(dossier))
}

fn injoignable(erreur: &io::Error) -> Option<PathBuf> {
    eprintln!("s-notifier : le dossier de Windows n'est pas joignable ({erreur})");
    None
}

/// Ce qu'ecrit la commande, sans blancs aux bords ; elle est tuee apres `delai`.
fn sortie(mut commande: Command, delai: Duration) -> io::Result<String> {
    let mut enfant = commande
        .stdin(Stdio::null())
        .stdout(Stdio::piped())
        .stderr(Stdio::null())
        .spawn()?;
    let Some(mut tuyau) = enfant.stdout.take() else {
        return Err(io::Error::other("pas de sortie"));
    };
    let lecture = thread::spawn(move || {
        let mut lu = Vec::new();
        tuyau.read_to_end(&mut lu).map(|_| lu)
    });
    let debut = Instant::now();
    while enfant.try_wait()?.is_none() {
        if debut.elapsed() > delai {
            enfant.kill()?;
            enfant.wait()?;
            return Err(io::ErrorKind::TimedOut.into());
        }
        thread::sleep(Duration::from_millis(20));
    }
    let lu = lecture
        .join()
        .map_err(|_| io::Error::other("lecture interrompue"))??;
    Ok(String::from_utf8_lossy(&lu).trim().to_owned())
}

/// Les restes ne s'accumulent pas. Une erreur ici ne compte pas.
fn balayer(dossier: &Path) {
    let Some(limite) = SystemTime::now().checked_sub(RESTE) else {
        return;
    };
    let Ok(entrees) = fs::read_dir(dossier) else {
        return;
    };
    for entree in entrees.flatten() {
        if entree
            .metadata()
            .and_then(|m| m.modified())
            .is_ok_and(|quand| quand < limite)
        {
            let _ = fs::remove_file(entree.path());
        }
    }
}
