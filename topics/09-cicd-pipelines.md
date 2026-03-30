# 9. CI/CD Pipelines

## Concepts
- CI: every commit triggers build + test; fast feedback
- CD (Delivery): artifact is always in a deployable state; manual gate to prod
- CD (Deployment): automated all the way to production
- Artifact promotion: build once, promote the same artifact through environments
- Feature flags / dark launches as an alternative to branching strategies
- GitOps: Git as the source of truth; operator reconciles desired vs. actual state (ArgoCD, Flux)

## Azure DevOps
- Pipelines as code: `azure-pipelines.yml`
- Stages, jobs, steps, tasks
- Variable groups and Key Vault linking
- Environments with approval gates and deployment strategies
- Service connections (OIDC/workload identity federation preferred over SP secrets)
- Artifacts feed for NuGet/npm/Docker packages
- Branch policies: required reviewers, build validation, comment resolution

## GitHub Actions
- Workflow, job, step, action
- `on:` triggers: push, pull_request, schedule, workflow_dispatch
- Reusable workflows (`workflow_call`) and composite actions
- OIDC authentication to Azure — no stored secrets
- Environments with protection rules
- Self-hosted vs. GitHub-hosted runners

## Best Practices
- Pin action versions to SHAs (supply-chain security)
- Cache dependencies (`actions/cache`)
- Fail fast on lint/test before running expensive builds
- Never put secrets in pipeline YAML — use secret stores
- Scan IaC and container images in pipeline

## Common Interview Questions
- What is the difference between a build pipeline and a release pipeline?
- How would you prevent a bad deployment from reaching production?
- How do you share pipeline configuration across many repos? (templates, reusable workflows)
- How do you authenticate a pipeline to Azure without storing a client secret?
