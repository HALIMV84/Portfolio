$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$base = Split-Path $PSScriptRoot
$at = '2026-03-25T10:00:00Z'
$src = Join-Path $base 'samples/inventory.csv'
$measure = Join-Path $base 'Measure-VMHealth.ps1'
function Assert-Lab ($ok, $test) { if (!$ok) { throw "Échec : $test" } }
$a = @(& $measure -Path $src -AtUtc $at)
Assert-Lab ($a.Count -eq 5) 'nombre de VM'
$expected = @{'app-01'='OLD_SNAPSHOT';'db-01'='CHECK_TOOLS';'worker-01'='OLD_SNAPSHOT';'archive-01'='REVIEW_POWERED_OFF';'web-01'='OK'}
foreach ($r in $a) { Assert-Lab ($r.Findings -eq $expected[$r.VM]) $r.VM }
$tmp = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
$null = New-Item -ItemType Directory -Path $tmp
try {
    $p = Join-Path $tmp 'test.csv'
    $row = (Import-Csv $src)[0]
    foreach ($case in @(@('2026-03-22T10:00:00Z','OLD_SNAPSHOT'),@('2026-03-22T10:00:01Z','OK'),@('2026-03-27T10:00:00Z','FUTURE_DATE'),@('date-invalide','INVALID_DATE'))) {
        $row.OldestSnapshotUtc = $case[0]
        $row | Export-Csv $p -NoTypeInformation
        $result = & $measure -Path $p -AtUtc $at
        Assert-Lab ($result.Findings -eq $case[1]) $case[0]
    }
    function Get-Cluster { [CmdletBinding()]param($Name,$Server) [pscustomobject]@{Name=$Name} }
    function Get-VM { [CmdletBinding()]param($Location,$Server)
        [pscustomobject]@{Name='sim-01';NumCpu=4;MemoryGB=8;PowerState='PoweredOn';ExtensionData=@{Guest=@{ToolsRunningStatus='guestToolsRunning'}}}
    }
    function Get-Snapshot { [CmdletBinding()]param($VM,$Server)
        foreach ($day in 23,18) { [pscustomobject]@{Created=[datetime]::new(2026,3,$day,10,0,0,[DateTimeKind]::Utc)} }
    }
    $export = Join-Path $base 'Export-LabInventory.ps1'
    $csv = Join-Path $tmp 'export.csv'
    $server = [pscustomobject]@{IsConnected=$true}
    & $export -Server $server -Cluster lab -Path $csv
    $result = & $measure -Path $csv -AtUtc $at
    Assert-Lab ($result.SnapshotHours -eq 168 -and $result.Findings -eq 'OLD_SNAPSHOT') 'aller-retour export, snapshot le plus ancien'
    $stopped = $false
    try { & $export -Server $server -Cluster lab -Path $csv } catch { $stopped=$true }
    Assert-Lab $stopped 'refus écrasement'
    'OK : inventaire simulé, seuils, erreurs de dates et non-remplacement'
} finally { Remove-Item -LiteralPath $tmp -Recurse -Force }
