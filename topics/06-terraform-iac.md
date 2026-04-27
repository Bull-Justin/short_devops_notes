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

## String Manipulation

### Interpolation & Templating
- `"${var.env}-${var.app}"` — basic string interpolation
- `templatefile(path, vars)` — render a file template with variables
- `format("%s-%02d", var.prefix, count.index)` — printf-style formatting
- `formatlist("%s.example.com", var.hosts)` — map format over a list

### Built-in String Functions
| Function | Purpose | Example |
|---|---|---|
| `upper(s)` / `lower(s)` | Change case | `upper("dev")` → `"DEV"` |
| `trimspace(s)` | Strip leading/trailing whitespace | `trimspace("  foo  ")` → `"foo"` |
| `trim(s, cutset)` | Strip chars from both ends | `trim("/foo/", "/")` → `"foo"` |
| `trimprefix(s, pfx)` / `trimsuffix(s, sfx)` | Remove a specific prefix/suffix | `trimprefix("dev-app", "dev-")` → `"app"` |
| `replace(s, old, new)` | Substring replacement | `replace("a.b.c", ".", "-")` → `"a-b-c"` |
| `split(sep, s)` | Split string into list | `split(",", "a,b,c")` → `["a","b","c"]` |
| `join(sep, list)` | Join list into string | `join("-", ["a","b"])` → `"a-b"` |
| `substr(s, offset, len)` | Substring by position | `substr("hello", 0, 3)` → `"hel"` |
| `length(s)` | Character count | `length("hello")` → `5` |
| `contains(list, s)` | Check membership | `contains(["a","b"], "a")` → `true` |
| `startswith(s, pfx)` / `endswith(s, sfx)` | Prefix/suffix check (TF ≥ 1.3) | `startswith("prod-app", "prod")` → `true` |
| `regex(pattern, s)` | Return first match | `regex("[0-9]+", "abc123")` → `"123"` |
| `regexall(pattern, s)` | Return all matches as list | `regexall("[a-z]+", "a1b2")` → `["a","b"]` |
| `can(regex(...))` | Test if regex matches without error | validation guards |

### Heredoc & Multi-line Strings
```hcl
# Standard heredoc — preserves leading whitespace
policy = <<EOT
{
  "Version": "2012-10-17"
}
EOT

# Indented heredoc (<<- strips leading whitespace, TF ≥ 0.13)
policy = <<-EOT
  {
    "Version": "2012-10-17"
  }
EOT
```

### Common Patterns
```hcl
# Build a consistent resource name from variables
locals {
  name = lower(replace("${var.env}-${var.app}-${var.region}", " ", "-"))
}

# Extract environment from a workspace name like "prod-eastus"
locals {
  env = split("-", terraform.workspace)[0]
}

# Conditional suffix
locals {
  suffix = var.is_primary ? "" : "-secondary"
  rg_name = "rg-${var.app}${local.suffix}"
}

# Convert a CIDR to a safe name (replace dots and slashes)
locals {
  cidr_label = replace(replace(var.cidr, ".", "-"), "/", "-")
  # "10.0.0.0/16" → "10-0-0-0-16"
}

# Validate a naming convention with regex in a variable block
variable "app_name" {
  type = string
  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{2,15}$", var.app_name))
    error_message = "app_name must be 3-16 lowercase alphanumeric chars or hyphens, starting with a letter."
  }
}
```

### Interview Tips
- `format()` vs interpolation — `format` is cleaner for complex patterns or reuse inside `formatlist`
- `templatefile` over inline heredocs when the template exceeds a few lines; keeps HCL readable
- `trimprefix`/`trimsuffix` added in TF 0.13; `startswith`/`endswith` added in TF 1.3 — know version requirements
- `regexall` returns an empty list (not an error) on no match; `regex` throws — use `can(regex(...))` in validations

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
