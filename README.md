# Portfolio infrastructure

[Ouvrir les deux démonstrations](infra-labs/README.md) · [Voir le site](index.html)

## VMware · Quelles VM contrôler avant la maintenance ?

[PowerCLI et PowerShell](infra-labs/vmware-powercli/README.md) — Sur cinq VM fictives, deux ont un snapshot de 72 h ou plus. Le rapport distingue aussi les VMware Tools à vérifier et les VM arrêtées. La collecte est simulée pour rejouer le test sans vCenter.

## Kubernetes · Peut-on déployer dans le budget prévu ?

[Terraform et Ansible](infra-labs/automation/README.md) — Trois pods demandent 600 mCPU et 320 MiB. Le plan refuse les dépassements de budget. Les manifestes sont générés et validés hors ligne, sans création de ressources cloud.

Chaque guide contient les commandes de démonstration, les résultats attendus et les limites des tests.
