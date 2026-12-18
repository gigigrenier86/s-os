//! Remettre les bandeaux de notification de Windows : `rendre()` de
//! `constellation/bandeaux_windows.py`.
//!
//! Pour chaque programme, la memoire garde la valeur d'origine de `ShowBanner`
//! (ou « absente ») et les cles de registre que S a du creer pour la poser.

use std::fs;
use std::path::{Path, PathBuf};

use crate::entier;
use crate::json::{self, Valeur};

pub const RACINE: &str = r"Software\Microsoft\Windows\CurrentVersion\Notifications\Settings";
pub const VALEUR: &str = "ShowBanner";

/// Le registre, sous HKEY_CURRENT_USER : ce que `rendre()` y fait.
pub trait Registre {
    fn creer_cle(&mut self, chemin: &str) -> bool;
    /// Cree le chemin au besoin. `false` : Windows a refuse.
    fn poser_dword(&mut self, chemin: &str, nom: &str, valeur: u32) -> bool;
    /// Sans erreur : une valeur ou une cle absente n'est pas un echec.
    fn supprimer_valeur(&mut self, chemin: &str, nom: &str);
    /// (sous-cles, valeurs) ; `None` si la cle n'existe pas.
    fn compter(&self, chemin: &str) -> Option<(u32, u32)>;
    fn supprimer_cle(&mut self, chemin: &str);
    fn lire_dword(&self, chemin: &str, nom: &str) -> Option<u32>;
}

/// Une cle de la memoire : `{"v": valeur d'origine ou null, "c": cles creees}`.
#[derive(Debug, Clone, PartialEq)]
pub struct Entree {
    pub v: Valeur,
    pub c: Vec<Valeur>,
}

/// Python aurait leve une exception que le garde ne rattrape pas : on s'arrete la,
/// sans rien changer de plus, memoire comprise.
#[derive(Debug, PartialEq, Eq)]
pub struct Abandon;

/// Un nom de programme que le garde a pu noter : refuse le reste, qui irait
/// creer n'importe quelle cle (la memoire est un fichier ordinaire).
pub fn valide(ident: &str) -> bool {
    !ident.is_empty()
        && ident.chars().count() < 240
        && !ident.chars().any(|c| "\0*?\"<>|".contains(c))
        && !ident.starts_with('\\')
        && !ident.ends_with('\\')
}

fn est_faux(v: &Valeur) -> bool {
    match v {
        Valeur::Nul => true,
        Valeur::Bool(b) => !b,
        Valeur::Entier(n) => *n == 0,
        Valeur::Reel(x) => *x == 0.0,
        Valeur::Texte(t) => t.is_empty(),
        Valeur::Liste(l) => l.is_empty(),
        Valeur::Objet(o) => o.is_empty(),
    }
}

/// `_entree()` : une entree d'ancien format est une valeur seule.
fn entree(brute: Valeur) -> Result<Entree, Abandon> {
    let Valeur::Objet(paires) = brute else {
        return Ok(Entree {
            v: brute,
            c: Vec::new(),
        });
    };
    let prendre = |nom: &str| {
        paires
            .iter()
            .find(|(k, _)| k == nom)
            .map(|(_, v)| v.clone())
    };
    let v = prendre("v").unwrap_or(Valeur::Nul);
    // `list(brute.get("c") or [])`
    let c = match prendre("c") {
        None => Vec::new(),
        Some(c) if est_faux(&c) => Vec::new(),
        Some(Valeur::Liste(l)) => l,
        Some(Valeur::Texte(t)) => t.chars().map(|c| Valeur::Texte(c.to_string())).collect(),
        Some(Valeur::Objet(o)) => o.into_iter().map(|(k, _)| Valeur::Texte(k)).collect(),
        Some(_) => return Err(Abandon),
    };
    Ok(Entree { v, c })
}

