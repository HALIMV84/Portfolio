terraform {
  required_version = ">= 1.7.0, < 2.0.0"
}

variable "services" {
  description = "Demandes par pod. Les noms sont aussi les noms DNS des déploiements."
  type = map(object({
    replicas   = number
    cpu_m      = number
    memory_mib = number
  }))
  default = {
    catalogue = { replicas = 2, cpu_m = 250, memory_mib = 128 }
    status    = { replicas = 1, cpu_m = 100, memory_mib = 64 }
  }
  validation {
    condition = length(var.services) > 0 && alltrue([
      for name, s in var.services :
      can(regex("^[a-z]([a-z0-9-]{0,40}[a-z0-9])?$", name)) &&
      alltrue([for v in [s.replicas, s.cpu_m, s.memory_mib] : v >= 1 && floor(v) == v])
    ])
    error_message = "Nom de service DNS attendu et quantités entières strictement positives."
  }
}

variable "budget" {
  type        = object({ cpu_m = number, memory_mib = number })
  description = "Capacité allouable après réserve système et marge de maintenance."
  default     = { cpu_m = 1000, memory_mib = 512 }
  validation {
    condition     = alltrue([for v in [var.budget.cpu_m, var.budget.memory_mib] : v >= 1 && floor(v) == v])
    error_message = "Le budget doit être exprimé en entiers positifs."
  }
}

locals {
  requested = {
    cpu_m      = sum([for s in values(var.services) : s.cpu_m * s.replicas])
    memory_mib = sum([for s in values(var.services) : s.memory_mib * s.replicas])
  }
}

output "plan" {
  value = {
    services  = var.services
    budget    = var.budget
    requested = local.requested
    free = {
      cpu_m      = var.budget.cpu_m - local.requested.cpu_m
      memory_mib = var.budget.memory_mib - local.requested.memory_mib
    }
  }
  precondition {
    condition     = local.requested.cpu_m <= var.budget.cpu_m && local.requested.memory_mib <= var.budget.memory_mib
    error_message = "Le cumul des demandes dépasse la capacité CPU ou mémoire disponible."
  }
}
