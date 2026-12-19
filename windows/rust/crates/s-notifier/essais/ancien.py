#!/usr/bin/python3
# L'ancien s-notifier.py, sans le modifier, qui depose dans le dossier d'essai.
import importlib.util
import os
import sys

sys.dont_write_bytecode = True
dossier = os.environ["S_NOTIFIER_DOSSIER"]
if not os.path.isdir(dossier):          # sinon il irait chercher le vrai dossier
    raise SystemExit("dossier d'essai absent")
spec = importlib.util.spec_from_file_location("ancien", sys.argv[1])
ancien = importlib.util.module_from_spec(spec)
spec.loader.exec_module(ancien)
ancien._dossier = dossier
ancien.main()
