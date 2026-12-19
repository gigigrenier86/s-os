//! Reveiller les programmes que Constellation avait figes.
//!
//! `constellation/veille.py` suspend un programme dont les fenetres sont rangees,
//! et note ses processus dans `gelees.json`. Si Constellation meurt d'un coup,
//! ils restent figes : seule sa prochaine ouverture les relachait
//! (`Veille.rattraper`). Le garde le fait tout de suite.
//!
//! Le fichier n'est que lu. Constellation le remet a zero en s'ouvrant, et le
//! reecrire ici pourrait effacer ce qu'une nouvelle session vient d'y noter.
//! Reveiller deux fois ne fait rien de plus.

use std::fs;
use std::path::{Path, PathBuf};

use crate::json::{self, Valeur};

/// Le nom que lui donne `veille.py` (`FICHIER`).
pub const FICHIER: &str = "gelees.json";

/// Un processus note : son numero, et son heure de naissance (FILETIME) pour ne
/// jamais toucher un numero que Windows a redonne a un autre programme.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Gele {
    pub pid: u32,
    pub naissance: u64,
}

pub trait Processus {
    /// Ce processus est-il encore la, ne a la meme heure ?
    fn est_la(&self, g: Gele) -> bool;
    /// Le reveille s'il est encore la. `false` : parti, ou Windows a refuse.
    fn reveiller(&self, g: Gele) -> bool;
}

/// Constellation range ses fichiers d'etat dans un seul dossier : celui de la
/// memoire de la barre, que le garde recoit deja.
pub fn fichier(memoire_barre: &Path) -> PathBuf {
    memoire_barre.with_file_name(FICHIER)
}

/// `[[pid, naissance], ...]`. Un fichier absent ou illisible vaut une liste vide ;
/// une ligne qui n'a pas cette forme est passee, sans perdre les autres.
pub fn lire(fichier: &Path) -> Vec<Gele> {
    let Ok(texte) = fs::read_to_string(fichier) else {
        return Vec::new();
    };
    let Ok(Valeur::Liste(lignes)) = json::lire(&texte) else {
        return Vec::new();
    };
    lignes.iter().filter_map(un_gele).collect()
}

fn un_gele(ligne: &Valeur) -> Option<Gele> {
    let Valeur::Liste(paire) = ligne else {
        return None;
    };
    let [Valeur::Entier(pid), Valeur::Entier(naissance)] = paire.as_slice() else {
        return None;
    };
    let g = Gele {
        pid: u32::try_from(*pid).ok()?,
        naissance: u64::try_from(*naissance).ok()?,
    };
    // Zero : le processus « inactif » de Windows, ou une heure que veille.py n'a pas pu lire.
    (g.pid != 0 && g.naissance != 0).then_some(g)
}

/// Reveille tout, les aides avant le programme qui les a lancees (l'ordre de
/// `Veille.reveiller`). Rend le nombre de processus reveilles.
pub fn reveiller<P: Processus>(p: &P, fichier: &Path) -> usize {
    lire(fichier)
        .into_iter()
        .rev()
        .filter(|&g| p.reveiller(g))
        .count()
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::cell::RefCell;

    struct Faux {
        vivants: Vec<Gele>,
        appels: RefCell<Vec<u32>>,
    }

    impl Processus for Faux {
        fn est_la(&self, g: Gele) -> bool {
            self.vivants.contains(&g)
        }
        fn reveiller(&self, g: Gele) -> bool {
            self.appels.borrow_mut().push(g.pid);
            self.est_la(g)
        }
    }

    fn g(pid: u32, naissance: u64) -> Gele {
        Gele { pid, naissance }
    }

    fn avec(nom: &str, contenu: &[u8]) -> PathBuf {
        let f = std::env::temp_dir().join(format!("s-garde-geles-{}-{nom}", std::process::id()));
        fs::write(&f, contenu).unwrap();
        f
    }

    fn lu(nom: &str, contenu: &[u8]) -> Vec<Gele> {
        let f = avec(nom, contenu);
        let liste = lire(&f);
        fs::remove_file(f).unwrap();
        liste
    }

    #[test]
    fn le_fichier_est_a_cote_de_la_memoire_de_la_barre() {
        assert_eq!(
            fichier(r"C:\etat\barre_windows_d_origine".as_ref()),
            Path::new(r"C:\etat\gelees.json")
        );
    }

    #[test]
    fn lit_ce_que_veille_ecrit() {
        let texte = b"[[4242, 134105508661234567], [4300, 134105508669999999]]";
        assert_eq!(
            lu("normal", texte),
            [g(4242, 134105508661234567), g(4300, 134105508669999999)]
        );
        assert_eq!(lu("vide", b"[]"), []);
    }

    #[test]
    fn un_fichier_absent_ou_abime_ne_reveille_personne() {
        assert_eq!(lire("nulle-part/gelees.json".as_ref()), []);
        for (i, contenu) in [
            &b""[..],
            b"[[1, 2]",
            b"{\"1\": 2}",
            b"null",
            b"\xff\xfe[",
            b"[[1, 2]] x",
        ]
        .iter()
        .enumerate()
        {
            assert_eq!(lu(&format!("abime{i}"), contenu), [], "{contenu:?}");
        }
    }

    #[test]
    fn une_mauvaise_ligne_n_emporte_pas_les_autres() {
        let texte = br#"[[1], 7, [2, 3, 4], ["5", 6], [-1, 9], [4294967296, 9], [0, 9], [8, 0],
                        [8, -5], [8, 1.5], [true, 9], [10, 11]]"#;
        assert_eq!(lu("lignes", texte), [g(10, 11)]);
    }

    #[test]
    fn reveille_les_aides_d_abord_et_compte_les_reussites() {
        let f = avec("ordre", b"[[10, 1], [11, 2], [12, 3]]");
        let faux = Faux {
            // 11 a ete redonne par Windows a un autre programme : autre naissance.
            vivants: vec![g(10, 1), g(11, 99), g(12, 3)],
            appels: RefCell::default(),
        };
        assert_eq!(reveiller(&faux, &f), 2);
        assert_eq!(*faux.appels.borrow(), [12, 11, 10]);
        assert_eq!(
            fs::read(&f).unwrap(),
            b"[[10, 1], [11, 2], [12, 3]]",
            "le fichier n'est que lu"
        );
        fs::remove_file(f).unwrap();
    }
}
