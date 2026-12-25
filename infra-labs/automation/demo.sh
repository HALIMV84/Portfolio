#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p out
rm -f out/plan.json out/workloads.yml
terraform -chdir=terraform init -input=false -backend=false -no-color
terraform -chdir=terraform validate -no-color
terraform -chdir=terraform plan -input=false -no-color -out=../out/lab.tfplan "$@"
terraform -chdir=terraform show -json ../out/lab.tfplan | python3 -c 'import json,sys; v=json.load(sys.stdin)["planned_values"]["outputs"]["plan"]["value"];print(json.dumps(v,indent=2,sort_keys=True))' > out/plan.json
ansible-playbook -i localhost, -c local ansible/render.yml
