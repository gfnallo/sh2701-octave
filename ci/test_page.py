"""Open the built site in Chrome, run both notebooks and check the results.

python ci/test_page.py URL_OF_NOTEBOOK_VIEW   (it must end with ?path= or /)
Optional: a browser channel such as chrome, then the word block to block service workers
"""
import re, sys, time
from urllib.parse import urlsplit
from playwright.sync_api import sync_playwright

base = sys.argv[1]
own = "{0.scheme}://{0.netloc}".format(urlsplit(base))
problems, outside = [], set()

def run(page, name, done, limit=300):
    page.goto(base + name)
    page.locator(".jp-Notebook .jp-CodeCell").first.wait_for(timeout=90_000)
    page.wait_for_timeout(5000)
    page.get_by_role("menuitem", name="Run", exact=True).first.click()
    page.locator(".lm-Menu-itemLabel", has_text=re.compile("^Run All Cells$")).first.click()
    start = time.time()
    while time.time() - start < limit:
        page.wait_for_timeout(1000)
        text = "\n".join(page.locator(".jp-OutputArea-output").all_inner_texts())
        busy = any("*" in p for p in page.locator(".jp-InputPrompt").all_inner_texts())
        if done in text and not busy:
            break
    page.wait_for_timeout(4000)
    plots = page.locator(".jp-OutputArea-output img, .jp-OutputArea-output .js-plotly-plot, .jp-OutputArea-output canvas, .jp-OutputArea-output svg.main-svg").count()
    print(f"===== {name}: {time.time() - start:.0f} s, plots: {plots}\n{text}\n")
    page.screenshot(path=f"screenshot_{name.split('.')[0]}{'_blocked' if 'block' in sys.argv else ''}.png")
    if done not in text:
        problems.append(f"{name}: did not find '{done}'")
    if plots == 0:
        problems.append(f"{name}: no plot appeared")
    if "error" in text.lower():
        problems.append(f"{name}: an error message appeared")

with sync_playwright() as p:
    browser = p.chromium.launch(channel=(sys.argv[2] if len(sys.argv) > 2 else None) or None)
    context = browser.new_context(viewport={"width": 1300, "height": 1600}, service_workers="block" if "block" in sys.argv else "allow")
    context.on("request", lambda r: None if r.url.startswith((own, "data:", "blob:")) else outside.add(r.url.split("?")[0]))
    page = context.new_page()
    page.on("console", lambda m: print("console:", m.text[:300]) if m.type == "error" else None)
    run(page, "test_octave.ipynb", "TESTS PASSED")
    if "ALL TESTS PASSED" not in "\n".join(page.locator(".jp-OutputArea-output").all_inner_texts()):
        problems.append("test_octave.ipynb: some tests failed")
    run(page, "practice.ipynb", "Void fraction")
    browser.close()

if outside:
    problems.append("the page contacted other websites: " + ", ".join(sorted(outside)[:10]))
for p in problems:
    print("::error::" + p)       # shown on the summary page of the GitHub run
if not problems:
    print("PAGE TEST PASSED")
sys.exit(bool(problems))
