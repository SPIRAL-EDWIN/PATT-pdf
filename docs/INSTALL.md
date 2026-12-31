# Installing PATT-PDF

[README](../README.md) · [简体中文](INSTALL.zh-CN.md)

PATT-PDF requires Python 3.10 or newer. Both installers include OpenCV. The macOS and Linux installer also handles system fonts and OCR by default. On Windows, prepare these separately.

## Windows 11 x64

Run this line from any PowerShell directory with x64 Python 3.10 or later (tested with 3.12). The installer downloads the source archive directly from GitHub.

```powershell
powershell -NoProfile -Command "& ([scriptblock]::Create((irm https://raw.githubusercontent.com/SPIRAL-EDWIN/PATT-pdf/main/install.ps1)))"
```

### Prepare fonts and check the installation

For Chinese text, install these static fonts for your user or put all four files in a folder such as `$HOME\PATT-fonts`. Use the original file names.

- [Noto Sans CJK SC](https://github.com/notofonts/noto-cjk/tree/f8d157532fbfaeda587e826d4cd5b21a49186f7c/Sans/OTF/SimplifiedChinese) · `NotoSansCJKsc-Regular.otf` and `NotoSansCJKsc-Bold.otf`
- [Noto Serif CJK SC](https://github.com/notofonts/noto-cjk/tree/f8d157532fbfaeda587e826d4cd5b21a49186f7c/Serif/OTF/SimplifiedChinese) · `NotoSerifCJKsc-Regular.otf` and `NotoSerifCJKsc-Bold.otf`

Scanned pages and outlined text also need [Tesseract](https://github.com/UB-Mannheim/tesseract/wiki) with English data. If the installer reported missing components, prepare them and run these checks. Skip the first line if the fonts are installed for your user.

```powershell
$env:PATT_PDF_FONT_SOURCE = "$HOME\PATT-fonts"
$patt = "$env:LOCALAPPDATA\PATT-PDF-App\patt-pdf.cmd"
& $patt fonts
& $patt doctor
```

For DeepL, copy your API key to the clipboard and run `Get-Clipboard | & $patt key save` in the same PowerShell session. This saves the key in your user configuration. See [cost and privacy](REFERENCE.md#deepl-key-cost-and-privacy).

### Upgrade or uninstall

Repeat the install command to upgrade from main. From a local checkout, run `.\install.ps1` to install that checkout with the options below. To uninstall the default installation from any directory, run the following command.

```powershell
powershell -NoProfile -Command "& ([scriptblock]::Create((irm https://raw.githubusercontent.com/SPIRAL-EDWIN/PATT-pdf/main/install.ps1))) -Uninstall"
```

Use `-InstallDir "D:\Apps\patt"` for a custom, dedicated folder. Launch its `patt-pdf.cmd` by full path from any working directory. To upgrade, run the same installer from the new checkout with the same installation directory. It builds a fresh environment before replacing the launcher. Running PDF jobs keep their original environment. If Windows holds it open, cleanup is retried on the next upgrade or uninstall. Close all PDF jobs before uninstalling. For an offline install, set `PIP_NO_INDEX=1` and point `PIP_FIND_LINKS` to a wheel directory containing setuptools and all runtime dependencies for your Python and architecture.

```powershell
.\install.ps1 -Uninstall                       # default installation
.\install.ps1 -Uninstall -InstallDir D:\Apps\patt  # custom installation
```

Keep project files outside the installer-managed `env-*` directories. Uninstall removes the active managed environment and launcher. Documents, job state, user configuration and font caches have their own locations. The installer uses the current process's PATH and execution policy, and requires no administrator access.

The installer runs `fonts` to prepare the font cache. For OCR, put Tesseract on PATH or set `PATT_PDF_TESSERACT` to the executable. `doctor` reports missing components and long-path settings. Exit 0 means ready, 2 means installed with diagnostic warnings, and 1 means the operation failed. If pip reports WinError 3 in a deeply nested build directory, use a short installation path and set TEMP and TMP to an existing short writable directory for the current PowerShell session.

## One-line install (macOS and Linux)

On Intel Macs, [Homebrew has no prebuilt Tesseract package](https://formulae.brew.sh/formula/tesseract). Building from source can take a long time. If you already have Python, the fonts and Tesseract with English data, append `-s -- --no-system` after `bash` below. Intel CI uses a separate conda-forge installation of Tesseract.

```bash
curl -fsSL https://raw.githubusercontent.com/SPIRAL-EDWIN/PATT-pdf/main/install.sh | bash
```

The script prints each step before running it and ends with `patt-pdf doctor`, so you see at once whether the installation is complete. It does, in this order:

1. **System packages** — Noto Sans/Serif CJK SC fonts, Tesseract with English data, and a Python ≥ 3.10 if none is found. On macOS these come from **Homebrew**: if Homebrew is not installed, the script says so and asks for confirmation before running the official Homebrew installer (which needs an administrator password and installs the Xcode Command Line Tools). On Linux it uses `apt-get` (Debian/Ubuntu), `dnf` (Fedora/RHEL), `pacman` (Arch) or `zypper` (openSUSE) through `sudo`; you may be asked for your password.
2. **PATT-PDF itself**, with OpenCV, PyMuPDF, NumPy, fontTools and Pillow, into a private virtual environment at `~/.local/share/patt-pdf/venv`. Nothing is written into the system Python.
3. **The command** `~/.local/bin/patt-pdf`; if that folder is not on your `PATH`, the script offers to add one line to your shell start-up file (or prints the line for you to add).
4. `patt-pdf fonts` and `patt-pdf doctor`.

### Download source and progress

Before it downloads anything the script says where from and asks:

```text
==> Where to download from
      1) Mirror in mainland China [default]: Tsinghua University TUNA
      2) Official sources [slower from mainland China]: pypi.org, Homebrew, GitHub
    Enter = keep the mirror, 2 = official sources:
```

* **Mirror (default).** Python packages come from `pypi.tuna.tsinghua.edu.cn`, Homebrew packages from `mirrors.tuna.tsinghua.edu.cn/homebrew-bottles`. These are copies kept by the mirror operator, not files served by the original publishers. pip and uv still check each file against the hash in the index they use.
* **Official.** `pypi.org`, Homebrew's own servers and GitHub. Choose this outside mainland China.
* Answer in advance with `--mirror cn` or `--mirror official` (or `PATT_PDF_MIRROR`). Without a terminal (CI, `--yes`) the mirror is used. If the mirror does not answer within 8 seconds the official sources are used.
* The setting applies to this run only; pip and an existing Homebrew are not reconfigured. One exception, announced when it happens: a Homebrew that the script installs through the mirror keeps the mirror as its update source.
* On macOS, `brew install` may first update Homebrew itself (its program and package lists). The installer says so; that update stays on your machine.
* Not on the mirror: PATT-PDF's own source (about 2 MB from GitHub) and, on macOS, the Noto CJK fonts (about 235 MB from GitHub through Homebrew, skipped when the fonts are already installed). With `--mirror cn` these two still come from GitHub.

Each of the five steps prints its number, what it downloads and roughly how much; the download tools show their own progress. The Python packages are about 75–110 MB depending on the platform. If [`uv`](https://docs.astral.sh/uv/) is already on your machine the script uses it (parallel downloads); otherwise it uses pip. It never installs uv. `--no-uv` forces pip.

Measured once on an Apple Silicon Mac in mainland China (Python packages only, empty caches, one run after the other): mirror 27 s, official sources 52 s with pip; 33 s with uv through the mirror. One machine and one evening: an indication, not a benchmark.

Prefer to read before running? Download first, then run the same file:

```bash
curl -fsSL https://raw.githubusercontent.com/SPIRAL-EDWIN/PATT-pdf/main/install.sh -o install.sh
less install.sh
bash install.sh            # options: --help, --ref v0.x.y, --mirror cn|official, --no-uv, --no-system, --yes, --uninstall
```

Re-running the script upgrades the installation. `bash install.sh --uninstall` (or `curl … | bash -s -- --uninstall`) removes the virtual environment and the command link, and leaves system packages, fonts and your data alone. `--no-system` skips step 1 if you prefer to install fonts, Tesseract and Python yourself; `--ref` installs a tag or commit instead of `main`. The complete install, system packages included, has been run on an Apple Silicon Mac with Homebrew; CI checks the install with system dependencies already set up. CI includes Intel Macs. Installing Homebrew on a fresh Mac and the Fedora, Arch and openSUSE packages remain unverified (see [platform status](STATUS.md)). The script is not for Windows.

## Manual install

The same result, step by step. All systems use the same Python package; there are no downloadable OS-specific builds. Install Git and Python first. For the Chinese fonts below, install the Noto Sans CJK SC and Noto Serif CJK SC regular and bold faces; install Tesseract with English data as shown.

<details>
<summary><b>macOS</b></summary>

Install the fonts with Homebrew, or obtain the static SC OTF files from [Noto CJK releases](https://github.com/notofonts/noto-cjk/releases). Also install Tesseract for OCR.

```bash
brew install --cask font-noto-sans-cjk font-noto-serif-cjk
# OCR engine and English language data:
brew install tesseract

git clone https://github.com/SPIRAL-EDWIN/PATT-pdf.git
cd PATT-pdf
python3 -m venv .venv
source .venv/bin/activate
python -m pip install .
patt-pdf fonts
patt-pdf doctor
```

</details>

<details>
<summary><b>Windows</b></summary>

> For a managed installation, use the PowerShell procedure above. The steps below install into a virtual environment you manage yourself.

Install the static SC OTF fonts from [Noto CJK releases](https://github.com/notofonts/noto-cjk/releases) for your user, or keep them in a folder and set `PATT_PDF_FONT_SOURCE`. Install the [Tesseract build](https://github.com/UB-Mannheim/tesseract/wiki) with English data as part of the standard setup. In PowerShell:

```powershell
git clone https://github.com/SPIRAL-EDWIN/PATT-pdf.git
cd PATT-pdf
py -3 -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install .
patt-pdf fonts
patt-pdf doctor
```

If the Python launcher is unavailable, use `python -m venv .venv`. Use a short path such as `C:\patt` if Windows long paths are disabled; if `pip install` fails with a missing temporary file or "file already exists", `python tools\install_check.py --source . --work C:\pt` retries from a clean copy in a short new folder (it never deletes anything). OpenCV wheels may not be available for every Python/CPU combination, including Windows ARM; in that case the standard `pip install .` can fail before `doctor` is available. See the [platform notes](STATUS.md).

For privacy, `install_check.py` suppresses pip's output and reports its exit code.
This does not control pip's own file logging, configuration, environment, or
process arguments: avoid placing credentials in command arguments, `PIP_LOG`,
`--log`, or shared configuration, and inspect private logs before sharing.

</details>

<details>
<summary><b>Linux (Debian / Ubuntu)</b></summary>

```bash
sudo apt install fonts-noto-cjk python3-venv
# OCR engine and English language data:
sudo apt install tesseract-ocr tesseract-ocr-eng

git clone https://github.com/SPIRAL-EDWIN/PATT-pdf.git
cd PATT-pdf
python3 -m venv .venv
source .venv/bin/activate
python -m pip install .
patt-pdf fonts
patt-pdf doctor
```

</details>

`patt-pdf fonts` copies locally available fonts into a per-user directory; it does not download them. `doctor` reports detected fonts, Tesseract and environment warnings. If `patt-pdf` cannot even start (for example an editable install from a non-ASCII folder on Python 3.11 with a non-UTF-8 locale), run `python -S tools/preflight.py` with the same Python: it needs only the standard library, prints no local paths by default, and suggests a recovery. See [font and installation details](REFERENCE.md#install) for custom paths and encoding caveats.
