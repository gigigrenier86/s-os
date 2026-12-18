//! Le corps d'une notification peut porter du balisage (`<b>`, `<i>`, `<a>`,
//! `<img>`) et des codes HTML (`&amp;`, `&eacute;`). La bulle affiche du texte :
//! on retire les balises, puis on traduit les codes, comme le script le fait
//! avec `re.sub` puis `html.unescape`.

use crate::entites::{ENTITES, INTERDITS, REMPLACES};

pub fn sans_balisage(brut: &str) -> String {
    traduire(&sans_balises(brut))
}

/// Retire chaque « < … > ». Un « < » que rien ne ferme reste.
fn sans_balises(mut reste: &str) -> String {
    let mut sortie = String::with_capacity(reste.len());
    while let Some(debut) = reste.find('<') {
        let Some(longueur) = reste[debut..].find('>') else {
            break;
        };
        sortie.push_str(&reste[..debut]);
        reste = &reste[debut + longueur + 1..];
    }
    sortie.push_str(reste);
    sortie
}

/// `html.unescape` de Python.
fn traduire(mut reste: &str) -> String {
    let mut sortie = String::with_capacity(reste.len());
    while let Some(debut) = reste.find('&') {
        sortie.push_str(&reste[..debut]);
        let apres = &reste[debut + 1..];
        match numero(apres).or_else(|| nom(apres)) {
            Some((remplacement, pris)) => {
                sortie.push_str(&remplacement);
                reste = &apres[pris..];
            }
            None => {
                sortie.push('&');
                reste = apres;
            }
        }
    }
    sortie.push_str(reste);
    sortie
}

/// `#65;` ou `#x41;` : le texte obtenu, et le nombre d'octets lus.
fn numero(apres: &str) -> Option<(String, usize)> {
    let suite = apres.strip_prefix('#')?;
    let (base, chiffres) = match suite.strip_prefix(['x', 'X']) {
        Some(c) => (16, c),
        None => (10, suite),
    };
    let fin = chiffres
        .find(|c: char| !c.is_digit(base))
        .unwrap_or(chiffres.len());
    if fin == 0 {
        return None;
    }
    let mut pris = apres.len() - chiffres.len() + fin;
    if apres[pris..].starts_with(';') {
        pris += 1;
    }
    // Trop grand pour un nombre : hors d'Unicode de toute facon.
    let n = chiffres[..fin].chars().fold(0u32, |n, c| {
        n.saturating_mul(base)
            .saturating_add(c.to_digit(base).unwrap_or(0))
    });
    Some((caractere(n), pris))
}

fn caractere(n: u32) -> String {
    if let Ok(i) = REMPLACES.binary_search_by_key(&n, |&(de, _)| de) {
        return REMPLACES[i].1.into();
    }
    // `from_u32` refuse les demi-codets et ce qui depasse Unicode.
    match char::from_u32(n) {
        None => '\u{fffd}'.into(),
        Some(_) if INTERDITS.binary_search(&n).is_ok() => String::new(),
        Some(c) => c.into(),
    }
}

/// Un nom : 32 caracteres au plus, puis un « ; » facultatif.
fn nom(apres: &str) -> Option<(String, usize)> {
    let mut fin = 0;
    for c in apres.chars().take(32) {
        if matches!(c, '\t' | '\n' | '\u{c}' | ' ' | '<' | '&' | '#' | ';') {
            break;
        }
        fin += c.len_utf8();
    }
    if fin == 0 {
        return None;
    }
    if apres[fin..].starts_with(';') {
        fin += 1;
    }
    let lu = &apres[..fin];
    if let Some(valeur) = chercher(lu) {
        return Some((valeur.into(), fin));
    }
    // Sinon le plus long debut connu, d'au moins deux caracteres : « &ampx ».
    lu.char_indices()
        .rev()
        .map(|(i, _)| i)
        .filter(|&i| lu[..i].chars().count() >= 2)
        .find_map(|i| chercher(&lu[..i]).map(|valeur| (format!("{valeur}{}", &lu[i..]), fin)))
}

fn chercher(nom: &str) -> Option<&'static str> {
    ENTITES
        .binary_search_by(|&(n, _)| n.cmp(nom))
        .ok()
        .map(|i| ENTITES[i].1)
}

#[cfg(test)]
mod essais {
    use super::*;

    fn attendu(entree: &str, sortie: &str) {
        assert_eq!(sans_balisage(entree), sortie, "{entree:?}");
    }

    #[test]
    fn retire_les_balises() {
        attendu("<b>Gras</b> et <i>penche</i>", "Gras et penche");
        attendu("<a href='x'>lien</a><img src=\"y\"\n alt=z/>", "lien");
        attendu("a<b<c>d", "ad");
        attendu("2 < 3 sans fermer", "2 < 3 sans fermer");
        attendu("a > b", "a > b");
    }

    #[test]
    fn traduit_apres_avoir_retire() {
        attendu("&lt;b&gt;", "<b>");
        attendu("&amp;lt;", "&lt;");
        attendu("caf&eacute; &amp th&egrave;", "café & thè");
    }

    #[test]
    fn numeros() {
        attendu("&#65;&#x41;&#X41 &#128;", "AAA \u{20ac}");
        attendu("&#0;&#xD800;&#99999999999;", "\u{fffd}\u{fffd}\u{fffd}");
        attendu("a&#1;b&#x; &#;", "ab&#x; &#;");
    }

    #[test]
    fn noms_inconnus_ou_colles() {
        attendu("&inconnu; & seul &", "&inconnu; & seul &");
        attendu("&notit; &ampersand", "\u{ac}it; &ersand");
    }

    /// Comparaison en masse avec `nettoyer` du script. Le fichier : une ligne
    /// par cas, l'entree puis la reponse de Python, en hexadecimal.
    #[test]
    #[ignore = "demande un fichier de cas fait par Python (S_NOTIFIER_CAS)"]
    fn comme_python() {
        fn lire(hexa: &str) -> String {
            let octets = (0..hexa.len())
                .step_by(2)
                .map(|i| u8::from_str_radix(&hexa[i..i + 2], 16).unwrap())
                .collect();
            String::from_utf8(octets).unwrap()
        }
        let chemin = std::env::var("S_NOTIFIER_CAS").expect("S_NOTIFIER_CAS");
        let cas = std::fs::read_to_string(chemin).unwrap();
        let mut compte = 0;
        for ligne in cas.lines() {
            let (entree, sortie) = ligne.split_once(' ').unwrap();
            let entree = lire(entree);
            assert_eq!(
                s_proto::texte(&sans_balisage(&entree), 1000),
                lire(sortie),
                "{entree:?}"
            );
            compte += 1;
        }
        println!("{compte} cas identiques");
        assert!(compte > 0);
    }
}
