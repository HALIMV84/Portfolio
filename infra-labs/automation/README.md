# Vérifier la capacité avant un déploiement Kubernetes

Le lab calcule les ressources réservées par deux services. Il produit les manifests à examiner avant une mise en service. Les conteneurs de démonstration utilisent une image de pause : ils ne simulent ni charge applicative ni service réseau.

## Rejouer le scénario

Depuis ce dossier sur Linux ou WSL, prévoir Python 3.12, Terraform 1.10.5 et Bash. Aucun fournisseur cloud ni kubeconfig n’est requis.

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
bash demo.sh
cat out/plan.json
cat out/workloads.yml
python test.py
```

1. **Terraform** calcule les demandes par service multipliées par le nombre de réplicas. Un dépassement de CPU ou de mémoire bloque le plan. Le script lit le résultat du plan local, sans appliquer de ressources.
2. **Ansible** recalcule les totaux, compare le budget et génère une liste Kubernetes à partir du gabarit Jinja2. La deuxième exécution sur le même plan ne doit rien modifier.
3. **Kubernetes** : les deux objets Deployment sont vérifiés hors ligne avec le schéma 1.32. Aucun appel au cluster n’est effectué.

| Service | Réplicas | CPU total | Mémoire totale |
| --- | ---: | ---: | ---: |
| catalogue | 2 | 500 mCPU | 256 MiB |
| status | 1 | 100 mCPU | 64 MiB |
| **Reste disponible** | | **400 mCPU** | **192 MiB** |

## Mettre la limite à l’épreuve

```bash
bash demo.sh -var='budget={cpu_m=599,memory_mib=512}'
```

Le plan doit échouer : la demande dépasse le budget d’un millième de cœur. Un nouvel essai supprime les anciennes sorties pour éviter de confondre deux plans. Relancer `bash demo.sh` sans argument pour retrouver le résultat initial.

## Limites de l’exercice

Le budget est agrégé. Il n’établit pas si chaque pod peut être placé sur un nœud particulier. Une validation sur K3s demande de vérifier le placement, les quotas, les taints et la capacité réelle. L’exemple interdit le surplus de pods pendant une mise à jour ; un service à un seul réplica peut donc subir une interruption.
