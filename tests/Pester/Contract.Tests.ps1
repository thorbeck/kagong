Import-Module (Join-Path $PSScriptRoot '..\..\src\SSIDious.psd1') -Force

Describe 'SSIDious contract 1.1' {
    It 'distinguishes false from unavailable-like states in observations' {
        $observation = New-SSIDiousObservation -Id 'device.firewall' -Category device `
            -Status observed -Confidence verified -Source 'test' -CollectionMethod api `
            -Value ([PSCustomObject]@{ allEnabled = $false }) `
            -Error $null -ErrorCode $null

        $observation.status | Should Be 'observed'
        $observation.value.allEnabled | Should Be $false
    }

    It 'supports permissionDenied as an explicit collection status' {
        $observation = New-SSIDiousObservation -Id 'device.defender' -Category device `
            -Status permissionDenied -Confidence verified -Source 'test' -CollectionMethod api `
            -Value $null -Error 'Access denied' -ErrorCode 'permission.denied'

        $observation.status | Should Be 'permissionDenied'
        $observation.errorCode | Should Be 'permission.denied'
    }

    It 'ships all representative report fixtures' {
        $fixtureDirectory = Join-Path $PSScriptRoot '..\fixtures\report-contract'
        $fixtures = @(
            'open-public-wifi.json',
            'wpa2-cafe-network.json',
            'wpa3-network.json',
            'network-with-vpn.json',
            'partial-collection-failures.json',
            'offline-device.json'
        )

        foreach ($fixture in $fixtures) {
            Test-Path (Join-Path $fixtureDirectory $fixture) | Should Be $true
        }
    }

    It 'uses explicit collection statuses in every fixture observation' {
        $fixtureDirectory = Join-Path $PSScriptRoot '..\fixtures\report-contract'
        $allowedStatuses = @('observed', 'unknown', 'unavailable', 'unsupported', 'permissionDenied')
        $fixturePaths = @(Get-ChildItem -LiteralPath $fixtureDirectory -Filter '*.json' -File)

        foreach ($fixturePath in $fixturePaths) {
            $report = Get-Content -LiteralPath $fixturePath.FullName -Raw | ConvertFrom-Json
            $report.schemaVersion | Should Be '1.1'
            $report.collection.status | Should Be $report.collectionStatus

            foreach ($observation in @($report.observations)) {
                ($allowedStatuses -contains [string]$observation.status) | Should Be $true
            }
        }
    }
}
