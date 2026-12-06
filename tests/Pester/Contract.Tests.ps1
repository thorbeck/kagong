Import-Module (Join-Path $PSScriptRoot '..\..\src\SSIDious.psd1') -Force

Describe 'SSIDious contract 1.2' {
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
            'offline-device.json',
            'wireless-mac-randomization-unknown.json',
            'firewall-policy-and-listeners.json',
            'vpn-adapter-signal-ambiguous.json'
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
            $report.schemaVersion | Should Be '1.2'
            $report.collection.status | Should Be $report.collectionStatus

            foreach ($observation in @($report.observations)) {
                ($allowedStatuses -contains [string]$observation.status) | Should Be $true
            }
        }
    }

    It 'covers prioritized collector capabilities in fixtures' {
        $fixtureDirectory = Join-Path $PSScriptRoot '..\fixtures\report-contract'
        $fixturePaths = @(Get-ChildItem -LiteralPath $fixtureDirectory -Filter '*.json' -File)
        $allIds = @()
        foreach ($fixturePath in $fixturePaths) {
            $report = Get-Content -LiteralPath $fixturePath.FullName -Raw | ConvertFrom-Json
            $allIds += @($report.observations | ForEach-Object { [string]$_.id })
        }

        $requiredObservationIds = @(
            'wireless.active-profile',
            'wireless.mac-randomization',
            'network.connection-profile',
            'device.firewall',
            'device.defender',
            'network.interfaces',
            'network.routing',
            'network.dns',
            'network.vpn',
            'network.listeners',
            'network.sharing'
        )

        foreach ($requiredId in $requiredObservationIds) {
            ($allIds -contains $requiredId) | Should Be $true
        }
    }

    It 'requires explicit evaluation explanations for fixture findings' {
        $fixtureDirectory = Join-Path $PSScriptRoot '..\fixtures\report-contract'
        $fixturePaths = @(Get-ChildItem -LiteralPath $fixtureDirectory -Filter '*.json' -File)

        foreach ($fixturePath in $fixturePaths) {
            $report = Get-Content -LiteralPath $fixturePath.FullName -Raw | ConvertFrom-Json
            foreach ($finding in @($report.findings)) {
                $finding.evaluation | Should Not BeNullOrEmpty
                [string]$finding.evaluation.observed | Should Not BeNullOrEmpty
                [string]$finding.evaluation.verifiedBy | Should Not BeNullOrEmpty
                [string]$finding.evaluation.whyItMatters | Should Not BeNullOrEmpty
                [string]$finding.evaluation.context | Should Not BeNullOrEmpty
                [string]$finding.evaluation.userAction | Should Not BeNullOrEmpty
                @('definitive', 'heuristic') -contains [string]$finding.evaluation.conclusion | Should Be $true
            }
        }
    }
}
