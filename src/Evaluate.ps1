Set-StrictMode -Version 2.0

function New-SSIDiousFinding {
    [CmdletBinding()]
    param(
        [string]$Id,
        [ValidateSet('network', 'wireless', 'device')]
        [string]$Category,
        [ValidateSet('PASS', 'WARN', 'FAIL', 'INFO', 'UNKNOWN')]
        [string]$Status,
        [string]$Title,
        [string]$Description,
        [object]$ObservedValue,
        [string]$EvidenceSource,
        [string]$Implication,
        [string]$Recommendation,
        [ValidateSet('verified', 'heuristic')]
        [string]$Confidence
    )

    [PSCustomObject]@{
        id = $Id
        category = $Category
        status = $Status
        title = $Title
        description = $Description
        observedValue = $ObservedValue
        evidenceSource = $EvidenceSource
        implication = $Implication
        recommendation = $Recommendation
        confidence = $Confidence
    }
}

function Get-SSIDiousFindings {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [object[]]$Observations
    )

    $byId = @{}
    foreach ($observation in $Observations) {
        $byId[$observation.id] = $observation
    }

    $findings = @()

    $firewall = $byId['device.firewall']
    if ($firewall -and $firewall.status -eq 'observed') {
        $enabled = [bool]$firewall.value.allEnabled
        $findings += New-SSIDiousFinding `
            -Id 'firewall.enabled' -Category device `
            -Status $(if ($enabled) { 'PASS' } else { 'FAIL' }) `
            -Title 'Windows Firewall is enabled' `
            -Description 'Checks whether all Windows Firewall profiles are enabled.' `
            -ObservedValue $firewall.value `
            -EvidenceSource $firewall.source `
            -Implication 'Disabled firewall profiles allow less-filtered inbound network traffic.' `
            -Recommendation 'Enable all applicable Windows Firewall profiles.' `
            -Confidence verified
    }
    else {
        $findings += New-SSIDiousFinding -Id 'firewall.enabled' -Category device `
            -Status UNKNOWN -Title 'Windows Firewall status unavailable' `
            -Description 'The firewall observation could not be collected reliably.' `
            -ObservedValue $null -EvidenceSource $(if ($firewall) { $firewall.source } else { 'Windows Firewall API' }) `
            -Implication 'Firewall protection could not be verified.' `
            -Recommendation 'Review Windows Security and collection permissions.' `
            -Confidence verified
    }

    $network = $byId['network.connection-profile']
    if ($network -and $network.status -eq 'observed') {
        $categories = @($network.value.categories)
        $status = 'INFO'
        $title = 'Network profile information'
        $implication = 'The network category provides context, but does not prove that a network is safe.'
        if ($categories -contains 'Public') {
            $status = 'PASS'
            $title = 'Public network profile is active'
            $implication = 'A public profile applies stricter discovery defaults where Windows has configured them.'
        }
        elseif ($categories -contains 'Private') {
            $status = 'WARN'
            $title = 'Private network profile is active'
            $implication = 'Private networks may permit more discovery and file-sharing behavior.'
        }

        $findings += New-SSIDiousFinding -Id 'network.profile' -Category network `
            -Status $status -Title $title `
            -Description 'Reports the Windows network category without SSID or IP identifiers.' `
            -ObservedValue $network.value -EvidenceSource $network.source `
            -Implication $implication `
            -Recommendation 'Use the Public profile when connecting to an untrusted network.' `
            -Confidence verified
    }
    else {
        $findings += New-SSIDiousFinding -Id 'network.profile' -Category network `
            -Status UNKNOWN -Title 'Network profile unavailable' `
            -Description 'The network category could not be collected reliably.' `
            -ObservedValue $null -EvidenceSource $(if ($network) { $network.source } else { 'Windows Network API' }) `
            -Implication 'The network context could not be verified.' `
            -Recommendation 'Connect to a network and retry the audit.' `
            -Confidence verified
    }

    $dns = $byId['network.dns']
    if ($dns -and $dns.status -eq 'observed') {
        $configured = [bool]$dns.value.configured
        $findings += New-SSIDiousFinding -Id 'network.dns-configured' -Category network `
            -Status $(if ($configured) { 'PASS' } else { 'WARN' }) `
            -Title 'DNS configuration is available' `
            -Description 'Checks whether at least one DNS server is configured.' `
            -ObservedValue $dns.value -EvidenceSource $dns.source `
            -Implication 'No configured DNS server can prevent normal name resolution.' `
            -Recommendation 'Verify the network DNS settings and retry if resolution fails.' `
            -Confidence verified
    }
    else {
        $findings += New-SSIDiousFinding -Id 'network.dns-configured' -Category network `
            -Status UNKNOWN -Title 'DNS configuration unavailable' `
            -Description 'DNS server configuration could not be collected reliably.' `
            -ObservedValue $null -EvidenceSource $(if ($dns) { $dns.source } else { 'Windows DNS API' }) `
            -Implication 'DNS availability could not be verified.' `
            -Recommendation 'Review network settings and retry the audit.' `
            -Confidence verified
    }

    $defender = $byId['device.defender']
    if ($defender -and $defender.status -eq 'observed') {
        $enabled = [bool]$defender.value.realTimeProtectionEnabled
        $signatureAge = $defender.value.signatureAgeDays
        $status = if (-not $enabled) { 'FAIL' } elseif ($null -eq $signatureAge) { 'UNKNOWN' } elseif ([int]$signatureAge -gt 7) { 'WARN' } else { 'PASS' }
        $findings += New-SSIDiousFinding -Id 'defender.realtime-and-signatures' -Category device `
            -Status $status -Title 'Microsoft Defender protection status' `
            -Description 'Checks real-time protection and signature age.' `
            -ObservedValue $defender.value -EvidenceSource $defender.source `
            -Implication 'Inactive protection or stale signatures reduce malware detection coverage.' `
            -Recommendation 'Enable real-time protection and update Defender signatures.' `
            -Confidence verified
    }
    else {
        $findings += New-SSIDiousFinding -Id 'defender.realtime-and-signatures' -Category device `
            -Status UNKNOWN -Title 'Microsoft Defender status unavailable' `
            -Description 'Microsoft Defender status could not be collected reliably.' `
            -ObservedValue $null -EvidenceSource $(if ($defender) { $defender.source } else { 'Windows Defender API' }) `
            -Implication 'Defender protection could not be verified.' `
            -Recommendation 'Open Windows Security and review protection status.' `
            -Confidence verified
    }

    $wireless = $byId['wireless.active-profile']
    if ($wireless -and $wireless.status -eq 'observed') {
        $authentication = [string]$wireless.value.authentication
        $cipher = [string]$wireless.value.cipher
        $text = "$authentication $cipher".ToLowerInvariant()
        $status = 'WARN'
        $title = 'Wireless security could not be classified'
        $implication = 'The wireless authentication mode could not provide a strong MVP classification.'

        if ($text -match 'wpa3') {
            $status = 'PASS'
            $title = 'WPA3 wireless security is active'
            $implication = 'The active wireless profile reports WPA3 authentication.'
        }
        elseif ($text -match 'wpa2') {
            $status = 'PASS'
            $title = 'WPA2 wireless security is active'
            $implication = 'The active wireless profile reports WPA2 authentication.'
        }
        elseif ($text -match 'open|none') {
            $status = 'WARN'
            $title = 'Open wireless network'
            $implication = 'Open wireless authentication does not encrypt traffic inside the local network.'
        }

        $findings += New-SSIDiousFinding -Id 'wireless.authentication' -Category wireless `
            -Status $status -Title $title `
            -Description 'Uses the active interface authentication and cipher values.' `
            -ObservedValue $wireless.value -EvidenceSource $wireless.source `
            -Implication $implication `
            -Recommendation 'Prefer a WPA2 or WPA3 network and avoid sensitive traffic on open networks.' `
            -Confidence heuristic
    }
    else {
        $findings += New-SSIDiousFinding -Id 'wireless.authentication' -Category wireless `
            -Status UNKNOWN -Title 'Wireless authentication unavailable' `
            -Description 'The active wireless profile could not be collected or parsed reliably.' `
            -ObservedValue $null -EvidenceSource $(if ($wireless) { $wireless.source } else { 'Windows WLAN API' }) `
            -Implication 'Wireless encryption could not be verified.' `
            -Recommendation 'Verify that WLAN interfaces are available and retry the audit.' `
            -Confidence heuristic
    }

    return $findings
}
