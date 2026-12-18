//! Ce qui passe et ce qui est refuse : les memes regles que
//! `linux/s-ouvrir-windows`, dans le meme ordre.
//!
//! Un programme Linux ne doit pas pouvoir lancer un programme Windows en
//! demandant « ouvre ceci ». On travaille sur des octets : un nom de fichier
//! Linux n'est pas forcement du texte.

use std::fmt;

/// Les fichiers qui s'executent sous Windows. La liste du script, un test les
/// compare.
const EXECUTABLES: [&str; 27] = [
    ".exe",
    ".com",
    ".bat",
    ".cmd",
    ".msi",
    ".msc",
    ".ps1",
    ".psm1",
    ".ps1xml",
    ".vbs",
    ".vbe",
    ".js",
    ".jse",
    ".wsf",
    ".wsh",
    ".lnk",
    ".scr",
    ".jar",
    ".hta",
    ".reg",
    ".cpl",
    ".url",
    ".pif",
    ".application",
    ".gadget",
    ".appref-ms",
    ".chm",
];

/// Seules ces ecritures exactes passent, comme dans le script : « Http: » est
/// refuse.
const LIENS: [&str; 6] = [
    "http://", "https://", "HTTP://", "HTTPS://", "mailto:", "MAILTO:",
];

#[derive(Debug, PartialEq)]
pub enum Refus {
    Caractere,
    Adresse(String),
    Introuvable,
    Executable,
    Conversion,
}

impl fmt::Display for Refus {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Caractere => f.write_str("caractere interdit"),
            Self::Adresse(schema) => write!(f, "adresse non permise : {schema}"),
            Self::Introuvable => f.write_str("introuvable"),
            Self::Executable => f.write_str("type de fichier qui s'execute"),
            Self::Conversion => f.write_str("chemin non converti"),
        }
    }
}

/// Ce que les regles demandent a la machine.
pub trait Systeme {
    /// Le chemin reel d'un fichier qui existe, liens symboliques suivis.
    fn reel(&self, chemin: &[u8]) -> Option<Vec<u8>>;
    /// `C:\...` vers `/mnt/c/...`.
    fn vers_linux(&self, chemin: &[u8]) -> Option<Vec<u8>>;
    /// Un chemin Linux vers sa forme Windows.
    fn vers_windows(&self, chemin: &[u8]) -> Option<Vec<u8>>;
}

/// Ce qu'il faut donner a `explorer.exe`, ou pourquoi on ne le fait pas.
/// `None` : un argument qui commence par « - », passe sans rien dire.
pub fn traiter(cible: &[u8], systeme: &impl Systeme) -> Option<Result<Vec<u8>, Refus>> {
    if cible.starts_with(b"-") {
        return None;
    }
    Some(decider(cible, systeme))
}

fn decider(cible: &[u8], systeme: &impl Systeme) -> Result<Vec<u8>, Refus> {
    if cible.iter().any(|&c| c < 0x20 || c == 0x7f || c == b'"') {
        return Err(Refus::Caractere);
    }

    let mut cible = match cible.strip_prefix(b"file://") {
        Some(reste) => chemin_de_l_url(reste),
        None => cible.to_vec(),
    };

    if let [lettre, b':', b'/' | b'\\', ..] = cible.as_slice()
        && lettre.is_ascii_alphabetic()
    {
        cible = systeme.vers_linux(&cible).ok_or(Refus::Conversion)?;
    }

    if LIENS.iter().any(|l| cible.starts_with(l.as_bytes())) {
        return Ok(cible);
    }
    if cible.first().is_some_and(u8::is_ascii_alphabetic)
        && let Some(deux_points) = cible.iter().position(|&c| c == b':')
    {
        let schema = String::from_utf8_lossy(&cible[..deux_points]).into_owned();
        return Err(Refus::Adresse(schema));
    }

    let chemin = systeme.reel(&cible).ok_or(Refus::Introuvable)?;
    let nom = comme_windows(&chemin);
    if EXECUTABLES.iter().any(|e| finit_par(nom, e)) {
        return Err(Refus::Executable);
    }
    systeme.vers_windows(&chemin).ok_or(Refus::Conversion)
}

