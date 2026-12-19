#!/usr/bin/python3
# Envoie les memes appels a la version qui tient le nom sur ce bus prive.
import time

from gi.repository import Gio, GLib

NOM = "org.freedesktop.Notifications"
CHEMIN = "/org/freedesktop/Notifications"
V = GLib.Variant
bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)


def appel(methode, parametres=None, interface=NOM):
    return bus.call_sync(NOM, CHEMIN, interface, methode, parametres, None,
                         Gio.DBusCallFlags.NO_AUTO_START, 10000, None)


for _ in range(200):
    if bus.call_sync("org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus",
                     "NameHasOwner", V("(s)", (NOM,)), None, 0, 1000, None).unpack()[0]:
        break
    time.sleep(0.05)
else:
    raise SystemExit("personne ne tient le nom")


def notifier(cas, app="Essai", remplace=0, titre="T", corps="C", indices=None, numero=True):
    p = V("(susssasa{sv}i)", (app, remplace, "", titre, corps, [], indices or {}, -1))
    rendu = appel("Notify", p).unpack()[0]
    print(cas, "->", rendu)


# Premier groupe : le texte.
notifier("simple", titre="Bonjour", corps="Le corps")
notifier("balises", titre="<b>Gras</b>", corps="<i>x</i> <a href='u'>lien</a> <img src='x' alt='y'/> 2 < 3")
notifier("codes", titre="&amp; &lt;b&gt;", corps="caf&eacute;&nbsp;&#65;&#x41; &amp &inconnu; &notit;")
notifier("controles", corps="a\x01b\x1bc\td\ne\rf\x7fg\x0bh")
notifier("trop-long", app="é" * 100, titre="😀" * 300, corps="x" * 999 + " y")
notifier("coupe-sur-espace", titre="t" * 199 + " suite")
notifier("app-vide", app="")
notifier("app-balise-vide", app="<b></b> ")
notifier("tout-vide", titre="", corps="")
notifier("espaces-speciaux", titre="\xa0 t \u2028", corps="\u3000 ")
notifier("guillemets", titre='Il a dit "oui" \\ non', corps="ligne1\nligne2")
time.sleep(10.5)

# Deuxieme groupe : urgence et remplacement.
for cas, v in [("u-0", V("y", 0)), ("u-2", V("y", 2)), ("u-7", V("y", 7)), ("u-chaine-2", V("s", "2")),
               ("u-chaine-abc", V("s", "abc")), ("u-double", V("d", 2.9)), ("u-vrai", V("b", True)),
               ("u-u32", V("u", 2)), ("u-negatif", V("i", -1)), ("u-emboite", V("v", V("y", 2))),
               ("u-tableau", V("ai", [2]))]:
    notifier(cas, indices={"urgency": v, "category": V("s", "x")})
notifier("remplace-42", remplace=42)
notifier("apres-remplace")
notifier("remplace-42-bis", remplace=42)
time.sleep(10.5)

# Troisieme groupe : la rafale.
for n in range(1, 26):
    notifier("rafale-%02d" % n, titre="r%02d" % n)
notifier("remplace-pendant-limite", remplace=9, titre="trop")
time.sleep(10.5)
notifier("apres-limite", titre="revenu")

print("capacites ->", appel("GetCapabilities").unpack())
print("informations ->", appel("GetServerInformation").unpack())
print("fermer ->", appel("CloseNotification", V("(u)", (7,))).unpack())
for cas, methode, p in [("methode-inconnue", "Nope", None), ("mauvaise-signature", "Notify", V("(s)", ("x",)))]:
    try:
        appel(methode, p)
        print(cas, "-> acceptee")
    except GLib.Error as e:
        print(cas, "->", Gio.DBusError.get_remote_error(e))

xml = appel("Introspect", None, "org.freedesktop.DBus.Introspectable").unpack()[0]
interface = Gio.DBusNodeInfo.new_for_xml(xml).lookup_interface(NOM)


def signature(args):
    return "".join(a.signature for a in args) or "-"


for m in sorted(interface.methods, key=lambda m: m.name):
    print("methode", m.name, signature(m.in_args), signature(m.out_args))
for s in sorted(interface.signals, key=lambda s: s.name):
    print("signal", s.name, signature(s.args))
