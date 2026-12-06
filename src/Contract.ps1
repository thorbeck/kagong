Set-StrictMode -Version 2.0

function New-SSIDiousObservation {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Id,

        [Parameter(Mandatory)]
        [ValidateSet('network', 'wireless', 'device')]
        [string]$Category,

        [Parameter(Mandatory)]
        [ValidateSet('observed', 'unavailable', 'unsupported')]
        [string]$Status,

        [Parameter(Mandatory)]
        [ValidateSet('verified', 'heuristic')]
        [string]$Confidence,

        [Parameter(Mandatory)]
        [string]$Source,

        [AllowNull()]
        [object]$Value,

        [AllowNull()]
        [string]$Error
    )

    [PSCustomObject]@{
        id = $Id
        category = $Category
        status = $Status
        confidence = $Confidence
        source = $Source
        value = $Value
        error = $Error
    }
}
