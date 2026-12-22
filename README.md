# SH2701 Octave page (trial)

Octave notebooks that run in the browser, with no login. GitHub builds the page, tests it in Chrome and publishes it.

| Folder or file | What it is |
|---|---|
| `content/practice.ipynb` | Practice notebook that students would see |
| `content/test_octave.ipynb` | Test of the functions the course needs |
| `content/iapws97.m` | Water and steam properties, like `iapws` in Python |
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

If the trial works, open the latest run under *Actions* and download `octave`. Put its contents in a folder called `octave` inside your `sh2701` repository, next to `practice`. E-learning then only has one address to allow.

This is a practice version. The exam needs its own clean page under a new folder name, without the worked examples.

`content/iapws97.m` is adapted from the Python package iapws and is licensed under GPL v3.
