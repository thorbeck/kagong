Set-StrictMode -Version 2.0

function Get-SSIDiousCollectionFailure {
    [CmdletBinding()]
    param(
        [AllowNull()]
        [System.Exception]$Exception
    )

    $message = if ($Exception) { [string]$Exception.Message } else { '' }
    $isPermissionDenied = ($Exception -is [System.UnauthorizedAccessException]) -or ($message -match 'access is denied|not authorized|permission')
    if ($isPermissionDenied) {
        return [PSCustomObject]@{
            status = 'permissionDenied'
            kind = 'permissionDenied'
            code = 'permission.denied'
            message = $message
        }
    }

    return [PSCustomObject]@{
        status = 'unavailable'
        kind = 'unavailable'
        code = 'collection.unavailable'
        message = $message
    }
}

function New-SSIDiousCollectionIssue {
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

function New-SSIDiousObservation {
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
