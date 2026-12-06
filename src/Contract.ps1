Set-StrictMode -Version 2.0

function Get-KagongCollectionFailure {
    [CmdletBinding()]
    param(
        [AllowNull()]
        [System.Exception]$Exception
    )

    $message = if ($Exception) { [string]$Exception.Message } else { '' }
    $nativeErrorCode = $null
    if ($Exception -is [System.ComponentModel.Win32Exception]) {
        $nativeErrorCode = [int]$Exception.NativeErrorCode
    }
    $isPermissionDenied = ($Exception -is [System.UnauthorizedAccessException]) `
        -or ($Exception -is [System.Security.SecurityException]) `
        -or ($nativeErrorCode -in @(5, 1314)) `
        -or (($Exception -is [System.Management.Automation.CmdletInvocationException]) -and ($Exception.HResult -in @(0x80070005, 0x80070005)))

    if ($isPermissionDenied) {
        return [PSCustomObject]@{
            status = 'permissionDenied'
            kind = 'permissionDenied'
            code = 'permission.denied'
            message = 'Collection access was denied by the Windows permission boundary.'
        }
    }

    return [PSCustomObject]@{
        status = 'unavailable'
        kind = 'unavailable'
        code = 'collection.unavailable'
        message = 'Collection failed because the requested Windows capability could not be read.'
    }
}

function New-KagongCollectionIssue {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$ObservationId,

        [Parameter(Mandatory)]
        [ValidateSet('unknown', 'unavailable', 'unsupported', 'permissionDenied')]
        [string]$Kind,

        [Parameter(Mandatory)]
        [string]$Message,

        [Parameter(Mandatory)]
        [string]$Source,

        [AllowNull()]
        [string]$Code
    )

    [PSCustomObject]@{
        observationId = $ObservationId
        kind = $Kind
        message = $Message
        source = $Source
        code = $Code
    }
}

function New-KagongObservation {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Id,

        [Parameter(Mandatory)]
        [ValidateSet('network', 'wireless', 'device')]
        [string]$Category,

        [Parameter(Mandatory)]
        [ValidateSet('observed', 'unknown', 'unavailable', 'unsupported', 'permissionDenied')]
        [string]$Status,

        [Parameter(Mandatory)]
        [ValidateSet('verified', 'heuristic')]
        [string]$Confidence,

        [Parameter(Mandatory)]
        [string]$Source,

        [Parameter(Mandatory)]
        [ValidateSet('api', 'command', 'heuristic', 'derived')]
        [string]$CollectionMethod,

        [AllowNull()]
        [object]$Value,

        [AllowNull()]
        [string]$Error,

        [AllowNull()]
        [string]$ErrorCode,

        [string[]]$RedactedFields = @()
    )

    [PSCustomObject]@{
        id = $Id
        category = $Category
        status = $Status
        confidence = $Confidence
        verification = $Confidence
        source = $Source
        collectionMethod = $CollectionMethod
        value = $Value
        error = $Error
        errorCode = $ErrorCode
        redactedFields = @($RedactedFields)
    }
}
