# Joins the numbered files in this folder into RigCare.bat, the one file people use.
#
#   powershell -ExecutionPolicy Bypass -File src\build.ps1           writes RigCare.bat
#   powershell -ExecutionPolicy Bypass -File src\build.ps1 -Check    only looks if RigCare.bat fits these files
#
# Change the files here, never RigCare.bat itself.
param([switch]$Check)
$ErrorActionPreference = 'Stop'

$out = Join-Path (Split-Path -Parent $PSScriptRoot) 'RigCare.bat'
$parts = @(Get-ChildItem -LiteralPath $PSScriptRoot -File | Where-Object { $_.Name -match '^\d\d-.+\.(txt|ps1)$' } | Sort-Object Name)
if ($parts.Count -lt 2) { throw 'The numbered files are missing.' }

# One empty line between two files, and plain ASCII only: a .bat file has no other letters
$texts = @(foreach ($p in $parts) {
    $t = [IO.File]::ReadAllText($p.FullName).Replace("`r`n", "`n").Trim("`n")
    if ($t -match '[^\x00-\x7F]') { throw ($p.Name + ' has a character that is not plain ASCII.') }
    $t
})
$text = ($texts -join "`n`n") + "`n"
if (-not $text.EndsWith("`n# RigCare: end of file`n")) { throw 'The end is missing.' }

if ($Check) {
    if ([IO.File]::ReadAllText($out).Replace("`r`n", "`n") -cne $text) { throw 'RigCare.bat does not fit the files in src. Run src\build.ps1 again.' }
    Write-Host ('RigCare.bat fits the ' + $parts.Count + ' files in src.')
    return
}

# A file with a typing mistake in it is not written
$wrong = $null
[void][Management.Automation.Language.Parser]::ParseInput($text, [ref]$null, [ref]$wrong)
if ($wrong) { throw ('Line ' + $wrong[0].Extent.StartLineNumber + ': ' + $wrong[0].Message) }

# A .bat file needs Windows line endings
[IO.File]::WriteAllText($out, $text.Replace("`n", "`r`n"), [Text.Encoding]::ASCII)
Write-Host ('RigCare.bat is written from ' + $parts.Count + ' files.')
