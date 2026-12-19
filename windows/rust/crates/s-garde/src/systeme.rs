//! Les vrais appels de Windows, declares a la main : le garde doit peser le
//! moins possible, et n'a besoin que de vingt-quatre fonctions.

use std::ffi::c_void;
use std::ptr::{null, null_mut};

use crate::bandeaux::Registre;
use crate::barre::{Handle, Win};
use crate::geles::{Gele, Processus};

/// `APPBARDATA`, 48 octets sous Windows 64 bits.
#[repr(C)]
struct AppBarData {
    taille: u32,
    hwnd: isize,
    rappel: u32,
    bord: u32,
    rc: [i32; 4],
    lparam: isize,
}

#[link(name = "user32")]
unsafe extern "system" {
    fn FindWindowExW(parent: isize, apres: isize, classe: *const u16, titre: *const u16) -> isize;
    fn IsWindowVisible(h: isize) -> i32;
    fn ShowWindowAsync(h: isize, commande: i32) -> i32;
    fn GetSystemMetrics(indice: i32) -> i32;
    fn SendMessageTimeoutW(
        h: isize,
        message: u32,
        wparam: usize,
        lparam: isize,
        drapeaux: u32,
        delai: u32,
        resultat: *mut usize,
    ) -> isize;
}

#[link(name = "shell32")]
unsafe extern "system" {
    fn SHAppBarMessage(message: u32, donnees: *mut AppBarData) -> usize;
}

#[link(name = "kernel32")]
unsafe extern "system" {
    fn OpenProcess(acces: u32, heritable: i32, pid: u32) -> isize;
    fn OpenMutexW(acces: u32, heritable: i32, nom: *const u16) -> isize;
    fn WaitForSingleObject(h: isize, delai: u32) -> u32;
    fn CloseHandle(h: isize) -> i32;
    fn GetProcessTimes(
        h: isize,
        creation: *mut u64,
        sortie: *mut u64,
        noyau: *mut u64,
        utilisateur: *mut u64,
    ) -> i32;
    fn AttachConsole(pid: u32) -> i32;
    fn GetStdHandle(numero: u32) -> isize;
    fn SetStdHandle(numero: u32, h: isize) -> i32;
    fn CreateFileW(
        nom: *const u16,
        acces: u32,
        partage: u32,
        securite: *const c_void,
        creation: u32,
        attributs: u32,
        modele: isize,
    ) -> isize;
}

#[link(name = "ntdll")]
unsafe extern "system" {
    fn NtResumeProcess(h: isize) -> i32;
}

#[link(name = "advapi32")]
unsafe extern "system" {
    fn RegOpenKeyExW(
        cle: isize,
        sous_cle: *const u16,
        options: u32,
        acces: u32,
        resultat: *mut isize,
    ) -> i32;
    fn RegCreateKeyExW(
        cle: isize,
        sous_cle: *const u16,
        reserve: u32,
        classe: *const u16,
        options: u32,
        acces: u32,
        securite: *const c_void,
        resultat: *mut isize,
        disposition: *mut u32,
    ) -> i32;
    fn RegCloseKey(cle: isize) -> i32;
    fn RegSetValueExW(
        cle: isize,
        nom: *const u16,
        reserve: u32,
        genre: u32,
        donnees: *const u8,
        taille: u32,
    ) -> i32;
    fn RegDeleteValueW(cle: isize, nom: *const u16) -> i32;
    fn RegDeleteKeyW(cle: isize, sous_cle: *const u16) -> i32;
    fn RegQueryValueExW(
        cle: isize,
        nom: *const u16,
        reserve: *mut u32,
        genre: *mut u32,
        donnees: *mut u8,
        taille: *mut u32,
    ) -> i32;
    fn RegQueryInfoKeyW(
        cle: isize,
        classe: *mut u16,
        taille_classe: *mut u32,
        reserve: *mut u32,
        sous_cles: *mut u32,
        plus_longue_sous_cle: *mut u32,
        plus_longue_classe: *mut u32,
        valeurs: *mut u32,
        plus_long_nom: *mut u32,
        plus_longue_valeur: *mut u32,
        securite: *mut u32,
        date: *mut u64,
    ) -> i32;
}

fn large(texte: &str) -> Vec<u16> {
    texte.encode_utf16().chain(std::iter::once(0)).collect()
}

/// Les vrais appels.
pub struct Reel;

impl Win for Reel {
    fn find_window_ex(&self, parent: Handle, apres: Handle, classe: &str) -> Handle {
        let classe = large(classe);
        // SAFETY: `classe` est une chaine terminee par zero qui vit pendant l'appel.
        unsafe { FindWindowExW(parent, apres, classe.as_ptr(), null()) }
    }

