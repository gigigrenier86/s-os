//! Le mode d'essai : dire ce que le garde verrait et ce qu'il ferait, sans rien
//! cacher ni modifier. Que des lectures.

use std::fs;
use std::path::Path;

use crate::bandeaux::{self, Entree, Registre, VALEUR};
use crate::barre::{self, ABM_GETSTATE, Win};
use crate::geles::{self, Processus};
use crate::json::Valeur;

fn oui_non(b: bool) -> &'static str {
    if b { "oui" } else { "non" }
}

/// Les programmes que le garde reveillerait.
pub fn geles<P: Processus>(p: &P, fichier: &Path) -> Vec<String> {
    let notes = geles::lire(fichier);
    if notes.is_empty() {
        return vec!["Programmes figés par Constellation : aucun.".into()];
    }
    let la = notes.iter().filter(|&&g| p.est_la(g)).count();
    vec![format!(
        "Programmes figés par Constellation : {} processus noté(s), {la} encore là — le garde les réveillerait.",
        notes.len()
    )]
}

/// L'etat de la barre, des icones, et ce que `rendre()` ferait de la memoire.
pub fn barre<W: Win>(w: &W, memoire: &Path) -> Vec<String> {
    let mut l = Vec::new();
    let toutes = barre::barres(w);
    let visibles = toutes.iter().filter(|&&h| w.est_visible(h)).count();
    l.push(format!(
        "Barre de Windows : {} fenêtre(s), {} visible(s)",
        toutes.len(),
        visibles
    ));
    let etat = barre::message(w, ABM_GETSTATE, 0);
    l.push(format!(
        "État de la barre (ABM_GETSTATE) : {etat} (1 = se cache seule, 2 = reste au premier plan)"
    ));
    l.push(format!(
        "Icônes du bureau : {}",
        if barre::vue_du_bureau(w).is_none() {
            "fenêtre introuvable"
        } else if barre::icones_visibles(w) {
            "visibles"
        } else {
            "masquées"
        }
    ));
    l.push(format!(
        "Extinction de Windows en cours : {}",
        oui_non(w.metrique(0x2000) != 0)
    ));
    match fs::read(memoire) {
        Err(_) => l.push("Mémoire de la barre : absente — le garde n'y toucherait pas.".into()),
        Ok(octets) => {
            l.push(format!(
                "Mémoire de la barre : « {} »",
                String::from_utf8_lossy(&octets).trim()
            ));
            l.push(match barre::lire_memoire(&octets) {
                None => "  Illisible : le garde n'y toucherait pas.".to_string(),
                Some((etat, icones)) => format!(
                    "  À la fin de Constellation, le garde rendrait la barre (état {etat}) et mettrait les icônes {}.",
                    if icones { "visibles" } else { "masquées" }
                ),
            });
            if w.metrique(0x2000) != 0 {
                l.push("  Mais Windows s'éteint : il ne ferait rien.".into());
            }
        }
    }
    l
}

/// Ce que `rendre()` des bandeaux changerait dans le registre.
pub fn bandeaux<R: Registre>(reg: &R, racine: &str, memoire: &Path) -> Vec<String> {
    if !memoire.exists() {
        return vec!["Mémoire des bandeaux : absente — le garde n'y toucherait pas.".into()];
    }
    let etat = match bandeaux::lire_etat(memoire) {
        Ok(e) => e,
        Err(_) => {
            return vec!["Mémoire des bandeaux : trop imbriquée, le garde s'arrêterait.".into()];
        }
    };
    if etat.is_empty() {
        return vec![
            "Mémoire des bandeaux : vide ou illisible — le garde l'effacerait sans rien remettre."
                .into(),
        ];
    }
    let (mut a_changer, mut a_supprimer, mut cles, mut refuses) = (0, 0, 0, 0);
    for (ident, Entree { v, c }) in &etat {
        if !bandeaux::valide(ident) {
            refuses += 1;
            continue;
        }
        let chemin = format!("{racine}\\{ident}");
        let actuelle = reg.lire_dword(&chemin, VALEUR);
        let voulue = match v {
            Valeur::Nul => None,
            Valeur::Entier(n) => u32::try_from(*n).ok(),
            _ => actuelle,
        };
        if actuelle != voulue {
            a_changer += 1;
            if voulue.is_none() {
                a_supprimer += 1;
            }
        }
        cles += c.len();
    }
    let mut l = vec![format!(
        "Mémoire des bandeaux : {} programme(s) ; {a_changer} à remettre (dont {a_supprimer} à supprimer), {cles} clé(s) créée(s) par S à effacer si elles sont vides.",
        etat.len()
    )];
    if refuses > 0 {
        l.push(format!("  {refuses} nom(s) refusé(s), ignoré(s)."));
    }
    l
}
