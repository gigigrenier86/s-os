//! Les vrais appels de Windows, declares a la main (aucune bibliotheque), et le
//! `Monde` qui s'en sert. Rien ici ne decide : `liberer::executer` decide.

use std::ffi::c_void;
use std::os::windows::process::CommandExt;
use std::path::PathBuf;
use std::process::{Child, Command, Stdio};
use std::ptr::null;
use std::time::{Duration, Instant};

use crate::etat::{self, Processus};
use crate::liberer::{APP, Monde};

const CREATE_NO_WINDOW: u32 = 0x0800_0000;

/// `MEMORYSTATUSEX`, 64 octets.
#[repr(C)]
struct MemoireEtat {
    taille: u32,
    charge: u32,
    totale: u64,
    libre: u64,
    echange_total: u64,
    echange_libre: u64,
    virtuelle_totale: u64,
    virtuelle_libre: u64,
    etendue: u64,
}

/// `PROCESSENTRY32W`, 568 octets sous Windows 64 bits.
#[repr(C)]
struct Entree {
    taille: u32,
    usage: u32,
    pid: u32,
    tas: usize,
    module: u32,
    fils: u32,
    parent: u32,
    priorite: i32,
    drapeaux: u32,
    nom: [u16; 260],
}

#[link(name = "user32")]
unsafe extern "system" {
    fn MessageBoxW(fenetre: isize, texte: *const u16, titre: *const u16, drapeaux: u32) -> i32;
}

