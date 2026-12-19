//! Les appels de Windows, declares a la main (aucune bibliotheque). Tout est en
//! lecture : rien n'est lance, resolu ni modifie.
//!
//! - les programmes : le dossier des applications (`shell:AppsFolder`), celui que
//!   lit `Get-StartApps` ;
//! - les raccourcis : `IShellLinkW`, ce que `WScript.Shell` emploie en dessous.

use std::cmp::Ordering;
use std::ffi::c_void;
use std::fs;
use std::os::windows::ffi::OsStrExt;
use std::os::windows::fs::MetadataExt;
use std::path::{Path, PathBuf};
use std::ptr::{null, null_mut};

use crate::{Programme, Raccourci, dernier_du_nom, nom_de_raccourci, trier};

#[repr(C)]
struct Guid(u32, u16, u16, [u8; 8]);

const CLSID_SHELL_LINK: Guid = Guid(0x0002_1401, 0, 0, [0xC0, 0, 0, 0, 0, 0, 0, 0x46]);
const IID_SHELL_LINK_W: Guid = Guid(0x0002_14F9, 0, 0, [0xC0, 0, 0, 0, 0, 0, 0, 0x46]);
const IID_PERSIST_FILE: Guid = Guid(0x0000_010B, 0, 0, [0xC0, 0, 0, 0, 0, 0, 0, 0x46]);
const IID_SHELL_ITEM: Guid = Guid(
    0x4382_6D1E,
    0xE718,
    0x42EE,
    [0xBC, 0x55, 0xA1, 0xE2, 0x61, 0xC3, 0x7B, 0xFE],
);
const IID_ENUM_SHELL_ITEMS: Guid = Guid(
    0x7062_9033,
    0xE363,
    0x4A28,
    [0xA5, 0x67, 0x0D, 0xB7, 0x80, 0x06, 0xE6, 0xD7],
);
const BHID_ENUM_ITEMS: Guid = Guid(
    0x94F6_0519,
    0x2850,
    0x4924,
    [0xAA, 0x5A, 0xD1, 0x5E, 0x84, 0x86, 0x80, 0x39],
);

const DOSSIER_DES_APPLICATIONS: &str = "shell:::{4234d49b-0245-4df3-b780-3893943456e1}";
const COINIT_APARTMENTTHREADED: u32 = 0x2;
const CLSCTX_INPROC_SERVER: u32 = 0x1;
const SIGDN_NORMALDISPLAY: u32 = 0;
const SIGDN_PARENTRELATIVEPARSING: u32 = 0x8001_8001;
const NORM_IGNORECASE: u32 = 0x1;
const FILE_ATTRIBUTE_HIDDEN: u32 = 0x2;
/// Les dossiers du menu ont deux ou trois niveaux ; au-dela, un lien tourne en rond.
const PROFONDEUR_MAX: usize = 12;
/// Assez pour les arguments les plus longs qu'un raccourci peut porter.
const TAMPON: usize = 32_768;

#[link(name = "ole32")]
unsafe extern "system" {
    fn CoInitializeEx(reserve: *const c_void, mode: u32) -> i32;
    fn CoCreateInstance(
        clsid: *const Guid,
        dehors: *const c_void,
        contexte: u32,
        iid: *const Guid,
        sortie: *mut *mut c_void,
    ) -> i32;
    fn CoTaskMemFree(p: *const c_void);
}

#[link(name = "shell32")]
unsafe extern "system" {
    fn SHCreateItemFromParsingName(
        nom: *const u16,
        liaison: *const c_void,
        iid: *const Guid,
        sortie: *mut *mut c_void,
    ) -> i32;
}

#[link(name = "kernel32")]
unsafe extern "system" {
    fn CompareStringEx(
        langue: *const u16,
        drapeaux: u32,
        a: *const u16,
        longueur_a: i32,
        b: *const u16,
        longueur_b: i32,
        version: *const c_void,
        reserve: *const c_void,
        parametre: isize,
    ) -> i32;
}

/// Un objet de Windows (COM), rendu quand on le lache.
struct Objet(*mut c_void);

impl Drop for Objet {
    fn drop(&mut self) {
        // SAFETY: l'objet est vivant et nous en tenons une reference ; `Release`
        // est la troisieme methode de toute interface COM.
        unsafe {
            let rendre: unsafe extern "system" fn(*mut c_void) -> u32 = self.methode(2);
            rendre(self.0);
        }
    }
}

impl Objet {
    fn neuf(code: i32, p: *mut c_void) -> Result<Objet, i32> {
        if code < 0 {
            Err(code)
        } else if p.is_null() {
            Err(-1)
        } else {
            Ok(Objet(p))
        }
    }

