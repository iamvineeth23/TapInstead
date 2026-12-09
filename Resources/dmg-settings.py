# Finder layout for the drag-to-install disk image.
from pathlib import Path

app = Path(defines["app"]).resolve()
files = [str(app)]
symlinks = {"Applications": "/Applications"}

format = "UDZO"
background = str(Path("Resources/DMGBackground.png").resolve())
window_rect = ((100, 100), (640, 552))
icon_size = 100
icon_locations = {app.name: (140, 100), "Applications": (500, 100)}
