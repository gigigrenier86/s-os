//! Rendre la barre des taches de Windows et les icones du bureau : `rendre()` de
//! `constellation/barre_windows.py`, appel pour appel.
//!
//! Tout passe par `Win`, les quelques appels de Windows dont le garde a besoin :
//! les essais y mettent de faux appels, sans toucher a la vraie barre.

use std::fs;
use std::path::Path;

use crate::entier::{self, est_blanc};

/// Un `HWND`. Zero : aucune fenetre.
pub type Handle = isize;

pub trait Win {
    /// `FindWindowExW(parent, apres, classe, NULL)`.
    fn find_window_ex(&self, parent: Handle, apres: Handle, classe: &str) -> Handle;
    fn est_visible(&self, h: Handle) -> bool;
    fn show_window_async(&self, h: Handle, commande: i32);
    fn metrique(&self, indice: i32) -> i32;
    /// `SHAppBarMessage` ; `hwnd` est la fenetre de la barre, `lparam` l'etat.
    fn app_bar_message(&self, numero: u32, hwnd: Handle, lparam: isize) -> usize;
    fn send_message_timeout(
        &self,
        h: Handle,
        message: u32,
        wparam: usize,
        lparam: isize,
        drapeaux: u32,
        delai: u32,
    );
}

pub const ABM_GETSTATE: u32 = 4;
pub const ABM_SETSTATE: u32 = 10;
const SW_SHOWNA: i32 = 8;
const SM_SHUTTINGDOWN: i32 = 0x2000;
/// Plus de fenetres que Windows n'en a jamais de ce genre : un garde-fou contre une boucle.
const MAX_FENETRES: usize = 256;

/// Les fenetres d'une classe, dans l'ordre de Windows.
fn fenetres<W: Win>(w: &W, classe: &str) -> Vec<Handle> {
    let mut trouvees = Vec::new();
    let mut h = 0;
    while trouvees.len() < MAX_FENETRES {
        h = w.find_window_ex(0, h, classe);
        if h == 0 {
            break;
        }
        trouvees.push(h);
    }
    trouvees
}

/// La barre principale, puis celles des autres ecrans.
pub fn barres<W: Win>(w: &W) -> Vec<Handle> {
    let mut b = fenetres(w, "Shell_TrayWnd");
    b.extend(fenetres(w, "Shell_SecondaryTrayWnd"));
    b
}

pub fn visible<W: Win>(w: &W) -> bool {
    barres(w).into_iter().any(|h| w.est_visible(h))
}

/// `SHAppBarMessage` adressee a la barre principale, comme `_message()`.
pub fn message<W: Win>(w: &W, numero: u32, etat: isize) -> usize {
    let principale = w.find_window_ex(0, 0, "Shell_TrayWnd");
    w.app_bar_message(numero, principale, etat)
}

/// La fenetre qui porte les icones : sous Progman, ou sous un WorkerW.
pub fn vue_du_bureau<W: Win>(w: &W) -> Option<Handle> {
    for classe in ["Progman", "WorkerW"] {
        for h in fenetres(w, classe) {
            let vue = w.find_window_ex(h, 0, "SHELLDLL_DefView");
            if vue != 0 {
                return Some(vue);
            }
        }
    }
    None
}

pub fn icones_visibles<W: Win>(w: &W) -> bool {
    let Some(vue) = vue_du_bureau(w) else {
        return false;
    };
    let liste = w.find_window_ex(vue, 0, "SysListView32");
    liste != 0 && w.est_visible(liste)
}

/// « Afficher les icones du Bureau » du clic droit, qu'Explorer retient.
pub fn montrer_icones<W: Win>(w: &W, oui: bool) {
    if let Some(vue) = vue_du_bureau(w)
        && icones_visibles(w) != oui
    {
        w.send_message_timeout(vue, 0x111, 0x7402, 0, 2, 3000);
    }
}

/// Ce que dit un fichier de memoire : l'etat de la barre, et si les icones etaient visibles.
pub fn lire_memoire(octets: &[u8]) -> Option<(isize, bool)> {
    let texte = String::from_utf8_lossy(octets);
    let mots: Vec<&str> = texte.split(est_blanc).filter(|m| !m.is_empty()).collect();
    let etat = entier::lire(mots.first()?)?;
    let icones = mots.len() < 2 || mots[1] == "1";
    Some((etat.bas as isize, icones))
}

#[derive(Debug, PartialEq, Eq)]
pub enum Fin {
    /// Windows s'eteint : on ne touche a rien, le demarrage suivant ne doit rien montrer.
    Extinction,
    /// Pas de fichier, ou un fichier qu'on ne comprend pas : la barre n'a pas ete cachee.
    SansMemoire,
    Rendue {
        etat: isize,
        icones: bool,
    },
}

/// Remet la barre et les icones. Sans effet si on ne les a pas cachees.
pub fn rendre<W: Win>(w: &W, memoire: &Path) -> Fin {
    if w.metrique(SM_SHUTTINGDOWN) != 0 {
        return Fin::Extinction;
    }
    let Some((etat, icones)) = fs::read(memoire).ok().and_then(|o| lire_memoire(&o)) else {
        return Fin::SansMemoire;
    };
    for h in barres(w) {
        w.show_window_async(h, SW_SHOWNA);
    }
    message(w, ABM_SETSTATE, etat);
    montrer_icones(w, icones);
    let _ = fs::remove_file(memoire);
    Fin::Rendue { etat, icones }
}

