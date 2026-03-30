# 6. Terraform & IaC

## Terraform Core Workflow
- `init` → `plan` → `apply` → `destroy`
- State file: local vs. remote backend (Azure Blob, S3, Terraform Cloud)
- State locking — prevents concurrent operations
- `terraform import` — bring existing resources under management
- `terraform state` commands: `list`, `show`, `mv`, `rm`

## HCL Syntax
- `variable`, `local`, `output` blocks
- `resource`, `data`, `module` blocks
- `count` vs. `for_each` — prefer `for_each` for maps/sets
- `dynamic` blocks
- `lifecycle` meta-arguments: `create_before_destroy`, `prevent_destroy`, `ignore_changes`
- `depends_on` — explicit dependency override

## Modules
- Root module vs. child modules
- Module sources: local, Git, Terraform Registry
- Module versioning and pinning
- Input variable validation blocks

## Providers
- Provider version constraints (`~>`, `>=`)
- Multiple provider configurations with aliases
- Provider authentication (env vars, managed identity, service principal)

## State Management
- Remote state data source (`terraform_remote_state`)
- Workspace isolation (`terraform workspace`)
- Separating state by environment vs. by component

## Terraform in CI/CD
- `terraform fmt -check` and `terraform validate` as PR gates
- `tflint`, `checkov`, `tfsec` for linting and security scanning
- Plan output as PR comment (Atlantis, Spacelift, GitHub Actions)
- Drift detection — scheduled plan with notification on non-empty diff

## Common Patterns

```hcl
# for_each over a map
resource "azurerm_resource_group" "rg" {
  for_each = var.resource_groups
  name     = each.key
  location = each.value.location
}

# Conditional resource creation
resource "azurerm_public_ip" "pip" {
  count = var.create_public_ip ? 1 : 0
  ...
}

# Dynamic block
dynamic "ingress" {
  for_each = var.ingress_rules
  content {
    from_port = ingress.value.from_port
    to_port   = ingress.value.to_port
    protocol  = ingress.value.protocol
  }
}
```

## Hands-On Exercises
- [ ] Deploy a hub VNet + two spoke VNets with peering using modules
- [ ] Store state in Azure Blob with locking; simulate a concurrent apply
- [ ] Use `for_each` to deploy N VMs from a map variable
- [ ] Run `terraform plan` in a GitHub Actions workflow and post output as a PR comment

## Common Interview Questions
- What is the difference between `count` and `for_each`?
- How do you handle secrets in Terraform? (var, Key Vault, environment variables)
- What happens if someone manually changes a resource that Terraform manages?
- How would you refactor a large monolithic Terraform config into modules?
- How do you handle state when you need to rename a resource?
