# PATT-PDF

**Position-Aware Translation Toolkit for PDF.** PATT-PDF replaces English text in PDF pages with Simplified Chinese and tries to put it at the original position. It is designed to leave numbers, amounts, page and section numbers, tables, backgrounds and graphics in place, and it checks afterwards whether it did.

> **Status: experimental.** Platform test results, fixture coverage and outstanding checks for the current checkout are in the [status report](STATUS.md). Review translated PDFs before using them.
>
> 中文说明见下方 [中文](#中文)。

PATT-PDF is a layout workflow built around an existing machine-translation service (DeepL) plus two offline backends. **It is not a translation model.** Translation quality is that of the service you choose.

## What it does, and how well

| Page type | Handling | Evidence (v0.2) |
|---|---|---|
| Text layer (born-digital PDF) | Only the glyphs to be translated are removed; Chinese is drawn into the same box. Figures, `$`, `(61,451)`, `—`, page numbers, ratings (AAA, Baa2…) and URLs are kept as the original glyphs. | Synthetic TOC, balance sheet and ruled-table tests: kept figures are pixel-identical in the output |
| Vector glyphs (text drawn as outlines, e.g. "Print to PDF") | OCR finds line boxes; covered outline paths are removed; Chinese is drawn. Figures read by OCR are flagged for review. | 1 synthetic fixture; needs Tesseract with English data |
| Scanned pages | OCR, local background fill or inpaint, Chinese overlay. Textured backgrounds are refused and reported. | 1 synthetic fixture; experimental |
| Text inside images | **Not translated.** Reported; the page cannot reach status `pass`. | — |
| Underlines, strike-through lines, links on translated text | Whole-line decorations are redrawn under the Chinese text with the same colour, thickness and offset; link areas follow the text and link targets are preserved. When a line cannot be mapped or removed safely it is **left at its original length** and the page is marked `review` (a fallback, not a fix). Table borders and separators are not touched. | Synthetic fixtures only (PyMuPDF 1.28.2 and 1.25.2 on Linux); not tested on real PDFs. Details and gaps in `docs/STATUS.md` §3 |
| Rotated labels | Drawn at the original angle. | 1 fixture (90°) |
| CropBox offset from MediaBox | Page box normalised so drawn text lands on the page. | 1 fixture |
| Damaged, encrypted or 0-page PDFs | Reported as per-file errors; the batch continues. | 4 fixtures |

Not supported: table structure detection (cells are handled line by line), vertical or right-to-left text, target languages other than Simplified Chinese, a GUI, and LLM or agent backends.

## Install

PATT-PDF is one Python package with one engine for all systems; only the OS boundary (paths, file locks, font and Tesseract locations, console encoding) differs, in `src/patt_pdf/osenv.py`. On macOS and Linux the one-line installer (`install.sh`, see the README) installs fonts and Tesseract through the system's package manager (Homebrew, `apt-get`, `dnf`, `pacman`, `zypper`) and the package into a private virtual environment; on Windows 11 x64 use the [PowerShell installer](INSTALL.md#windows-11-x64). For all platforms, `pip` picks the matching PyMuPDF/NumPy/OpenCV wheels for your OS and CPU, if they exist for your Python version. PATT-PDF itself never downloads fonts or Tesseract.

Requirements: Python 3.10–3.13; Noto Sans CJK SC and Noto Serif CJK SC (Regular and Bold, SIL OFL 1.1); Tesseract with English data (`eng`) for OCR.

| | Fonts (official sources) | Tesseract (standard setup) |
|---|---|---|
| Debian/Ubuntu | `sudo apt install fonts-noto-cjk` | `sudo apt install tesseract-ocr tesseract-ocr-eng` |
| macOS | `brew install --cask font-noto-sans-cjk font-noto-serif-cjk`, or the OTF files from [notofonts/noto-cjk](https://github.com/notofonts/noto-cjk/releases) | `brew install tesseract` |
| Windows | static SC OTF files from [notofonts/noto-cjk releases](https://github.com/notofonts/noto-cjk/releases), installed "for me" or kept in a folder | [UB Mannheim build](https://github.com/UB-Mannheim/tesseract/wiki) (installer or extracted), or `winget install UB-Mannheim.TesseractOCR` |

```bash
cd PATT-pdf
python3 -m venv .venv && . .venv/bin/activate      # Windows: py -3.12 -m venv .venv (no py launcher: python -m venv .venv); .venv\Scripts\Activate.ps1
pip install .                                        # includes OpenCV; install Tesseract separately
patt-pdf fonts                                       # copies the SC faces into a per-user font directory
patt-pdf doctor                                      # read-only: OS/CPU, encodings, fonts, Tesseract, warnings
```

* **Fonts** are searched in this order, without duplicates: `PATT_PDF_FONT_SOURCE` (several folders separated by `:`, or `;` on Windows), then your own font folder (`%LOCALAPPDATA%\Microsoft\Windows\Fonts`, `~/Library/Fonts`, `~/.local/share/fonts`), then the system font folders. Or set `PATT_PDF_FONT_DIR` to a folder that already contains `NotoCJKsc-SansR.otf`, `-SansB`, `-SerifR` and `-SerifB`. PATT-PDF never installs fonts into system folders.
* **Tesseract** is looked for as `PATT_PDF_TESSERACT`, then `tesseract` on `PATH`, then the default install folders (Windows: `%ProgramFiles%\Tesseract-OCR`, `%LOCALAPPDATA%\Tesseract-OCR`; macOS: Homebrew). If `PATT_PDF_TESSERACT` points to a missing file, PATT-PDF reports that instead of using another installation. Without Tesseract, scanned and outlined pages are `fail` (`page_not_processed`) and the rest of the batch continues.
* **Editable installs** (`pip install -e`) put a `.pth` file into the environment. Older `site.py` versions (CPython 3.10, 3.11 and 3.12.0–3.12.3) read it with the *locale* encoding; CPython 3.12.4+ and 3.13+ read it as UTF-8 first. With an older `site.py`, a non-ASCII source folder and a non-UTF-8 locale, the package may not be importable, and on 3.11+ `PYTHONUTF8=1` does **not** help. On Linux there is a second case: in a legacy locale without UTF-8 Mode the *file system* encoding is not UTF-8, so even 3.12.4+ cannot find a non-ASCII folder (here `PYTHONUTF8=1` does help). Tested with real CPython 3.10.12, 3.11.18 and 3.12.16 builds on Linux; not yet confirmed on macOS or Windows. Use a regular install (`pip install .`) or an ASCII-only folder. `patt-pdf doctor` shows `pth_strategy` (read from the code your Python actually runs, also when `site` is frozen) and warns about the *current* environment; it cannot run at all once an editable install has stopped importing. In that case use `python -S tools/preflight.py` (standard library only): it reports whether the interpreter starts, whether `patt_pdf` imports, how each non-ASCII `.pth` line is decoded, and how to recover. Confirmed on a real Mac (v0.3.5 retest): Python 3.11.16, en_US.ISO8859-1 / zh_CN.GBK, editable install from a non-ASCII folder is not importable; 3.12.16 is.
* **Windows long paths:** with `LongPathsEnabled` off, paths of 260+ characters fail, including pip's build folders. Use short folders such as `C:\patt\in`; PATT-PDF does not change the registry. Extended paths (`\\?\C:\…`) worked in one test but are not supported everywhere.

## One command: `run`

```bash
patt-pdf run paper.pdf                        # DeepL; shows the estimate and asks before sending
patt-pdf run paper.pdf --pages 1-3,7          # only these pages are translated; the output keeps all pages
patt-pdf run ./in --out ./zh --max-chars 20000 --yes
patt-pdf run ./in --backend manual --manual-tm tm.json        # offline, fixed translations
```

`run` performs the steps of the next section in order and copies every rendered file to `--out` (default `./translated`), whatever its status. It prints one line per file: status, pages, the main reason, the output file. It writes no status file; use `patt-pdf report` for details. The working folder (`--state`, default `./patt-work`) is private and lets an interrupted run continue.

* A paid backend is called only after you answer `y`, or with both `--max-chars` and `--yes` when there is no terminal to ask in (scripts, CI). Otherwise nothing is sent and the exit code is 2.
* Files that already exist in `--out` are not overwritten. The one exception is output that this working folder wrote itself and that has not been changed since; running the same command again replaces it.
* Exit codes are those of `render` (below): 0 all files pass, 2 a file failed, could not be read or was not written, 3 review needed. 130 after Ctrl-C.
* The summary is in Chinese when the locale (`LANG`, or `PATT_PDF_LANG`) starts with `zh`.

**Page selection (`--pages`).** A comma-separated list of pages and ranges, 1-based: `7`, `7-9`, `7,9`, `1-3,7,10-` (`10-` = to the last page, `-3` = the first three). It applies to one document; with a folder, pick the file with `--files`. `plan`, `estimate`, `translate`, `render`, `compare` and `run` accept it; use the same selection for all steps of one job. Only the selected pages are analysed, counted, sent and checked. The output PDF keeps every page; pages outside the selection are unchanged and are not listed in reports. The selection is not part of the translation identity, so widening it later does not send text again.

**Progress and speed.** `plan`, `render` and `run` print progress on stderr (one rewritten line in a terminal, one plain line per file when redirected); `--quiet` turns it off. Pages that need Tesseract (scans, pages with images) are analysed in separate processes: `--workers N`, default the CPU count up to 4.

**Text that is deliberately left as it is.** Text made only of names, codes and figures (`LLaMA 7B`, `GPT-3`, `13.0B`) is not sent. Text set along a curve (map labels) stays in place and is listed as `curved_text_left_english`; an upright label that has no room next to such text keeps its source text (`label_left_source`). A translation that cannot be used (for example the name of the target language appended to it) is repaired, retried once with context, or replaced by the source text (`translation_left_source`, review); it is never drawn.

## Quick start (offline, no API)

```bash
patt-pdf plan      ./in --state ./work                                    # analyse pages; no network
patt-pdf estimate  ./in --state ./work --backend manual --manual-tm tm.json
patt-pdf translate ./in --state ./work --backend manual --manual-tm tm.json --max-chars 100000
patt-pdf render    ./in --state ./work --backend manual --manual-tm tm.json   # writes ./work/out/... and QA
patt-pdf report    ./in --state ./work --out report.md
patt-pdf compare   ./in --state ./work --out ./cmp                        # original | output PNGs
patt-pdf publish   ./in --state ./work --dest ./translated --suffix " zh-Hans"
```

Rules for the input, state and output folders:

* `./in` may be a single PDF or a folder; the folder structure is preserved in the output.
* `./work` is a private state directory. It must not be inside `./in`, and PATT-PDF does not write to `./in`.
* `publish` never overwrites existing files.

**Translation identity.** Cached translations are stored per backend and configuration: engine, language pair, manual-TM file content and glossary content. Pass the same `--backend`, `--manual-tm` and `--glossary` options to `estimate`, `translate` and `render`. Translations from a different identity are never used, so placeholder text from `pseudo` can never end up in a DeepL or manual output.

Backends:

* `--backend manual --manual-tm tm.json` uses fixed translations `{ "source": "译文" }`. Deterministic and offline. The file must be UTF-8 (a BOM, as written by Windows Notepad, is accepted); the same applies to `--glossary` files.
* `--backend pseudo` produces placeholder Chinese of realistic length, for layout testing only. Its output always gets status `fail` and is never published.
* `--backend deepl --yes` uses the DeepL API (see below).

If you change the PDF, the engine version or the OCR setting after planning, every later command refuses the stale plan and asks you to run `plan` again.

## QA statuses, publishing and exit codes

`render` writes per-page QA to `./work/qa/`. Each page and file gets one of these statuses:

| Status | Meaning |
|---|---|
| `pass` | No automatic check found a problem |
| `review` | A human must look: figures read by OCR, text shrunk to fit, a kept item restored after editing, an underline or link area that could not be moved with the text, curved text or an unusable translation left as source text, or an explicitly accepted limitation |
| `unverified` | A needed check could not run: OCR unavailable, residual check skipped, an image that OCR could not read, or possible outlined text on a page without a text layer |
| `fail` | A known problem: untranslated or residual English, a number/URL mismatch, a changed kept figure, overflow, text crossing a table border, a lost link, image text left in English, or pseudo output |
| `error` | The file could not be processed |

`publish` copies only `pass` files by default; `--min-status review` also copies `review` files. Files whose source changed after rendering are not published. You can accept a known limitation on purpose with `patt-pdf accept SRC --state DIR --file F --page N --issue ISSUE --note "why"`. The page then becomes `review`, and the acceptance is listed in the report. Number and URL mismatches, changed kept figures and lost links cannot be accepted.

Exit codes:

| Code | Meaning |
|---|---|
| `0` | Complete: every file passed |
| `1` | Error: bad arguments, no readable input at all, a stale or missing plan, or an exception |
| `2` | Incomplete: partial translation, some input files unreadable, budget or quota refusal, QA `fail`/`unverified`, or files skipped by `publish` |
| `3` | Rendered, but at least one file needs review |

Passing automatic QA does **not** prove a page is completely or correctly translated. Look at the `compare` images, especially for financial statements.

## DeepL: key, cost and privacy

* **Key:** set `DEEPL_AUTH_KEY`, or save the key into a private file by piping it on stdin: `pbpaste | patt-pdf key save` on macOS, or `Get-Clipboard | patt-pdf key save` on Windows. On macOS and Linux the key file is created with owner-only permissions (0600); on Windows it inherits the access rights of its folder (`%APPDATA%\patt-pdf`). Existing key files are never overwritten. The key is never printed or logged, and is not part of any cache key.
* **Cost:** DeepL bills source characters, spaces included. `estimate` reports the de-duplicated count for the selected translation identity. `translate` refuses to start when the estimate exceeds `--max-chars`, or exceeds the remaining account quota minus a 20,000-character reserve. Plans differ: according to DeepL's help centre ("DeepL API plans", checked 2026-11-06), the free *Developer* plan has a **one-time total of 1,000,000 characters that does not reset**, and the legacy *API Free* plan (no longer sold) allows 500,000 characters per month. Check your plan with `patt-pdf usage --state ./work`.
* **Concurrency, retries and billing:** at most `--workers` requests are in flight, under a global rate limit (`--qps`). Every HTTP attempt, retries included, is counted in `sent_chars` and refused *before sending* if it would exceed `--max-chars`. After HTTP 456 or 401/403, no new request is sent, but requests already in flight cannot be recalled. The summary also reports `possibly_billed_chars`: attempts whose outcome is unknown (timeout, network error, server error), which DeepL may have processed. The billed delta reported by DeepL is recorded when available. DeepL decides what it bills; PATT-PDF cannot guarantee the billed amount. Keep the reserve.
* **Glossary:** `--glossary file.tsv` is part of the translation identity. The first run that passes all budget checks creates a glossary in your DeepL account (a remote write), which is reused while the file content is unchanged. PATT-PDF never deletes it; manage it in your DeepL account if needed.
* **Privacy:** only the text of translatable segments is sent to DeepL. The state directory stores source sentences and translations in plain text (`tm.jsonl`); treat it as confidential and do not commit it. To clear the cache, delete the state directory.
* **Sharing reports and logs:** before writing error messages into state files, reports and the console, PATT-PDF replaces absolute local paths. Paths inside the input and state folders become `<input>/…` and `<state>/…`; any other absolute path with at least two segments, `~/…`, `file://` URLs and single-segment root paths that are quoted or have a file extension (`'/secret'`, `/notes.pdf`) become `<path>/<name>`. An unquoted single segment without an extension (`/secret`) is left alone, because it cannot be told apart from text such as `/help` (on Windows, macOS and Linux, also in escaped and UNC form). This is a best-effort filter, not a guarantee:
  * File names, folder names *inside* your input folder, sentences from your PDFs (in the TM and QA details) and user names that are part of other text are **not** removed.
  * Check a report or log before you share it.

## Platforms

| Platform | Status |
|---|---|
| Linux aarch64 (container), Python 3.10.12, PyMuPDF 1.28.2 and 1.25.2, Tesseract 4.1.1 | v0.3.8.dev0 tested offline (CPython 3.10.12, python-build-standalone 3.11.18/3.12.16), also under GBK/CP1252 locales and with simulated Windows console encodings (`docs/STATUS.md`) |
| macOS arm64 | v0.3.5 on the user's Mac (macOS 27.2, Python 3.11.16 and 3.12.16, with and without Tesseract): full suite passed; editable install from a non-ASCII folder fails on 3.11 with a legacy locale (documented; diagnose with `tools/preflight.py`). **v0.3.6 not yet re-tested** |
| Windows x64 | v0.3.5 on the user's PC (Windows 11, Python 3.12.10, code page 65001, with and without Tesseract): one test-tool failure (R01, fixed in v0.3.6), first install failed in a deep folder (R02, see `tools/install_check.py`); everything else passed. **v0.3.6 not yet re-tested**; cp936/cp1252 systems never tested |
| GitHub CI | Default matrix since v0.3.8: Linux (x64, arm64) and macOS (arm64, Intel) only. Last run `c6c9ed5` (42487953018): Linux 4/4, macOS 3/3 passed; Windows 0/3 (test collection error, fixed in v0.3.8; Windows jobs then removed from this matrix). v0.3.8 not run |
| Windows 11 x64 | native validation and outstanding limits in [STATUS.md](STATUS.md) |

## Development

```bash
pip install -e ".[ocr,dev]"   # editable: use an ASCII-only source folder (see Install)
python -m pytest -q          # offline; synthetic fixtures; OCR tests are skipped without tesseract
```

See `docs/STATUS.md` (what is verified and what is not), `docs/ARCHITECTURE.md`, `docs/BASELINE.md` and `docs/MIGRATION.md`.

## Licence and acknowledgements

AGPL-3.0-or-later, because PyMuPDF/MuPDF is offered under AGPL-3.0 or a commercial licence. What this means for you depends on how you distribute or deploy PATT-PDF (for example, as a network service). See `LICENSE` and `THIRD_PARTY_NOTICES.md`; this is not legal advice. The project builds on PyMuPDF/MuPDF (Artifex), fontTools, NumPy, OpenCV, Tesseract OCR and the Noto CJK fonts (Adobe/Google, SIL OFL 1.1). BabelDOC / pdf2zh-next were studied for comparison; no code was taken from them.

---

## 中文

**PATT-PDF（面向位置的 PDF 翻译工具包）**：把 PDF 页面中的英文替换为简体中文，并尽量放在原位置。设计目标是保留数字、金额、页码、目录编号、表格、背景和图形，并在事后检查是否做到。

> **状态：实验性。** 当前版本的平台验证、测试样本和待核查项目见[状态报告](STATUS.md)。使用译文前请检查输出 PDF。

PATT-PDF 是一套围绕现有机器翻译服务（DeepL）和两个离线后端的版面处理流程，**不是翻译模型**，译文质量取决于所选服务。

**翻译身份：**缓存按“后端 + 配置”（引擎、语言对、人工译文文件内容、术语表内容）分开存放。`estimate`、`translate`、`render` 请使用相同的 `--backend`、`--manual-tm`、`--glossary`。不同身份的译文互不混用，`pseudo` 的占位文字不会进入正式译本。PDF 内容、引擎版本或 OCR 设置变化后，旧规划会被拒绝使用，需要重新运行 `plan`。

**QA 状态：**
- `pass`：自动检查未发现问题。
- `review`：需要人工复核，例如 OCR 识别出的数字、无法随译文移动的下划线或链接区域，或已明确接受的限制。
- `unverified`：有检查无法运行，例如没有 OCR、或图片无法识别。
- `fail`：存在已知问题，例如未译、残留英文、数字或网址不一致、保留区域被改动、译文压过表格竖线、链接丢失，或使用了 `pseudo` 后端。
- `error`：文件无法处理。

`publish` 默认只发布 `pass` 的文件。可用 `patt-pdf accept` 明确接受某项限制，该页会变为 `review`，并在报告中留下记录；数字或网址不一致、保留区域被改动不能被接受。

**下划线与链接：**整行的下划线或删除线会按中文实际宽度重画（颜色、粗细、偏移不变）；链接区域随文字移动，链接目标不变。无法可靠对应或无法安全移除的线条保持原长度并标为 `review`（这是保守降级，不是视觉修复）；表格边框和分隔线不会被改动。以上只在合成样本上验证过。详见 `docs/STATUS.md` 第 3 节。

**编码：**人工译文文件（`--manual-tm`）、术语表和密钥文件须为 UTF-8（允许 BOM，例如记事本保存的文件）；其他编码会给出明确错误，不会按系统代码页猜测。

**跨平台：**Linux、macOS、Windows 共用同一套引擎，只有路径、文件锁、字体和 Tesseract 位置、控制台编码等系统差异集中在 `src/patt_pdf/osenv.py`，不维护三套核心。macOS 和 Linux 可用一行命令安装脚本（`install.sh`，见 README）：它通过系统包管理器（Homebrew、`apt-get`、`dnf`、`pacman`、`zypper`）安装字体和 Tesseract，并把软件包装进独立的虚拟环境；Windows 11 x64 使用 PowerShell 安装器（见安装说明），`pip` 会按系统和 CPU 选用合适的依赖 wheel（前提是该 Python 版本有对应 wheel）。PATT-PDF 本身不会下载字体或 Tesseract。

- **安装与检查：**`pip install .`（包含 OpenCV），另行安装带英文数据的 Tesseract，然后 `patt-pdf fonts`，再用 `patt-pdf doctor` 只读检查系统、编码、字体、Tesseract 和已知风险。
- **字体查找顺序：**`PATT_PDF_FONT_SOURCE` → 用户字体目录 → 系统字体目录，不重复。
- **Tesseract：**`PATT_PDF_TESSERACT` → `PATH` → 系统默认安装目录。缺少 Tesseract 时，扫描页和转曲页为 `fail`（`page_not_processed`），其余文件继续处理。
- **可编辑安装（`pip install -e`）：**较旧的 `site.py`（CPython 3.10、3.11、3.12.0–3.12.3）按区域编码读取 `.pth` 文件，3.12.4 起和 3.13 起改为先按 UTF-8 读取。使用较旧版本、源码目录含中文且区域编码不是 UTF-8 时，可能无法导入；在 3.11 及以上，`PYTHONUTF8=1` **无效**。Linux 上还有第二种情况：旧区域设置且未开 UTF-8 模式时，文件系统编码不是 UTF-8，即使 3.12.4+ 也找不到中文目录（这时 `PYTHONUTF8=1` 有效）。以上已在 Linux 上用真实的 CPython 3.10.12、3.11.18、3.12.16 测试，尚未在 macOS、Windows 上实测。请改用普通安装或纯英文目录。`patt-pdf doctor` 显示 `pth_strategy`（从当前 Python 实际运行的代码读取，`site` 被冻结时也有效），并只针对**当前**环境给出警告；可编辑安装已经无法导入时，doctor 本身也无法运行。这时请用同一个 Python 运行 `python -S tools/preflight.py`（只依赖标准库）：它分别报告解释器能否启动、`patt_pdf` 能否导入、每条含中文的 `.pth` 如何解码，以及恢复方法。v0.3.5 的 Mac 复测已确认：Python 3.11.16 在 en_US.ISO8859-1 / zh_CN.GBK 下，从中文目录做的可编辑安装无法导入；3.12.16 正常。
- **Windows 长路径：**未开启 `LongPathsEnabled` 时，260 字符以上的路径会失败；请使用较短的目录。PATT-PDF 不修改注册表。

**平台验证状态：**
- macOS 和 Linux 由本项目维护；Windows 11 x64 的验证结果见 [STATUS.md](STATUS.md)。
- 本版本（v0.3.8.dev0）只在 Linux aarch64 容器中测试过，尚未在 CI 和 Mac 上运行。默认 CI 只包含 Linux 和 macOS。
- 上一个公开提交 `c6c9ed5` 的 CI（run 42487953018）：Linux 4/4、macOS 3/3 通过；Windows 3 个任务在测试收集阶段失败（本版已修复收集问题，并按分工从默认 CI 移除 Windows 任务）。
- 真实 PDF、真实翻译 API 均未验证。
- **阶段尚未完成；阶段完成也不等于可用于生产。**

**退出码：**0 = 全部完成；1 = 错误（包括所有输入都无法读取）；2 = 未完成、部分输入无法读取、被拒绝或有失败；3 = 需要人工复核。

**DeepL：**
- **密钥：**用 `pbpaste | patt-pdf key save` 保存为仅本人可读的文件，不打印、不写日志，也不进入缓存键。
- **预算：**`translate` 必须设置 `--max-chars`；若估算超出预算，或超出“账户剩余额度减 20,000 字符保留量”，则拒绝执行。
- **重试与计费：**每次 HTTP 请求（含重试）都计入 `sent_chars`，发送前若会超过 `--max-chars` 即停止；超时或网络错误等结果未知的请求单列为“可能已计费”。是否计费由 DeepL 决定，PATT-PDF 无法严格保证。
- **术语表：**`--glossary` 会在通过预算检查后的首次运行时在你的 DeepL 账户中创建术语表（远程写入），内容不变时复用，PATT-PDF 不会删除它。
- **隐私：**状态目录中的 `tm.jsonl` 以明文保存原文和译文，请勿公开或提交到 Git。
- **分享报告和日志前：**错误信息里的本机绝对路径会被替换为 `<input>/…`、`<state>/…` 或 `<path>/文件名`，Windows、macOS、Linux 的转义写法和 UNC 写法都会处理。根目录下的单层路径只有在带引号或带扩展名时才会被替换（如 `'/secret'`、`/notes.pdf`）；不带引号也没有扩展名的 `/secret` 会原样保留，因为它无法与 `/help` 这类普通文字区分。但这只是尽力而为的过滤：输入目录内的文件名和子目录名、PDF 中的句子、混在其他文字中的用户名都不会被去除。分享前请自行检查。

**许可证：**AGPL-3.0-or-later，原因是 PyMuPDF/MuPDF 采用 AGPL-3.0（或商业许可）。具体义务取决于分发或部署方式，以上不构成法律意见。详见 `LICENSE` 与 `THIRD_PARTY_NOTICES.md`。
