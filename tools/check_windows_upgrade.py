"""Exercise the native checkout upgrade while the previous launcher is planning a PDF."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time

import pymupdf

ROOT = Path(__file__).resolve().parents[1]


def check(prefix: Path) -> None:
    launcher = prefix / "patt-pdf.cmd"
    before = launcher.read_bytes()
    expected = subprocess.run([str(launcher), "doctor"], timeout=60).returncode
    assert expected in (0, 2), f"Unexpected diagnostic result: {expected}"
    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp)
        with pymupdf.open() as doc:
            doc.new_page().insert_text((40, 50), "An offline upgrade test.")
            doc.save(work / "paper.pdf")
        # Hold the job after a real state write. Continue on stdin after the upgrade.
        (work / "sitecustomize.py").write_text(
            "from pathlib import Path\n"
            "import sys\n"
            "from patt_pdf import jobs\n"
            "write = jobs.atomic_write_text\n"
            "def pause_after_write(*args):\n"
            "    write(*args)\n"
            "    if not Path('ready').exists():\n"
            "        Path('ready').touch()\n"
            "        sys.stdin.readline()\n"
            "jobs.atomic_write_text = pause_after_write\n", encoding="utf-8")
        with subprocess.Popen([str(launcher), "plan", "paper.pdf", "--state", "state", "--no-ocr"],
                              stdin=subprocess.PIPE, cwd=work,
                              env=dict(os.environ, PYTHONPATH=tmp)) as job:
            try:
                deadline = time.monotonic() + 60
                while not (work / "ready").exists():
                    if job.poll() is not None or time.monotonic() > deadline:
                        raise RuntimeError("Old CLI did not reach its first state write")
                    time.sleep(0.1)
                old = next(prefix.glob("env-*"))
                files = {p.relative_to(old) for p in old.rglob("*") if p.is_file()}
                upgrade = subprocess.run(["powershell.exe", "-NoProfile", "-File", str(ROOT / "install.ps1"),
                                          "-InstallDir", str(prefix), "-Python", sys.executable], timeout=300)
                assert launcher.read_bytes() != before, "New launcher was not activated"
                assert upgrade.returncode == expected, f"Upgrade reported {upgrade.returncode} after activation"
                assert all((old / p).is_file() for p in files), "Active environment was partially deleted"
                subprocess.run([str(launcher), "--version"], cwd=work, check=True, timeout=30)
            finally:
                job.communicate(input=b"continue\n", timeout=60)
            assert job.returncode == 0
        plan = json.loads((work / "state/plans/paper.pdf.json").read_text(encoding="utf-8"))
        assert plan["complete"] and plan["doc_pages"] == 1


if __name__ == "__main__":
    check(Path(sys.argv[1]).resolve())
