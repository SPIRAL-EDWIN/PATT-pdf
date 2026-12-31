# Install a checkout or a GitHub source archive for one Windows user. Run with -Uninstall to remove it.
[CmdletBinding()]
param(
    [string]$InstallDir = (Join-Path $env:LOCALAPPDATA 'PATT-PDF-App'),
    [string]$Python = 'python',
    [ValidatePattern('^[A-Za-z0-9][A-Za-z0-9._-]*$')]
    [string]$Ref,
    [switch]$Uninstall
)
$ErrorActionPreference = 'Stop'
$markerText = 'PATT-PDF Windows installer v1'

function Assert-PlainDirectory([string]$path) {
    $dir = Get-Item -LiteralPath $path -Force
    if (!$dir.PSIsContainer -or ($dir.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw "Expected a regular directory: $path"
    }
}

function Remove-Environment([string]$path) {
    $parent = [IO.Path]::GetDirectoryName($path)
    $name = [IO.Path]::GetFileName($path)
    if ($parent -ne $root -or $name -notmatch '^env-[0-9a-f]{32}$') {
        throw "Unexpected environment path: $path"
    }
    $retired = "$path.retired"
    $target = if (Test-Path -LiteralPath $path) { $path } else { $retired }
    Assert-PlainDirectory $target
    $ownerFile = Join-Path $target '.patt-owned'
    if ([IO.File]::ReadAllText($ownerFile) -ne $markerText) {
        throw "Unrecognized environment: $target"
    }
    # An image mapped into a running Windows process cannot be opened for writing.
    # Check the entry points before changing any paths: Windows can rename a
    # directory that contains a mapped executable or DLL.
    foreach ($exe in 'patt-pdf.exe', 'python.exe', 'pythonw.exe') {
        $image = Join-Path $target "Scripts\$exe"
        if (Test-Path -LiteralPath $image -PathType Leaf) {
            $probe = [IO.File]::Open($image, 'Open', 'Write', 'None')
            $probe.Dispose()
        }
    }
    # Never recurse through a junction or symlink, even under an owned environment.
    $pending = New-Object 'System.Collections.Generic.Stack[string]'
    $pending.Push($target)
    while ($pending.Count) {
        foreach ($item in (Get-ChildItem -LiteralPath $pending.Pop() -Force)) {
            if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Linked item: $($item.FullName)" }
            if ($item.PSIsContainer) { $pending.Push($item.FullName) }
        }
    }
    # Keep a stable cleanup path for retry if removal is interrupted.
    if ($target -eq $path) {
        # A just-exited CLI can briefly leave the directory busy on Windows.
        for ($attempt = 0; ; $attempt++) {
            try { [IO.Directory]::Move($path, $retired); break }
            catch [System.UnauthorizedAccessException], [System.IO.IOException] {
                if ($attempt -ge 5) { throw }
                Start-Sleep -Milliseconds 400
            }
        }
    }
    foreach ($item in (Get-ChildItem -LiteralPath $retired -Force)) {
        if ($item.Name -ne '.patt-owned') { Remove-Item -LiteralPath $item.FullName -Force -Recurse }
    }
    Remove-Item -LiteralPath (Join-Path $retired '.patt-owned')
    [IO.Directory]::Delete($retired)
}

function Read-Launcher([string]$file) {
    $content = [IO.File]::ReadAllText($file)
    if ($content -notmatch '^@"%~dp0(env-[0-9a-f]{32})\\Scripts\\patt-pdf\.exe" %\*\r?\n$') {
        throw "Unrecognized launcher: $file"
    }
    return Join-Path $root $Matches[1]
}

function Remove-RetiredEnvironments([string]$active) {
    foreach ($receipt in (Get-ChildItem -LiteralPath $root -Filter 'retire-env-*.pending' -File)) {
        if ($receipt.Name -notmatch '^retire-(env-[0-9a-f]{32})\.pending$') { continue }
        $expected = Join-Path $root $Matches[1]
        $path = Read-Launcher $receipt.FullName
        if ($path -ne $expected -or $path -eq $active) { throw "Unexpected retirement record: $receipt" }
        if ((Test-Path -LiteralPath $path) -or (Test-Path -LiteralPath "$path.retired")) {
            Remove-Environment $path
        }
        Remove-Item -LiteralPath $receipt.FullName
    }
}

try {
    if ($env:OS -ne 'Windows_NT') { throw 'This installer requires Windows.' }
    $root = [IO.Path]::GetFullPath($InstallDir).TrimEnd('\')
    if (!$root -or $root -eq [IO.Path]::GetPathRoot($root).TrimEnd('\')) { throw 'Choose a dedicated application directory.' }
    $marker = Join-Path $root '.patt-install'
    $launcher = Join-Path $root 'patt-pdf.cmd'
    if (!$Uninstall) {
        if ($Ref -or !$PSScriptRoot) {
            if (!$Ref) { $Ref = 'main' }
            $source = "https://codeload.github.com/SPIRAL-EDWIN/PATT-pdf/zip/$Ref"
        } else {
            $source = $PSScriptRoot
        }
        Write-Output "Installing PATT-PDF from $source"
        & $Python -c "import platform,struct,sys; sys.exit(0 if sys.version_info >= (3,10) and struct.calcsize('P') == 8 and platform.machine().lower() in ('amd64','x86_64') else 1)"
        if ($LASTEXITCODE) { throw 'Select an x64 Python 3.10+ executable with -Python.' }
    }
    if (!(Test-Path -LiteralPath $root)) {
        if ($Uninstall) { exit 0 }
        New-Item -ItemType Directory -Path $root | Out-Null
    }
    Assert-PlainDirectory $root
    if (!(Test-Path -LiteralPath $marker)) {
        if ($Uninstall -or @(Get-ChildItem -LiteralPath $root -Force).Count) { throw "Unmanaged directory: $root" }
        $stream = [IO.File]::Open($marker, 'CreateNew', 'Write', 'None')
        try {
            $bytes = [Text.Encoding]::ASCII.GetBytes($markerText)
            $stream.Write($bytes, 0, $bytes.Length)
        } finally { $stream.Dispose() }
    }
    $lock = [IO.File]::Open($marker, 'Open', 'Read', 'None')
    try {
        $reader = New-Object IO.StreamReader($lock)
        if ($reader.ReadToEnd() -ne $markerText) { throw "Unrecognized installer marker in $root" }
        $old = $null
        if (Test-Path -LiteralPath $launcher) {
            $old = Read-Launcher $launcher
        }
        if ($Uninstall) {
            Remove-RetiredEnvironments $old
            if ($old) {
                # A previous uninstall may have stopped just before deleting the launcher.
                if ((Test-Path -LiteralPath $old) -or (Test-Path -LiteralPath "$old.retired")) {
                    Remove-Environment $old
                }
                Remove-Item -LiteralPath $launcher
            }
        } else {
            $name = 'env-' + [Guid]::NewGuid().ToString('N')
            $new = Join-Path $root $name
            New-Item -ItemType Directory -Path $new | Out-Null
            [IO.File]::WriteAllText((Join-Path $new '.patt-owned'), $markerText)
            $stage = Join-Path $new 'launcher.tmp'
            try {
                & $Python -m venv $new
                if ($LASTEXITCODE) { throw 'Could not create the virtual environment.' }
                & (Join-Path $new 'Scripts\python.exe') -m pip install --disable-pip-version-check $source
                if ($LASTEXITCODE) { throw 'pip installation failed. Check wheel availability and use short TEMP and installation paths.' }
                $cli = Join-Path $new 'Scripts\patt-pdf.exe'
                & $cli --version
                if ($LASTEXITCODE) { throw 'The installed CLI failed its startup check.' }
                & $cli fonts
                $fontCode = $LASTEXITCODE
                & $cli doctor
                $code = $LASTEXITCODE
                if ($code -notin 0,2) { throw "Diagnostics failed (exit $code)." }
                if ($fontCode) { $code = 2 }
                [IO.File]::WriteAllText($stage, ('@"%~dp0' + $name + '\Scripts\patt-pdf.exe" %*' + [Environment]::NewLine))
                if ($old) {
                    $receipt = Join-Path $root ("retire-" + [IO.Path]::GetFileName($old) + ".pending")
                    if (Test-Path -LiteralPath $receipt) { throw "Retirement record already exists: $receipt" }
                    [IO.File]::Replace($stage, $launcher, $receipt)
                }
                else { [IO.File]::Move($stage, $launcher) }
            } catch {
                Remove-Environment $new
                throw
            }
            Write-Output "Installed command: $launcher"
            try { Remove-RetiredEnvironments $new }
            catch { Write-Warning "Upgrade is active. Old environment cleanup deferred until the next upgrade or uninstall: $_" }
            exit $code
        }
    } finally { $lock.Dispose() }
    Remove-Item -LiteralPath $marker
    if (!@(Get-ChildItem -LiteralPath $root -Force).Count) { [IO.Directory]::Delete($root) }
    exit 0
} catch {
    [Console]::Error.WriteLine($_.Exception.Message)
    exit 1
}
