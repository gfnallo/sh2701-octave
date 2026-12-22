# SH2701 Octave page

Octave notebooks that run in the browser, with no login. GitHub builds the page, tests it in Chrome and publishes it.

| Folder or file | What it is |
|---|---|
| `content/practice.ipynb` | Practice notebook that students would see |
| `content/test_octave.ipynb` | Test of the functions the course needs |
| `content-exam/exam.ipynb` | Clean exam notebook. Built, but not published |
| `lib/XSteam.m` | Water and steam properties by Magnus Holmgren, installed inside Octave |
| `environment.yml` | Tells GitHub which Octave package to use |
| `.github/workflows/build.yml` | Build, test and publish steps |
| `ci/` | Helper scripts used by the build |

## Test it yourself

Replace USERNAME with your GitHub username.

1. Open `https://USERNAME.github.io/sh2701-octave/notebooks/index.html?path=test_octave.ipynb`
2. Choose *Run > Run All Cells*. The summary should say **ALL TESTS PASSED**, with a sine curve below it.
3. Open `https://USERNAME.github.io/sh2701-octave/` and run the practice notebook. The first result should be zONB = 0.2899 m.
4. Change a cell, save, reload the page and check that the change is still there.
5. Make a script file: *File > Open...*, then *New > New File*, name it `myscript.m`, write a line of code and save. Type `myscript` in a notebook cell and run it.
6. Run `while true, end`, then choose *Kernel > Restart Kernel* and check that Octave works again.

## Later: same address as the Python page

Open the latest run under *Actions*. At the bottom of the page there are two downloads:

- `octave`: the practice page. Put its contents in a folder called `octave` in your `sh2701` repository, next to `practice`.
- `octave-exam`: the clean exam page. Keep it on your computer until exam day. Then put its contents in a new folder with a name nobody can guess, next to the Python exam page.

E-learning then only has one address to allow. This public repository also shows the exam notebook, which is harmless because it contains no questions or examples.

## Credits

XSteam was written by Magnus Holmgren (www.x-eng.com). It is free to use, modify and distribute as long as authorship is acknowledged. The only change here is the text encoding of the comments.
