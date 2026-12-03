"""Use identical review cameras/frames for the separate reduced preview file."""
from pathlib import Path
source=Path(__file__).with_name('render_floating_attacks.py').read_text().replace("druid-floating-attacks-review.blend","druid-reduced-preview.blend").replace("/floating-attacks-review","/reduced-preview")
exec(compile(source,str(Path(__file__)),'exec'))
