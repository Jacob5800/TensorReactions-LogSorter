# Downloads the latest sorter from GitHub, then sorts the TensorReactions Logs folder.
# If the download fails, the last downloaded copy is used.
param([string]$LogsRoot)

$ErrorActionPreference = 'Stop'
$base = 'https://raw.githubusercontent.com/Jacob5800/TensorReactions-LogSorter/main/local'
$files = @('Sort-TensorReactionLogs.ps1', 'map-names.tsv', 'Update-And-Run.ps1')

foreach ($name in $files) {
    $target = Join-Path $PSScriptRoot $name
    $temp = "$target.download"
    try {
        Invoke-WebRequest -UseBasicParsing -Uri "$base/$name" -OutFile $temp
        if ((Get-Item -LiteralPath $temp).Length -gt 0) { Move-Item -LiteralPath $temp -Destination $target -Force }
    }
    catch {
        Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue
    }
}

$sorter = Join-Path $PSScriptRoot 'Sort-TensorReactionLogs.ps1'
if ($LogsRoot) { & $sorter -LogsRoot $LogsRoot } else { & $sorter }
exit $LASTEXITCODE
