//! Un entier lu comme `int(texte)` de Python, car le garde de Python lit ainsi
//! ses fichiers : espaces autour, signe, soulignes entre les chiffres.

/// Un entier sans limite, vu de deux facons.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Entier {
    /// La valeur, saturee au-dela de 128 bits.
    pub borne: i128,
    /// Les 64 bits bas, en complement a deux : ce que `ctypes` garde d'un
    /// nombre trop grand pour un champ de 64 bits.
    pub bas: i64,
}

/// Les blancs de `str.split()` et `str.strip()` de Python.
pub fn est_blanc(c: char) -> bool {
    c.is_whitespace() || ('\u{1c}'..='\u{1f}').contains(&c)
}

/// `int(texte)` : `None` quand Python lèverait `ValueError`. Seuls les chiffres
/// ASCII sont reconnus (Python accepte aussi d'autres alphabets).
pub fn lire(texte: &str) -> Option<Entier> {
    let t = texte.trim_matches(est_blanc);
    let (negatif, reste) = match t.strip_prefix('-') {
        Some(r) => (true, r),
        None => (false, t.strip_prefix('+').unwrap_or(t)),
    };
    let mut bas: u64 = 0;
    let mut borne: i128 = 0;
    // Vrai au debut et apres un souligne : un souligne ne peut y suivre.
    let mut sans_chiffre = true;
    for c in reste.chars() {
        if c == '_' {
            if sans_chiffre {
                return None;
            }
            sans_chiffre = true;
            continue;
        }
        let chiffre = c.to_digit(10)?;
        sans_chiffre = false;
        bas = bas.wrapping_mul(10).wrapping_add(u64::from(chiffre));
        borne = borne.saturating_mul(10).saturating_add(i128::from(chiffre));
    }
    if sans_chiffre {
        return None;
    }
    if negatif {
        Some(Entier {
            borne: -borne,
            bas: bas.wrapping_neg() as i64,
        })
    } else {
        Some(Entier {
            borne,
            bas: bas as i64,
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn borne(t: &str) -> Option<i128> {
        lire(t).map(|e| e.borne)
    }

    #[test]
    fn les_formes_de_python() {
        assert_eq!(borne("0"), Some(0));
        assert_eq!(borne(" 12 "), Some(12));
        assert_eq!(borne("+7"), Some(7));
        assert_eq!(borne("-7"), Some(-7));
        assert_eq!(borne("007"), Some(7));
        assert_eq!(borne("1_000"), Some(1000));
        assert_eq!(borne("0_7"), Some(7));
    }

    #[test]
    fn les_refus() {
        for t in [
            "", " ", "+", "-", "_1", "1_", "1__0", "a", "1a", "1 2", "1.5", "0x10", "+-1",
        ] {
            assert_eq!(lire(t), None, "{t:?}");
        }
    }

    #[test]
    fn un_trop_grand_nombre_garde_ses_64_bits_bas() {
        // 2**64 + 1
        assert_eq!(lire("18446744073709551617").map(|e| e.bas), Some(1));
        // 2**63 devient le plus petit entier signe
        assert_eq!(lire("9223372036854775808").map(|e| e.bas), Some(i64::MIN));
        assert_eq!(lire("-1").map(|e| e.bas), Some(-1));
        assert_eq!(lire("-18446744073709551617").map(|e| e.bas), Some(-1));
    }

    #[test]
    fn la_borne_sature() {
        let e = lire(&"9".repeat(60)).unwrap();
        assert_eq!(e.borne, i128::MAX);
        assert_eq!(
            lire(&format!("-{}", "9".repeat(60))).unwrap().borne,
            -i128::MAX
        );
    }
}
