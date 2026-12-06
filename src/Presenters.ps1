Set-StrictMode -Version 2.0

function ConvertTo-KagongHtmlText {
    param([AllowNull()][object]$Value)

    if ($null -eq $Value) {
        return ''
    }

    $text = if ($Value -is [string]) { $Value } else { $Value | ConvertTo-Json -Depth 6 -Compress }
    return [System.Security.SecurityElement]::Escape([string]$text)
}

function Write-KagongTerminal {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [object]$Report
    )

    Write-Output "Kagong $($Report.application.version) - $($Report.generatedAt)"
    Write-Output "Collection: $($Report.collectionStatus)"

    foreach ($finding in $Report.findings) {
        Write-Output "[$($finding.status)] $($finding.title)"
        if ($finding.evaluation -and $finding.evaluation.verifiedBy) {
            Write-Output "  Verified: $($finding.evaluation.verifiedBy)"
        }
        elseif ($finding.evidenceSource) {
            Write-Output "  Verified: $($finding.evidenceSource)"
        }
        if ($finding.evaluation -and $finding.evaluation.context) {
            Write-Output "  Context: $($finding.evaluation.context)"
        }
        elseif ($finding.implication) {
            Write-Output "  Context: $($finding.implication)"
        }
        if ($finding.recommendation) {
            Write-Output "  $($finding.recommendation)"
        }
    }

    $unavailable = @($Report.observations | Where-Object { $_.status -ne 'observed' })
    if ($unavailable.Count -gt 0) {
        Write-Output ''
        Write-Output 'Collection limitations:'
        foreach ($observation in $unavailable) {
            $detail = if ($observation.error) { ": $($observation.error)" } else { '' }
            Write-Output "  $($observation.id) - $($observation.status)$detail"
        }
    }
}

function Write-KagongJson {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [object]$Report,

        [Parameter(Mandatory)]
        [string]$Path
    )

    $resolved = [System.IO.Path]::GetFullPath($Path)
    $directory = [System.IO.Path]::GetDirectoryName($resolved)
    if ($directory -and -not (Test-Path -LiteralPath $directory)) {
        New-Item -ItemType Directory -Path $directory -Force | Out-Null
    }

    $json = $Report | ConvertTo-Json -Depth 8
    $temp = Join-Path ([System.IO.Path]::GetDirectoryName($resolved)) ([System.IO.Path]::GetRandomFileName())
    [System.IO.File]::WriteAllText($temp, $json, [System.Text.UTF8Encoding]::new($false))
    Move-Item -LiteralPath $temp -Destination $resolved -Force
}

function Write-KagongHtml {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [object]$Report,

        [Parameter(Mandatory)]
        [string]$Path
    )

    $resolved = [System.IO.Path]::GetFullPath($Path)
    $directory = [System.IO.Path]::GetDirectoryName($resolved)
    if ($directory -and -not (Test-Path -LiteralPath $directory)) {
        New-Item -ItemType Directory -Path $directory -Force | Out-Null
    }

    $bundlePath = Join-Path $script:ModuleRoot 'presentation\report\dist\kagong-report.iife.js'
    if (-not (Test-Path -LiteralPath $bundlePath)) {
        throw "The portable Kagong report bundle is missing: $bundlePath"
    }

    $bundle = [System.IO.File]::ReadAllText($bundlePath, [System.Text.UTF8Encoding]::new($false))
    $bundle = [regex]::Replace($bundle, '(?i)</script', '<\/script')

    $json = $Report | ConvertTo-Json -Depth 8 -Compress
    $json = $json.Replace('<', '\u003c').Replace('>', '\u003e').Replace('&', '\u0026')
    $json = $json.Replace([string][char]0x2028, '\u2028').Replace([string][char]0x2029, '\u2029')

    $html = @"
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta http-equiv="Content-Security-Policy" content="default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; img-src 'none'; font-src 'none'; connect-src 'none'; object-src 'none'; base-uri 'none'; form-action 'none'">
  <meta name="color-scheme" content="light dark">
  <title>Kagong security report</title>
  <style>
    :root { color-scheme: light dark; }
    html, body { min-height: 100%; margin: 0; }
  </style>
</head>
<body>
  <script id="kagong-report-data" type="application/json">$json</script>
  <kagong-report></kagong-report>
  <script>$bundle</script>
</body>
</html>
"@

    $temp = Join-Path ([System.IO.Path]::GetDirectoryName($resolved)) ([System.IO.Path]::GetRandomFileName())
    [System.IO.File]::WriteAllText($temp, $html, [System.Text.UTF8Encoding]::new($false))
    Move-Item -LiteralPath $temp -Destination $resolved -Force
}
