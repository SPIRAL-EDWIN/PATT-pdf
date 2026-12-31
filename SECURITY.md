# Security

## Reporting a vulnerability

Please report security problems privately through GitHub: on the repository page choose
**Security → Report a vulnerability**. If that is not available, open an issue that says
only that you have a security report, without details, and wait for a contact.

Feature development is paused. Private reporting remains open. There is no guaranteed
response time or bounty.

## What is in scope

- Both installers (`install.sh` and `install.ps1`), including their downloads, upgrades
  and removal of managed environments.
- Handling of the DeepL key: the key is read from the environment or a private file, is never
  printed or logged, and must not appear in reports, caches or diagnostics.
- Leaks of local paths or document content into files meant to be shared (`patt-pdf report`,
  `patt-pdf doctor`, `tools/preflight.py`).
- Crashes or code execution from a crafted PDF **in PATT-PDF's own code**. Problems inside
  PyMuPDF/MuPDF, Tesseract or OpenCV belong to those projects; tell us too if PATT-PDF can
  avoid them.

## What to know as a user

- The working folder (`--state`) stores source text and translations in plain text. Keep it
  private; it is not meant to be shared or committed.
- With the DeepL backend, `run` asks before sending document text unless you use `--yes`.
  Without a terminal it requires both `--yes` and `--max-chars`.
- On Windows, `install.ps1` downloads the project from GitHub by default when run through
  the one-line command. It uses pip to install dependencies.
- By default the macOS and Linux installer downloads through mirrors operated by Tsinghua University (TUNA).
  Mirror files are copies kept by the mirror operator. Choose `--mirror official` if you
  prefer the original sources. Reading the script before running it is always possible:
  see `docs/INSTALL.md`.
- Please report issues against the latest commit on `main`. There are no maintained release branches.
