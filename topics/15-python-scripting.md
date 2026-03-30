# 15. Python / Scripting for DevOps

## Key Concepts
- `subprocess` — run shell commands from Python
- `boto3` / `azure-sdk-for-python` — cloud API automation
- `requests` — HTTP calls to APIs
- `argparse` — CLI argument parsing
- `logging` module — structured logs
- `pathlib` / `os` — file system operations
- Virtual environments (`venv`, `poetry`)
- Common DevOps use cases: auto-tagging resources, cleaning up stale branches, querying cost APIs, parsing JSON/YAML configs

## Useful Libraries

| Library              | Use Case                        |
|----------------------|---------------------------------|
| `azure-identity`     | Managed identity / OIDC auth    |
| `azure-mgmt-compute` | VM management                   |
| `azure-mgmt-network` | VNet/NSG management             |
| `PyYAML`             | Parse Kubernetes manifests      |
| `Jinja2`             | Template rendering               |
| `click`              | Clean CLI tools                 |
| `rich`               | Pretty terminal output          |

## Hands-On Exercise
- [ ] Write a script that queries all Azure VMs across subscriptions, checks if monitoring is enabled, and outputs a CSV report
