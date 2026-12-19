# -*- coding: utf-8 -*-
"""`inventaire.ps1` et `s-inventaire.exe`, programme par programme.

    python comparer_inventaire.py <s-inventaire.exe> [inventaire.ps1]

Trois comparaisons, toutes en lecture seule sur le vrai Windows :
  1. la vraie liste, champ par champ et dans le meme ordre ;
  2. la meme liste avec un faux menu Demarrer, dans un dossier temporaire, rempli
     de cas difficiles (doublons, caches, abimes, accents, arguments longs) ;
  3. chaque raccourci de ces menus, lu par WScript.Shell et par le programme.
Aucun nom de programme n'est affiche, sauf ceux qui different.
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile

ICI = os.path.dirname(os.path.abspath(__file__))
SANS_CONSOLE = 0x08000000
MENU = r"Microsoft\Windows\Start Menu\Programs"

# Les raccourcis sont crees par IShellLinkW : WScript.Shell perd les caracteres
# hors de la langue de Windows en ecrivant.
FABRIQUE = r"""
param([string]$plan)
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Runtime.InteropServices.ComTypes;
[ComImport, Guid("00021401-0000-0000-C000-000000000046")] class Lien {}
[ComImport, Guid("000214F9-0000-0000-C000-000000000046"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface ILien {
  void GetPath(IntPtr a, int b, IntPtr c, uint d); void GetIDList(out IntPtr a); void SetIDList(IntPtr a);
  void GetDescription(IntPtr a, int b); void SetDescription([MarshalAs(UnmanagedType.LPWStr)] string a);
  void GetWorkingDirectory(IntPtr a, int b); void SetWorkingDirectory([MarshalAs(UnmanagedType.LPWStr)] string a);
  void GetArguments(IntPtr a, int b); void SetArguments([MarshalAs(UnmanagedType.LPWStr)] string a);
  void GetHotkey(out short a); void SetHotkey(short a); void GetShowCmd(out int a); void SetShowCmd(int a);
  void GetIconLocation(IntPtr a, int b, out int c); void SetIconLocation([MarshalAs(UnmanagedType.LPWStr)] string a, int b);
  void SetRelativePath([MarshalAs(UnmanagedType.LPWStr)] string a, uint b); void Resolve(IntPtr a, uint b);
  void SetPath([MarshalAs(UnmanagedType.LPWStr)] string a);
}
public static class Fabrique {
  [DllImport("shell32.dll", CharSet = CharSet.Unicode)] static extern int SHParseDisplayName(string n, IntPtr b, out IntPtr p, uint i, out uint o);
  public static void Faire(string f, string cible, string args, string icone, int numero, string objet) {
    var l = (ILien)new Lien();
    if (objet != null) { IntPtr p; uint o; if (SHParseDisplayName(objet, IntPtr.Zero, out p, 0, out o) == 0) l.SetIDList(p); }
    if (cible != null) l.SetPath(cible);
    if (args != null) l.SetArguments(args);
    if (icone != null) l.SetIconLocation(icone, numero);
    ((IPersistFile)l).Save(f, true);
  }
}
'@
$faits = 0
# Une case vide passe a C# comme un texte vide : [NullString] garde la difference.
function T($v) { if ($null -eq $v) { [NullString]::Value } else { [string]$v } }
foreach ($r in (Get-Content -LiteralPath $plan -Raw -Encoding UTF8 | ConvertFrom-Json)) {
  New-Item -ItemType Directory -Force (Split-Path $r.fichier) | Out-Null
  if ($null -ne $r.octets) { [IO.File]::WriteAllBytes($r.fichier, [byte[]]$r.octets) }
  else { [Fabrique]::Faire($r.fichier, (T $r.cible), (T $r.args), (T $r.icone), [int]$r.numero, (T $r.objet)) }
  if ($r.cache) { $x = Get-Item -LiteralPath $r.cache -Force; $x.Attributes = $x.Attributes -bor 'Hidden' }
  $faits++
}
$faits
"""

# Les memes lignes qu'inventaire.ps1, pour tous les raccourcis et non les seuls du menu.
LECTURE = r"""
param([string]$dossiers)
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$coquille = New-Object -ComObject WScript.Shell
$l = Get-ChildItem ($dossiers -split '\|') -Recurse -Filter *.lnk -ErrorAction SilentlyContinue | ForEach-Object {
  $r = $null
  $r = $coquille.CreateShortcut($_.FullName)
  [pscustomobject]@{ nom = $_.BaseName; appid = $_.FullName; cible = $r.TargetPath; args = $r.Arguments
                     icone = $r.IconLocation -replace ',\s*-?\d+$', '' }
}
ConvertTo-Json -InputObject @($l) -Compress
"""

ecarts = 0


def dire(bon, quoi):
    global ecarts
    ecarts += not bon
    print(("OK    " if bon else "FAUX  ") + quoi, flush=True)


def powershell(fichier, *arguments, env=None):
    return subprocess.run(["powershell.exe", "-NoProfile", "-ExecutionPolicy", "RemoteSigned", "-File", fichier,
                           *arguments], capture_output=True, timeout=90, creationflags=SANS_CONSOLE, env=env)


def lire(sortie):
    return json.loads(sortie.stdout.decode("utf-8-sig"))


def abime_par_l_ancien(ancien, nouveau, voulus, fichier=""):
    """WScript.Shell remplace les lettres hors de la langue de Windows (« ? », ou « O »
    pour « \u03a9 ») et coupe les arguments tres longs. Ce n'est admis que si le nouveau
    rend exactement ce qui a ete ecrit dans le raccourci."""
    if nouveau not in voulus:
        return False
    if len(nouveau) > 1000 and nouveau.startswith(ancien) and len(ancien) >= 259:
        return True
    if any(ord(c) > 0x2FF for c in fichier):
        return ancien == ""                       # il n'a meme pas trouve le fichier
    # Lettre par lettre (un emoji en compte deux, comme pour Windows) : celles que la
    # langue de Windows connait doivent etre intactes.
    lettres = "".join(c if ord(c) < 0x10000 else "\uffff\uffff" for c in nouveau)

    def connue(c):
        try:
            return c.encode("mbcs", "strict").decode("mbcs") == c
        except UnicodeError:
            return False
    return len(lettres) == len(ancien) and all(a == c or not connue(c) for a, c in zip(ancien, lettres))


def comparer(quoi, ancienne, nouvelle, voulus=()):
    admis = 0
    dire([a["nom"] for a in ancienne] == [a["nom"] for a in nouvelle] and
         [a["appid"] for a in ancienne] == [a["appid"] for a in nouvelle],
         "%s : %d et %d lignes, memes noms, memes identifiants, meme ordre" % (quoi, len(ancienne), len(nouvelle)))
    par_id = {a["appid"]: a for a in nouvelle}
    differents = 0
    for a in ancienne:
        b = par_id.get(a["appid"])
        if b is None:
            print("      absent du nouveau : %r" % a["nom"])
            differents += 1
            continue
        for champ in ("cible", "args", "icone"):
            if a[champ] == b[champ]:
                continue
            if None not in (a[champ], b[champ]) and abime_par_l_ancien(
                    a[champ], b[champ], voulus, a["appid"]):
                admis += 1
            else:
                print("      %r %s\n        ancien  %.160r\n        nouveau %.160r" % (
                    a["nom"], champ, a[champ], b[champ]))
                differents += 1
    for i in par_id.keys() - {a["appid"] for a in ancienne}:
        print("      en trop dans le nouveau : %r" % par_id[i]["nom"])
        differents += 1
    dire(not differents, "%s : cible, arguments et icone identiques (%d ecart(s)%s)" % (
        quoi, differents, ", %d texte(s) que seul l'ancien abime" % admis if admis else ""))


def plan_des_cas(commun, perso, noms):
    """Des raccourcis qui portent le nom de vrais programmes, pour qu'ils servent."""
    n = iter(noms)
    windows = os.environ["SystemRoot"]
    bloc = windows + r"\System32\notepad.exe"
    cas = []

    def ajouter(dossier, nom, sous="", ext=".lnk", **champs):
        cas.append({"fichier": os.path.join(dossier, MENU, sous, nom + ext), "cible": bloc, **champs})

    a = next(n)                                   # doublon : tous les comptes, puis le compte
    ajouter(commun, a, args="commun")
    ajouter(perso, a, args="perso")
    a = next(n)                                   # doublon : le dossier, puis un sous-dossier
    ajouter(perso, a, args="sous-dossier", sous="AAA")
    ajouter(perso, a, args="dossier")
    a = next(n)                                   # doublon : deux sous-dossiers, casse differente
    ajouter(perso, a.upper(), args="premier", sous="Bbb")
    ajouter(perso, a.lower(), args="second", sous="ccc")
    a = next(n)                                   # raccourci cache, derriere un visible
    ajouter(commun, a, args="visible")
    cas.append({"fichier": os.path.join(perso, MENU, a + ".lnk"), "cible": bloc, "args": "cache",
                "cache": os.path.join(perso, MENU, a + ".lnk")})
    a = next(n)                                   # dossier cache
    cas.append({"fichier": os.path.join(perso, MENU, "Cache", a + ".lnk"), "cible": bloc,
                "cache": os.path.join(perso, MENU, "Cache")})
    ajouter(perso, next(n), ext=".LNK", args="extension en majuscules")
    ajouter(perso, next(n), cible=r"C:\absent\nulle part\programme.exe", args="cible absente")
    ajouter(perso, next(n), cible=windows, args="cible = dossier")
    ajouter(perso, next(n), cible=r"%windir%\system32\charmap.exe", icone=r"%windir%\system32\imageres.dll", numero=-5)
    ajouter(perso, next(n), cible=r"\\serveur-absent\partage\outil.exe")
    ajouter(perso, next(n), cible="C:\\Jeux\\\u00c9t\u00e9 \u2014 \u03a9 \u65e5\u672c \U0001F3AE\\jeu.exe",
            args="--nom \"\u00e9\u00e0 \u65e5\u672c\" 'x' & <y> \\ \t fin", icone="C:\\ic\u00f4ne, 2.ico", numero=3)
    ajouter(perso, next(n), args="long " * 150)
    ajouter(perso, next(n), args="t" * 3000)
    ajouter(perso, next(n), cible=None, objet="shell:::{4234d49b-0245-4df3-b780-3893943456e1}")
    ajouter(perso, next(n), cible=None, objet="::{20D04FE0-3AEA-1069-A2D8-08002B30309D}")
    ajouter(perso, next(n), cible=None, args="ni cible ni objet")
    ajouter(perso, next(n), icone="", numero=0)
    ajouter(perso, next(n), icone="C:\\a,1", numero=0)
    ajouter(perso, next(n), octets=[])
    ajouter(perso, next(n), octets=list(b"pas un raccourci"))
    ajouter(perso, next(n), octets=[0x4C, 0, 0, 0, 1, 0x14, 2, 0])
    ajouter(perso, "pas dans la liste \u65e5\u672c", args="nom inconnu")
    ajouter(perso, next(n), ext=".url", octets=list(b"[InternetShortcut]\r\nURL=https://example.org\r\n"))
    return cas


def main():
    exe = os.path.abspath(sys.argv[1])
    script = os.path.abspath(sys.argv[2] if len(sys.argv) > 2 else
                             os.path.join(ICI, "..", "..", "..", "..", "constellation", "inventaire.ps1"))
    ancienne = lire(powershell(script))
    sortie = subprocess.run([exe], capture_output=True, timeout=30, creationflags=SANS_CONSOLE)
    dire(sortie.returncode == 0 and not sortie.stderr, "s-inventaire : code 0, aucune plainte")
    nouvelle = lire(sortie)
    comparer("vraie liste", ancienne, nouvelle)

    t = tempfile.mkdtemp(prefix="s-essai-inventaire-")
    try:
        commun, perso = os.path.join(t, "commun"), os.path.join(t, "perso")
        os.makedirs(os.path.join(commun, MENU))
        os.makedirs(os.path.join(perso, MENU))
        # Des noms que Windows accepte comme noms de fichier, et sans doublon de casse.
        noms = [a["nom"] for a in ancienne if not set(a["nom"]) & set('\\/:*?"<>|')]
        cas = plan_des_cas(commun, perso, noms)
        for nom, texte in (("fabrique.ps1", FABRIQUE), ("lecture.ps1", LECTURE)):
            with open(os.path.join(t, nom), "w", encoding="ascii") as f:
                f.write(texte)
        with open(os.path.join(t, "plan.json"), "w", encoding="utf-8") as f:
            json.dump(cas, f, ensure_ascii=False)
        fait = powershell(os.path.join(t, "fabrique.ps1"), os.path.join(t, "plan.json"))
        dire(fait.stdout.split()[-1:] == [str(len(cas)).encode()] and not fait.stderr,
             "faux menu : %d cas fabriques %s" % (len(cas), fait.stderr.decode("cp850", "replace")[:300]))

        env = dict(os.environ, ProgramData=commun, APPDATA=perso)
        a = powershell(script, env=env)
        b = subprocess.run([exe], capture_output=True, timeout=30, creationflags=SANS_CONSOLE, env=env)
        dire(b.returncode == 0, "faux menu : code 0")
        ancienne, nouvelle = lire(a), lire(b)
        print("      (%d programmes y trouvent leur raccourci ; PowerShell s'est plaint : %s)" % (
            sum(1 for x in ancienne if x["cible"] is not None), "oui" if a.stderr else "non"))
        voulus = {c[champ] for c in cas for champ in ("cible", "args") if c.get(champ)}
        comparer("faux menu", ancienne, nouvelle, voulus)

        dossiers = [os.path.join(os.environ["ProgramData"], MENU), os.path.join(os.environ["APPDATA"], MENU),
                    commun, perso]
        a = lire(powershell(os.path.join(t, "lecture.ps1"), "|".join(dossiers)))
        b = lire(subprocess.run([exe, "--raccourcis", *dossiers], capture_output=True, timeout=30,
                                creationflags=SANS_CONSOLE))
        comparer("tous les raccourcis", a, b, voulus)

        for arguments in (["--inconnu"], ["--raccourcis"], ["x"]):
            r = subprocess.run([exe, *arguments], capture_output=True, timeout=30, creationflags=SANS_CONSOLE)
            dire(r.returncode == 2 and not r.stdout, "%s : refuse, rien sur la sortie" % " ".join(arguments))
    finally:
        shutil.rmtree(t, ignore_errors=True)
    print("COMPARAISON FINIE : %d ecart(s)" % ecarts)
    return 1 if ecarts else 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    sys.exit(main())
