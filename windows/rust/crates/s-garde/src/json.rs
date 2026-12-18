//! Le JSON que le garde de Python lit et ecrit (`json.load`, `json.dump`), sans
//! bibliotheque : la memoire des bandeaux n'est faite que d'objets, de listes,
//! de textes et de petits entiers.

#[derive(Debug, Clone, PartialEq)]
pub enum Valeur {
    Nul,
    Bool(bool),
    Entier(i128),
    Reel(f64),
    Texte(String),
    Liste(Vec<Valeur>),
    Objet(Vec<(String, Valeur)>),
}

#[derive(Debug, PartialEq, Eq)]
pub enum Erreur {
    /// Ce que Python refuse avec `ValueError` : le fichier est comme absent.
    Invalide,
    /// Trop d'imbrications : Python leve `RecursionError`, que le garde ne rattrape pas.
    TropProfond,
}

const PROFONDEUR_MAX: usize = 500;

pub fn lire(texte: &str) -> Result<Valeur, Erreur> {
    let mut l = Lecteur {
        c: texte.chars().collect(),
        i: 0,
    };
    let v = l.valeur(0)?;
    l.blancs();
    if l.i == l.c.len() {
        Ok(v)
    } else {
        Err(Erreur::Invalide)
    }
}

struct Lecteur {
    c: Vec<char>,
    i: usize,
}

impl Lecteur {
    fn courant(&self) -> Option<char> {
        self.c.get(self.i).copied()
    }

    fn blancs(&mut self) {
        while matches!(self.courant(), Some(' ' | '\t' | '\n' | '\r')) {
            self.i += 1;
        }
    }

    fn mot(&mut self, mot: &str) -> bool {
        let n = mot.chars().count();
        let fin = self.i + n;
        if fin <= self.c.len() && self.c[self.i..fin].iter().copied().eq(mot.chars()) {
            self.i = fin;
            true
        } else {
            false
        }
    }

    fn valeur(&mut self, profondeur: usize) -> Result<Valeur, Erreur> {
        if profondeur > PROFONDEUR_MAX {
            return Err(Erreur::TropProfond);
        }
        self.blancs();
        match self.courant() {
            Some('{') => self.objet(profondeur),
            Some('[') => self.liste(profondeur),
            Some('"') => Ok(Valeur::Texte(self.chaine()?)),
            Some('n') if self.mot("null") => Ok(Valeur::Nul),
            Some('t') if self.mot("true") => Ok(Valeur::Bool(true)),
            Some('f') if self.mot("false") => Ok(Valeur::Bool(false)),
            Some('N') if self.mot("NaN") => Ok(Valeur::Reel(f64::NAN)),
            Some('I') if self.mot("Infinity") => Ok(Valeur::Reel(f64::INFINITY)),
            Some('-') if self.mot("-Infinity") => Ok(Valeur::Reel(f64::NEG_INFINITY)),
            Some('-' | '0'..='9') => self.nombre(),
            _ => Err(Erreur::Invalide),
        }
    }

    fn objet(&mut self, profondeur: usize) -> Result<Valeur, Erreur> {
        self.i += 1; // {
        let mut paires: Vec<(String, Valeur)> = Vec::new();
        self.blancs();
        if self.courant() == Some('}') {
            self.i += 1;
            return Ok(Valeur::Objet(paires));
        }
        loop {
            self.blancs();
            if self.courant() != Some('"') {
                return Err(Erreur::Invalide);
            }
            let cle = self.chaine()?;
            self.blancs();
            if self.courant() != Some(':') {
                return Err(Erreur::Invalide);
            }
            self.i += 1;
            let v = self.valeur(profondeur + 1)?;
            // Comme un dict : une cle repetee garde sa place et prend la derniere valeur.
            match paires.iter_mut().find(|(k, _)| *k == cle) {
                Some(p) => p.1 = v,
                None => paires.push((cle, v)),
            }
            self.blancs();
            match self.courant() {
                Some(',') => self.i += 1,
                Some('}') => {
                    self.i += 1;
                    return Ok(Valeur::Objet(paires));
                }
                _ => return Err(Erreur::Invalide),
            }
        }
    }

    fn liste(&mut self, profondeur: usize) -> Result<Valeur, Erreur> {
        self.i += 1; // [
        let mut v = Vec::new();
        self.blancs();
        if self.courant() == Some(']') {
            self.i += 1;
            return Ok(Valeur::Liste(v));
        }
        loop {
            v.push(self.valeur(profondeur + 1)?);
            self.blancs();
            match self.courant() {
                Some(',') => self.i += 1,
                Some(']') => {
                    self.i += 1;
                    return Ok(Valeur::Liste(v));
                }
                _ => return Err(Erreur::Invalide),
            }
        }
    }

    fn chiffres(&mut self) -> usize {
        let debut = self.i;
        while matches!(self.courant(), Some('0'..='9')) {
            self.i += 1;
        }
        self.i - debut
    }