    fn est_visible(&self, h: Handle) -> bool {
        // SAFETY: un HWND invalide est refuse par Windows, pas par un plantage.
        unsafe { IsWindowVisible(h) != 0 }
    }

    fn show_window_async(&self, h: Handle, commande: i32) {
        // SAFETY: idem.
        unsafe { ShowWindowAsync(h, commande) };
    }

    fn metrique(&self, indice: i32) -> i32 {
        // SAFETY: aucun pointeur.
        unsafe { GetSystemMetrics(indice) }
    }

    fn app_bar_message(&self, numero: u32, hwnd: Handle, lparam: isize) -> usize {
        let mut d = AppBarData {
            taille: size_of::<AppBarData>() as u32,
            hwnd,
            rappel: 0,
            bord: 0,
            rc: [0; 4],
            lparam,
        };
        // SAFETY: `d` a la disposition de APPBARDATA et vit pendant l'appel.
        unsafe { SHAppBarMessage(numero, &mut d) }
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
        let mut resultat = 0usize;
        // SAFETY: `resultat` vit pendant l'appel.
        unsafe { SendMessageTimeoutW(h, message, wparam, lparam, drapeaux, delai, &mut resultat) };
    }
}

const HKEY_CURRENT_USER: isize = 0x8000_0001_u32 as i32 as isize;
const KEY_SET_VALUE: u32 = 0x0002;
const KEY_READ: u32 = 0x0002_0019;
const REG_DWORD: u32 = 4;

/// Une cle ouverte, refermee a la fin de la portee.
struct Cle(isize);

impl Drop for Cle {
    fn drop(&mut self) {
        // SAFETY: la cle vient d'une ouverture reussie, et n'est fermee qu'ici.
        unsafe { RegCloseKey(self.0) };
    }
}

fn ouvrir(chemin: &str, acces: u32) -> Option<Cle> {
    let chemin = large(chemin);
    let mut h = 0isize;
    // SAFETY: les pointeurs vivent pendant l'appel.
    let code = unsafe { RegOpenKeyExW(HKEY_CURRENT_USER, chemin.as_ptr(), 0, acces, &mut h) };
    (code == 0).then_some(Cle(h))
}

fn creer(chemin: &str) -> Option<Cle> {
    let chemin = large(chemin);
    let mut h = 0isize;
    // SAFETY: les pointeurs vivent pendant l'appel ; les options nulles sont permises.
    let code = unsafe {
        RegCreateKeyExW(
            HKEY_CURRENT_USER,
            chemin.as_ptr(),
            0,
            null(),
            0,
            KEY_SET_VALUE,
            null(),
            &mut h,
            null_mut(),
        )
    };
    (code == 0).then_some(Cle(h))
}

impl Registre for Reel {
    fn creer_cle(&mut self, chemin: &str) -> bool {
        creer(chemin).is_some()
    }

    fn poser_dword(&mut self, chemin: &str, nom: &str, valeur: u32) -> bool {
        let Some(cle) = creer(chemin) else {
            return false;
        };
        let nom = large(nom);
        // SAFETY: quatre octets lus dans `valeur`, qui vit pendant l'appel.
        let code = unsafe {
            RegSetValueExW(
                cle.0,
                nom.as_ptr(),
                0,
                REG_DWORD,
                (&raw const valeur).cast::<u8>(),
                4,
            )
        };
        code == 0
    }

    fn supprimer_valeur(&mut self, chemin: &str, nom: &str) {
        if let Some(cle) = ouvrir(chemin, KEY_SET_VALUE) {
            let nom = large(nom);
            // SAFETY: `nom` est terminee par zero.
            unsafe { RegDeleteValueW(cle.0, nom.as_ptr()) };
        }
    }

    fn compter(&self, chemin: &str) -> Option<(u32, u32)> {
        let cle = ouvrir(chemin, KEY_READ)?;
        let (mut sous_cles, mut valeurs) = (0u32, 0u32);
        // SAFETY: seuls les deux compteurs sont demandes, les autres pointeurs sont nuls.
        let code = unsafe {
            RegQueryInfoKeyW(
                cle.0,
                null_mut(),
                null_mut(),
                null_mut(),
                &mut sous_cles,
                null_mut(),
                null_mut(),
                &mut valeurs,
                null_mut(),
                null_mut(),
                null_mut(),
                null_mut(),
            )
        };
        (code == 0).then_some((sous_cles, valeurs))
    }

    fn supprimer_cle(&mut self, chemin: &str) {
        let chemin = large(chemin);
        // SAFETY: `chemin` est terminee par zero.
        unsafe { RegDeleteKeyW(HKEY_CURRENT_USER, chemin.as_ptr()) };
    }

