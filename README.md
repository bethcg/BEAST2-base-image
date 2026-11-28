# BEAST 2 on RenkuLab

A reusable BEAST 2 environment for RenkuLab: **BEAST 2.7.7, BEAGLE 4.0.1, BEAUti, Tracer,
FigTree and DensiTree**, usable in three ways from one Renku project:

| Launcher | Use it for | GUIs |
|---|---|---|
| **Desktop (GUI)** | BEAUti, Tracer, FigTree, DensiTree in the browser | ✅ |
| **VS Code** | Editing XML, short test runs, summarising results | headless only |
| **Job** | Full MCMC chains (hours to days), replicate runs | — |

All three use the same pinned tools (`environment.yml`), the same helper scripts and the
same BEAST package list (`beast-packages.txt`), so an XML prepared in BEAUti runs unchanged as a job.

---

## Quick start

1. Open the Renku project and start the **VS Code** or **Desktop** launcher.
2. In a terminal, run the bundled example:
   ```bash
   beast2-example                       # copies examples/ to ./beast2-examples
   cd beast2-examples
   XML=example_jc69.xml SEED=1 run_beast.sh
   ```
   You get `results/example_jc69-seed1/` with the trace log, posterior trees,
   a convergence summary (`*.convergence.txt`) and an MCC tree (`*.mcc.tree`).

## Desktop (GUI) launcher

Starts a Linux desktop in your browser with shortcuts for **BEAUti, BEAST, Tracer,
FigTree, DensiTree, TreeAnnotator and LogCombiner**. Everything is also on the
`PATH` of the desktop terminal (`beauti`, `tracer`, `figtree`, …).

- Save your work under `/home/jovyan/work`; it is kept while the session is paused and resumed.
  Push XML files to your git repository to use them in other sessions and jobs.
- BEAST packages installed from BEAUti (*File → Manage Packages*) are kept in the session's
  storage. Add them to `beast-packages.txt` to get them in every new session and job.

## VS Code launcher

```bash
beast -version && beast -beagle_info        # check tools and BEAGLE
beast -seed 42 -threads 4 -beagle -overwrite my_analysis.xml
loganalyser -b 10 my_analysis.log           # command-line Tracer
logcombiner -b 10 -log run1.log -log run2.log -o combined.log
treeannotator -burnin 10 my_analysis.trees mcc.tree   # common-ancestor heights (2.7 default)
figtree -graphic PDF -width 1000 -height 800 mcc.tree mcc.pdf   # headless figure
```

Sessions pause when idle. For anything longer than about an hour, use a job.

## Job launcher: full runs

The job launcher runs `run_beast.sh`, configured with environment variables:

| Variable | Meaning | Default |
|---|---|---|
| `XML` | BEAST 2 XML to run (path relative to `/home/renku/work`) | example analysis |
| `SEED` | MCMC seed | random |
| `THREADS` | BEAST threads | number of CPUs |
| `BURNIN` | burn-in (%) for `loganalyser` / `treeannotator` | `10` |
| `HEIGHTS` | TreeAnnotator node heights (`-height`), e.g. `median` | `CA` (common ancestor) |
| `OUT_DIR` | output folder | `results/<xml>-seed<SEED>` |
| `BEAGLE` | `1` to use BEAGLE | `1` |
| `RESUME` | `1` to continue from the `.state` file | `0` |

To submit replicates, override the command per submission with a unique submission ID, e.g.
`["bash", "-lc", "cd my-analyses && XML=hky.xml SEED=2 OUT_DIR=/home/renku/work/<data-connector>/hky-seed2 run_beast.sh"]`.

> ⚠️ Completed jobs are deleted after 24 h. Point `OUT_DIR` at a **data connector with write
> access** (S3, PolyBox, SwitchDrive, …) so results persist.

## BEAST packages

Packages are stored in `$BEAST2_PACKAGE_DIR` (the session's storage, kept across pause/resume)
and installed automatically at start-up from every `beast-packages.txt` found in:

- this repository (group-wide defaults),
- the top of your work folder (`/home/renku/work/beast-packages.txt`),
- the top level of each repository cloned into the session,
- the folder of the XML that `run_beast.sh` runs.

One package per line, optionally with a version (`bdsky 1.5.1`). Install by hand with
`packagemanager -add <name>` or `install-beast-packages`. Install logs:
`$BEAST2_PACKAGE_DIR/install.log`.

## Reusing this for your own project

Copy the Renku project (*Copy project* on its page), then add **your own analysis
repository** and a **writable data connector** for results. Keep XML files and a
`beast-packages.txt` in your analysis repository; the environment comes from here.

## Repository layout

| Path | Purpose |
|---|---|
| `environment.yml` | pinned BEAST 2 / BEAGLE / FigTree / Tracer (conda) |
| `beast-packages.txt` | default BEAST packages for the group |
| `init.d/10-beast2-setup.sh` | runs at session/job start: PATH, package dir, package install |
| `scripts/run_beast.sh` | MCMC → convergence summary → MCC tree |
| `scripts/install-beast-packages` | installs listed packages into persistent storage |
| `scripts/beast2-example` | copies the example analyses into your work folder |
| `examples/` | small example XML (smoke test and template) |
| `desktop/` | virtual-desktop image (`ghcr.io/bethcg/beast2-desktop`) |
| `.github/workflows/` | CI test of the example; desktop image build |

## Maintenance

- **Upgrade tools:** change the versions in `environment.yml`, push, check that CI passes, then
  rebuild the Renku environment (the desktop image rebuilds automatically).
- **BEAGLE not found:** run `beast -beagle_info`; if it fails, start without BEAGLE (`BEAGLE=0`).
- **`Class could not be found`** in an XML: a BEAST package is missing; add it to `beast-packages.txt`.
