# Fork-only helper (not part of the upstream PR): builds the FancyZones editor and collects its binaries.
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot\..").ProviderPath

# Native dependencies on this branch use packages.config, which a project-level build does not restore.
# Packages come from the repository's own feed (nuget.config is unchanged).
. "$root\tools\build\build-common.ps1"
if (-not (Ensure-VsDevEnvironment)) { exit 1 }
foreach ($dir in @('logger', 'GPOWrapper', 'interop', 'SettingsAPI', 'Telemetry\EtwTrace', 'Display', 'COMUtils', 'Themes', 'notifications', 'updating')) {
    $cfg = Join-Path $root "src\common\$dir\packages.config"
    if (-not (Test-Path $cfg)) { continue }
    Get-ChildItem (Split-Path $cfg) -Filter *.vcxproj -File | ForEach-Object {
        Write-Host "[FORK] Restoring packages.config for $($_.Name)"
        & msbuild $_.FullName /nologo /v:m /t:Restore /p:RestorePackagesConfig=true /p:Platform=x64 /p:Configuration=Release "/p:SolutionDir=$root\"
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    }
}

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