    /// La methode numero `n` de l'interface.
    ///
    /// # Safety
    /// `F` doit etre la signature exacte de cette methode.
    unsafe fn methode<F: Copy>(&self, n: usize) -> F {
        const { assert!(size_of::<F>() == size_of::<*const c_void>()) };
        // SAFETY: un objet COM commence par l'adresse de la table de ses methodes ;
        // l'appelant garantit que la methode `n` existe et a la signature `F`.
        unsafe {
            let table = *self.0.cast::<*const *const c_void>();
            std::mem::transmute_copy(&*table.add(n))
        }
    }

    /// `QueryInterface`.
    fn aussi(&self, iid: &Guid) -> Result<Objet, i32> {
        let mut p = null_mut();
        // SAFETY: premiere methode de toute interface COM.
        let code = unsafe {
            let f: unsafe extern "system" fn(*mut c_void, *const Guid, *mut *mut c_void) -> i32 =
                self.methode(0);
            f(self.0, iid, &mut p)
        };
        Objet::neuf(code, p)
    }

    /// `IShellItem::GetDisplayName`.
    fn nom(&self, forme: u32) -> Result<String, i32> {
        let mut p: *mut u16 = null_mut();
        // SAFETY: sixieme methode d'`IShellItem` ; le texte rendu finit par un zero
        // et nous appartient : on le copie puis on le libere.
        unsafe {
            let f: unsafe extern "system" fn(*mut c_void, u32, *mut *mut u16) -> i32 =
                self.methode(5);
            let code = f(self.0, forme, &mut p);
            if code < 0 || p.is_null() {
                return Err(code);
            }
            let mut n = 0;
            while *p.add(n) != 0 {
                n += 1;
            }
            let t = String::from_utf16_lossy(std::slice::from_raw_parts(p, n));
            CoTaskMemFree(p.cast());
            Ok(t)
        }
    }
}

fn large(texte: impl AsRef<std::ffi::OsStr>) -> Vec<u16> {
    texte.as_ref().encode_wide().chain([0]).collect()
}

fn jusqu_au_zero(t: &[u16]) -> String {
    let n = t.iter().position(|c| *c == 0).unwrap_or(t.len());
    String::from_utf16_lossy(&t[..n])
}

/// L'ordre de Windows dans la langue de l'utilisateur, sans la casse : c'est la
/// comparaison de `Sort-Object` et des tables de PowerShell.
pub fn comparer(a: &str, b: &str) -> Ordering {
    let (la, lb): (Vec<u16>, Vec<u16>) = (a.encode_utf16().collect(), b.encode_utf16().collect());
    let (Ok(na), Ok(nb)) = (i32::try_from(la.len()), i32::try_from(lb.len())) else {
        return a.cmp(b);
    };
    // SAFETY: deux tampons valides dont la longueur est dite ; langue nulle = celle
    // de l'utilisateur.
    let r = unsafe {
        CompareStringEx(
            null(),
            NORM_IGNORECASE,
            la.as_ptr(),
            na,
            lb.as_ptr(),
            nb,
            null(),
            null(),
            0,
        )
    };
    match r {
        1 => Ordering::Less,
        2 => Ordering::Equal,
        3 => Ordering::Greater,
        _ => a.cmp(b),
    }
}

/// A appeler une fois, avant tout le reste.
pub fn preparer() -> Result<(), i32> {
    // SAFETY: premier appel COM de ce fil. Le programme finit aussitot apres la
    // liste : Windows rend tout a sa sortie.
    let code = unsafe { CoInitializeEx(null(), COINIT_APARTMENTTHREADED) };
    if code < 0 { Err(code) } else { Ok(()) }
}

/// Les programmes du dossier des applications : nom et identifiant.
fn applications() -> Result<Vec<Programme>, i32> {
    let nom = large(DOSSIER_DES_APPLICATIONS);
    let mut p = null_mut();
    // SAFETY: le nom finit par un zero ; l'interface rendue est un `IShellItem`.
    let code =
        unsafe { SHCreateItemFromParsingName(nom.as_ptr(), null(), &IID_SHELL_ITEM, &mut p) };
    let dossier = Objet::neuf(code, p)?;

    let mut p = null_mut();
    // SAFETY: quatrieme methode d'`IShellItem`, `BindToHandler`.
    let code = unsafe {
        let f: unsafe extern "system" fn(
            *mut c_void,
            *const c_void,
            *const Guid,
            *const Guid,
            *mut *mut c_void,
        ) -> i32 = dossier.methode(3);
        f(
            dossier.0,
            null(),
            &BHID_ENUM_ITEMS,
            &IID_ENUM_SHELL_ITEMS,
            &mut p,
        )
    };
    let liste = Objet::neuf(code, p)?;

    let mut vus = Vec::new();
    loop {
        let (mut p, mut pris) = (null_mut(), 0u32);
        // SAFETY: quatrieme methode d'`IEnumShellItems`, `Next`, pour un element.
        let code = unsafe {
            let f: unsafe extern "system" fn(*mut c_void, u32, *mut *mut c_void, *mut u32) -> i32 =
                liste.methode(3);
            f(liste.0, 1, &mut p, &mut pris)
        };
        if code < 0 {
            return Err(code);
        }
        if code != 0 || pris == 0 {
            return Ok(vus);
        }
        let element = Objet::neuf(code, p)?;
        vus.push(Programme {
            nom: element.nom(SIGDN_NORMALDISPLAY)?,
            appid: element.nom(SIGDN_PARENTRELATIVEPARSING)?,
            raccourci: None,
        });
    }
}

