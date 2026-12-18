//! Les messages de la bulle : limites, nettoyage et mise en JSON.
//!
//! Les regles sont celles de `messages_s.py` : c'est lui qui lit les fichiers,
//! donc tout ecart se verrait comme un message perdu ou different.

use std::fmt::Write;

pub const APP_MAX: usize = 60;
pub const TITRE_MAX: usize = 200;
pub const CORPS_MAX: usize = 1000;
/// Un fichier plus gros est efface par le lecteur sans etre montre.
pub const TAILLE_MAX: usize = 16 * 1024;

/// Du texte sans caracteres de controle (hors tabulation et retour a la ligne),
/// sans blancs aux bords, coupe a `limite` caracteres.
pub fn texte(brut: &str, limite: usize) -> String {
    let propre: String = brut
        .chars()
        .filter(|&c| c == '\n' || c == '\t' || (c >= ' ' && c != '\u{7f}'))
        .collect();
    propre.trim().chars().take(limite).collect()
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub enum Urgence {
    #[default]
    Normale,
    Critique,
    /// Le nombre recu d'un programme Linux, ecrit tel quel : la bulle tient
    /// pour critique tout ce qui vaut 2 ou plus.
    Autre(i64),
}

/// Un message deja nettoye : on ne peut pas en construire un qui depasse.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Message {
    app: String,
    titre: String,
    corps: String,
    pub urgence: Urgence,
    /// Le numero de la notification, 0 si elle n'en a pas.
    pub id: u32,
    /// Le numero de celle qu'elle remplace, 0 sinon.
    pub remplace: u32,
}

impl Message {
    pub fn nouveau(app: &str, titre: &str, corps: &str) -> Self {
        let app = texte(app, APP_MAX);
        Self {
            app: if app.is_empty() { "S".into() } else { app },
            titre: texte(titre, TITRE_MAX),
            corps: texte(corps, CORPS_MAX),
            urgence: Urgence::Normale,
            id: 0,
            remplace: 0,
        }
    }

    /// Sans titre ni corps, le lecteur efface le fichier sans rien montrer.
    pub fn est_vide(&self) -> bool {
        self.titre.is_empty() && self.corps.is_empty()
    }

    /// Le contenu du fichier, dans la forme que `messages_s.py` ecrit.
    /// `quand` : secondes depuis 1970.
    pub fn json(&self, quand: f64) -> String {
        let urgence = match self.urgence {
            Urgence::Normale => 1,
            Urgence::Critique => 2,
            Urgence::Autre(n) => n,
        };
        format!(
            "{{\"app\": {}, \"id\": {}, \"remplace\": {}, \"titre\": {}, \"corps\": {}, \
             \"urgence\": {urgence}, \"quand\": {quand}}}",
            chaine(&self.app),
            self.id,
            self.remplace,
            chaine(&self.titre),
            chaine(&self.corps),
        )
    }
}

/// Une chaine JSON, guillemets compris.
fn chaine(valeur: &str) -> String {
    let mut sortie = String::from("\"");
    for c in valeur.chars() {
        match c {
            '"' => sortie.push_str("\\\""),
            '\\' => sortie.push_str("\\\\"),
            '\n' => sortie.push_str("\\n"),
            '\r' => sortie.push_str("\\r"),
            '\t' => sortie.push_str("\\t"),
            c if c < ' ' => {
                // Ecrire dans une String ne peut pas echouer.
                let _ = write!(sortie, "\\u{:04x}", u32::from(c));
            }
            c => sortie.push(c),
        }
    }
    sortie.push('"');
    sortie
}

#[cfg(test)]
mod essais {
    use super::*;

    #[test]
    fn retire_les_controles_et_garde_tabulations_et_lignes() {
        assert_eq!(texte("  a\u{0}b\r\nc\td\u{7f}e\u{1b}  ", 100), "ab\nc\tde");
    }

    #[test]
    fn coupe_en_caracteres_et_non_en_octets() {
        assert_eq!(texte("ééééé", 3), "ééé");
    }

    #[test]
    fn application_vide_devient_s() {
        let m = Message::nouveau(" \u{1} ", "t", "");
        assert!(m.json(1.0).starts_with("{\"app\": \"S\", "));
    }

    #[test]
    fn echappe_ce_que_json_exige() {
        assert_eq!(chaine("a\"b\\c\nd\u{1}"), "\"a\\\"b\\\\c\\nd\\u0001\"");
    }

    #[test]
    fn forme_complete() {
        let mut m = Message::nouveau("Essai", "Titre", "Corps");
        m.urgence = Urgence::Critique;
        assert_eq!(
            m.json(12.5),
            "{\"app\": \"Essai\", \"id\": 0, \"remplace\": 0, \"titre\": \"Titre\", \
             \"corps\": \"Corps\", \"urgence\": 2, \"quand\": 12.5}"
        );
    }

    #[test]
    fn numeros_et_urgence_brute() {
        let mut m = Message::nouveau("a", "t", "");
        (m.id, m.remplace, m.urgence) = (7, 7, Urgence::Autre(0));
        let json = m.json(1.5);
        assert!(json.contains("\"id\": 7, \"remplace\": 7, "));
        assert!(json.contains("\"urgence\": 0, "));
    }

    #[test]
    fn le_plus_gros_message_reste_lisible() {
        for c in ["\"", "😀", "\\"] {
            let long = c.repeat(5000);
            let m = Message::nouveau(&long, &long, &long);
            assert!(m.json(1_800_000_000.123).len() <= TAILLE_MAX);
        }
    }
}