    fn lire_dword(&self, chemin: &str, nom: &str) -> Option<u32> {
        let cle = ouvrir(chemin, KEY_READ)?;
        let nom = large(nom);
        let (mut genre, mut valeur, mut taille) = (0u32, 0u32, 4u32);
        // SAFETY: quatre octets d'ecriture au plus dans `valeur`, `taille` le dit.
        let code = unsafe {
            RegQueryValueExW(
                cle.0,
                nom.as_ptr(),
                null_mut(),
                &mut genre,
                (&raw mut valeur).cast::<u8>(),
                &mut taille,
            )
        };
        (code == 0 && genre == REG_DWORD).then_some(valeur)
    }
}

const PROCESS_SUSPEND_RESUME: u32 = 0x0800;
const PROCESS_QUERY_LIMITED_INFORMATION: u32 = 0x1000;

/// Un processus ouvert, referme a la fin de la portee. Tant qu'il est ouvert,
/// Windows ne redonne pas son numero a un autre.
struct Ouvert(isize);

impl Drop for Ouvert {
    fn drop(&mut self) {
        // SAFETY: le handle vient d'une ouverture reussie, et n'est ferme qu'ici.
        unsafe { CloseHandle(self.0) };
    }
}

/// Ouvre le processus, seulement s'il est ne a l'heure notee.
fn ouvrir_le_meme(g: Gele, acces: u32) -> Option<Ouvert> {
    // SAFETY: aucun pointeur.
    let h = unsafe { OpenProcess(acces | PROCESS_QUERY_LIMITED_INFORMATION, 0, g.pid) };
    if h == 0 {
        return None;
    }
    let ouvert = Ouvert(h);
    let (mut ne, mut a, mut b, mut c) = (0u64, 0u64, 0u64, 0u64);
    // SAFETY: quatre FILETIME (deux mots de 32 bits, le bas d'abord : un u64) qui
    // vivent pendant l'appel.
    let lu = unsafe { GetProcessTimes(ouvert.0, &mut ne, &mut a, &mut b, &mut c) };
    (lu != 0 && ne == g.naissance).then_some(ouvert)
}

impl Processus for Reel {
    fn est_la(&self, g: Gele) -> bool {
        ouvrir_le_meme(g, 0).is_some()
    }

    fn reveiller(&self, g: Gele) -> bool {
        // SAFETY: le handle porte le droit demande et vit pendant l'appel.
        ouvrir_le_meme(g, PROCESS_SUSPEND_RESUME)
            .is_some_and(|p| unsafe { NtResumeProcess(p.0) } >= 0)
    }
}

const SYNCHRONIZE: u32 = 0x0010_0000;
const WAIT_TIMEOUT: u32 = 258;
const INFINI: u32 = 0xFFFF_FFFF;

/// Attend la fin du processus. `false` : on n'a pas pu l'ouvrir (deja fini, ou
/// refuse) ; le garde rend alors tout de suite, comme celui de Python.
pub fn attendre_la_fin(pid: u32) -> bool {
    // SAFETY: aucun pointeur ; le handle est ferme apres l'attente.
    unsafe {
        let h = OpenProcess(SYNCHRONIZE, 0, pid);
        if h == 0 {
            return false;
        }
        WaitForSingleObject(h, INFINI);
        CloseHandle(h);
    }
    true
}

pub fn processus_en_cours(pid: u32) -> bool {
    // SAFETY: idem.
    unsafe {
        let h = OpenProcess(SYNCHRONIZE, 0, pid);
        if h == 0 {
            return false;
        }
        let en_cours = WaitForSingleObject(h, 0) == WAIT_TIMEOUT;
        CloseHandle(h);
        en_cours
    }
}

/// Constellation tient le verrou `S.Constellation` tant qu'elle tourne. On
/// l'ouvre sans le creer : le regarder ne change rien.
pub fn constellation_ouverte() -> bool {
    let nom = large("S.Constellation");
    // SAFETY: `nom` est terminee par zero.
    unsafe {
        let h = OpenMutexW(SYNCHRONIZE, 0, nom.as_ptr());
        if h == 0 {
            return false;
        }
        CloseHandle(h);
    }
    true
}