/// Les `.lnk` sous `dossier`, comme `Get-ChildItem -Recurse` : les fichiers du
/// dossier, puis ses sous-dossiers ; rien de ce qui est cache.
fn chercher(dossier: &Path, profondeur: usize, vus: &mut Vec<(String, PathBuf)>) {
    let Ok(entrees) = fs::read_dir(dossier) else {
        return;
    };
    let mut sous_dossiers = Vec::new();
    for e in entrees.flatten() {
        let Ok(m) = e.metadata() else { continue };
        if m.file_attributes() & FILE_ATTRIBUTE_HIDDEN != 0 {
            continue;
        }
        if e.path().is_dir() {
            sous_dossiers.push(e.path());
        } else if let Some(nom) = nom_de_raccourci(&e.file_name().to_string_lossy()) {
            vus.push((nom.to_string(), e.path()));
        }
    }
    if profondeur < PROFONDEUR_MAX {
        for d in sous_dossiers {
            chercher(&d, profondeur + 1, vus);
        }
    }
}

pub fn raccourcis_sous(dossiers: &[PathBuf]) -> Vec<(String, PathBuf)> {
    let mut vus = Vec::new();
    for d in dossiers {
        chercher(d, 0, &mut vus);
    }
    vus
}

/// Les deux menus Demarrer : celui de tous les comptes, puis celui du compte.
fn menus() -> Vec<PathBuf> {
    ["ProgramData", "APPDATA"]
        .iter()
        .filter_map(std::env::var_os)
        .map(|d| Path::new(&d).join(r"Microsoft\Windows\Start Menu\Programs"))
        .collect()
}

/// Lit un raccourci. Illisible, il donne trois champs vides.
pub fn lire_raccourci(chemin: &Path) -> Raccourci {
    ouvrir_raccourci(chemin).unwrap_or_default()
}

fn ouvrir_raccourci(chemin: &Path) -> Result<Raccourci, i32> {
    let mut p = null_mut();
    // SAFETY: cree un `ShellLink` et demande son interface `IShellLinkW`.
    let code = unsafe {
        CoCreateInstance(
            &CLSID_SHELL_LINK,
            null(),
            CLSCTX_INPROC_SERVER,
            &IID_SHELL_LINK_W,
            &mut p,
        )
    };
    let lien = Objet::neuf(code, p)?;
    let fichier = lien.aussi(&IID_PERSIST_FILE)?;
    let nom = large(chemin);
    // SAFETY: sixieme methode d'`IPersistFile`, `Load`, en lecture seule.
    let code = unsafe {
        let f: unsafe extern "system" fn(*mut c_void, *const u16, u32) -> i32 = fichier.methode(5);
        f(fichier.0, nom.as_ptr(), 0)
    };
    if code < 0 {
        return Err(code);
    }

    let taille = TAMPON as i32;
    let lire = |appel: &dyn Fn(*mut u16) -> i32| {
        let mut t = vec![0u16; TAMPON];
        if appel(t.as_mut_ptr()) < 0 {
            String::new()
        } else {
            jusqu_au_zero(&t)
        }
    };
    // SAFETY: `GetPath`, `GetArguments` et `GetIconLocation` sont les methodes 3, 10
    // et 16 d'`IShellLinkW` ; chacune recoit un tampon dont la taille est dite.
    unsafe {
        let chemin_de: unsafe extern "system" fn(
            *mut c_void,
            *mut u16,
            i32,
            *mut c_void,
            u32,
        ) -> i32 = lien.methode(3);
        let arguments_de: unsafe extern "system" fn(*mut c_void, *mut u16, i32) -> i32 =
            lien.methode(10);
        let icone_de: unsafe extern "system" fn(*mut c_void, *mut u16, i32, *mut i32) -> i32 =
            lien.methode(16);
        Ok(Raccourci {
            cible: lire(&|t| chemin_de(lien.0, t, taille, null_mut(), 0)),
            args: lire(&|t| arguments_de(lien.0, t, taille)),
            icone: lire(&|t| {
                let mut numero = 0;
                icone_de(lien.0, t, taille, &mut numero)
            }),
        })
    }
}

/// La liste complete, dans l'ordre de `Get-StartApps`.
pub fn inventaire() -> Result<Vec<Programme>, i32> {
    let mut programmes = applications()?;
    trier(&mut programmes, comparer);
    let raccourcis = raccourcis_sous(&menus());
    for p in &mut programmes {
        // Seuls les raccourcis qui servent sont ouverts.
        p.raccourci = dernier_du_nom(&raccourcis, &p.nom, comparer).map(|c| lire_raccourci(c));
    }
    Ok(programmes)
}
