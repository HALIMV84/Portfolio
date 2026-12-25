run "baseline" {
  command = plan
  assert {
    condition     = output.plan.requested.cpu_m == 600 && output.plan.free.memory_mib == 192
    error_message = "Le calcul doit prendre les réplicas en compte."
  }
}
run "exact_fit" {
  command = plan
  variables { budget = { cpu_m = 600, memory_mib = 320 } }
  assert {
    condition     = output.plan.free.cpu_m == 0 && output.plan.free.memory_mib == 0
    error_message = "La limite exacte est admissible."
  }
}
run "over_cpu" {
  command = plan
  variables { budget = { cpu_m = 599, memory_mib = 512 } }
  expect_failures = [output.plan]
}
run "over_memory" {
  command = plan
  variables { budget = { cpu_m = 1500, memory_mib = 319 } }
  expect_failures = [output.plan]
}
run "reject_fraction" {
  command = plan
  variables { services = { web = { replicas = 1.5, cpu_m = 50, memory_mib = 64 } } }
  expect_failures = [var.services]
}
run "invalid_name" {
  command = plan
  variables { services = { "WEB_IP" = { replicas = 2, cpu_m = 50, memory_mib = 64 } } }
  expect_failures = [var.services]
}
