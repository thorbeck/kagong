[CmdletBinding()]
param(
    [string]$JsonPath,
    [string]$HtmlPath,
    [switch]$OpenHtml
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

$modulePath = Join-Path $PSScriptRoot '..\src\Kagong.psd1'
Import-Module $modulePath -Force

try {
    $report = Invoke-KagongAudit
    Write-KagongTerminal -Report $report

    if ($JsonPath) {
        Write-KagongJson -Report $report -Path $JsonPath
        Write-Output "JSON report: $([System.IO.Path]::GetFullPath($JsonPath))"
    }

    if ($HtmlPath) {
        Write-KagongHtml -Report $report -Path $HtmlPath
        $resolvedHtmlPath = [System.IO.Path]::GetFullPath($HtmlPath)
        Write-Output "HTML report: $resolvedHtmlPath"

        if ($OpenHtml.IsPresent) {
            Start-Process -FilePath $resolvedHtmlPath
            Write-Output "Opened in default browser."
        }
    }
}
finally {
    Remove-Module Kagong -ErrorAction SilentlyContinue
}
