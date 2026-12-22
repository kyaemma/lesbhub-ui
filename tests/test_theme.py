"""Run the production theme writer and the remote image cache."""
from pathlib import Path
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
source = (root / "src/modules/Creator.lua").read_text(encoding="utf-8")


def block(name):
    start, end = f"-- lesbhub:{name}-start", f"-- lesbhub:{name}-end"
    return source[source.index(start):source.index(end)]


fixture = (root / "tests/theme-fixture.luau").read_text(encoding="utf-8")
fixture = fixture.replace("-- PRODUCTION", block("theme")).replace("-- IMAGE", block("image-cache"))
with tempfile.TemporaryDirectory() as d:
    path = Path(d) / "theme.luau"
    path.write_text(fixture, encoding="utf-8")
    subprocess.run(["luau", str(path)], check=True)
