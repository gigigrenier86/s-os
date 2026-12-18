//! Ce que fait `main()` de `liberer_memoire.py`, appel pour appel, sans toucher a
//! Windows : tout passe par un `Monde`.
//!
//! Eteindre une machine virtuelle ferme les fenetres qu'elle porte, et ce qui n'y
//! est pas enregistre est perdu. Si une fenetre Linux ou Android est ouverte, une
//! boite de Windows le dit et demande ; « Non » est le choix par defaut. Rien
//! d'ouvert : aucune question. `oui` ne pose pas la question ; `verifier` dit ce
//! qui serait fait et ne change rien.
//!
//! Codes : 0 fait (ou rien a faire), 1 refuse, 2 une machine ne s'eteint pas.

use crate::etat::{Processus, en_go, etat};

/// Le nom sous lequel la bulle de Constellation montre le resultat.
pub const APP: &str = "Libérer la mémoire";

#[derive(Debug, Clone, Copy, Default)]
pub struct Options {
    pub oui: bool,
    pub verifier: bool,
    /// Lance depuis un terminal : on y ecrit, et on ne montre pas de boite.
    pub console: bool,
}

/// Tout ce que `executer` demande a la machine.
pub trait Monde {
    fn processus(&self) -> Processus;
    fn memoire_libre_mo(&self) -> u64;
    fn constellation_tourne(&self) -> bool;
    /// Une boite de Windows. Pour une question : vrai seulement si l'on repond Oui.
    fn boite(&self, texte: &str, question: bool) -> bool;
    /// Le message pour la bulle de Constellation.
    fn deposer(&self, titre: &str, corps: &str);
    fn eteindre(&self, avec_android: bool, avec_linux: bool);
    fn afficher(&self, texte: &str);
}

fn joindre(titre: &str, corps: &str, separateur: &str) -> String {
    if corps.is_empty() {
        titre.to_string()
    } else {
        format!("{titre}{separateur}{corps}")
    }
}

