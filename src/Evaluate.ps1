Set-StrictMode -Version 2.0

function New-KagongFinding {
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
        [string]$Confidence,
        [string]$EvidenceMethod = 'derived',
        [string[]]$ObservationIds = @(),
        [string]$RecommendationPriority = 'medium',
        [string]$EvaluationContext = 'Evaluated with locally collected observations only.',
        [ValidateSet('observed', 'unknown', 'unavailable', 'unsupported', 'permissionDenied')]
        [string]$ObservationStatus = 'observed'
    )

    $conclusionType = if ($Confidence -eq 'verified') { 'definitive' } else { 'heuristic' }
    $evidenceMethodText = if ([string]::IsNullOrWhiteSpace($EvidenceMethod)) { 'derived' } else { $EvidenceMethod }
    $observationList = @($ObservationIds | Where-Object { -not [string]::IsNullOrWhiteSpace([string]$_) })
    $observedSummary = if ($observationList.Count -gt 0) {
        "Observed using " + ($observationList -join ', ') + '.'
    }
    else {
        'Observed data came from available local collection inputs.'
    }
    $verificationSummary = "Verified by $EvidenceSource using $evidenceMethodText evidence collection."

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
        verification = $Confidence
        observationStatus = $ObservationStatus
        evaluation = [PSCustomObject]@{
            observed = $observedSummary
            verifiedBy = $verificationSummary
            whyItMatters = $Implication
            context = $EvaluationContext
            conclusion = $conclusionType
            userAction = $Recommendation
        }
        evidence = [PSCustomObject]@{
            source = $EvidenceSource
            method = $EvidenceMethod
            observationIds = @($ObservationIds)
            verification = $Confidence
        }
        recommendationDetail = [PSCustomObject]@{
            id = "$Id.recommendation"
            priority = $RecommendationPriority
            text = $Recommendation
        }
    }
}

