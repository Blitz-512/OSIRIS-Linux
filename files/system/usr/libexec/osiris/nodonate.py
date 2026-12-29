#!/usr/bin/env python3
"""Hide the "Support GNOME" row on the About page with a GLib resource overlay."""
import subprocess
import xml.etree.ElementTree as ET
from pathlib import Path

BINARY = '/usr/bin/gnome-control-center'
OUT = Path('/usr/share/osiris/cc-about-page.ui')

names = subprocess.run(['gresource', 'list', BINARY], capture_output=True, text=True).stdout.split()
resource = next((n for n in names if n.endswith('/cc-about-page.ui')), None)
root = None
if resource:
    data = subprocess.run(['gresource', 'extract', BINARY, resource], capture_output=True, check=True).stdout
    root = ET.fromstring(data)

hidden = False
if root is not None:
    for group in root.iter('object'):
        if group.get('class') == 'AdwPreferencesGroup' and any(
                p.get('name') == 'title' and p.text == 'Support GNOME' for p in group.iter('property')):
            ET.SubElement(group, 'property', name='visible').text = 'False'
            hidden = True

if hidden:
    OUT.parent.mkdir(parents=True, exist_ok=True)
    ET.ElementTree(root).write(OUT, encoding='UTF-8', xml_declaration=True)
    conf = Path('/usr/lib/environment.d/60-osiris-about.conf')
    conf.parent.mkdir(parents=True, exist_ok=True)
    conf.write_text(f'G_RESOURCE_OVERLAYS={resource}={OUT}\n')
    print('Donate row hidden')
else:
    print('WARNING: donate row not found, leaving Settings unchanged')
