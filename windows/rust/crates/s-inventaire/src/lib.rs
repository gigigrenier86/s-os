//! La liste des programmes du menu Demarrer (Windows, Linux, Android), en JSON.
//!
//! Remplace `constellation/inventaire.ps1`, champ pour champ : `nom`, `appid`,
//! `cible`, `args`, `icone`. Constellation relit cette liste toutes les deux
//! minutes, et demarrer PowerShell coutait plus cher que la liste elle-meme.
//!
//! Ce fichier ne contient que les regles, sans un appel a Windows ; les appels
//! sont dans `systeme.rs`.

use std::cmp::Ordering;

#[cfg(windows)]
pub mod systeme;

/// Ce qu'un raccourci `.lnk` dit de son programme.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct Raccourci {
    pub cible: String,
    pub args: String,
    pub icone: String,
}

/// Une ligne de la liste. Sans raccourci du meme nom, les trois derniers champs
/// sont `null`, comme dans la version PowerShell.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Programme {
    pub nom: String,
    pub appid: String,
    pub raccourci: Option<Raccourci>,
}

/// Range les programmes par nom, comme `Get-StartApps`. L'ordre compte : quand
/// deux programmes ont le meme `.exe`, Constellation prend le premier.
pub fn trier(programmes: &mut [Programme], comparer: impl Fn(&str, &str) -> Ordering) {
    programmes.sort_by(|a, b| comparer(&a.nom, &b.nom));
}

/// Le raccourci qui porte ce nom. S'il y en a plusieurs, le DERNIER trouve
/// l'emporte : la table de PowerShell ecrasait l'ancien par le nouveau.
pub fn dernier_du_nom<'a, T>(
    raccourcis: &'a [(String, T)],
    nom: &str,
    comparer: impl Fn(&str, &str) -> Ordering,
) -> Option<&'a T> {
    raccourcis
        .iter()
        .rev()
        .find(|(n, _)| comparer(n, nom) == Ordering::Equal)
        .map(|(_, t)| t)
}

/// Le nom d'un raccourci sans son extension, ou rien si ce n'en est pas un.
pub fn nom_de_raccourci(fichier: &str) -> Option<&str> {
    let point = fichier.len().checked_sub(4)?;
    let extension = fichier.get(point..)?;
    extension
        .eq_ignore_ascii_case(".lnk")
        .then(|| &fichier[..point])
}

pub fn en_json(programmes: &[Programme]) -> String {
    let mut s = String::from("[");
    for (i, p) in programmes.iter().enumerate() {
        if i > 0 {
            s.push(',');
        }
        s.push_str("{\"nom\":");
        texte(&p.nom, &mut s);
        s.push_str(",\"appid\":");
        texte(&p.appid, &mut s);
        let r = p.raccourci.as_ref();
        for (cle, valeur) in [
            (",\"cible\":", r.map(|r| &r.cible)),
            (",\"args\":", r.map(|r| &r.args)),
            (",\"icone\":", r.map(|r| &r.icone)),
        ] {
            s.push_str(cle);
            match valeur {
                Some(v) => texte(v, &mut s),
                None => s.push_str("null"),
            }
        }
        s.push('}');
    }
    s.push(']');
    s
}

fn texte(t: &str, s: &mut String) {
    s.push('"');
    for c in t.chars() {
        match c {
            '"' => s.push_str("\\\""),
            '\\' => s.push_str("\\\\"),
            c if (c as u32) < 0x20 => s.push_str(&format!("\\u{:04x}", c as u32)),
            c => s.push(c),
        }
    }
    s.push('"');
}

#[cfg(test)]
mod tests {
    use super::*;

    fn sans_casse(a: &str, b: &str) -> Ordering {
        a.to_lowercase().cmp(&b.to_lowercase())
    }

    fn programme(nom: &str, appid: &str) -> Programme {
        Programme {
            nom: nom.into(),
            appid: appid.into(),
            raccourci: None,
        }
    }

    #[test]
    fn le_json_attendu_par_constellation() {
        let mut p = programme("L'é \"x\"", "a\\b");
        assert_eq!(
            en_json(std::slice::from_ref(&p)),
            r#"[{"nom":"L'é \"x\"","appid":"a\\b","cible":null,"args":null,"icone":null}]"#
        );
        p.raccourci = Some(Raccourci {
            cible: "C:\\x.exe".into(),
            args: "a\tb".into(),
            icone: String::new(),
        });
        assert_eq!(
            en_json(&[p, programme("z", "z")]),
            concat!(
                r#"[{"nom":"L'é \"x\"","appid":"a\\b","cible":"C:\\x.exe","args":"a\u0009b","icone":""},"#,
                r#"{"nom":"z","appid":"z","cible":null,"args":null,"icone":null}]"#
            )
        );
        assert_eq!(en_json(&[]), "[]");
    }

    #[test]
    fn le_dernier_raccourci_du_nom_l_emporte() {
        let r = [
            ("Notes".to_string(), 1),
            ("autre".into(), 2),
            ("NOTES".into(), 3),
        ];
        assert_eq!(dernier_du_nom(&r, "notes", sans_casse), Some(&3));
        assert_eq!(dernier_du_nom(&r, "note", sans_casse), None);
    }

    #[test]
    fn le_tri_garde_l_ordre_des_noms_egaux() {
        let mut p = [
            programme("b", "1"),
            programme("A", "2"),
            programme("B", "3"),
        ];
        trier(&mut p, sans_casse);
        assert_eq!(p.map(|p| p.appid), ["2", "1", "3"]);
    }

    #[test]
    fn seuls_les_raccourcis_comptent() {
        assert_eq!(nom_de_raccourci("S-Web.lnk"), Some("S-Web"));
        assert_eq!(
            nom_de_raccourci("Mode d'emploi v1.2.LNK"),
            Some("Mode d'emploi v1.2")
        );
        assert_eq!(nom_de_raccourci(".lnk"), Some(""));
        for autre in ["S-Web.url", "lnk", "desktop.ini", "a.lnk2", "", "éé"] {
            assert_eq!(nom_de_raccourci(autre), None, "{autre}");
        }
    }
}
