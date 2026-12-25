#requires -Version 7.2
<#
.SYNOPSIS
Exporte un inventaire minimal à partir d'une session PowerCLI déjà ouverte.
.DESCRIPTION
Lecture seule. Aucun identifiant dans le code. En cas d'erreur de lecture,
interrompt la collecte au lieu de déclarer à tort les VM conformes.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [object] $Server,
    [Parameter(Mandatory)] [string] $Cluster,
    [Parameter(Mandatory)] [string] $Path
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
if ($Server -is [array] -or -not $Server.IsConnected) { throw 'Fournir une seule session vCenter active.' }
if ([System.Management.Automation.WildcardPattern]::ContainsWildcardCharacters($Cluster)) {
    throw 'Le nom du cluster doit être exact.'
}
$targets = @(Get-Cluster -Server $Server -Name $Cluster -ErrorAction Stop)
if ($targets.Count -ne 1 -or $targets[0].Name -ne $Cluster) { throw 'Cluster absent ou ambigu.' }
$vms = @(Get-VM -Location $targets[0] -Server $Server -ErrorAction Stop)
if (!$vms.Count) { throw 'Aucune machine visible. Vérifier la portée et les droits.' }
$rows = foreach ($vm in $vms) {
    $old = Get-Snapshot -VM $vm -Server $Server -ErrorAction Stop | Sort-Object Created | Select-Object -First 1
    $state = [string]$vm.ExtensionData.Guest.ToolsRunningStatus
    [pscustomobject][ordered]@{
        VM = $vm.Name
        Cluster = $targets[0].Name
        PowerState = [string]$vm.PowerState
        CPU = $vm.NumCpu
        MemoryGiB = $vm.MemoryGB
        OldestSnapshotUtc = if ($null -ne $old) { $old.Created.ToUniversalTime().ToString('o') } else { '' }
        Tools = if ($state) { $state } else { 'unknown' }
    }
}
$rows | Sort-Object VM | Export-Csv -LiteralPath $Path -NoTypeInformation -Encoding utf8 -NoClobber
