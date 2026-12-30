#!/usr/bin/env python3
"""Make the login screen background black by rebuilding the GNOME Shell theme."""
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

target = Path(sys.argv[1] if len(sys.argv) > 1 else '/usr/share/gnome-shell/gnome-shell-theme.gresource')
CSS = b'\n#lockDialogGroup { background-color: #000000; }\n'

def run(*args):
    return subprocess.run(args, capture_output=True, check=True).stdout

with tempfile.TemporaryDirectory() as tmp:
    tmp = Path(tmp)
    names = run('gresource', 'list', str(target)).decode().split()
    for name in names:
        out = tmp / name.lstrip('/')
        out.parent.mkdir(parents=True, exist_ok=True)
        data = run('gresource', 'extract', str(target), name)
        out.write_bytes(data + CSS if name.endswith('.css') else data)
    files = ''.join(f'<file>{n.lstrip("/")}</file>' for n in names)
    (tmp / 'theme.xml').write_text(f'<gresources><gresource prefix="/">{files}</gresource></gresources>')
    run('glib-compile-resources', f'--sourcedir={tmp}', f'--target={tmp}/new.gresource', str(tmp / 'theme.xml'))
    built = run('gresource', 'list', str(tmp / 'new.gresource')).decode().split()
    if sorted(built) != sorted(names):
        sys.exit('rebuilt theme does not match the original')
    shutil.copyfile(tmp / 'new.gresource', target)
print('Login background set to black')
