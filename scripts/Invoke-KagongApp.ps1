[CmdletBinding()]
param(
    [ValidateSet('audit', 'export')]
    [string]$Mode = 'audit',

    [string]$ReportPath,
    [string]$HtmlPath
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

$modulePath = Join-Path $PSScriptRoot '..\src\Kagong.psd1'
Import-Module $modulePath -Force

try {
    if ($Mode -eq 'audit') {
        $report = Invoke-KagongAudit
        [Console]::Out.Write((ConvertTo-Json -InputObject $report -Depth 8 -Compress))
        return
    }

    if (-not $ReportPath) {
        throw 'ReportPath is required when exporting a report.'
    }
    if (-not $HtmlPath) {
        throw 'HtmlPath is required when exporting a report.'
    }

    $report = [System.IO.File]::ReadAllText(
        [System.IO.Path]::GetFullPath($ReportPath),
        [System.Text.UTF8Encoding]::new($false)
    ) | ConvertFrom-Json
    Write-KagongHtml -Report $report -Path $HtmlPath
}
finally {
    Remove-Module Kagong -ErrorAction SilentlyContinue
}
