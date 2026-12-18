//! La boite aux lettres de la bulle : les memes fichiers que messages_s.py.
//!
//! Un message est un petit fichier JSON, ecrit sous un nom provisoire puis
//! renomme : le lecteur ne voit jamais un fichier a moitie ecrit. Aucun port
//! reseau n'est ouvert.

use std::fs;
use std::io::{self, Write};
use std::path::{Path, PathBuf};
use std::time::{SystemTime, UNIX_EPOCH};

use s_proto::Message;

/// Le dossier que Constellation regarde, ou `None` hors de Windows.
pub fn dossier() -> Option<PathBuf> {
    let base = std::env::var_os("LOCALAPPDATA").filter(|v| !v.is_empty())?;
    Some(
        PathBuf::from(base)
            .join("S")
            .join("constellation")
            .join("notifications-recues"),
    )
}

/// Ecrit le message dans `place` et rend le chemin du fichier. Un message vide
/// est refuse.
pub fn deposer_dans(place: &Path, message: &Message) -> io::Result<PathBuf> {
    if message.est_vide() {
        return Err(io::Error::new(
            io::ErrorKind::InvalidInput,
            "message sans titre ni corps : la bulle ne le montrerait pas",
        ));
    }
    ecrire_dans(place, message, std::process::id())
}

/// Ecrit le message sous le nom `<heure>-<numero>.json`, vide ou non : le
/// lecteur efface les vides sans les montrer.
pub fn ecrire_dans(place: &Path, message: &Message, numero: u32) -> io::Result<PathBuf> {
    fs::create_dir_all(place)?;
    let age = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map_err(io::Error::other)?;
    let nom = format!("{}-{numero}.json", age.as_nanos());
    let definitif = place.join(&nom);
    let provisoire = place.join(format!("{nom}.tmp"));

    let ecrit = fs::File::create_new(&provisoire)
        .and_then(|mut f| f.write_all(message.json(age.as_secs_f64()).as_bytes()))
        .and_then(|()| fs::rename(&provisoire, &definitif));
    if let Err(erreur) = ecrit {
        // Le lecteur efface les restes au bout de deux minutes ; autant le faire ici.
        let _ = fs::remove_file(&provisoire);
        return Err(erreur);
    }
    Ok(definitif)
}

#[cfg(test)]
mod essais {
    use super::*;

    /// Un dossier jetable, propre a un essai.
    fn place(nom: &str) -> PathBuf {
        let p = std::env::temp_dir().join(format!("s-boite-essai-{}-{nom}", std::process::id()));
        let _ = fs::remove_dir_all(&p);
        p
    }

    #[test]
    fn ecrit_un_fichier_complet_sans_reste() {
        let p = place("complet");
        let fichier = deposer_dans(&p, &Message::nouveau("Essai", "Bonjour", "")).unwrap();
        let contenu = fs::read_to_string(&fichier).unwrap();
        assert!(contenu.contains("\"titre\": \"Bonjour\""));
        assert_eq!(fs::read_dir(&p).unwrap().count(), 1);
        assert_eq!(fichier.extension().unwrap(), "json");
        fs::remove_dir_all(&p).unwrap();
    }

    #[test]
    fn refuse_un_message_vide_sans_rien_creer() {
        let p = place("vide");
        let erreur = deposer_dans(&p, &Message::nouveau("Essai", "  ", "\u{1}")).unwrap_err();
        assert_eq!(erreur.kind(), io::ErrorKind::InvalidInput);
        assert!(!p.exists());
    }
}
