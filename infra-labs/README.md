# Infrastructure Labs | VMware et automatisation

Deux démonstrations pour répondre à des questions d’exploitation. Les données sont fictives. Aucun accès à une plateforme réelle n’est nécessaire pour rejouer les exemples.

| Question | Projet | Résultat reproductible |
| --- | --- | --- |
| Quelles VM vérifier avant une opération de maintenance ? | [VMware · PowerCLI et PowerShell](vmware-powercli/README.md) | 5 VM de test, dont 2 avec un snapshot de 72 h ou plus |
| Les applications tiennent-elles dans le budget du cluster ? | [Terraform · Ansible · Kubernetes](automation/README.md) | 3 pods, 600 mCPU et 320 MiB demandés sur un budget de 1 000 mCPU et 512 MiB |

## Exécuter les démonstrations

Depuis ce dossier, le premier exemple fonctionne avec PowerShell seul. Le second s’exécute sous Linux ou WSL avec Terraform, Python et les dépendances indiquées dans le [guide](automation/README.md).

```bash
pwsh -NoProfile -File vmware-powercli/tests/Run.ps1
python3 automation/test.py
```

**Portée des tests.** La collecte PowerCLI est simulée et le rendu Kubernetes est vérifié hors ligne. Il n’y a ni déploiement sur un cluster ni changement d’une VM. L’inventaire réel, les états Terraform et les secrets restent hors du dépôt.