function Get-KagongFindings {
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
        $findings += New-KagongFinding `
            -Id 'firewall.enabled' -Category device `
            -Status $(if ($enabled) { 'PASS' } else { 'FAIL' }) `
            -Title 'Windows Firewall is enabled' `
            -Description 'Checks whether all Windows Firewall profiles are enabled.' `
            -ObservedValue $firewall.value `
            -EvidenceSource $firewall.source `
            -Implication 'Disabled firewall profiles allow less-filtered inbound network traffic.' `
            -Recommendation 'Enable all applicable Windows Firewall profiles.' `
            -Confidence verified `
            -EvidenceMethod $firewall.collectionMethod `
            -ObservationIds @('device.firewall') `
            -ObservationStatus observed

        $profilePolicies = @()
        if ($firewall.value -and $firewall.value.PSObject.Properties.Name -contains 'profiles') {
            $profilePolicies = @($firewall.value.profiles)
        }
        $inboundAllowProfiles = @(
            $profilePolicies | Where-Object { [string]$_.defaultInboundAction -eq 'Allow' }
        )
        $findings += New-KagongFinding `
            -Id 'firewall.default-inbound-policy' -Category device `
            -Status $(if ($inboundAllowProfiles.Count -gt 0) { 'WARN' } else { 'PASS' }) `
            -Title 'Firewall default inbound policy' `
            -Description 'Checks whether firewall profiles default to allowing inbound traffic.' `
            -ObservedValue ([PSCustomObject]@{ allowProfileCount = $inboundAllowProfiles.Count; profileCount = $profilePolicies.Count }) `
            -EvidenceSource $firewall.source `
            -Implication 'Allowing inbound traffic by default broadens exposure on untrusted networks.' `
            -Recommendation 'Set default inbound action to Block unless a specific environment requires otherwise.' `
            -Confidence verified `
            -EvidenceMethod $firewall.collectionMethod `
            -ObservationIds @('device.firewall') `
            -ObservationStatus observed
    }
    else {
        $findings += New-KagongFinding -Id 'firewall.enabled' -Category device `
            -Status UNKNOWN -Title 'Windows Firewall status unavailable' `
            -Description 'The firewall observation could not be collected reliably.' `
            -ObservedValue $null -EvidenceSource $(if ($firewall) { $firewall.source } else { 'Windows Firewall API' }) `
            -Implication 'Firewall protection could not be verified.' `
            -Recommendation 'Review Windows Security and collection permissions.' `
            -Confidence verified `
            -EvidenceMethod $(if ($firewall) { $firewall.collectionMethod } else { 'derived' }) `
            -ObservationIds @('device.firewall') `
            -ObservationStatus $(if ($firewall) { $firewall.status } else { 'unknown' })
    }

    $wirelessProfileObservation = $byId['wireless.active-profile']
    $network = $byId['network.connection-profile']
    if ($network -and $network.status -eq 'observed') {
        $categories = @($network.value.categories)
        $status = 'INFO'
        $title = 'Network profile information'
        $implication = 'The network category provides context, but does not prove that a network is safe.'
        $context = 'A profile category is meaningful only with network trust context and other observations.'
        $hasPublic = $categories -contains 'Public'
        $hasPrivate = $categories -contains 'Private'
        $wirelessText = ''
        if ($wirelessProfileObservation -and $wirelessProfileObservation.status -eq 'observed') {
            $wirelessText = ("{0} {1}" -f [string]$wirelessProfileObservation.value.authentication, [string]$wirelessProfileObservation.value.cipher).ToLowerInvariant()
        }

        if ($hasPublic -and -not $hasPrivate) {
            $status = 'PASS'
            $title = 'Public network profile is active'
            $implication = 'A public profile applies stricter discovery defaults where Windows has configured them.'
            $context = 'Public profile defaults can reduce local discoverability, but they do not prove network trustworthiness.'
        }
        elseif ($hasPrivate -and -not $hasPublic -and $wirelessText -match 'open|none') {
            $status = 'WARN'
            $title = 'Private profile on open wireless context'
            $implication = 'Private profile settings can increase local discovery exposure when combined with open wireless authentication.'
            $context = 'This warning is contextual: the private profile is not always wrong, but it is riskier on open Wi-Fi.'
        }
        elseif ($hasPrivate -and -not $hasPublic) {
            $status = 'INFO'
            $title = 'Private network profile requires trust context'
            $implication = 'Private profile settings may be appropriate on trusted networks and inappropriate on unfamiliar networks.'
            $context = 'No automatic failure is inferred from a private profile without additional trust and exposure context.'
        }

        $findings += New-KagongFinding -Id 'network.profile' -Category network `
            -Status $status -Title $title `
            -Description 'Reports the Windows network category without SSID or IP identifiers.' `
            -ObservedValue $network.value -EvidenceSource $network.source `
            -Implication $implication `
            -Recommendation 'Use the Public profile when connecting to an untrusted network.' `
            -Confidence verified `
            -EvidenceMethod $network.collectionMethod `
            -ObservationIds @('network.connection-profile') `
            -EvaluationContext $context `
            -ObservationStatus observed
    }
    else {
        $findings += New-KagongFinding -Id 'network.profile' -Category network `
            -Status UNKNOWN -Title 'Network profile unavailable' `
            -Description 'The network category could not be collected reliably.' `
            -ObservedValue $null -EvidenceSource $(if ($network) { $network.source } else { 'Windows Network API' }) `
            -Implication 'The network context could not be verified.' `
            -Recommendation 'Connect to a network and retry the audit.' `
            -Confidence verified `
            -EvidenceMethod $(if ($network) { $network.collectionMethod } else { 'derived' }) `
            -ObservationIds @('network.connection-profile') `
            -ObservationStatus $(if ($network) { $network.status } else { 'unknown' })
    }

    $dns = $byId['network.dns']
    if ($dns -and $dns.status -eq 'observed') {
        $configured = [bool]$dns.value.configured
        $interfaceCount = if ($dns.value.PSObject.Properties.Name -contains 'interfaceCount') { [int]$dns.value.interfaceCount } else { $null }
        $dnsStatus = if ($configured) { 'INFO' } elseif ($null -ne $interfaceCount -and $interfaceCount -gt 0) { 'WARN' } else { 'UNKNOWN' }
        $findings += New-KagongFinding -Id 'network.dns-configured' -Category network `
            -Status $dnsStatus `
            -Title $(if ($configured) { 'DNS configuration is available' } elseif ($dnsStatus -eq 'WARN') { 'DNS configuration is missing' } else { 'DNS configuration could not be classified' }) `
            -Description 'Checks whether at least one DNS server is configured.' `
            -ObservedValue $dns.value -EvidenceSource $dns.source `
            -Implication $(if ($configured) { 'Configured DNS servers support name resolution, but this evidence does not establish DNS traffic encryption.' } else { 'No configured DNS server can prevent normal name resolution.' }) `
            -Recommendation 'Verify the network DNS settings and retry if resolution fails.' `
            -Confidence verified `
            -EvidenceMethod $dns.collectionMethod `
            -ObservationIds @('network.dns') `
            -EvaluationContext 'DNS server configuration is availability context. It is not proof of DNS-over-HTTPS or DNS-over-TLS use.' `
            -ObservationStatus observed
    }
    else {
        $findings += New-KagongFinding -Id 'network.dns-configured' -Category network `
            -Status UNKNOWN -Title 'DNS configuration unavailable' `
            -Description 'DNS server configuration could not be collected reliably.' `
            -ObservedValue $null -EvidenceSource $(if ($dns) { $dns.source } else { 'Windows DNS API' }) `
            -Implication 'DNS availability could not be verified.' `
            -Recommendation 'Review network settings and retry the audit.' `
            -Confidence verified `
            -EvidenceMethod $(if ($dns) { $dns.collectionMethod } else { 'derived' }) `
            -ObservationIds @('network.dns') `
            -ObservationStatus $(if ($dns) { $dns.status } else { 'unknown' })
    }

    $defender = $byId['device.defender']
    if ($defender -and $defender.status -eq 'observed') {
        $enabled = $null
        if ($defender.value.PSObject.Properties.Name -contains 'realTimeProtectionEnabled') {
            $enabled = $defender.value.realTimeProtectionEnabled
        }
        $antivirusEnabled = $null
        if ($defender.value.PSObject.Properties.Name -contains 'antivirusEnabled') {
            $antivirusEnabled = $defender.value.antivirusEnabled
        }
        $signatureAge = $defender.value.signatureAgeDays
        $status = 'UNKNOWN'
        $implication = 'Security product state could not be fully classified.'
        $recommendation = 'Review your active antivirus product and update status in Windows Security.'
        if ($null -eq $enabled) {
            $status = 'UNKNOWN'
            $implication = 'Defender real-time protection state could not be verified.'
            $recommendation = 'Confirm protection status in Windows Security.'
        }
        elseif ($enabled -eq $true) {
            if ($null -eq $signatureAge) {
                $status = 'UNKNOWN'
                $implication = 'Real-time protection is enabled, but signature age could not be verified.'
                $recommendation = 'Confirm signature freshness in your antivirus product.'
            }
            elseif ([int]$signatureAge -gt 7) {
                $status = 'WARN'
                $implication = 'Real-time protection is enabled, but older signatures can reduce malware detection coverage.'
                $recommendation = 'Update antivirus signatures.'
            }
            else {
                $status = 'PASS'
                $implication = 'Microsoft Defender reports enabled real-time protection with recent signatures.'
                $recommendation = 'Keep real-time protection enabled and signatures updated.'
            }
        }
        elseif ($antivirusEnabled) {
            $status = 'INFO'
            $implication = 'Microsoft Defender real-time protection is disabled while another antivirus product appears registered.'
            $recommendation = 'Confirm that your non-Defender antivirus is active, updated and policy-compliant.'
        }
        else {
            $status = 'FAIL'
            $implication = 'No active real-time antivirus protection signal was observed from Defender telemetry.'
            $recommendation = 'Enable Defender real-time protection or another managed antivirus product.'
        }

        $findings += New-KagongFinding -Id 'defender.realtime-and-signatures' -Category device `
            -Status $status -Title 'Microsoft Defender protection status' `
            -Description 'Checks real-time protection and signature age.' `
            -ObservedValue $defender.value -EvidenceSource $defender.source `
            -Implication $implication `
            -Recommendation $recommendation `
            -Confidence verified `
            -EvidenceMethod $defender.collectionMethod `
            -ObservationIds @('device.defender') `
            -EvaluationContext 'Defender-only telemetry does not prove that no alternative antivirus product is protecting the device.' `
            -ObservationStatus observed
    }
    else {
        $findings += New-KagongFinding -Id 'defender.realtime-and-signatures' -Category device `
            -Status UNKNOWN -Title 'Microsoft Defender status unavailable' `
            -Description 'Microsoft Defender status could not be collected reliably.' `
            -ObservedValue $null -EvidenceSource $(if ($defender) { $defender.source } else { 'Windows Defender API' }) `
            -Implication 'Defender protection could not be verified.' `
            -Recommendation 'Open Windows Security and review protection status.' `
            -Confidence verified `
            -EvidenceMethod $(if ($defender) { $defender.collectionMethod } else { 'derived' }) `
            -ObservationIds @('device.defender') `
            -ObservationStatus $(if ($defender) { $defender.status } else { 'unknown' })
    }

    $wirelessConnection = $byId['wireless.connection']
    if ($wirelessConnection -and $wirelessConnection.status -eq 'observed') {
        $active = [bool]$wirelessConnection.value.hasActiveWirelessConnection
        $findings += New-KagongFinding -Id 'wireless.connection-active' -Category wireless `
            -Status $(if ($active) { 'INFO' } else { 'UNKNOWN' }) `
            -Title $(if ($active) { 'Wireless connection is active' } else { 'No active wireless connection evidence' }) `
            -Description 'Reports whether at least one wireless adapter appears active.' `
            -ObservedValue $wirelessConnection.value -EvidenceSource $wirelessConnection.source `
            -Implication 'Without an active wireless connection, wireless security checks may remain incomplete.' `
            -Recommendation 'Connect to Wi-Fi and rerun the audit if wireless posture is required.' `
            -Confidence verified `
            -EvidenceMethod $wirelessConnection.collectionMethod `
            -ObservationIds @('wireless.connection') `
            -ObservationStatus observed
    }

    $wireless = $byId['wireless.active-profile']
    if ($wireless -and $wireless.status -eq 'observed') {
        $connected = $null
        if ($wireless.value.PSObject.Properties.Name -contains 'connected') {
            $connected = [bool]$wireless.value.connected
        }
        $authentication = [string]$wireless.value.authentication
        $cipher = [string]$wireless.value.cipher
        $text = "$authentication $cipher".ToLowerInvariant()
        $status = 'WARN'
        $title = 'Wireless security could not be classified'
        $implication = 'The wireless authentication mode could not provide a strong classification.'
        $context = 'Wireless authentication values are interpreted as local link-layer context.'
        $recommendation = 'Prefer WPA2 or WPA3 and avoid sensitive traffic on open wireless networks.'

        if ($connected -eq $false) {
            $status = 'UNKNOWN'
            $title = 'Wireless authentication unavailable'
            $implication = 'No active wireless session was detected for authentication and cipher checks.'
            $context = 'A disconnected wireless session does not allow authentication classification.'
            $recommendation = 'Connect to Wi-Fi and rerun the audit if wireless posture is required.'
        }
        elseif ($text -match 'wpa3') {
            $status = 'PASS'
            $title = 'WPA3 wireless security is active'
            $implication = 'The active wireless profile reports WPA3 authentication for local link encryption.'
            $context = 'WPA3 protects local link traffic, but does not by itself establish access-point authenticity or endpoint trust.'
            $recommendation = 'Keep WPA3 where available and verify hotspot identity when on unfamiliar networks.'
        }
        elseif ($text -match 'wpa2') {
            $status = 'PASS'
            $title = 'WPA2 wireless security is active'
            $implication = 'The active wireless profile reports WPA2 authentication for local link encryption.'
            $context = 'WPA2-Personal usually uses shared credentials. Credential sharing risk differs from per-user enterprise authentication.'
            $recommendation = 'Prefer WPA2/WPA3 with trusted credentials and avoid reusing shared passwords across unrelated networks.'
        }
        elseif ($text -match 'open|none') {
            $status = 'WARN'
            $title = 'Open wireless network'
            $implication = 'Open wireless authentication does not encrypt traffic on the local link.'
            $context = 'Open Wi-Fi does not imply HTTPS sessions are unencrypted, but it does increase exposure of non-encrypted local traffic and metadata.'
            $recommendation = 'Use HTTPS applications, avoid sensitive local-network activity, and prefer trusted encrypted Wi-Fi when possible.'
        }

        $findings += New-KagongFinding -Id 'wireless.authentication' -Category wireless `
            -Status $status -Title $title `
            -Description 'Uses active interface authentication and cipher values when available.' `
            -ObservedValue $wireless.value -EvidenceSource $wireless.source `
            -Implication $implication `
            -Recommendation $recommendation `
            -Confidence heuristic `
            -EvidenceMethod $wireless.collectionMethod `
            -ObservationIds @('wireless.active-profile') `
            -EvaluationContext $context `
            -ObservationStatus observed
    }
    else {
        $findings += New-KagongFinding -Id 'wireless.authentication' -Category wireless `
            -Status UNKNOWN -Title 'Wireless authentication unavailable' `
            -Description 'The active wireless profile could not be collected or parsed reliably.' `
            -ObservedValue $null -EvidenceSource $(if ($wireless) { $wireless.source } else { 'Windows WLAN API' }) `
            -Implication 'Wireless encryption could not be verified.' `
            -Recommendation 'Verify WLAN availability and retry the audit.' `
            -Confidence heuristic `
            -EvidenceMethod $(if ($wireless) { $wireless.collectionMethod } else { 'derived' }) `
            -ObservationIds @('wireless.active-profile') `
            -ObservationStatus $(if ($wireless) { $wireless.status } else { 'unknown' })
    }

    $macRandomization = $byId['wireless.mac-randomization']
    if ($macRandomization -and $macRandomization.status -eq 'observed') {
        $knownSignals = [int]$macRandomization.value.randomizationPropertySignalCount
        $status = if ($knownSignals -gt 0) { 'INFO' } else { 'UNKNOWN' }
        $findings += New-KagongFinding -Id 'wireless.mac-randomization-config' -Category wireless `
            -Status $status -Title 'MAC randomization configuration evidence' `
            -Description 'Reports configuration signals separately from observed MAC-address format.' `
            -ObservedValue $macRandomization.value -EvidenceSource $macRandomization.source `
            -Implication 'A locally administered MAC address does not prove randomization is enabled.' `
            -Recommendation 'Review OS and adapter randomization settings directly if policy requires them.' `
            -Confidence heuristic `
            -EvidenceMethod $macRandomization.collectionMethod `
            -ObservationIds @('wireless.mac-randomization') `
            -ObservationStatus observed
    }
    else {
        $findings += New-KagongFinding -Id 'wireless.mac-randomization-config' -Category wireless `
            -Status UNKNOWN -Title 'MAC randomization configuration unavailable' `
            -Description 'MAC randomization configuration could not be verified reliably.' `
            -ObservedValue $null -EvidenceSource $(if ($macRandomization) { $macRandomization.source } else { 'Windows WLAN settings' }) `
            -Implication 'Randomization status remains unknown without explicit configuration evidence.' `
            -Recommendation 'Check Wi-Fi randomization settings in Windows and adapter controls.' `
            -Confidence heuristic `
            -EvidenceMethod $(if ($macRandomization) { $macRandomization.collectionMethod } else { 'derived' }) `
            -ObservationIds @('wireless.mac-randomization') `
            -ObservationStatus $(if ($macRandomization) { $macRandomization.status } else { 'unknown' })
    }

    $interfaces = $byId['network.interfaces']
    if ($interfaces -and $interfaces.status -eq 'observed') {
        $findings += New-KagongFinding -Id 'network.interfaces-summary' -Category network `
            -Status INFO -Title 'Network interface summary collected' `
            -Description 'Provides adapter counts without exposing adapter names or addresses.' `
            -ObservedValue $interfaces.value -EvidenceSource $interfaces.source `
            -Implication 'Virtual adapter presence can indicate tooling, but does not prove VPN activity.' `
            -Recommendation 'Use this summary as context for routing, VPN and service observations.' `
            -Confidence verified `
            -EvidenceMethod $interfaces.collectionMethod `
            -ObservationIds @('network.interfaces') `
            -ObservationStatus observed
    }

    $routing = $byId['network.routing']
    if ($routing -and $routing.status -eq 'observed') {
        $hasDefaultRoute = [bool]$routing.value.hasDefaultRoute
        $findings += New-KagongFinding -Id 'network.default-route' -Category network `
            -Status $(if ($hasDefaultRoute) { 'INFO' } else { 'UNKNOWN' }) `
            -Title 'Default route evidence' `
            -Description 'Reports whether Windows currently lists active default routes.' `
            -ObservedValue $routing.value -EvidenceSource $routing.source `
            -Implication 'Missing default routes can indicate offline or restricted network state.' `
            -Recommendation 'Verify route state when diagnostics require internet-bound routing.' `
            -Confidence verified `
            -EvidenceMethod $routing.collectionMethod `
            -ObservationIds @('network.routing') `
            -ObservationStatus observed
    }

    $vpn = $byId['network.vpn']
    if ($vpn -and $vpn.status -eq 'observed') {
        $activeCount = $vpn.value.activeConnectionCount
        $adapterSignals = $vpn.value.adapterSignalCount
        $status = 'INFO'
        $title = 'No active VPN connection evidence'
        $implication = 'No active VPN session was reported by the VPN connection API.'
        $context = 'A missing VPN signal is not automatically a critical failure. Risk depends on network trust, policy, and workload.'
        if ($null -ne $activeCount -and [int]$activeCount -gt 0) {
            $status = 'INFO'
            $title = 'VPN connection is active'
            $implication = 'An active VPN session is reported by Windows VPN connection APIs.'
            $context = 'An active VPN can reduce local network exposure but does not prove endpoint trust or complete traffic coverage.'
        }
        elseif ($null -ne $adapterSignals -and [int]$adapterSignals -gt 0) {
            $status = 'UNKNOWN'
            $title = 'VPN state is ambiguous'
            $implication = 'Virtual or tunnel adapter signals exist, but they do not prove an active VPN tunnel.'
            $context = 'Adapter evidence alone is heuristic context and cannot establish session state.'
        }

        $findings += New-KagongFinding -Id 'network.vpn-active' -Category network `
            -Status $status -Title $title `
            -Description 'Uses explicit VPN session evidence. Adapter presence alone is treated as ambiguous.' `
            -ObservedValue $vpn.value -EvidenceSource $vpn.source `
            -Implication $implication `
            -Recommendation 'Verify VPN provider, session state and policy requirements in the VPN client.' `
            -Confidence verified `
            -EvidenceMethod $vpn.collectionMethod `
            -ObservationIds @('network.vpn') `
            -EvaluationContext $context `
            -ObservationStatus observed
    }
    else {
        $findings += New-KagongFinding -Id 'network.vpn-active' -Category network `
            -Status UNKNOWN -Title 'VPN state unavailable' `
            -Description 'VPN-related state could not be collected reliably.' `
            -ObservedValue $null -EvidenceSource $(if ($vpn) { $vpn.source } else { 'Windows VPN APIs' }) `
            -Implication 'VPN session status could not be verified.' `
            -Recommendation 'Open Windows VPN settings or your VPN client to verify connection status.' `
            -Confidence verified `
            -EvidenceMethod $(if ($vpn) { $vpn.collectionMethod } else { 'derived' }) `
            -ObservationIds @('network.vpn') `
            -ObservationStatus $(if ($vpn) { $vpn.status } else { 'unknown' })
    }

    $listeners = $byId['network.listeners']
    if ($listeners -and $listeners.status -eq 'observed') {
        $findings += New-KagongFinding -Id 'network.listeners-summary' -Category network `
            -Status INFO -Title 'Listening services observed' `
            -Description 'Reports local listening endpoint counts only.' `
            -ObservedValue $listeners.value -EvidenceSource $listeners.source `
            -Implication 'A listening port does not prove remote accessibility because reachability depends on routing and firewall policy.' `
            -Recommendation 'Review firewall and network-segmentation policy for externally reachable exposure.' `
            -Confidence verified `
            -EvidenceMethod $listeners.collectionMethod `
            -ObservationIds @('network.listeners') `
            -ObservationStatus observed
    }
    else {
        $findings += New-KagongFinding -Id 'network.listeners-summary' -Category network `
            -Status UNKNOWN -Title 'Listening service state unavailable' `
            -Description 'Listener state could not be collected reliably.' `
            -ObservedValue $null -EvidenceSource $(if ($listeners) { $listeners.source } else { 'Windows TCP/UDP APIs' }) `
            -Implication 'Local listening service context could not be verified.' `
            -Recommendation 'Retry collection and review local endpoint state with native tools.' `
            -Confidence verified `
            -EvidenceMethod $(if ($listeners) { $listeners.collectionMethod } else { 'derived' }) `
            -ObservationIds @('network.listeners') `
            -ObservationStatus $(if ($listeners) { $listeners.status } else { 'unknown' })
    }

    $sharing = $byId['network.sharing']
    if ($sharing -and $sharing.status -eq 'observed') {
        $rdpAllowed = $sharing.value.remoteDesktopConnectionsAllowed
        $sharingRunning = $sharing.value.fileSharingServiceRunning
        $status = if ($rdpAllowed -eq $true) { 'WARN' } elseif ($sharingRunning -eq $true) { 'INFO' } else { 'INFO' }

        $findings += New-KagongFinding -Id 'network.sharing-config' -Category network `
            -Status $status -Title 'Sharing and remote-access configuration context' `
            -Description 'Reports local service and remote-desktop configuration state.' `
            -ObservedValue $sharing.value -EvidenceSource $sharing.source `
            -Implication 'Enabled sharing or remote-desktop configuration can increase exposure on untrusted networks.' `
            -Recommendation 'Disable unnecessary sharing and remote access when using untrusted networks.' `
            -Confidence verified `
            -EvidenceMethod $sharing.collectionMethod `
            -ObservationIds @('network.sharing') `
            -ObservationStatus observed
    }
    else {
        $findings += New-KagongFinding -Id 'network.sharing-config' -Category network `
            -Status UNKNOWN -Title 'Sharing configuration unavailable' `
            -Description 'Sharing and remote-access configuration could not be collected reliably.' `
            -ObservedValue $null -EvidenceSource $(if ($sharing) { $sharing.source } else { 'Windows services and registry' }) `
            -Implication 'Sharing and remote-access posture could not be verified.' `
            -Recommendation 'Review sharing and remote-access settings in Windows directly.' `
            -Confidence verified `
            -EvidenceMethod $(if ($sharing) { $sharing.collectionMethod } else { 'derived' }) `
            -ObservationIds @('network.sharing') `
            -ObservationStatus $(if ($sharing) { $sharing.status } else { 'unknown' })
    }

    return $findings
}
