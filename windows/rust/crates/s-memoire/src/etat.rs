//! Ce qui tourne, d'apres la liste des processus de Windows : `processus()`,
//! `etat()` et `en_go()` de `liberer_memoire.py`.

use std::collections::HashMap;

/// Nom en minuscules, sans « .exe » : les processus des machines virtuelles
/// (`vmmemWSL`, `vmmemWSA`) n'en portent pas dans la liste de Windows, les autres oui.
pub fn nom(brut: &str) -> String {
    let bas = brut.to_lowercase();
    match bas.strip_suffix(".exe") {
        Some(sans) => sans.to_string(),
        None => bas,
    }
}

/// Nom normalise (voir `nom`) -> nombre de processus qui le portent.
pub type Processus = HashMap<String, usize>;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub struct Etat {
    pub linux: bool,
    pub android: bool,
    /// Une fenetre Linux (WSLg) vit dans `msrdc.exe` ; un terminal ou un
    /// programme lance par Constellation, dans un `wsl.exe`.
    pub linux_ouvert: bool,
    /// `WsaClient.exe` porte les fenetres des applications Android.
    pub android_ouvert: bool,
}

pub fn etat(vus: &Processus) -> Etat {
    let a = |n: &str| vus.contains_key(n);
    let linux = a("vmmemwsl");
    let android = a("vmmemwsa") || a("wsaservice");
    Etat {
        linux,
        android,
        linux_ouvert: linux && (a("msrdc") || a("wsl")),
        android_ouvert: android && a("wsaclient"),
    }
}

/// « 1,5 Go » au-dela de 1024 Mo, sinon « 800 Mo ».
pub fn en_go(mo: u64) -> String {
    if mo >= 1024 {
        format!("{:.1} Go", mo as f64 / 1024.0).replace('.', ",")
    } else {
        format!("{mo} Mo")
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn vus(noms: &[&str]) -> Processus {
        noms.iter().map(|n| (nom(n), 1)).collect()
    }

    #[test]
    fn le_nom_perd_son_exe_et_ses_majuscules() {
        assert_eq!(nom("vmmemWSL"), "vmmemwsl");
        assert_eq!(nom("WsaClient.exe"), "wsaclient");
        assert_eq!(nom("MSRDC.EXE"), "msrdc");
        assert_eq!(nom("a.exe.exe"), "a.exe");
        assert_eq!(nom(".exe"), "");
    }

    #[test]
    fn rien_ne_tourne() {
        assert_eq!(
            etat(&vus(&["explorer.exe", "msrdc.exe", "wsl.exe"])),
            Etat::default()
        );
    }

    #[test]
    fn linux_seul_puis_ouvert() {
        let e = etat(&vus(&["vmmemWSL"]));
        assert!(e.linux && !e.linux_ouvert && !e.android);
        assert!(etat(&vus(&["vmmemWSL", "msrdc.exe"])).linux_ouvert);
        assert!(etat(&vus(&["vmmemWSL", "wsl.exe"])).linux_ouvert);
    }

    #[test]
    fn android_par_l_un_ou_l_autre_des_deux_noms() {
        assert!(etat(&vus(&["vmmemWSA"])).android);
        assert!(etat(&vus(&["WsaService.exe"])).android);
        assert!(!etat(&vus(&["WsaClient.exe"])).android);
        assert!(etat(&vus(&["WsaService.exe", "WsaClient.exe"])).android_ouvert);
        assert!(!etat(&vus(&["WsaService.exe"])).android_ouvert);
    }

    #[test]
    fn en_go_comme_python() {
        assert_eq!(en_go(0), "0 Mo");
        assert_eq!(en_go(1023), "1023 Mo");
        assert_eq!(en_go(1024), "1,0 Go");
        assert_eq!(en_go(1536), "1,5 Go");
        assert_eq!(en_go(3891), "3,8 Go");
        // Les cas exactement a mi-chemin (1,25 et 1,75 Go) : Python arrondit au pair.
        assert_eq!(en_go(1280), "1,2 Go");
        assert_eq!(en_go(1792), "1,8 Go");
    }
}