/// `_lire_etat()` : un fichier absent, illisible ou qui n'est pas un objet
/// vaut une memoire vide.
pub fn lire_etat(memoire: &Path) -> Result<Vec<(String, Entree)>, Abandon> {
    let Ok(octets) = fs::read(memoire) else {
        return Ok(Vec::new());
    };
    let Ok(texte) = String::from_utf8(octets) else {
        return Ok(Vec::new());
    };
    match json::lire(&texte) {
        Ok(Valeur::Objet(paires)) => paires
            .into_iter()
            .map(|(k, v)| entree(v).map(|e| (k, e)))
            .collect(),
        Ok(_) | Err(json::Erreur::Invalide) => Ok(Vec::new()),
        Err(json::Erreur::TropProfond) => Err(Abandon),
    }
}

fn ecrire_etat(memoire: &Path, etat: &[(String, Entree)]) -> std::io::Result<()> {
    let objet = Valeur::Objet(
        etat.iter()
            .map(|(k, e)| {
                (
                    k.clone(),
                    Valeur::Objet(vec![
                        ("v".into(), e.v.clone()),
                        ("c".into(), Valeur::Liste(e.c.clone())),
                    ]),
                )
            })
            .collect(),
    );
    let mut neuf = memoire.as_os_str().to_owned();
    neuf.push(".neuf");
    let neuf = PathBuf::from(neuf);
    fs::write(&neuf, json::ecrire(&objet))?;
    fs::rename(&neuf, memoire)
}

enum Echec {
    /// `OSError` : on garde l'entree pour reessayer.
    Registre,
    Abandon,
}

/// `int(valeur)` pour un `REG_DWORD`, comme `winreg.SetValueEx`.
fn en_dword(v: &Valeur) -> Result<u32, Abandon> {
    let n: i128 = match v {
        Valeur::Bool(b) => i128::from(*b),
        Valeur::Entier(n) => *n,
        Valeur::Reel(x) if x.is_finite() => x.trunc() as i128,
        Valeur::Texte(t) => entier::lire(t).ok_or(Abandon)?.borne,
        _ => return Err(Abandon),
    };
    u32::try_from(n).map_err(|_| Abandon)
}

fn poser<R: Registre>(reg: &mut R, racine: &str, ident: &str, v: &Valeur) -> Result<(), Echec> {
    let chemin = format!("{racine}\\{ident}");
    if *v == Valeur::Nul {
        reg.supprimer_valeur(&chemin, VALEUR);
        return Ok(());
    }
    // Python cree la cle avant de lire la valeur : une valeur impossible la laisse vide.
    if !reg.creer_cle(&chemin) {
        return Err(Echec::Registre);
    }
    let n = en_dword(v).map_err(|_| Echec::Abandon)?;
    if reg.poser_dword(&chemin, VALEUR, n) {
        Ok(())
    } else {
        Err(Echec::Registre)
    }
}

/// Efface la cle seulement si plus rien n'y vit : Windows a pu y ecrire.
fn effacer_si_vide<R: Registre>(reg: &mut R, racine: &str, relatif: &str) {
    let chemin = format!("{racine}\\{relatif}");
    if reg.compter(&chemin) == Some((0, 0)) {
        reg.supprimer_cle(&chemin);
    }
}

#[derive(Debug, PartialEq, Eq)]
pub enum Fin {
    SansMemoire,
    /// Tout est remis, la memoire est effacee.
    Rendus,
    /// Certains registres ont refuse : leur memoire reste, pour la prochaine fois.
    Reste(usize),
    Abandon,
}

