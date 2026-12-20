# Fork-only helper (not part of the upstream PR): builds the FancyZones editor and collects its binaries.
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot\..").ProviderPath

# Solution-level restore first: native projects on this branch use packages.config.
& "$root\tools\build\build.ps1" -Platform x64 -Configuration Release -Path $root -RestoreOnly
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Push-Location "$root\src\modules\fancyzones\editor\FancyZonesEditor"
try {
    & "$root\tools\build\build.ps1" -Platform x64 -Configuration Release -Path . '/restore' '/p:RestorePackagesConfig=true'
    $code = $LASTEXITCODE
} finally {
    Pop-Location
}
if ($code -ne 0) { exit $code }

$outDir = Join-Path $root 'x64\Release'
if (-not (Test-Path (Join-Path $outDir 'PowerToys.FancyZonesEditor.dll'))) {
    Write-Error "PowerToys.FancyZonesEditor.dll was not produced in $outDir"
    exit 1
}

$dest = Join-Path $root 'out'
New-Item -ItemType Directory -Force $dest | Out-Null
Get-ChildItem $outDir -File -Filter 'PowerToys.FancyZonesEditor*' | Copy-Item -Destination $dest
Get-ChildItem $outDir -File | Sort-Object Name | ForEach-Object { '{0,12} {1}' -f $_.Length, $_.Name } | Out-File (Join-Path $dest '_all-output-files.txt')
Get-ChildItem $dest