pub fn executer(m: &dyn Monde, o: &Options) -> i32 {
    // Dire un resultat : sur la console, puis dans la bulle de Constellation, sinon
    // dans une boite (sauf si l'on est sur une console). Jamais pendant `verifier`.
    let dire = |titre: &str, corps: &str| {
        if o.console || o.verifier {
            m.afficher(&joindre(titre, corps, "\n"));
        }
        if o.verifier {
            return;
        }
        if m.constellation_tourne() {
            m.deposer(titre, corps);
        } else if !o.console {
            m.boite(&joindre(titre, corps, "\n\n"), false);
        }
    };

    let avant = etat(&m.processus());
    if !avant.linux && !avant.android {
        dire("Rien à libérer", "Linux et Android sont déjà éteints.");
        return 0;
    }

    let quoi: Vec<&str> = [("Linux", avant.linux), ("Android", avant.android)]
        .into_iter()
        .filter(|(_, vrai)| *vrai)
        .map(|(nom, _)| nom)
        .collect();
    let ouverts: Vec<&str> = [
        ("Linux", avant.linux_ouvert),
        ("Android", avant.android_ouvert),
    ]
    .into_iter()
    .filter(|(_, vrai)| *vrai)
    .map(|(nom, _)| nom)
    .collect();

    if o.verifier {
        m.afficher(&format!("Éteindrait : {}", quoi.join(", ")));
        let fenetres = if ouverts.is_empty() {
            "aucune".to_string()
        } else {
            ouverts.join(", ")
        };
        m.afficher(&format!("Fenêtres ou sessions ouvertes : {fenetres}"));
        m.afficher(&format!("Mémoire libre : {}", en_go(m.memoire_libre_mo())));
        return 0;
    }

    if !ouverts.is_empty() && !o.oui {
        let plusieurs = ouverts.len() > 1;
        let question = format!(
            "{} {} encore ouvert{}.\n\nL'éteindre ferme ses fenêtres : ce qui n'y est pas \
             enregistré sera perdu.\n\nL'éteindre quand même ?",
            ouverts.join(" et "),
            if plusieurs { "sont" } else { "est" },
            if plusieurs { "s" } else { "" },
        );
        if !m.boite(&question, true) {
            dire(
                "Rien n'a été éteint",
                "Fermez vos fenêtres Linux et Android, puis recommencez.",
            );
            return 1;
        }
    }

    let libre_avant = m.memoire_libre_mo();
    m.eteindre(avant.android, avant.linux);
    let apres = etat(&m.processus());
    let libre_apres = m.memoire_libre_mo();

    let restes: Vec<&str> = [("Linux", apres.linux), ("Android", apres.android)]
        .into_iter()
        .filter(|(_, vrai)| *vrai)
        .map(|(nom, _)| nom)
        .collect();
    let rendu = libre_apres.saturating_sub(libre_avant);
    if !restes.is_empty() {
        dire(
            &format!("{} ne s'éteint pas", restes.join(" et ")),
            &format!(
                "Mémoire libre : {}. Réessayez dans un instant.",
                en_go(libre_apres)
            ),
        );
        return 2;
    }
    dire(
        &format!("Mémoire libérée : {}", en_go(rendu)),
        &format!(
            "{} {}. Il reste {} de mémoire libre.",
            quoi.join(" et "),
            if quoi.len() > 1 {
                "éteints"
            } else {
                "éteint"
            },
            en_go(libre_apres),
        ),
    );
    0
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::etat::nom;
    use std::cell::{Cell, RefCell};
    use std::collections::VecDeque;

    /// Un faux Windows : il note ce qu'on lui demande, dans l'ordre.
    pub struct Faux {
        avant: Vec<String>,
        apres: Vec<String>,
        libres: RefCell<VecDeque<u64>>,
        constellation: bool,
        reponse: bool,
        eteint: Cell<bool>,
        trace: RefCell<Vec<String>>,
    }

    /// Comme `cas_memoire.py` : ce qui separe les champs d'une trace est echappe.
    pub fn esc(t: &str) -> String {
        t.replace('\\', "\\\\")
            .replace('\n', "\\n")
            .replace('\t', "\\t")
            .replace('|', "\\p")
            .replace('/', "\\s")
    }

    impl Faux {
        pub fn nouveau(avant: &[&str], apres: &[&str], libres: &[u64]) -> Self {
            Self {
                avant: avant.iter().map(|s| s.to_string()).collect(),
                apres: apres.iter().map(|s| s.to_string()).collect(),
                libres: RefCell::new(libres.iter().copied().collect()),
                constellation: false,
                reponse: false,
                eteint: Cell::new(false),
                trace: RefCell::new(Vec::new()),
            }
        }
        fn noter(&self, ligne: String) {
            self.trace.borrow_mut().push(ligne);
        }
        pub fn trace(&self) -> Vec<String> {
            self.trace.borrow().clone()
        }
    }

    impl Monde for Faux {
        fn processus(&self) -> Processus {
            self.noter("processus".into());
            let noms = if self.eteint.get() {
                &self.apres
            } else {
                &self.avant
            };
            noms.iter().map(|n| (nom(n), 1)).collect()
        }
        fn memoire_libre_mo(&self) -> u64 {
            self.noter("libre".into());
            self.libres
                .borrow_mut()
                .pop_front()
                .expect("pas assez de valeurs")
        }
        fn constellation_tourne(&self) -> bool {
            self.noter("constellation".into());
            self.constellation
        }
        fn boite(&self, texte: &str, question: bool) -> bool {
            self.noter(format!(
                "boite {} {}",
                if question { "q" } else { "i" },
                esc(texte)
            ));
            question && self.reponse
        }
        fn deposer(&self, titre: &str, corps: &str) {
            self.noter(format!("deposer {}/{}", esc(titre), esc(corps)));
        }
        fn eteindre(&self, avec_android: bool, avec_linux: bool) {
            self.noter(format!(
                "eteindre a={} l={}",
                avec_android as u8, avec_linux as u8
            ));
            self.eteint.set(true);
        }
        fn afficher(&self, texte: &str) {
            self.noter(format!("print {}", esc(texte)));
        }
    }

    /// Ce qui a ete dit en dernier sur la console (la bulle ou la boite viennent apres).
    fn dernier_print(trace: &[String]) -> &String {
        trace
            .iter()
            .rev()
            .find(|l| l.starts_with("print "))
            .expect("rien n'a ete dit")
    }

    fn jouer(f: &Faux, oui: bool, verifier: bool, console: bool) -> (i32, Vec<String>) {
        let code = executer(
            f,
            &Options {
                oui,
                verifier,
                console,
            },
        );
        (code, f.trace())
    }

    #[test]
    fn la_bulle_porte_le_meme_nom_que_celle_de_python() {
        // `liberer_memoire.py` : messages_s.deposer(titre, corps, app="Libérer la mémoire")
        assert_eq!(APP, "Libérer la mémoire");
    }

    #[test]
    fn rien_a_liberer_dit_les_trois_choses_dans_l_ordre() {
        let mut f = Faux::nouveau(&["explorer.exe"], &[], &[]);
        f.constellation = true;
        let (code, trace) = jouer(&f, false, false, false);
        assert_eq!(code, 0);
        assert_eq!(
            trace,
            [
                "processus",
                "constellation",
                "deposer Rien à libérer/Linux et Android sont déjà éteints."
            ]
        );
    }

    #[test]
    fn rien_a_liberer_sans_constellation_ni_console_ouvre_une_boite() {
        let f = Faux::nouveau(&[], &[], &[]);
        let (code, trace) = jouer(&f, false, false, false);
        assert_eq!(code, 0);
        assert_eq!(
            trace[2],
            "boite i Rien à libérer\\n\\nLinux et Android sont déjà éteints."
        );
        // Sur une console : on ecrit, on n'ouvre pas de boite.
        let f = Faux::nouveau(&[], &[], &[]);
        let (_, trace) = jouer(&f, false, false, true);
        assert!(trace[1].starts_with("print "), "{trace:?}");
        assert!(!trace.iter().any(|l| l.starts_with("boite")), "{trace:?}");
    }

    #[test]
    fn verifier_n_eteint_rien_et_ne_demande_rien() {
        let f = Faux::nouveau(&["vmmemWSL", "msrdc.exe", "WsaService.exe"], &[], &[2048]);
        let (code, trace) = jouer(&f, false, true, false);
        assert_eq!(code, 0);
        assert_eq!(
            trace,
            [
                "processus",
                "print Éteindrait : Linux, Android",
                "print Fenêtres ou sessions ouvertes : Linux",
                "libre",
                "print Mémoire libre : 2,0 Go",
            ]
        );
    }

    #[test]
    fn une_fenetre_ouverte_pose_la_question_et_non_est_respecte() {
        let f = Faux::nouveau(&["vmmemWSL", "msrdc.exe"], &[], &[]);
        let (code, trace) = jouer(&f, false, false, true);
        assert_eq!(code, 1);
        assert!(
            trace[1].starts_with("boite q Linux est encore ouvert."),
            "{trace:?}"
        );
        assert!(
            !trace.iter().any(|l| l.starts_with("eteindre")),
            "{trace:?}"
        );
    }

    #[test]
    fn oui_ne_pose_pas_la_question() {
        let f = Faux::nouveau(&["vmmemWSL", "msrdc.exe"], &[], &[1000, 1900]);
        let (code, trace) = jouer(&f, true, false, true);
        assert_eq!(code, 0);
        assert!(!trace.iter().any(|l| l.starts_with("boite")), "{trace:?}");
        assert!(trace.contains(&"eteindre a=0 l=1".to_string()));
        assert!(
            dernier_print(&trace).contains("Mémoire libérée : 900 Mo"),
            "{trace:?}"
        );
    }

    #[test]
    fn une_machine_qui_reste_donne_le_code_2() {
        let f = Faux::nouveau(&["vmmemWSL"], &["vmmemWSL"], &[500, 480]);
        let (code, trace) = jouer(&f, false, false, true);
        assert_eq!(code, 2);
        assert!(
            dernier_print(&trace).contains("Linux ne s'éteint pas"),
            "{trace:?}"
        );
    }

    #[test]
    fn la_memoire_rendue_ne_descend_pas_sous_zero() {
        let f = Faux::nouveau(&["vmmemWSA"], &[], &[900, 400]);
        let (_, trace) = jouer(&f, false, false, true);
        assert!(
            dernier_print(&trace).contains("Mémoire libérée : 0 Mo"),
            "{trace:?}"
        );
    }

    /// Les cas fabriques par `cas_memoire.py` : l'ancien script y joue contre un
    /// faux Windows, et ecrit les appels qu'il a faits. On attend les memes.
    #[test]
    #[ignore = "demande S_MEMOIRE_CAS : le fichier de cas de cas_memoire.py"]
    fn comme_python() {
        let chemin = std::env::var("S_MEMOIRE_CAS").expect("S_MEMOIRE_CAS");
        let texte = std::fs::read_to_string(chemin).unwrap();
        let (mut scenarios, mut go) = (0, 0);
        for (i, ligne) in texte.lines().enumerate() {
            let champs: Vec<&str> = ligne.split('\t').collect();
            match champs[0] {
                "G" => {
                    let mo: u64 = champs[1].parse().unwrap();
                    assert_eq!(en_go(mo), champs[2], "en_go({mo})");
                    go += 1;
                }
                "S" => {
                    let liste = |c: &str| -> Vec<String> {
                        c.split(',')
                            .filter(|s| !s.is_empty())
                            .map(String::from)
                            .collect()
                    };
                    let avant = liste(champs[1]);
                    let apres = liste(champs[2]);
                    let libres: Vec<u64> = liste(champs[3])
                        .iter()
                        .map(|s| s.parse().unwrap())
                        .collect();
                    let mut f = Faux::nouveau(
                        &avant.iter().map(String::as_str).collect::<Vec<_>>(),
                        &apres.iter().map(String::as_str).collect::<Vec<_>>(),
                        &libres,
                    );
                    f.constellation = champs[4] == "1";
                    f.reponse = champs[8] == "1";
                    let o = Options {
                        console: champs[5] == "1",
                        oui: champs[6] == "1",
                        verifier: champs[7] == "1",
                    };
                    let code = executer(&f, &o);
                    let mut trace = f.trace();
                    trace.push(format!("code {code}"));
                    assert_eq!(trace.join("|"), champs[9], "cas {i} : {ligne}");
                    scenarios += 1;
                }
                autre => panic!("ligne inconnue : {autre}"),
            }
        }
        println!("{scenarios} scenarios et {go} valeurs de en_go identiques");
    }
}
