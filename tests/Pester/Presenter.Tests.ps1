Import-Module (Join-Path $PSScriptRoot '..\..\src\Kagong.psd1') -Force

Describe 'Kagong presenters' {
    function New-TestReport {
        [PSCustomObject]@{
            schemaVersion = '1.2'
            generatedAt = '2026-12-06T00:00:00Z'
            application = [PSCustomObject]@{ name = 'Kagong'; version = '0.1.0' }
            platform = [PSCustomObject]@{ name = 'Windows'; family = 'windows'; version = '10'; powershell = '5.1' }
            collector = [PSCustomObject]@{ name = 'windows-powershell-collector'; version = '1.2'; isElevated = $false }
            collectionStatus = 'partial'
            collection = [PSCustomObject]@{
                status = 'partial'
                limitations = @()
                errors = @()
            }
            privacy = [PSCustomObject]@{
                profile = 'default-redacted'
                redactedFields = @('ssid', 'bssid', 'macAddress', 'hostname', 'ipAddress')
                containsSensitiveIdentifiers = $false
            }
            observations = @(
                New-KagongObservation -Id 'device.firewall' -Category device `
                    -Status unavailable -Confidence verified -Source 'test' -CollectionMethod api `
                    -Value $null -Error '<missing>'
            )
            findings = @(
                [PSCustomObject]@{
                    id = 'test.finding'
                    category = 'device'
                    status = 'UNKNOWN'
                    title = 'Test <title>'
                    description = 'Test description'
                    observedValue = $null
                    evidenceSource = 'test'
                    implication = 'Test implication'
                    recommendation = 'Test <recommendation>'
                    confidence = 'verified'
                    verification = 'verified'
                    observationStatus = 'unavailable'
                    evaluation = [PSCustomObject]@{
                        observed = 'Observed using device.firewall.'
                        verifiedBy = 'Verified by test using api evidence collection.'
                        whyItMatters = 'Test implication'
                        context = 'Evaluated with locally collected observations only.'
                        conclusion = 'definitive'
                        userAction = 'Test <recommendation>'
                    }
                    evidence = [PSCustomObject]@{
                        source = 'test'
                        method = 'api'
                        observationIds = @('device.firewall')
                        verification = 'verified'
                    }
                    recommendationDetail = [PSCustomObject]@{
                        id = 'test.finding.recommendation'
                        priority = 'medium'
                        text = 'Test <recommendation>'
                    }
                }
            )
        }
    }

    function New-TestDirectory {
        $script:testDirectory = Join-Path $TestDrive ([guid]::NewGuid().ToString())
        New-Item -ItemType Directory -Path $script:testDirectory | Out-Null
        return $script:testDirectory
    }

    It 'writes UTF-8 JSON with the report schema' {
        $testDirectory = New-TestDirectory
        $report = New-TestReport
        $path = Join-Path $testDirectory 'report.json'
        Write-KagongJson -Report $report -Path $path

        Test-Path $path | Should Be $true
        $parsed = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json
        $parsed.schemaVersion | Should Be '1.2'
        $parsed.collectionStatus | Should Be 'partial'
    }

    It 'writes a portable HTML report with an inline bundle and safe report data' {
        $testDirectory = New-TestDirectory
        $report = New-TestReport
        $path = Join-Path $testDirectory 'report.html'
        Write-KagongHtml -Report $report -Path $path

        $html = Get-Content -LiteralPath $path -Raw
        $html | Should Match 'kagong-report-data'
        $html | Should Match 'default-src'
        $html | Should Match '\\u003ctitle\\u003e'
        $html | Should Match '\\u003crecommendation\\u003e'
        $html | Should Not Match '<script[^>]+src\s*='
        $html | Should Not Match '(?:src|href)\s*=\s*[""]https?://'
    }
}
