//! La partie D-Bus.

use std::collections::HashMap;
use std::process::ExitCode;
use std::sync::{Arc, Mutex, PoisonError};
use std::thread;
use std::time::{Duration, Instant};

use s_notifier::regles::{Compteur, INACTIF, message};
use zbus::object_server::SignalEmitter;
use zbus::{OwnedVariant, Variant, block_on, connection, interface};

use crate::depot::Depot;

const NOM: &str = "org.freedesktop.Notifications";
const CHEMIN: &str = "/org/freedesktop/Notifications";

struct Notifications {
    compteur: Compteur,
    depot: Depot,
    /// Le dernier appel, lu par la boucle qui decide de s'arreter.
    dernier: Arc<Mutex<Instant>>,
}

impl Notifications {
    fn vu(&self) {
        *self.dernier.lock().unwrap_or_else(PoisonError::into_inner) = Instant::now();
    }
}

// `spawn = false` : un appel a la fois, dans l'ordre, comme le script.
#[interface(name = "org.freedesktop.Notifications", spawn = false)]
impl Notifications {
    fn get_capabilities(&mut self) -> Vec<&'static str> {
        self.vu();
        vec!["body"]
    }

    #[allow(clippy::too_many_arguments)] // La signature est celle de la norme.
    fn notify(
        &mut self,
        app_name: &str,
        replaces_id: u32,
        _app_icon: &str,
        summary: &str,
        body: &str,
        _actions: Vec<String>,
        hints: HashMap<String, OwnedVariant>,
        _expire_timeout: i32,
    ) -> u32 {
        self.vu();
        let (numero, montrer) = self.compteur.notifier(replaces_id, Instant::now());
        if montrer {
            let urgence = hints.get("urgency").map_or(1, |v| entier(v));
            let message = message(app_name, numero, replaces_id, summary, body, urgence);
            if let Err(erreur) = self.depot.deposer(&message) {
                eprintln!("s-notifier : depot impossible ({erreur})");
            }
        }
        numero
    }

    fn close_notification(&mut self, _id: u32) {
        self.vu();
    }

    fn get_server_information(
        &mut self,
    ) -> (&'static str, &'static str, &'static str, &'static str) {
        self.vu();
        ("S", "S", "1.0", "1.2")
    }

    // Declares par la norme et par le script ; jamais emis.
    #[zbus(signal)]
    async fn notification_closed(
        emetteur: &SignalEmitter<'_>,
        id: u32,
        reason: u32,
    ) -> zbus::Result<()>;

    #[zbus(signal)]
    async fn action_invoked(
        emetteur: &SignalEmitter<'_>,
        id: u32,
        action_key: &str,
    ) -> zbus::Result<()>;
}

/// L'urgence comme `int()` la lit ; 1 si ce n'est pas un nombre.
fn entier(valeur: &Variant<'_>) -> i64 {
    match valeur {
        Variant::U8(n) => i64::from(*n),
        Variant::I16(n) => i64::from(*n),
        Variant::U16(n) => i64::from(*n),
        Variant::I32(n) => i64::from(*n),
        Variant::U32(n) => i64::from(*n),
        Variant::I64(n) => *n,
        Variant::U64(n) => i64::try_from(*n).unwrap_or(i64::MAX),
        Variant::Bool(b) => i64::from(*b),
        // La partie entiere, comme int() en Python.
        Variant::F64(f) if f.is_finite() => *f as i64,
        Variant::Str(s) => s.as_str().trim().parse().unwrap_or(1),
        Variant::Variant(dedans) => entier(dedans),
        _ => 1,
    }
}

/// `s-notifier --dossier` : dit ou les messages iront, sans rien ecrire.
fn dire_le_dossier() -> ExitCode {
    match Depot::nouveau().dossier() {
        Ok(Some(dossier)) => {
            println!("{}", dossier.display());
            ExitCode::SUCCESS
        }
        Ok(None) => ExitCode::FAILURE,
        Err(erreur) => {
            eprintln!("s-notifier : {erreur}");
            ExitCode::FAILURE
        }
    }
}

pub fn lancer() -> ExitCode {
    if std::env::args().nth(1).as_deref() == Some("--dossier") {
        return dire_le_dossier();
    }
    let dernier = Arc::new(Mutex::new(Instant::now()));
    let service = Notifications {
        compteur: Compteur::default(),
        depot: Depot::nouveau(),
        dernier: Arc::clone(&dernier),
    };
    // L'objet est pose avant que le nom soit pris : la notification qui a
    // declenche l'activation n'est pas perdue. Un nom deja tenu n'est pas pris.
    let connexion = block_on(
        connection::Builder::session()
            .serve_at(CHEMIN, service)
            .name(NOM)
            .allow_name_replacements(false)
            .replace_existing_names(false)
            .build(),
    );
    // Sans le nom il n'y a rien a faire ; le script sort aussi sans erreur.
    let _connexion = match connexion {
        Ok(connexion) => connexion,
        Err(erreur) => {
            eprintln!("s-notifier : {erreur}");
            return ExitCode::SUCCESS;
        }
    };
    loop {
        thread::sleep(Duration::from_secs(15));
        if dernier
            .lock()
            .unwrap_or_else(PoisonError::into_inner)
            .elapsed()
            > INACTIF
        {
            return ExitCode::SUCCESS;
        }
    }
}