    /// `-?(0|[1-9]\d*)(\.\d+)?([eE][-+]?\d+)?`, comme l'expression de Python.
    fn nombre(&mut self) -> Result<Valeur, Erreur> {
        let debut = self.i;
        if self.courant() == Some('-') {
            self.i += 1;
        }
        match self.courant() {
            Some('0') => self.i += 1,
            Some('1'..='9') => {
                self.chiffres();
            }
            _ => return Err(Erreur::Invalide),
        }
        let fin_entier = self.i;
        let mut reel = false;
        if self.courant() == Some('.') && matches!(self.c.get(self.i + 1), Some('0'..='9')) {
            self.i += 1;
            self.chiffres();
            reel = true;
        }
        if matches!(self.courant(), Some('e' | 'E')) {
            let mut j = self.i + 1;
            if matches!(self.c.get(j), Some('+' | '-')) {
                j += 1;
            }
            if matches!(self.c.get(j), Some('0'..='9')) {
                self.i = j;
                self.chiffres();
                reel = true;
            }
        }
        if reel {
            let t: String = self.c[debut..self.i].iter().collect();
            t.parse::<f64>()
                .map(Valeur::Reel)
                .map_err(|_| Erreur::Invalide)
        } else {
            let mut n: i128 = 0;
            for c in &self.c[debut..fin_entier] {
                if let Some(d) = c.to_digit(10) {
                    n = n.saturating_mul(10).saturating_add(i128::from(d));
                }
            }
            if self.c[debut] == '-' {
                n = -n;
            }
            Ok(Valeur::Entier(n))
        }
    }

    fn quatre_hex(&mut self) -> Result<u32, Erreur> {
        let mut n = 0u32;
        for _ in 0..4 {
            let d = self
                .courant()
                .and_then(|c| c.to_digit(16))
                .ok_or(Erreur::Invalide)?;
            n = n * 16 + d;
            self.i += 1;
        }
        Ok(n)
    }

    fn chaine(&mut self) -> Result<String, Erreur> {
        self.i += 1; // "
        let mut s = String::new();
        loop {
            let c = self.courant().ok_or(Erreur::Invalide)?;
            self.i += 1;
            match c {
                '"' => return Ok(s),
                '\\' => {
                    let e = self.courant().ok_or(Erreur::Invalide)?;
                    self.i += 1;
                    match e {
                        '"' => s.push('"'),
                        '\\' => s.push('\\'),
                        '/' => s.push('/'),
                        'b' => s.push('\u{8}'),
                        'f' => s.push('\u{c}'),
                        'n' => s.push('\n'),
                        'r' => s.push('\r'),
                        't' => s.push('\t'),
                        'u' => {
                            let n = self.quatre_hex()?;
                            if (0xD800..0xDC00).contains(&n)
                                && self.courant() == Some('\\')
                                && self.c.get(self.i + 1) == Some(&'u')
                            {
                                let avant = self.i;
                                self.i += 2;
                                match self.quatre_hex() {
                                    Ok(bas) if (0xDC00..0xE000).contains(&bas) => {
                                        let u = 0x10000 + ((n - 0xD800) << 10) + (bas - 0xDC00);
                                        s.push(char::from_u32(u).unwrap_or('\u{fffd}'));
                                    }
                                    _ => {
                                        self.i = avant;
                                        s.push('\u{fffd}');
                                    }
                                }
                            } else {
                                // Python garde un demi-couple seul ; une chaine Rust ne le peut pas.
                                s.push(char::from_u32(n).unwrap_or('\u{fffd}'));
                            }
                        }
                        _ => return Err(Erreur::Invalide),
                    }
                }
                c if (c as u32) < 0x20 => return Err(Erreur::Invalide),
                c => s.push(c),
            }
        }
    }
}

/// `json.dumps(valeur)` de Python : separateurs `, ` et `: `, tout en ASCII.
pub fn ecrire(v: &Valeur) -> String {
    let mut s = String::new();
    ecrire_dans(v, &mut s);
    s
}

fn ecrire_dans(v: &Valeur, s: &mut String) {
    match v {
        Valeur::Nul => s.push_str("null"),
        Valeur::Bool(true) => s.push_str("true"),
        Valeur::Bool(false) => s.push_str("false"),
        Valeur::Entier(n) => s.push_str(&n.to_string()),
        Valeur::Reel(x) if x.is_nan() => s.push_str("NaN"),
        Valeur::Reel(x) if x.is_infinite() => {
            s.push_str(if *x > 0.0 { "Infinity" } else { "-Infinity" });
        }
        Valeur::Reel(x) => s.push_str(&format!("{x:?}")),
        Valeur::Texte(t) => ecrire_texte(t, s),
        Valeur::Liste(l) => {
            s.push('[');
            for (i, e) in l.iter().enumerate() {
                if i > 0 {
                    s.push_str(", ");
                }
                ecrire_dans(e, s);
            }
            s.push(']');
        }
        Valeur::Objet(o) => {
            s.push('{');
            for (i, (k, e)) in o.iter().enumerate() {
                if i > 0 {
                    s.push_str(", ");
                }
                ecrire_texte(k, s);
                s.push_str(": ");
                ecrire_dans(e, s);
            }
            s.push('}');
        }
    }
}

