#requires -Version 7.2
<#
.SYNOPSIS
Identifie les snapshots anciens et signale les VMware Tools à contrôler.
.EXAMPLE
./Measure-VMHealth.ps1 -Path ./samples/inventory.csv -AtUtc 2026-03-25T10:00:00Z
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string] $Path,
    [DateTimeOffset] $AtUtc = [DateTimeOffset]::UtcNow,
    [ValidateRange(1,87600)][int] $MaxAgeHours = 72
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$items = @(Import-Csv -LiteralPath $Path -Encoding utf8)
if (!$items.Count) { throw 'Inventaire vide.' }
foreach ($col in 'VM','Cluster','PowerState','CPU','MemoryGiB','OldestSnapshotUtc','Tools') {
    if ($col -notin $items[0].PSObject.Properties.Name) { throw "Colonne absente : $col" }
}
$report = foreach ($v in $items) {
    if (!$v.VM.Trim() -or !$v.Cluster.Trim()) { throw 'Nom de VM ou de cluster vide.' }
    $issues = [System.Collections.Generic.List[string]]::new()
    $age = $null
    if ($v.OldestSnapshotUtc) {
        $stamp = [DateTimeOffset]::MinValue
        if ($v.OldestSnapshotUtc -notmatch 'Z$' -or
            ![DateTimeOffset]::TryParseExact($v.OldestSnapshotUtc, [string[]]@("yyyy-MM-dd'T'HH:mm:ss'Z'","yyyy-MM-dd'T'HH:mm:ss.FFFFFFF'Z'"),
                [cultureinfo]::InvariantCulture,[Globalization.DateTimeStyles]::AssumeUniversal,[ref]$stamp)) {
            $issues.Add('INVALID_DATE')
        } else {
            $span = $AtUtc - $stamp
            $age = [math]::Round($span.TotalHours,2)
            if ($span.TotalSeconds -lt 0) { $issues.Add('FUTURE_DATE') }
            elseif ($span.TotalHours -ge $MaxAgeHours) { $issues.Add('OLD_SNAPSHOT') }
        }
    }
    if ($v.PowerState -eq 'PoweredOn') {
        if (!$v.Tools -or $v.Tools -eq 'unknown') { $issues.Add('TOOLS_UNKNOWN') }
        elseif ($v.Tools -ne 'guestToolsRunning') { $issues.Add('CHECK_TOOLS') }
    } elseif ($v.PowerState -eq 'PoweredOff') { $issues.Add('REVIEW_POWERED_OFF') }
    else { $issues.Add('CHECK_POWER_STATE') }
    [pscustomobject]@{
        VM=$v.VM; Cluster=$v.Cluster; PowerState=$v.PowerState
        SnapshotHours=$age; Findings=if ($issues.Count) { $issues -join ';' } else { 'OK' }
    }
}
$report | Sort-Object Cluster,VM