#[link(name = "kernel32")]
unsafe extern "system" {
    fn GlobalMemoryStatusEx(etat: *mut MemoireEtat) -> i32;
    fn CreateToolhelp32Snapshot(drapeaux: u32, pid: u32) -> isize;
    fn Process32FirstW(cliche: isize, entree: *mut Entree) -> i32;
    fn Process32NextW(cliche: isize, entree: *mut Entree) -> i32;
    fn OpenMutexW(acces: u32, heritable: i32, nom: *const u16) -> isize;
    fn CloseHandle(h: isize) -> i32;
    fn AttachConsole(pid: u32) -> i32;
    fn GetStdHandle(numero: u32) -> isize;
    fn SetStdHandle(numero: u32, h: isize) -> i32;
    fn GetConsoleMode(h: isize, mode: *mut u32) -> i32;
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

fn large(texte: &str) -> Vec<u16> {
    texte.encode_utf16().chain(std::iter::once(0)).collect()
}

/// La liste des processus : nom normalise -> combien.
pub fn processus() -> Processus {
    let mut vus = Processus::new();
    // SAFETY: `entree` est une structure Windows complete dont la taille est dite ;
    // le cliche est ferme avant de sortir.
    unsafe {
        let cliche = CreateToolhelp32Snapshot(0x2, 0);
        if cliche == 0 || cliche == -1 {
            return vus;
        }
        let mut e: Entree = std::mem::zeroed();
        e.taille = size_of::<Entree>() as u32;
        let mut ok = Process32FirstW(cliche, &mut e);
        while ok != 0 {
            let fin = e.nom.iter().position(|&c| c == 0).unwrap_or(e.nom.len());
            *vus.entry(etat::nom(&String::from_utf16_lossy(&e.nom[..fin])))
                .or_insert(0) += 1;
            ok = Process32NextW(cliche, &mut e);
        }
        CloseHandle(cliche);
    }
    vus
}

pub fn memoire_libre_mo() -> u64 {
    // SAFETY: structure complete, taille dite.
    unsafe {
        let mut m: MemoireEtat = std::mem::zeroed();
        m.taille = size_of::<MemoireEtat>() as u32;
        if GlobalMemoryStatusEx(&mut m) == 0 {
            return 0;
        }
        m.libre / (1024 * 1024)
    }
}

/// Le verrou de Constellation, ouvert sans etre cree.
pub fn constellation_tourne() -> bool {
    let nom = large("S.Constellation");
    // SAFETY: `nom` est terminee par zero.
    unsafe {
        let h = OpenMutexW(0x0010_0000, 0, nom.as_ptr()); // SYNCHRONIZE
        if h == 0 {
            return false;
        }
        CloseHandle(h);
    }
    true
}

pub fn boite(texte: &str, question: bool) -> bool {
    // MB_YESNO | MB_ICONQUESTION | MB_DEFBUTTON2 (« Non ») | MB_TOPMOST
    // ou MB_OK | MB_ICONINFORMATION | MB_TOPMOST
    let drapeaux = if question {
        0x4 | 0x20 | 0x100 | 0x4_0000
    } else {
        0x40 | 0x4_0000
    };
    let (texte, titre) = (large(texte), large("Libérer la mémoire"));
    // SAFETY: deux chaines terminees par zero, qui vivent pendant l'appel.
    let reponse = unsafe { MessageBoxW(0, texte.as_ptr(), titre.as_ptr(), drapeaux) };
    reponse == 6 // IDYES
}

/// Le programme n'a pas de fenetre de console. Lance depuis un terminal, on s'y
/// rattache pour y ecrire. Vrai si la sortie est une console (comme `isatty`) ;
/// faux si elle va dans un fichier, un tube, ou nulle part (raccourci).
pub fn console_disponible() -> bool {
    const SORTIE: u32 = -11i32 as u32;
    const ERREUR: u32 = -12i32 as u32;
    // SAFETY: appels sans pointeur retenu ; `nom` vit pendant l'appel.
    unsafe {
        let mut h = GetStdHandle(SORTIE);
        if h == 0 || h == -1 {
            if AttachConsole(u32::MAX) == 0 {
                return false;
            }
            let nom = large("CONOUT$");
            let n = CreateFileW(nom.as_ptr(), 0xC000_0000, 3, null(), 3, 0, 0);
            if n == -1 {
                return false;
            }
            SetStdHandle(SORTIE, n);
            SetStdHandle(ERREUR, n);
            h = n;
        }
        let mut mode = 0u32;
        GetConsoleMode(h, &mut mode) != 0
    }
}

pub fn chemin_wsa() -> Option<PathBuf> {
    let base = std::env::var_os("LOCALAPPDATA")?;
    let p = PathBuf::from(base)
        .join("Microsoft")
        .join("WindowsApps")
        .join("WsaClient.exe");
    p.exists().then_some(p)
}

/// Une commande d'arret : sans fenetre, sans sortie.
pub fn arret(programme: impl AsRef<std::ffi::OsStr>, argument: &str) -> Command {
    let mut c = Command::new(programme);
    c.arg(argument)
        .creation_flags(CREATE_NO_WINDOW)
        .stdout(Stdio::null())
        .stderr(Stdio::null());
    c
}

fn attendre_un(enfant: &mut Child, delai: Duration) -> bool {
    let fin = Instant::now() + delai;
    loop {
        if let Ok(Some(_)) = enfant.try_wait() {
            return true;
        }
        if Instant::now() >= fin {
            return false;
        }
        std::thread::sleep(Duration::from_millis(50));
    }
}

/// Lance les arrets ensemble et attend leur fin, jamais plus de `limite` (une
/// seconde au moins pour chacun). Ce qui n'a pas fini est tue. Une commande qui ne
/// demarre pas est laissee de cote : la suite dira que la machine tourne encore.
pub fn arreter(commandes: Vec<Command>, limite: Duration) {
    let mut enfants: Vec<Child> = commandes
        .into_iter()
        .filter_map(|mut c| c.spawn().ok())
        .collect();
    let fin = Instant::now() + limite;
    for e in &mut enfants {
        let reste = fin.saturating_duration_since(Instant::now());
        if !attendre_un(e, reste.max(Duration::from_secs(1))) {
            let _ = e.kill();
            let _ = e.wait();
        }
    }
}

/// Windows rend la memoire un peu apres l'arret : on attend que les machines
/// virtuelles aient disparu (`limite` au plus), en regardant toutes les `pas`.
pub fn attendre_les_vm(mut encore: impl FnMut() -> bool, limite: Duration, pas: Duration) {
    let fin = Instant::now() + limite;
    while Instant::now() < fin {
        if !encore() {
            break;
        }
        std::thread::sleep(pas);
    }
}

pub struct Reel;

impl Monde for Reel {
    fn processus(&self) -> Processus {
        processus()
    }
    fn memoire_libre_mo(&self) -> u64 {
        memoire_libre_mo()
    }
    fn constellation_tourne(&self) -> bool {
        constellation_tourne()
    }
    fn boite(&self, texte: &str, question: bool) -> bool {
        boite(texte, question)
    }
    fn deposer(&self, titre: &str, corps: &str) {
        let Some(place) = s_boite::dossier() else {
            return;
        };
        let message = s_proto::Message::nouveau(APP, titre, corps);
        let _ = s_boite::deposer_dans(&place, &message);
    }
    fn eteindre(&self, avec_android: bool, avec_linux: bool) {
        let mut commandes = Vec::new();
        if avec_android && let Some(wsa) = chemin_wsa() {
            commandes.push(arret(wsa, "/shutdown"));
        }
        if avec_linux {
            commandes.push(arret("wsl.exe", "--shutdown"));
        }
        arreter(commandes, Duration::from_secs(60));
        attendre_les_vm(
            || {
                let e = etat::etat(&processus());
                (avec_linux && e.linux) || (avec_android && e.android)
            },
            Duration::from_secs(45),
            Duration::from_secs(1),
        );
        std::thread::sleep(Duration::from_secs(2));
    }
    fn afficher(&self, texte: &str) {
        println!("{texte}");
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn les_structures_ont_la_taille_de_windows() {
        assert_eq!(size_of::<MemoireEtat>(), 64);
        assert_eq!(size_of::<Entree>(), 568);
    }

    #[test]
    fn lecture_seule_sur_le_vrai_windows() {
        // Aucun de ces appels ne change quoi que ce soit.
        let vus = processus();
        let moi = std::env::current_exe().unwrap();
        let moi = etat::nom(&moi.file_name().unwrap().to_string_lossy());
        assert!(
            vus.contains_key(&moi),
            "ce programme manque a la liste : {moi}"
        );
        assert!(memoire_libre_mo() > 0);
        let _ = constellation_tourne();
        let _ = chemin_wsa();
    }

    #[test]
    fn arreter_attend_ce_qui_finit_et_tue_ce_qui_traine() {
        let cmd = |args: &[&str]| {
            let mut c = Command::new("cmd");
            c.args(args)
                .creation_flags(CREATE_NO_WINDOW)
                .stdout(Stdio::null());
            c
        };
        // Une commande qui finit seule : on n'attend pas la limite.
        let debut = Instant::now();
        arreter(vec![cmd(&["/c", "exit", "0"])], Duration::from_secs(20));
        assert!(debut.elapsed() < Duration::from_secs(10));
        // Une commande qui ne finit pas : tuee a la limite (une seconde au moins).
        let debut = Instant::now();
        arreter(
            vec![cmd(&["/c", "ping", "-n", "60", "127.0.0.1", ">", "nul"])],
            Duration::from_secs(1),
        );
        let duree = debut.elapsed();
        assert!(duree >= Duration::from_secs(1), "{duree:?}");
        assert!(duree < Duration::from_secs(10), "{duree:?}");
        // Une commande qui n'existe pas : pas de panique, on continue.
        arreter(
            vec![arret("programme-qui-n-existe-pas.exe", "/x")],
            Duration::from_secs(1),
        );
    }

    #[test]
    fn attendre_les_vm_s_arrete_des_qu_elles_ont_disparu() {
        let mut appels = 0;
        attendre_les_vm(
            || {
                appels += 1;
                appels < 3
            },
            Duration::from_secs(5),
            Duration::from_millis(10),
        );
        assert_eq!(appels, 3);
        // Qui ne disparait jamais : s'arrete a la limite.
        let debut = Instant::now();
        attendre_les_vm(
            || true,
            Duration::from_millis(200),
            Duration::from_millis(20),
        );
        assert!(debut.elapsed() < Duration::from_secs(2));
    }

    #[test]
    fn une_chaine_large_finit_par_zero() {
        assert_eq!(large("a"), vec![97, 0]);
    }
}
