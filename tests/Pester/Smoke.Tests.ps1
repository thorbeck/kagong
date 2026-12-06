Import-Module (Join-Path $PSScriptRoot '..\..\src\Kagong.psd1') -Force

Describe 'Kagong Windows smoke audit' {
    It 'returns a complete report envelope on Windows' {
        if ([Environment]::OSVersion.Platform -ne 'Win32NT') {
            return
        }

        $report = Invoke-KagongAudit
        $report.schemaVersion | Should Be '1.2'
        $report.application.name | Should Be 'Kagong'
        @($report.observations).Count | Should BeGreaterThan 0
        @($report.findings).Count | Should BeGreaterThan 0
        @($report.findings.status | Where-Object { $_ -notin @('PASS', 'WARN', 'FAIL', 'INFO', 'UNKNOWN') }).Count | Should Be 0
    }
}