#[cfg(test)]
pub mod faux {
    //! Un faux Windows : des fenetres, et la liste de ce qu'on lui a demande de changer.

    use super::*;
    use std::cell::RefCell;
    use std::collections::{HashMap, HashSet};

    #[derive(Default)]
    pub struct Faux {
        pub extinction: bool,
        pub hauts: HashMap<String, Vec<Handle>>,
        /// (parent, classe) -> enfant
        pub enfants: HashMap<(Handle, String), Handle>,
        pub visibles: HashSet<Handle>,
        pub etat_barre: usize,
        pub trace: RefCell<Vec<String>>,
    }

    impl Win for Faux {
        fn find_window_ex(&self, parent: Handle, apres: Handle, classe: &str) -> Handle {
            if parent != 0 {
                return if apres == 0 {
                    self.enfants
                        .get(&(parent, classe.to_string()))
                        .copied()
                        .unwrap_or(0)
                } else {
                    0
                };
            }
            let Some(liste) = self.hauts.get(classe) else {
                return 0;
            };
            if apres == 0 {
                return liste.first().copied().unwrap_or(0);
            }
            match liste.iter().position(|&h| h == apres) {
                Some(i) => liste.get(i + 1).copied().unwrap_or(0),
                None => 0,
            }
        }

        fn est_visible(&self, h: Handle) -> bool {
            self.visibles.contains(&h)
        }

        fn show_window_async(&self, h: Handle, commande: i32) {
            self.trace.borrow_mut().push(format!("show {h} {commande}"));
        }

        fn metrique(&self, _indice: i32) -> i32 {
            i32::from(self.extinction)
        }

        fn app_bar_message(&self, numero: u32, hwnd: Handle, lparam: isize) -> usize {
            if numero == ABM_GETSTATE {
                return self.etat_barre;
            }
            self.trace
                .borrow_mut()
                .push(format!("abm {numero} {hwnd} {lparam}"));
            0
        }

        fn send_message_timeout(
            &self,
            h: Handle,
            message: u32,
            wparam: usize,
            lparam: isize,
            drapeaux: u32,
            delai: u32,
        ) {
            self.trace.borrow_mut().push(format!(
                "send {h} {message} {wparam} {lparam} {drapeaux} {delai}"
            ));
        }
    }

    impl Faux {
        pub fn avec_barres(principales: &[Handle], secondaires: &[Handle]) -> Faux {
            let mut f = Faux::default();
            f.hauts.insert("Shell_TrayWnd".into(), principales.to_vec());
            f.hauts
                .insert("Shell_SecondaryTrayWnd".into(), secondaires.to_vec());
            f
        }

        /// Un bureau avec ses icones : Progman 31 > vue 51 > liste 61.
        pub fn avec_bureau(mut self, icones_visibles: bool) -> Faux {
            self.hauts.insert("Progman".into(), vec![31]);
            self.enfants.insert((31, "SHELLDLL_DefView".into()), 51);
            self.enfants.insert((51, "SysListView32".into()), 61);
            if icones_visibles {
                self.visibles.insert(61);
            }
            self
        }

        pub fn trace(&self) -> Vec<String> {
            self.trace.borrow().clone()
        }
    }
}

#[cfg(test)]
mod tests {
    use super::faux::Faux;
    use super::*;
    use std::path::PathBuf;

    fn fichier(nom: &str, contenu: Option<&str>) -> PathBuf {
        let dossier = std::env::temp_dir().join(format!("s-garde-barre-{}", std::process::id()));
        fs::create_dir_all(&dossier).unwrap();
        let p = dossier.join(nom);
        let _ = fs::remove_file(&p);
        if let Some(c) = contenu {
            fs::write(&p, c).unwrap();
        }
        p
    }

    #[test]
    fn la_memoire() {
        assert_eq!(lire_memoire(b"0 1"), Some((0, true)));
        assert_eq!(lire_memoire(b"1 0"), Some((1, false)));
        assert_eq!(lire_memoire(b"2"), Some((2, true)));
        assert_eq!(lire_memoire(b"  1\n 1 \n"), Some((1, true)));
        assert_eq!(lire_memoire(b"1 x"), Some((1, false)));
        assert_eq!(lire_memoire(b"1 0 reste"), Some((1, false)));
        assert_eq!(lire_memoire(b"-1 1"), Some((-1, true)));
        assert_eq!(lire_memoire(b""), None);
        assert_eq!(lire_memoire(b"abc"), None);
        assert_eq!(lire_memoire(b"\xff 1"), None);
    }

