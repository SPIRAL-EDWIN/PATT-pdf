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
    $dir = Get-Item -LiteralPath $path -Force
    if ($dir.Parent.FullName -ne $root -or $dir.Name -notmatch '^env-[0-9a-f]{32}$') {
        throw "Unexpected environment path: $path"
    }
    Assert-PlainDirectory $dir.FullName
    if ([IO.File]::ReadAllText((Join-Path $path '.patt-owned')) -ne $markerText) {
        throw "Unrecognized environment: $path"
    }
    # Never recurse through a junction or symlink, even under an owned environment.
    $pending = New-Object 'System.Collections.Generic.Stack[string]'
    $pending.Push($path)
    while ($pending.Count) {
        foreach ($item in (Get-ChildItem -LiteralPath $pending.Pop() -Force)) {
            if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Linked item: $($item.FullName)" }
            if ($item.PSIsContainer) { $pending.Push($item.FullName) }
        }
    }
    Remove-Item -LiteralPath $dir.FullName -Force -Recurse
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
            $content = [IO.File]::ReadAllText($launcher)
            if ($content -notmatch '^@"%~dp0(env-[0-9a-f]{32})\\Scripts\\patt-pdf\.exe" %\*\r?\n$') {
                throw "Unrecognized launcher: $launcher"
            }
            $old = Join-Path $root $Matches[1]
        }
        if ($Uninstall) {
            if ($old) {
                Remove-Environment $old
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
                if ($old) { [IO.File]::Replace($stage, $launcher, (Join-Path $new 'previous.cmd')) }
                else { [IO.File]::Move($stage, $launcher) }
            } catch {
                Remove-Environment $new
                throw
            }
            Write-Output "Installed command: $launcher"
            if ($old) { Remove-Environment $old }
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