fn ecrire_texte(t: &str, s: &mut String) {
    s.push('"');
    for c in t.chars() {
        match c {
            '"' => s.push_str("\\\""),
            '\\' => s.push_str("\\\\"),
            '\n' => s.push_str("\\n"),
            '\r' => s.push_str("\\r"),
            '\t' => s.push_str("\\t"),
            '\u{8}' => s.push_str("\\b"),
            '\u{c}' => s.push_str("\\f"),
            c if (c as u32) < 0x20 => s.push_str(&format!("\\u{:04x}", c as u32)),
            c if c.is_ascii() => s.push(c),
            c => {
                let mut unites = [0u16; 2];
                for u in c.encode_utf16(&mut unites) {
                    s.push_str(&format!("\\u{u:04x}"));
                }
            }
        }
    }
    s.push('"');
}

#[cfg(test)]
mod tests {
    use super::*;

    fn obj(v: Vec<(&str, Valeur)>) -> Valeur {
        Valeur::Objet(v.into_iter().map(|(k, v)| (k.to_string(), v)).collect())
    }

    #[test]
    fn lit_la_memoire_des_bandeaux() {
        let v = lire(r#"{"a\\b": {"v": 1, "c": ["x", "x\\y"]}, "z": null, "n": 0}"#).unwrap();
        assert_eq!(
            v,
            obj(vec![
                (
                    "a\\b",
                    obj(vec![
                        ("v", Valeur::Entier(1)),
                        (
                            "c",
                            Valeur::Liste(vec![
                                Valeur::Texte("x".into()),
                                Valeur::Texte("x\\y".into())
                            ])
                        ),
                    ])
                ),
                ("z", Valeur::Nul),
                ("n", Valeur::Entier(0)),
            ])
        );
    }

    #[test]
    fn une_cle_repetee_garde_sa_place_et_prend_la_derniere_valeur() {
        let v = lire(r#"{"a": 1, "b": 2, "a": 3}"#).unwrap();
        assert_eq!(
            v,
            obj(vec![("a", Valeur::Entier(3)), ("b", Valeur::Entier(2))])
        );
    }

    #[test]
    fn les_refus_de_python() {
        for t in [
            "",
            "{",
            "[1,]",
            "{\"a\":1,}",
            "01",
            "1.",
            ".5",
            "+1",
            "'a'",
            "{a:1}",
            "\"\u{1}\"",
            "\"\\x\"",
            "1 2",
            "nul",
            "\u{feff}{}",
            "[1 2]",
            "{\"a\" 1}",
            "\"a",
        ] {
            assert_eq!(lire(t), Err(Erreur::Invalide), "{t:?}");
        }
    }

    #[test]
    fn les_nombres() {
        assert_eq!(lire("-0"), Ok(Valeur::Entier(0)));
        assert_eq!(lire("12"), Ok(Valeur::Entier(12)));
        assert_eq!(lire("1.5"), Ok(Valeur::Reel(1.5)));
        assert_eq!(lire("2e3"), Ok(Valeur::Reel(2000.0)));
        assert_eq!(lire("-1E-2"), Ok(Valeur::Reel(-0.01)));
        assert_eq!(lire("1e999"), Ok(Valeur::Reel(f64::INFINITY)));
        assert!(matches!(lire("NaN"), Ok(Valeur::Reel(x)) if x.is_nan()));
        assert_eq!(lire("-Infinity"), Ok(Valeur::Reel(f64::NEG_INFINITY)));
    }

    #[test]
    fn les_echappements() {
        assert_eq!(
            lire(r#""\u00e9\ud83d\ude00\n\/""#),
            Ok(Valeur::Texte("é😀\n/".into()))
        );
        // un demi-couple seul ne casse rien
        assert_eq!(lire(r#""\ud83dx""#), Ok(Valeur::Texte("\u{fffd}x".into())));
    }

    #[test]
    fn trop_profond() {
        let t = "[".repeat(2000);
        assert_eq!(lire(&t), Err(Erreur::TropProfond));
    }

    #[test]
    fn ecrit_comme_python() {
        let v = obj(vec![
            (
                "é\"\\x",
                obj(vec![
                    ("v", Valeur::Nul),
                    (
                        "c",
                        Valeur::Liste(vec![Valeur::Texte("😀\u{7f}\t\u{1}".into())]),
                    ),
                ]),
            ),
            ("vide", Valeur::Liste(vec![])),
            ("o", obj(vec![])),
        ]);
        assert_eq!(
            ecrire(&v),
            "{\"\\u00e9\\\"\\\\x\": {\"v\": null, \"c\": [\"\\ud83d\\ude00\u{7f}\\t\\u0001\"]}, \"vide\": [], \"o\": {}}"
        );
    }
}
