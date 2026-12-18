"""Le garde qui rend la barre de Windows si Constellation plante.

Deux gardes, le meme travail : le programme Rust `s-garde.exe`, s'il est pose a
cote de Constellation, sinon le garde Python de `barre_windows.py`. Le Rust
n'est jamais le seul filet : s'il manque, ne demarre pas ou sort tout de suite,
le garde Python prend sa place.

Retour en arriere, une ligne : renommer `s-garde.exe` (par exemple en
`s-garde.exe.off`). Au lancement suivant, Constellation reprend le garde Python.
"""
import os
import subprocess
import sys

EXE = "s-garde.exe"
# Un garde qui marche attend la fin de Constellation : s'il a fini avant, il a echoue.
ATTENTE_DU_DEMARRAGE = 0.4


def commande_python(ici, pid, memoire_barre, memoire_bandeaux):
    return [os.path.join(sys.base_prefix, "pythonw.exe"),
            os.path.join(ici, "barre_windows.py"), str(pid), memoire_barre, memoire_bandeaux]


def commande_rust(ici, pid, memoire_barre, memoire_bandeaux):
    return [os.path.join(ici, EXE), str(pid), memoire_barre, memoire_bandeaux]


def lancer(ici, pid, memoire_barre, memoire_bandeaux, popen=subprocess.Popen):
    """Lance le garde. Rend (processus, "rust" ou "python")."""
    if os.path.isfile(os.path.join(ici, EXE)):
        try:
            garde = popen(commande_rust(ici, pid, memoire_barre, memoire_bandeaux))
            try:
                garde.wait(timeout=ATTENTE_DU_DEMARRAGE)
            except subprocess.TimeoutExpired:
                return garde, "rust"             # il attend : c'est bon signe
            # Sorti deja : il n'a pas pu garder. Le Python prend le relais.
        except OSError:
            pass                                 # bloque ou illisible : idem
    return popen(commande_python(ici, pid, memoire_barre, memoire_bandeaux)), "python"