/// Remet chaque reglage comme il etait. Sans effet si on n'a rien cache.
pub fn rendre<R: Registre>(reg: &mut R, racine: &str, memoire: &Path) -> Fin {
    if !memoire.exists() {
        return Fin::SansMemoire;
    }
    let Ok(etat) = lire_etat(memoire) else {
        return Fin::Abandon;
    };
    let mut reste: Vec<(String, Entree)> = Vec::new();
    for (ident, e) in etat {
        if !valide(&ident) {
            continue;
        }
        match poser(reg, racine, &ident, &e.v) {
            Ok(()) => {}
            Err(Echec::Registre) => {
                reste.push((ident, e));
                continue;
            }
            Err(Echec::Abandon) => return Fin::Abandon,
        }
        // La plus basse d'abord.
        for relatif in e.c.iter().rev() {
            match relatif {
                Valeur::Texte(t) if valide(t) => effacer_si_vide(reg, racine, t),
                Valeur::Texte(_) => {}
                _ => return Fin::Abandon,
            }
        }
    }
    if !reste.is_empty() {
        let n = reste.len();
        return match ecrire_etat(memoire, &reste) {
            Ok(()) => Fin::Reste(n),
            Err(_) => Fin::Abandon,
        };
    }
    let _ = fs::remove_file(memoire);
    Fin::Rendus
}

#[cfg(test)]
pub mod faux {
    use super::*;
    use std::collections::BTreeMap;

    /// Un faux registre : chemin -> valeurs. Une cle existe des qu'une sous-cle ou une valeur la porte.
    #[derive(Default)]
    pub struct FauxRegistre {
        pub cles: BTreeMap<String, BTreeMap<String, u32>>,
        pub refuser: Vec<String>,
    }

    impl FauxRegistre {
        pub fn avec(chemin: &str, valeurs: &[(&str, u32)]) -> FauxRegistre {
            let mut f = FauxRegistre::default();
            f.creer_cle(chemin);
            for (n, v) in valeurs {
                f.cles.get_mut(chemin).unwrap().insert(n.to_string(), *v);
            }
            f
        }

        pub fn existe(&self, chemin: &str) -> bool {
            self.cles.contains_key(chemin)
        }
    }

    impl Registre for FauxRegistre {
        fn creer_cle(&mut self, chemin: &str) -> bool {
            let mut courant = String::new();
            for morceau in chemin.split('\\') {
                if !courant.is_empty() {
                    courant.push('\\');
                }
                courant.push_str(morceau);
                self.cles.entry(courant.clone()).or_default();
            }
            true
        }

        fn poser_dword(&mut self, chemin: &str, nom: &str, valeur: u32) -> bool {
            if self.refuser.iter().any(|r| chemin.ends_with(r.as_str())) {
                return false;
            }
            self.creer_cle(chemin);
            self.cles
                .get_mut(chemin)
                .unwrap()
                .insert(nom.to_string(), valeur);
            true
        }

        fn supprimer_valeur(&mut self, chemin: &str, nom: &str) {
            if let Some(c) = self.cles.get_mut(chemin) {
                c.remove(nom);
            }
        }

        fn compter(&self, chemin: &str) -> Option<(u32, u32)> {
            let c = self.cles.get(chemin)?;
            let prefixe = format!("{chemin}\\");
            let sous = self
                .cles
                .keys()
                .filter(|k| {
                    k.strip_prefix(&prefixe)
                        .is_some_and(|reste| !reste.contains('\\'))
                })
                .count();
            Some((sous as u32, c.len() as u32))
        }

        fn supprimer_cle(&mut self, chemin: &str) {
            // Comme RegDeleteKey : refuse si des sous-cles restent.
            if self.compter(chemin).is_some_and(|(sous, _)| sous == 0) {
                self.cles.remove(chemin);
            }
        }

        fn lire_dword(&self, chemin: &str, nom: &str) -> Option<u32> {
            self.cles.get(chemin)?.get(nom).copied()
        }
    }
}

#[cfg(test)]
mod tests {
    use super::faux::FauxRegistre;
    use super::*;

    const R: &str = r"Soft\Settings";

    fn memoire(nom: &str, contenu: &str) -> PathBuf {
        let dossier = std::env::temp_dir().join(format!("s-garde-bandeaux-{}", std::process::id()));
        fs::create_dir_all(&dossier).unwrap();
        let p = dossier.join(nom);
        fs::write(&p, contenu).unwrap();
        p
    }

