"""Tests locaux : aucun appel à un cluster."""
import json
from pathlib import Path
import subprocess
import yaml
import kubernetes_validate

d = Path(__file__).resolve().parent
def run(*command, success=True):
    p = subprocess.run(command, cwd=d, capture_output=True, text=True)
    if (p.returncode == 0) != success:
        raise RuntimeError(f"{command[0]} : {p.stdout[-800:]} {p.stderr[-450:]}")
    return p.stdout

run("terraform", "-chdir=terraform", "fmt", "-check", "-recursive")
run("bash", "demo.sh")
run("terraform", "-chdir=terraform", "test", "-no-color")
plan_file = d / "out/plan.json"
docs = d / "out/workloads.yml"
plan = json.loads(plan_file.read_text())
assert plan["free"] == {"cpu_m": 400, "memory_mib": 192}
items = yaml.safe_load(docs.read_text())["items"]
assert len(items) == len(plan["services"]) == 2
assert {i["metadata"]["name"] for i in items} == set(plan["services"])
for obj in items:
    kubernetes_validate.validate(obj, "1.32.0", strict=True)
    name = obj["metadata"]["name"]
    src = plan["services"][name]
    spec = obj["spec"]
    assert spec["replicas"] == src["replicas"]
    assert spec["selector"]["matchLabels"] == spec["template"]["metadata"]["labels"]
    pod = spec["template"]["spec"]
    assert pod["automountServiceAccountToken"] is False
    c = pod["containers"][0]
    assert c["resources"]["requests"] == {"cpu": str(src["cpu_m"])+"m", "memory": str(src["memory_mib"])+"Mi"}
    assert c["resources"]["requests"] == c["resources"]["limits"]
    assert c["securityContext"]["allowPrivilegeEscalation"] is False
replay = ("ansible-playbook","-i","localhost,","-c","local","ansible/render.yml")
assert "changed=0" in run(*replay)
original = plan_file.read_bytes()
try:
    plan["budget"]["cpu_m"] = 500
    plan_file.write_text(json.dumps(plan))
    assert "Refuser un budget" in run(*replay,success=False)
finally:
    plan_file.write_bytes(original)
print("OK : 6 tests Terraform, rendu Ansible idempotent, refus de surcharge, 2 Deployment validés hors ligne (schéma 1.32).")