/// Windows ignore les points et les espaces a la fin d'un nom : « x.exe. » et
/// « x.ps1 » suivi d'un espace y designent « x.exe » et « x.ps1 ». Le script
/// les laisse passer.
fn comme_windows(mut nom: &[u8]) -> &[u8] {
    while let [debut @ .., b'.' | b' '] = nom {
        nom = debut;
    }
    nom
}

fn finit_par(chemin: &[u8], extension: &str) -> bool {
    chemin
        .len()
        .checked_sub(extension.len())
        .is_some_and(|debut| chemin[debut..].eq_ignore_ascii_case(extension.as_bytes()))
}

/// Le chemin d'une adresse `file://`, comme `urlparse` puis `unquote` de Python
/// le rendent au script. `reste` est ce qui suit les deux barres.
fn chemin_de_l_url(reste: &[u8]) -> Vec<u8> {
    let fin_machine = reste
        .iter()
        .position(|&c| matches!(c, b'/' | b'?' | b'#'))
        .unwrap_or(reste.len());
    let (machine, suite) = reste.split_at(fin_machine);
    // Python echoue sur des crochets : le script ne recoit alors aucun chemin.
    if machine.iter().any(|&c| matches!(c, b'[' | b']')) {
        return Vec::new();
    }
    let fin = suite
        .iter()
        .position(|&c| matches!(c, b'?' | b'#'))
        .unwrap_or(suite.len());
    let texte = String::from_utf8_lossy(&decoder(&suite[..fin])).into_owned();
    // Le `$( )` du script perd les octets nuls et les retours a la ligne finaux.
    let mut octets: Vec<u8> = texte.into_bytes();
    octets.retain(|&c| c != 0);
    while octets.last() == Some(&b'\n') {
        octets.pop();
    }
    octets
}

/// `%41` devient « A » ; un « % » mal forme reste tel quel.
fn decoder(entree: &[u8]) -> Vec<u8> {
    let mut sortie = Vec::with_capacity(entree.len());
    let mut i = 0;
    while i < entree.len() {
        let chiffre = |j: usize| entree.get(j).and_then(|&c| char::from(c).to_digit(16));
        if entree[i] == b'%'
            && let (Some(a), Some(b)) = (chiffre(i + 1), chiffre(i + 2))
        {
            // Deux chiffres hexadecimaux tiennent toujours dans un octet.
            sortie.push((a * 16 + b) as u8);
            i += 3;
        } else {
            sortie.push(entree[i]);
            i += 1;
        }
    }
    sortie
}

#[cfg(test)]
mod essais {
    use super::*;

    /// Une machine de carton : les fichiers donnes existent, `lien.txt` mene a
    /// un programme.
    struct Carton;

    impl Systeme for Carton {
        fn reel(&self, chemin: &[u8]) -> Option<Vec<u8>> {
            match chemin {
                b"/t/lien.txt" => Some(b"/t/prog.EXE".to_vec()),
                b"/t/doc.txt" | b"/t/prog.EXE" | b"/t/sans_extension" | b"/t" => {
                    Some(chemin.to_vec())
                }
                b"/t/a\"b.txt" | b"/mnt/c/Windows/win.ini" | b"/mnt/c/Windows/notepad.exe" => {
                    Some(chemin.to_vec())
                }
                b"/t/x.exe." | b"/t/x.ps1 " | b"/t/x.EXE . ." | b"/t/x.bat.." | b"/t/doc.txt." => {
                    Some(chemin.to_vec())
                }
                b"/t/joli." => Some(b"/t/prog.EXE".to_vec()),
                _ => None,
            }
        }
        fn vers_linux(&self, chemin: &[u8]) -> Option<Vec<u8>> {
            let reste = chemin.strip_prefix(b"C:\\")?;
            let mut linux = b"/mnt/c/".to_vec();
            linux.extend(reste.iter().map(|&c| if c == b'\\' { b'/' } else { c }));
            Some(linux)
        }
        fn vers_windows(&self, chemin: &[u8]) -> Option<Vec<u8>> {
            let mut windows = b"W".to_vec();
            windows.extend_from_slice(chemin);
            Some(windows)
        }
    }

    fn essai(cible: &str) -> Result<Vec<u8>, Refus> {
        traiter(cible.as_bytes(), &Carton).expect("argument ignore")
    }

