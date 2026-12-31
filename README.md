<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="brand/logo-horizontal-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="brand/logo-horizontal-light.svg">
  <img alt="PATT-PDF logo" src="brand/logo-horizontal-light.svg" width="300">
</picture>

### Translate a PDF. Keep the page.

PATT-PDF puts Chinese text where the English text was,<br>
aiming to keep figures, tables, rules and numbers in place.

[![Status: experimental](https://img.shields.io/badge/status-experimental-orange)](docs/STATUS.md)
[![Tests](https://github.com/SPIRAL-EDWIN/PATT-pdf/actions/workflows/tests.yml/badge.svg)](https://github.com/SPIRAL-EDWIN/PATT-pdf/actions/workflows/tests.yml)
[![Python: ≥3.10](https://img.shields.io/badge/python-%E2%89%A53.10-blue)](pyproject.toml)
[![Windows 11 x64](https://img.shields.io/badge/Windows_11_x64-PowerShell-blue)](docs/INSTALL.md#windows-11-x64)
[![macOS: Homebrew](https://img.shields.io/badge/macOS-Homebrew-orange?logo=homebrew&logoColor=white)](docs/INSTALL.md)
[![Linux](https://img.shields.io/badge/Linux-Debian%20%C2%B7%20Ubuntu-blue?logo=linux&logoColor=white)](docs/INSTALL.md)
[![License: AGPL-3.0](https://img.shields.io/badge/license-AGPL--3.0-lightgrey)](LICENSE)

**English** · [简体中文](README.zh-CN.md)

[Install](#install) · [Use](#use) · [Results](#how-well-does-it-work) · [Limits](#limits) · [Docs](#documentation)

**Feature development is paused.** The [experimental version](docs/STATUS.md), installers and tests remain available.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/showcase/hero-dark.jpg">
  <source media="(prefers-color-scheme: light)" srcset="docs/showcase/hero-light.jpg">
  <img src="docs/showcase/hero-light.jpg" alt="Three real pages, each split along a diagonal between the English original and the PATT-PDF output in Simplified Chinese" width="100%">
</picture>

<sub>Real pages, translated with DeepL. Each page is split along a diagonal between the original and the PATT-PDF output.<br>
By PATT's own checks the paper and the form pass; the map page does not, because the text inside its images is left in English.<br>
On the map, nine short labels were corrected by hand (<a href="#sample-pages">details, sources and licences</a>).</sub>

</div>

## Install

### Windows 11 x64

Run this line from any PowerShell directory with x64 Python 3.10 or later (tested with 3.12). The installer downloads the source archive directly from GitHub.

```powershell
powershell -NoProfile -Command "& ([scriptblock]::Create((irm https://raw.githubusercontent.com/SPIRAL-EDWIN/PATT-pdf/main/install.ps1)))"
```

The Windows installer checks for fonts and OCR tools. Supply [the four Noto CJK SC fonts](docs/INSTALL.md#windows-11-x64) separately for Chinese text. Scanned pages also need Tesseract with English data.

### macOS and Linux

macOS and Linux, one command:

```bash
curl -fsSL https://raw.githubusercontent.com/SPIRAL-EDWIN/PATT-pdf/main/install.sh | bash
```

The installer works in five numbered steps and shows what each one downloads, how much, and its progress. It installs into its own folder and ends with a self-check.

- **Fast in mainland China.** Downloads go through the Tsinghua TUNA mirrors by default. The installer says so first and lets you switch to the official sources (or pass `--mirror official`).
- **Asks before it changes your system.** On a Mac without Homebrew it asks before installing Homebrew.
- **Uses what you have.** Fonts that are already installed are not downloaded again; `uv` is used when present.

Details, manual steps and uninstall: [docs/INSTALL.md](docs/INSTALL.md).

## Use

In Windows PowerShell, [configure your DeepL key](docs/INSTALL.md#prepare-fonts-and-check-the-installation) and try the first three pages.

```powershell
& "$env:LOCALAPPDATA\PATT-PDF-App\patt-pdf.cmd" run ".\paper.pdf" --pages 1-3
```

On macOS and Linux:

```bash
export DEEPL_AUTH_KEY=...            # your own DeepL API key

patt-pdf run paper.pdf               # shows the character count and asks before sending
patt-pdf run paper.pdf --pages 1-3   # try a few pages first: 7   7-9   7,9   1-3,7,10-
patt-pdf run ./papers --out ./zh --max-chars 20000 --yes      # for scripts
```

Translated PDFs go to `./translated`, and the terminal shows one line per file:

```text
pass    form.pdf    1 page                                                             → translated/form.pdf
fail    paper.pdf   2 pages: 1 pass · 1 fail  a number or URL differs from the source  → translated/paper.pdf
```

> **Check even pages marked `pass`.** The translation service can return a whole paragraph in English and the checks may miss it. Compare the result with the original for missing translations and check which item each amount belongs to. `run` also saves rendered files that fail checks. The separate `publish` command copies only `pass` files by default.

`run` leaves your source PDFs untouched and asks before sending text to DeepL unless you use `--yes`. With `--pages`, the output keeps every page and only the selected ones are translated. The [reference](docs/REFERENCE.md) covers the individual steps, including `report`, `compare` and `publish`.

## What you get

| | |
|---|---|
| **The page stays** | Text is replaced in its own box. Images, charts, table rules and page numbers are not redrawn; links are kept. |
| **Number checks** | PATT looks for the values it extracts from the source in the translated text. This caught DeepL turning `62B` into `62亿` instead of `620亿`. |
| **Page reports** | Each page is marked `pass`, `review`, `unverified` or `fail`. The report lists the issues the checks found. |
| **Your budget** | Preview the character count, set a limit with `--max-chars` and reuse cached translations to reduce repeat requests. |
| **Offline when needed** | Planning, layout tests and hand-made translations need no network. OCR runs locally and only on pages that need it. |

## How well does it work?

Fourteen pages from seven public documents, translated with DeepL and rated by PATT's own checks:

| Document | Pages | Result | Why not all pass |
|---|:---:|---|---|
| Research paper with figures · arXiv 2201.11903 | 2 | 1 pass · 1 fail | DeepL changed a figure (`62B` → `62亿`) |
| Two-column paper with tables and charts · arXiv 2302.13971 | 3 | 2 review · 1 fail | link areas to check; one figure differs from the source |
| Journal article · PLOS ONE | 3 | 2 review · 1 fail | link areas to check; a footnote mark was redrawn |
| Standard with diagrams · NIST CSWP 29 | 2 | 1 review · 1 fail | text inside an image stays English |
| Tax form · IRS W-9 | 1 | 1 pass | |
| Fact sheets with maps and photos · USGS | 3 | 3 fail | text inside images stays English |

A `fail` points to a detected problem on the page. A `pass` means the automatic checks found no issue. See the [sample report](docs/sample/REPORT_SAMPLE.md) for examples.

<sub>Measured with v0.4.0.dev0 on Linux. What was run on which machine, and what was not, is listed in [docs/STATUS.md](docs/STATUS.md).</sub>

## Limits

PATT-PDF is experimental. Keep these limits in mind when reviewing the output.

- **Languages:** English → Simplified Chinese only.
- **Images:** text inside images stays English (and is reported).
- **Curved text:** labels that follow a curve, as on maps, stay English. An upright label with no room next to one keeps its English text too.
- **Terminology:** without a glossary, short labels can be mistranslated ("Faults" on a map became "malfunctions").
- **Styles:** italics and link colours inside a paragraph are lost.
- **Tables and formulas:** table cells are translated in place but not re-flowed; formulas can break.
- **Interface:** command line only.
- **Platforms** · [Test coverage](docs/STATUS.md) includes Windows 11 x64, Linux and macOS. Intel Macs were tested in CI. Installing Homebrew on a fresh Mac and the Fedora, Arch and openSUSE packages remain unverified.

## Privacy and cost

The work folder stores source text and translations in plain text. DeepL receives the text you translate and decides the bill. Read [DeepL, privacy and cost](docs/REFERENCE.md#deepl-key-cost-and-privacy) first.

## Documentation

[Install](docs/INSTALL.md) · [Reference](docs/REFERENCE.md) · [Status and verification](docs/STATUS.md) · [Changes](CHANGELOG.md) · [Architecture](docs/ARCHITECTURE.md) · [Contributing](CONTRIBUTING.md) · [Security](SECURITY.md)

```bash
python -m pip install -e '.[dev]' && python -m pytest -q      # development
```

## Sample pages

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/showcase/more-dark.jpg">
  <source media="(prefers-color-scheme: light)" srcset="docs/showcase/more-light.jpg">
  <img src="docs/showcase/more-light.jpg" alt="Three more real pages split along a diagonal between original and translation" width="100%">
</picture>

The pictures are made with `tools/diagonal_compare.py` from these documents; the documents themselves are not in the repository.

- Wei et al., *Chain-of-Thought Prompting Elicits Reasoning in Large Language Models*, [arXiv:2201.11903](https://arxiv.org/abs/2201.11903), CC BY 4.0.
- Touvron et al., *LLaMA: Open and Efficient Foundation Language Models*, [arXiv:2302.13971](https://arxiv.org/abs/2302.13971), CC BY 4.0.
- Coyle et al., [PLOS ONE 17(1): e0262897](https://doi.org/10.1371/journal.pone.0262897), CC BY 4.0.
- U.S. Geological Survey Fact Sheet 2016–3020; NIST CSWP 29; IRS Form W-9: works of the U.S. government.

The Chinese text in the pictures is machine translation (DeepL) placed by this tool. It is a modified version of the originals and is not endorsed by their authors. Five of the six pages are shown as translated. On the map page nine short labels were corrected by hand, as you would with a glossary: the legend title "Faults" (DeepL: 故障, "malfunctions"; shown: 断层), the fault names Mission and Butano, and six place names set in two lines, such as San Francisco, which earlier versions translated line by line. Six legend entries that DeepL had received in pairs were split without changing its words.

## License

[AGPL-3.0-or-later](LICENSE). PATT-PDF builds on PyMuPDF/MuPDF (AGPL or commercial). Dependencies and fonts: [third-party notices](THIRD_PARTY_NOTICES.md).