    #[test]
    fn rend_la_barre_et_les_icones() {
        let w = Faux::avec_barres(&[11], &[21, 22]).avec_bureau(false);
        let m = fichier("rend", Some("1 1"));
        assert_eq!(
            rendre(&w, &m),
            Fin::Rendue {
                etat: 1,
                icones: true
            }
        );
        assert_eq!(
            w.trace(),
            [
                "show 11 8",
                "show 21 8",
                "show 22 8",
                "abm 10 11 1",
                "send 51 273 29698 0 2 3000"
            ]
        );
        assert!(!m.exists());
    }

    #[test]
    fn les_icones_deja_comme_avant_ne_bougent_pas() {
        let w = Faux::avec_barres(&[11], &[]).avec_bureau(true);
        let m = fichier("icones", Some("0 1"));
        rendre(&w, &m);
        assert_eq!(w.trace(), ["show 11 8", "abm 10 11 0"]);
    }

    #[test]
    fn sans_memoire_rien_ne_bouge() {
        let w = Faux::avec_barres(&[11], &[]).avec_bureau(true);
        assert_eq!(rendre(&w, &fichier("absente", None)), Fin::SansMemoire);
        let m = fichier("illisible", Some("abc"));
        assert_eq!(rendre(&w, &m), Fin::SansMemoire);
        assert!(m.exists(), "un fichier qu'on ne comprend pas reste");
        assert!(w.trace().is_empty());
    }

    #[test]
    fn pendant_une_extinction_rien_ne_bouge() {
        let mut w = Faux::avec_barres(&[11], &[]);
        w.extinction = true;
        let m = fichier("extinction", Some("0 1"));
        assert_eq!(rendre(&w, &m), Fin::Extinction);
        assert!(w.trace().is_empty());
        assert!(m.exists(), "le demarrage suivant doit encore savoir");
    }

    #[test]
    fn les_icones_sous_un_workerw() {
        let mut w = Faux::avec_barres(&[11], &[]);
        w.hauts.insert("Progman".into(), vec![31]); // sans icones
        w.hauts.insert("WorkerW".into(), vec![41, 42]);
        w.enfants.insert((42, "SHELLDLL_DefView".into()), 52);
        assert_eq!(vue_du_bureau(&w), Some(52));
        assert!(!icones_visibles(&w));
        w.enfants.insert((52, "SysListView32".into()), 62);
        w.visibles.insert(62);
        assert!(icones_visibles(&w));
    }

    fn entiers(v: &crate::json::Valeur) -> Vec<Handle> {
        let crate::json::Valeur::Liste(l) = v else {
            panic!("une liste attendue");
        };
        l.iter()
            .map(|e| match e {
                crate::json::Valeur::Entier(n) => *n as Handle,
                _ => panic!("un entier attendu"),
            })
            .collect()
    }

    /// Les scenarios fabriques par `cas_barre.py` : l'ancien script y joue contre
    /// un faux Windows, et ecrit les appels qu'il a faits. On attend les memes.
    #[test]
    #[ignore = "demande S_GARDE_CAS_BARRE : le fichier de cas de cas_barre.py"]
    fn comme_python() {
        use crate::json::{Valeur, lire};
        let chemin = std::env::var("S_GARDE_CAS_BARRE").expect("S_GARDE_CAS_BARRE");
        let texte = fs::read_to_string(chemin).unwrap();
        let mut n = 0;
        for (i, ligne) in texte.lines().enumerate() {
            let (scenario, attendu) = ligne.split_once('\t').unwrap();
            let Valeur::Objet(sc) = lire(scenario).unwrap() else {
                panic!("un objet attendu");
            };
            let champ = |nom: &str| &sc.iter().find(|(k, _)| k == nom).unwrap().1;
            let mut w = Faux {
                extinction: matches!(champ("ext"), Valeur::Entier(1)),
                ..Faux::default()
            };
            let Valeur::Objet(hauts) = champ("hauts") else {
                panic!()
            };
            for (classe, l) in hauts {
                w.hauts.insert(classe.clone(), entiers(l));
            }
            let Valeur::Liste(enfants) = champ("enfants") else {
                panic!()
            };
            for e in enfants {
                let Valeur::Liste(t) = e else { panic!() };
                let (Valeur::Entier(p), Valeur::Texte(c), Valeur::Entier(f)) =
                    (&t[0], &t[1], &t[2])
                else {
                    panic!()
                };
                w.enfants.insert((*p as Handle, c.clone()), *f as Handle);
            }
            w.visibles = entiers(champ("visibles")).into_iter().collect();
            let memoire = match champ("memoire") {
                Valeur::Texte(t) => Some(t.as_str()),
                _ => None,
            };
            let m = fichier("comme-python", None);
            if let Some(t) = memoire {
                fs::write(&m, t).unwrap();
            }
            rendre(&w, &m);
            let mut trace = w.trace();
            trace.push(format!(
                "memoire={}",
                if m.exists() { "existe" } else { "absente" }
            ));
            assert_eq!(trace.join("|"), attendu, "cas {i} : {scenario}");
            n += 1;
        }
        println!("{n} cas identiques");
    }

    #[test]
    fn visible_dit_si_une_barre_se_montre() {
        let mut w = Faux::avec_barres(&[11], &[21]);
        assert!(!visible(&w));
        w.visibles.insert(21);
        assert!(visible(&w));
    }
}