    fn ouvre(cible: &str, attendu: &str) {
        assert_eq!(essai(cible), Ok(attendu.as_bytes().to_vec()), "{cible}");
    }

    fn refuse(cible: &str, attendu: Refus) {
        assert_eq!(essai(cible), Err(attendu), "{cible}");
    }

    // Les cas releves sur le script le 2026-12-17, avec les memes reponses.

    #[test]
    fn les_liens_permis_passent_tels_quels() {
        for lien in [
            "https://example.org/a?b=1&c=2",
            "HTTPS://EXAMPLE.ORG",
            "mailto:a@example.org",
        ] {
            ouvre(lien, lien);
        }
    }

    #[test]
    fn les_autres_adresses_sont_refusees() {
        for (cible, schema) in [
            ("Http://example.org", "Http"),
            ("ftp://example.org", "ftp"),
            ("javascript:alert(1)", "javascript"),
            ("ms-settings:display", "ms-settings"),
            ("a:b", "a"),
        ] {
            refuse(cible, Refus::Adresse(schema.into()));
        }
    }

    #[test]
    fn guillemets_et_controles_sont_refuses() {
        for cible in ["https://a\"b", "https://a\nb", "/t/a\"b.txt", "a\u{7f}"] {
            refuse(cible, Refus::Caractere);
        }
    }

    #[test]
    fn fichiers() {
        ouvre("/t/doc.txt", "W/t/doc.txt");
        ouvre("/t/sans_extension", "W/t/sans_extension");
        ouvre("/t", "W/t");
        refuse("/t/prog.EXE", Refus::Executable);
        refuse("/t/lien.txt", Refus::Executable);
        refuse("/t/rien.txt", Refus::Introuvable);
        refuse("", Refus::Introuvable);
    }

    // Les deux trous du script : Windows ignore le point ou l'espace final.

    #[test]
    fn un_exe_suivi_d_un_point_est_refuse() {
        refuse("/t/x.exe.", Refus::Executable);
        refuse("file:///t/x.exe%2E", Refus::Executable);
    }

    #[test]
    fn un_ps1_suivi_d_un_espace_est_refuse() {
        refuse("/t/x.ps1 ", Refus::Executable);
        refuse("file:///t/x.ps1%20", Refus::Executable);
    }

    #[test]
    fn plusieurs_points_et_espaces_sont_refuses_aussi() {
        refuse("/t/x.EXE . .", Refus::Executable);
        refuse("/t/x.bat..", Refus::Executable);
        refuse("/t/joli.", Refus::Executable);
    }

    #[test]
    fn un_fichier_ordinaire_avec_un_point_final_passe_encore() {
        ouvre("/t/doc.txt.", "W/t/doc.txt.");
    }

    #[test]
    fn adresses_file() {
        ouvre("file:///t/doc.txt", "W/t/doc.txt");
        ouvre("file://localhost/t/doc%2Etxt?x#y", "W/t/doc.txt");
        // Comme le script : le guillemet code passe, le controle est deja fait.
        ouvre("file:///t/a%22b.txt", "W/t/a\"b.txt");
        refuse("file:///t/prog.EXE", Refus::Executable);
        refuse("file:///t/prog%2EEXE%0A", Refus::Executable);
        refuse("file://[/t/doc.txt", Refus::Introuvable);
    }

    #[test]
    fn chemins_de_windows() {
        ouvre("C:\\Windows\\win.ini", "W/mnt/c/Windows/win.ini");
        refuse("C:\\Windows\\notepad.exe", Refus::Executable);
        refuse("D:\\x", Refus::Conversion);
    }

    #[test]
    fn une_option_est_passee_sans_rien_dire() {
        assert!(traiter(b"-n", &Carton).is_none());
        assert!(traiter(b"--dry-run", &Carton).is_none());
    }

    #[test]
    fn la_liste_des_executables_est_celle_du_script() {
        // Tant que l'ancien script existe, les deux listes restent identiques.
        let script = include_str!("../../../../linux/s-ouvrir-windows");
        let du_script: Vec<&str> = script
            .split(|c: char| c.is_whitespace() || matches!(c, '|' | ')' | '\\'))
            .filter_map(|mot| mot.strip_prefix('*'))
            .filter(|mot| mot.starts_with('.'))
            .collect();
        assert_eq!(du_script, EXECUTABLES);
    }
}
