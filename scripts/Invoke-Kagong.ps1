[CmdletBinding()]
param(
    [string]$JsonPath,
    [string]$HtmlPath
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

$modulePath = Join-Path $PSScriptRoot '..\src\SSIDious.psd1'
Import-Module $modulePath -Force

try {
    $report = Invoke-SSIDiousAudit
    Write-SSIDiousTerminal -Report $report

    if ($JsonPath) {
        Write-SSIDiousJson -Report $report -Path $JsonPath
        Write-Output "JSON report: $([System.IO.Path]::GetFullPath($JsonPath))"
    }

    if ($HtmlPath) {
        Write-SSIDiousHtml -Report $report -Path $HtmlPath
        Write-Output "HTML report: $([System.IO.Path]::GetFullPath($HtmlPath))"
    }
}
finally {
    Remove-Module SSIDious -ErrorAction SilentlyContinue
}
