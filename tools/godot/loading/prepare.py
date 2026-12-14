"""Install the responsive loading art before the Web browser check."""
from pathlib import Path
import re
import sys
import shutil

source = Path(__file__).parent
page = Path(sys.argv[1])
html = page.read_text()
art = page.stem + '.webp'
shutil.copyfile(source / 'russo.webp', page.with_suffix('.webp'))
head = (source / 'head.html').read_text().replace('ART_URL', art)
html = html.replace('</head>', head + '</head>')
html, count = re.subn(r'<img id="status-splash"[^>]*>', '<img id="status-splash" src="'+art+'" alt="Russo Game Studio" fetchpriority="high">', html)
if count != 1:
    raise ValueError('Godot loading screen changed')
page.write_text(html)
