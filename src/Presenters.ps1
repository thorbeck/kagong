Set-StrictMode -Version 2.0

function ConvertTo-SSIDiousHtmlText {
    param([AllowNull()][object]$Value)

    if ($null -eq $Value) {
        return ''
    }

    $text = if ($Value -is [string]) { $Value } else { $Value | ConvertTo-Json -Depth 6 -Compress }
    return [System.Security.SecurityElement]::Escape([string]$text)
}

function Write-SSIDiousTerminal {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [object]$Report
    )

    Write-Output "SSIDious $($Report.application.version) - $($Report.generatedAt)"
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

function Write-SSIDiousJson {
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

function Write-SSIDiousHtml {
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

    $rows = New-Object System.Text.StringBuilder
    foreach ($finding in $Report.findings) {
        [void]$rows.Append('<article class="finding">')
        [void]$rows.Append('<h3>')
        [void]$rows.Append((ConvertTo-SSIDiousHtmlText $finding.status))
        [void]$rows.Append(' - ')
        [void]$rows.Append((ConvertTo-SSIDiousHtmlText $finding.title))
        [void]$rows.Append('</h3>')
        [void]$rows.Append('<p>')
        [void]$rows.Append((ConvertTo-SSIDiousHtmlText $finding.description))
        [void]$rows.Append('</p>')
        if ($finding.evaluation) {
            [void]$rows.Append('<p><strong>Observed:</strong> ')
            [void]$rows.Append((ConvertTo-SSIDiousHtmlText $finding.evaluation.observed))
            [void]$rows.Append('</p>')
            [void]$rows.Append('<p><strong>Verified by:</strong> ')
            [void]$rows.Append((ConvertTo-SSIDiousHtmlText $finding.evaluation.verifiedBy))
            [void]$rows.Append('</p>')
            [void]$rows.Append('<p><strong>Context:</strong> ')
            [void]$rows.Append((ConvertTo-SSIDiousHtmlText $finding.evaluation.context))
            [void]$rows.Append('</p>')
            [void]$rows.Append('<p><strong>Conclusion:</strong> ')
            [void]$rows.Append((ConvertTo-SSIDiousHtmlText $finding.evaluation.conclusion))
            [void]$rows.Append('</p>')
        }
        if ($finding.implication) {
            [void]$rows.Append('<p><strong>Implication:</strong> ')
            [void]$rows.Append((ConvertTo-SSIDiousHtmlText $finding.implication))
            [void]$rows.Append('</p>')
        }
        if ($finding.recommendation) {
            [void]$rows.Append('<p><strong>Recommendation:</strong> ')
            [void]$rows.Append((ConvertTo-SSIDiousHtmlText $finding.recommendation))
            [void]$rows.Append('</p>')
        }
        [void]$rows.Append('<details><summary>Evidence</summary><dl>')
        [void]$rows.Append('<dt>Source</dt><dd>')
        [void]$rows.Append((ConvertTo-SSIDiousHtmlText $finding.evidenceSource))
        [void]$rows.Append('</dd><dt>Confidence</dt><dd>')
        [void]$rows.Append((ConvertTo-SSIDiousHtmlText $finding.confidence))
        [void]$rows.Append('</dd><dt>Observed value</dt><dd><code>')
        [void]$rows.Append((ConvertTo-SSIDiousHtmlText $finding.observedValue))
        [void]$rows.Append('</code></dd></dl></details></article>')
    }

    $limitations = New-Object System.Text.StringBuilder
    foreach ($observation in @($Report.observations | Where-Object { $_.status -ne 'observed' })) {
        [void]$limitations.Append('<li>')
        [void]$limitations.Append((ConvertTo-SSIDiousHtmlText $observation.id))
        [void]$limitations.Append(' - ')
        [void]$limitations.Append((ConvertTo-SSIDiousHtmlText $observation.status))
        if ($observation.error) {
            [void]$limitations.Append(': ')
            [void]$limitations.Append((ConvertTo-SSIDiousHtmlText $observation.error))
        }
        [void]$limitations.Append('</li>')
    }

    $html = @"
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'; img-src 'none'; font-src 'none'; base-uri 'none'; form-action 'none'">
  <title>SSIDious security report</title>
  <style>
    :root { color-scheme: light dark; font-family: system-ui, sans-serif; }
    body { max-width: 52rem; margin: 0 auto; padding: 2rem 1rem; line-height: 1.5; }
    header, .finding { border-block-end: 1px solid #7776; }
    .finding { padding-block: 1rem; }
    dl { display: grid; grid-template-columns: minmax(8rem, 12rem) 1fr; gap: .25rem 1rem; }
    dt { font-weight: 700; }
    dd { margin: 0; overflow-wrap: anywhere; }
    code { white-space: pre-wrap; }
    @media (prefers-reduced-motion: no-preference) { details { scroll-behavior: smooth; } }
  </style>
</head>
<body>
  <header>
    <h1>SSIDious security report</h1>
    <p>Generated: $(ConvertTo-SSIDiousHtmlText $Report.generatedAt)</p>
    <p>Collection status: $(ConvertTo-SSIDiousHtmlText $Report.collectionStatus)</p>
  </header>
  <main>
    <h2>Findings</h2>
    $($rows.ToString())
    <h2>Collection limitations</h2>
    <ul>$($limitations.ToString())</ul>
  </main>
</body>
</html>
"@

    $temp = Join-Path ([System.IO.Path]::GetDirectoryName($resolved)) ([System.IO.Path]::GetRandomFileName())
    [System.IO.File]::WriteAllText($temp, $html, [System.Text.UTF8Encoding]::new($false))
    Move-Item -LiteralPath $temp -Destination $resolved -Force
}
