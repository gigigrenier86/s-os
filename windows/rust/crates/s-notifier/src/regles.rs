//! Les numeros, la limite de rafale et le message ecrit.

use std::time::{Duration, Instant};

use s_proto::{APP_MAX, Message, Urgence, texte};

use crate::balisage::sans_balisage;

/// Au plus 20 notifications en 10 secondes.
const RAFALE: usize = 20;
const FENETRE: Duration = Duration::from_secs(10);
/// Sans appel pendant ce temps, le service s'arrete.
pub const INACTIF: Duration = Duration::from_secs(60);

#[derive(Debug, Default)]
pub struct Compteur {
    suivant: u32,
    recentes: Vec<Instant>,
}

impl Compteur {
    /// Le numero a rendre au programme, et s'il faut montrer la notification.
    /// Au-dela de la limite on repond quand meme, avec un numero neuf.
    pub fn notifier(&mut self, remplace: u32, maintenant: Instant) -> (u32, bool) {
        self.recentes
            .retain(|&t| maintenant.duration_since(t) < FENETRE);
        let montrer = self.recentes.len() < RAFALE;
        if montrer {
            self.recentes.push(maintenant);
            if remplace != 0 {
                return (remplace, true);
            }
        }
        self.suivant = self.suivant.wrapping_add(1);
        (self.suivant, montrer)
    }
}

pub fn message(
    app: &str,
    numero: u32,
    remplace: u32,
    titre: &str,
    corps: &str,
    urgence: i64,
) -> Message {
    let app = sans_balisage(app);
    let app = if texte(&app, APP_MAX).is_empty() {
        "Linux"
    } else {
        &app
    };
    let mut message = Message::nouveau(app, &sans_balisage(titre), &sans_balisage(corps));
    message.id = numero;
    message.remplace = remplace;
    message.urgence = Urgence::Autre(urgence);
    message
}

#[cfg(test)]
mod essais {
    use super::*;

    #[test]
    fn numeros_et_remplacement() {
        let mut c = Compteur::default();
        let t = Instant::now();
        assert_eq!(c.notifier(0, t), (1, true));
        assert_eq!(c.notifier(42, t), (42, true));
        assert_eq!(c.notifier(0, t), (2, true));
    }

    #[test]
    fn vingt_en_dix_secondes() {
        let mut c = Compteur::default();
        let t = Instant::now();
        for n in 1..=20 {
            assert_eq!(c.notifier(0, t), (n, true));
        }
        assert_eq!(c.notifier(0, t), (21, false));
        // Meme un remplacement recoit un numero neuf.
        assert_eq!(c.notifier(5, t), (22, false));
        let juste_avant = t + Duration::from_millis(9999);
        assert_eq!(c.notifier(0, juste_avant), (23, false));
        assert_eq!(c.notifier(0, t + FENETRE), (24, true));
    }

    #[test]
    fn application_vide_devient_linux() {
        let m = message("<b></b> ", 3, 0, "t", "", 1);
        assert!(m.json(1.5).starts_with("{\"app\": \"Linux\", \"id\": 3, "));
    }
}