    fn cle(ident: &str) -> String {
        format!("{R}\\{ident}")
    }

    #[test]
    fn remet_la_valeur_d_origine() {
        let mut reg = FauxRegistre::avec(&cle("App"), &[(VALEUR, 0)]);
        let m = memoire("origine", r#"{"App": {"v": 1, "c": []}}"#);
        assert_eq!(rendre(&mut reg, R, &m), Fin::Rendus);
        assert_eq!(reg.lire_dword(&cle("App"), VALEUR), Some(1));
        assert!(!m.exists());
    }

    #[test]
    fn une_valeur_absente_au_depart_est_supprimee() {
        let mut reg = FauxRegistre::avec(&cle("App"), &[(VALEUR, 0), ("Autre", 7)]);
        let m = memoire("absente", r#"{"App": {"v": null, "c": []}}"#);
        assert_eq!(rendre(&mut reg, R, &m), Fin::Rendus);
        assert_eq!(reg.lire_dword(&cle("App"), VALEUR), None);
        assert_eq!(reg.lire_dword(&cle("App"), "Autre"), Some(7));
    }

    #[test]
    fn les_cles_creees_par_s_s_effacent_de_la_plus_basse_a_la_plus_haute() {
        let mut reg = FauxRegistre::avec(&cle(r"Famille\Appli"), &[(VALEUR, 0)]);
        let m = memoire(
            "cles",
            r#"{"Famille\\Appli": {"v": null, "c": ["Famille", "Famille\\Appli"]}}"#,
        );
        assert_eq!(rendre(&mut reg, R, &m), Fin::Rendus);
        assert!(!reg.existe(&cle(r"Famille\Appli")));
        assert!(!reg.existe(&cle("Famille")));
        assert!(reg.existe(R), "la racine reste");
    }

    #[test]
    fn une_cle_ou_windows_a_ecrit_reste() {
        let mut reg = FauxRegistre::avec(&cle("App"), &[(VALEUR, 0), ("LastNotification", 5)]);
        let m = memoire("reste", r#"{"App": {"v": null, "c": ["App"]}}"#);
        assert_eq!(rendre(&mut reg, R, &m), Fin::Rendus);
        assert!(reg.existe(&cle("App")));
        assert_eq!(reg.lire_dword(&cle("App"), "LastNotification"), Some(5));
    }

    #[test]
    fn l_ancien_format_est_une_valeur_seule() {
        let mut reg = FauxRegistre::avec(&cle("A"), &[(VALEUR, 0)]);
        reg.creer_cle(&cle("B"));
        reg.poser_dword(&cle("B"), VALEUR, 0);
        let m = memoire("ancien", r#"{"A": 1, "B": null}"#);
        assert_eq!(rendre(&mut reg, R, &m), Fin::Rendus);
        assert_eq!(reg.lire_dword(&cle("A"), VALEUR), Some(1));
        assert_eq!(reg.lire_dword(&cle("B"), VALEUR), None);
    }

    #[test]
    fn un_refus_du_registre_garde_l_entree_pour_la_prochaine_fois() {
        let mut reg = FauxRegistre::avec(&cle("A"), &[(VALEUR, 0)]);
        reg.creer_cle(&cle("B"));
        reg.poser_dword(&cle("B"), VALEUR, 0);
        reg.refuser.push("A".into());
        let m = memoire(
            "refus",
            r#"{"A": {"v": 1, "c": ["A"]}, "B": {"v": 1, "c": []}}"#,
        );
        assert_eq!(rendre(&mut reg, R, &m), Fin::Reste(1));
        assert_eq!(reg.lire_dword(&cle("B"), VALEUR), Some(1));
        assert_eq!(
            fs::read_to_string(&m).unwrap(),
            r#"{"A": {"v": 1, "c": ["A"]}}"#
        );
        assert!(!m.with_file_name("refus.neuf").exists());
    }

    #[test]
    fn sans_memoire_rien() {
        let mut reg = FauxRegistre::default();
        let p = std::env::temp_dir().join("s-garde-absent-xyz");
        assert_eq!(rendre(&mut reg, R, &p), Fin::SansMemoire);
    }

    #[test]
    fn un_fichier_illisible_vaut_une_memoire_vide_et_s_efface() {
        let mut reg = FauxRegistre::avec(&cle("A"), &[(VALEUR, 0)]);
        for (nom, texte) in [("a", "pas du json"), ("b", "[1, 2]"), ("c", "")] {
            let m = memoire(nom, texte);
            assert_eq!(rendre(&mut reg, R, &m), Fin::Rendus, "{nom}");
            assert!(!m.exists(), "{nom}");
        }
        assert_eq!(reg.lire_dword(&cle("A"), VALEUR), Some(0));
    }

    #[test]
    fn des_valeurs_impossibles_arretent_tout_comme_python() {
        for (nom, texte) in [
            ("neg", r#"{"A": {"v": -1}}"#),
            ("grand", r#"{"A": {"v": 4294967296}}"#),
            ("texte", r#"{"A": {"v": "x"}}"#),
            ("liste", r#"{"A": {"v": [1]}}"#),
            ("c_nombre", r#"{"A": {"v": 1, "c": 5}}"#),
            ("c_pas_texte", r#"{"A": {"v": 1, "c": [5]}}"#),
        ] {
            let mut reg = FauxRegistre::avec(&cle("A"), &[(VALEUR, 0)]);
            let m = memoire(nom, texte);
            assert_eq!(rendre(&mut reg, R, &m), Fin::Abandon, "{nom}");
            assert!(m.exists(), "{nom} : la memoire reste");
        }
    }

    #[test]
    fn une_valeur_impossible_laisse_la_cle_vide_comme_python() {
        let mut reg = FauxRegistre::default();
        let m = memoire("cle-vide", r#"{"Neuf": {"v": -1}}"#);
        assert_eq!(rendre(&mut reg, R, &m), Fin::Abandon);
        assert_eq!(reg.compter(&cle("Neuf")), Some((0, 0)));
    }

    #[test]
    fn des_formes_que_python_accepte() {
        let mut reg = FauxRegistre::avec(&cle("A"), &[(VALEUR, 0)]);
        let m = memoire("formes", r#"{"A": {"v": "3", "c": "xy"}}"#);
        assert_eq!(rendre(&mut reg, R, &m), Fin::Rendus);
        assert_eq!(reg.lire_dword(&cle("A"), VALEUR), Some(3));
        let m = memoire("formes2", r#"{"A": {"v": true}}"#);
        rendre(&mut reg, R, &m);
        assert_eq!(reg.lire_dword(&cle("A"), VALEUR), Some(1));
        let m = memoire("formes3", r#"{"A": {"v": 2.9}}"#);
        rendre(&mut reg, R, &m);
        assert_eq!(reg.lire_dword(&cle("A"), VALEUR), Some(2));
    }

    #[test]
    fn un_nom_refuse_ne_cree_aucune_cle() {
        let mut reg = FauxRegistre::default();
        let m = memoire(
            "refuse",
            r#"{"": {"v": 1}, "\\x": {"v": 1}, "x\\": {"v": 1}, "a*b": {"v": 1}}"#,
        );
        assert_eq!(rendre(&mut reg, R, &m), Fin::Rendus);
        assert!(reg.cles.is_empty());
    }

    #[test]
    fn le_nom_valide() {
        assert!(valide("Microsoft.WindowsStore_8wekyb3d8bbwe!App"));
        assert!(valide(r"A\B"));
        assert!(!valide(""));
        assert!(!valide(&"x".repeat(240)));
        assert!(valide(&"x".repeat(239)));
    }
}