/// Le programme n'a pas de fenetre de console : pour parler a celle qui l'a
/// lance, on s'y rattache, sauf si la sortie va deja quelque part.
pub fn rattacher_la_console() {
    const SORTIE: u32 = -11i32 as u32;
    const ERREUR: u32 = -12i32 as u32;
    // SAFETY: appels sans pointeur retenu ; `nom` vit pendant l'appel.
    unsafe {
        let actuel = GetStdHandle(SORTIE);
        if actuel != 0 && actuel != -1 {
            return;
        }
        if AttachConsole(u32::MAX) == 0 {
            return;
        }
        let nom = large("CONOUT$");
        let h = CreateFileW(nom.as_ptr(), 0xC000_0000, 3, null(), 3, 0, 0);
        if h != -1 {
            SetStdHandle(SORTIE, h);
            SetStdHandle(ERREUR, h);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn la_structure_a_la_taille_de_windows() {
        assert_eq!(size_of::<AppBarData>(), 48);
        assert_eq!(std::mem::offset_of!(AppBarData, lparam), 40);
    }

    #[test]
    fn lecture_seule_sur_le_vrai_windows() {
        // Aucun de ces appels ne change quoi que ce soit.
        let w = Reel;
        assert!(w.metrique(0) > 0, "la largeur de l'ecran");
        assert!(!crate::barre::barres(&w).is_empty(), "Windows a une barre");
        let _ = crate::barre::visible(&w);
        let _ = crate::barre::icones_visibles(&w);
        let _ = crate::barre::message(&w, crate::barre::ABM_GETSTATE, 0);
        assert!(processus_en_cours(std::process::id()));
        assert!(!processus_en_cours(u32::MAX));
        // WM_NULL, sans effet, a la fenetre du bureau : le vrai appel de montrer_icones.
        if let Some(vue) = crate::barre::vue_du_bureau(&w) {
            w.send_message_timeout(vue, 0, 0, 0, 2, 3000);
        }
    }

    #[link(name = "ntdll")]
    unsafe extern "system" {
        fn NtSuspendProcess(h: isize) -> i32;
    }

    #[test]
    fn fige_puis_reveille_un_vrai_processus() {
        use std::process::{Command, Stdio};
        use std::time::{Duration, Instant};

        // Un programme a nous, qui finit seul en une seconde s'il n'est pas fige.
        let mut enfant = Command::new("ping.exe")
            .args(["-n", "2", "127.0.0.1"])
            .stdout(Stdio::null())
            .spawn()
            .unwrap();
        let pid = enfant.id();
        let mut ne = 0u64;
        // SAFETY: le processus est a nous ; les pointeurs vivent pendant l'appel.
        unsafe {
            let h = OpenProcess(
                PROCESS_SUSPEND_RESUME | PROCESS_QUERY_LIMITED_INFORMATION,
                0,
                pid,
            );
            assert_ne!(h, 0);
            let (mut a, mut b, mut c) = (0u64, 0u64, 0u64);
            assert_ne!(GetProcessTimes(h, &mut ne, &mut a, &mut b, &mut c), 0);
            assert!(NtSuspendProcess(h) >= 0);
            CloseHandle(h);
        }
        let g = Gele { pid, naissance: ne };
        let un_autre = Gele {
            naissance: ne + 1,
            ..g
        };
        assert!(Reel.est_la(g));
        assert!(!Reel.est_la(un_autre));
        assert!(
            !Reel.reveiller(un_autre),
            "une autre naissance : on n'y touche pas"
        );
        std::thread::sleep(Duration::from_millis(2500));
        assert!(enfant.try_wait().unwrap().is_none(), "il est bien fige");

        assert!(Reel.reveiller(g));
        assert!(Reel.reveiller(g), "deux fois : sans effet de plus");
        let debut = Instant::now();
        while enfant.try_wait().unwrap().is_none() {
            if debut.elapsed() > Duration::from_secs(10) {
                enfant.kill().unwrap();
                panic!("toujours fige");
            }
            std::thread::sleep(Duration::from_millis(50));
        }
        assert!(!Reel.est_la(Gele { pid: u32::MAX, ..g }));
    }

    #[test]
    fn le_registre_dans_une_cle_d_essai() {
        let mut r = Reel;
        let base = format!(r"Software\S-essai\garde-test-{}", std::process::id());
        let sous = format!(r"{base}\a\b");
        assert!(r.poser_dword(&sous, "ShowBanner", 7));
        assert_eq!(r.lire_dword(&sous, "ShowBanner"), Some(7));
        assert_eq!(r.compter(&sous), Some((0, 1)));
        assert_eq!(r.compter(&format!(r"{base}\a")), Some((1, 0)));
        // Une cle qui porte une sous-cle ne s'efface pas.
        r.supprimer_cle(&format!(r"{base}\a"));
        assert!(r.compter(&format!(r"{base}\a")).is_some());
        r.supprimer_valeur(&sous, "ShowBanner");
        assert_eq!(r.lire_dword(&sous, "ShowBanner"), None);
        assert_eq!(r.compter(&sous), Some((0, 0)));
        r.supprimer_cle(&sous);
        r.supprimer_cle(&format!(r"{base}\a"));
        r.supprimer_cle(&base);
        assert_eq!(r.compter(&base), None);
        assert_eq!(r.lire_dword(&sous, "ShowBanner"), None);
        r.supprimer_cle(r"Software\S-essai");
    }
}
