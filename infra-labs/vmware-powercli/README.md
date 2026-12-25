# Vérifier l’état des VM avant maintenance

Un snapshot ancien et des VMware Tools arrêtés n’appellent pas la même décision. Le rapport sépare ces cas et distingue aussi une VM arrêtée d’une VM en marche dont le statut des Tools manque. L’opérateur garde la décision de traitement.

## Essai sans vCenter

Depuis ce dossier, avec PowerShell 7.2 ou ultérieur :

```powershell
$report = ./Measure-VMHealth.ps1 -Path ./samples/inventory.csv -AtUtc '2026-03-25T10:00:00Z' -MaxAgeHours 72
$report | Format-Table VM, Cluster, SnapshotHours, Findings
$report | Where-Object Findings -ne 'OK' | Group-Object Findings | Select-Object Name, Count
./tests/Run.ps1
```

| VM fictive | Âge du snapshot (h) | Constat |
| --- | ---: | --- |
| app-01 | 144 | OLD_SNAPSHOT |
| db-01 | — | CHECK_TOOLS |
| archive-01 | — | REVIEW_POWERED_OFF |
| web-01 | 23 | OK |
| worker-01 | 73 | OLD_SNAPSHOT |

La comparaison porte sur la durée exacte, avant arrondi. Le seuil est inclusif. Une date future ou illisible produit une alerte dédiée. Le test simule la collecte PowerCLI et vérifie aussi le refus d’écraser un export.

## Collecte facultative dans un lab

Utiliser une session PowerCLI déjà ouverte, limitée à la lecture des VM, des clusters et des snapshots visibles. Remplacer le nom d’exemple et utiliser un nouveau fichier à chaque exécution.

```powershell
$vc = $global:DefaultVIServer
$file = Join-Path ([IO.Path]::GetTempPath()) ("inventory-" + [guid]::NewGuid() + ".csv")
./Export-LabInventory.ps1 -Server $vc -Cluster 'lab-a' -Path $file
./Measure-VMHealth.ps1 -Path $file | Format-Table
```

Le collecteur fait une interrogation de snapshots par VM : limiter le périmètre sur les grandes plateformes. Les noms de VM et les horodatages sont des données d’exploitation. Garder les CSV locaux, même si les fichiers CSV sont ignorés par Git. La démonstration ne valide ni les droits réels de la session ni l’exhaustivité de l’inventaire. Aucun snapshot n’est supprimé.
