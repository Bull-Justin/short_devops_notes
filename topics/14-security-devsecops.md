# 14. Security & DevSecOps

## Shift-Left Security
- Pre-commit hooks: secret scanning (git-secrets, truffleHog, gitleaks)
- SAST: static analysis in PR (SonarQube, Semgrep, CodeQL)
- Dependency scanning: Dependabot, Snyk, OWASP Dependency-Check
- Container image scanning: Trivy, Clair, Defender for Containers
- IaC scanning: checkov, tfsec, Terrascan

## Zero Trust Principles
- Verify explicitly — authenticate and authorize every request
- Use least privilege — JIT access, minimal permissions
- Assume breach — segment networks, encrypt in transit and at rest, monitor everything

## Azure Security
- Microsoft Defender for Cloud — posture management (CSPM) + workload protection (CWPP)
- Defender for Containers, Defender for Servers
- Azure Policy for compliance guardrails
- Microsoft Sentinel — cloud-native SIEM/SOAR
- Just-in-time VM access (Defender for Servers)

## Common Vulnerability Classes
- Injection (SQL, command, LDAP)
- Broken authentication / misconfigured IAM
- Sensitive data exposure (unencrypted storage, plaintext secrets)
- Insecure deserialization
- Vulnerable and outdated components
- Security misconfiguration (default credentials, open S3 buckets)

## Common Interview Questions
- What is RBAC and how does it differ from ABAC?
- How would you detect if a service account's credentials were leaked?
- What tools do you use in a CI pipeline to enforce security?
- Explain the principle of least privilege in the context of a Kubernetes cluster.
