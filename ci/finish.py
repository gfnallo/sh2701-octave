"""Make the built site open one notebook directly, and drop debug files."""
import pathlib, sys
out = pathlib.Path(sys.argv[1])
notebook = sys.argv[2]
page = out / "index.html"
text = page.read_text(encoding="utf-8")
old = "await import('./config-utils.js');"
assert text.count(old) == 1, "index.html has changed: update ci/finish.py"
page.write_text(text.replace(old, f'location.replace("notebooks/index.html?path={notebook}");'), encoding="utf-8")
for f in out.rglob("*.map"):
    f.unlink()
(out / ".nojekyll").touch()
