---
name: azure-terraform
description: Work on this repository's Terraform stacks and reusable modules for Azure, including AzureRM resources, Entra ID, RBAC, policy, remote state, and validation. Use when creating, reviewing, debugging, or explaining Terraform changes in this repository.
---

# Azure Terraform

Use this skill for changes in this repository. Prefer small, reviewable changes that match the conventions of the affected stack or module.

## Repository layout

- Top-level directories such as `AKS/`, `Linux_VM/`, `Manage_EntraID/`, `Policies/`, and `Orchestrator/` are separate Terraform projects. Run Terraform commands from the directory being changed, not from the repository root.
- `modules/` contains reusable building blocks. Check callers before changing a module's inputs, outputs, or behavior.
- `env/` contains per-environment variable files. Stacks may have their own provider constraints, backend configuration, and `run.sh`; read the target stack's files and README before assuming these are uniform.
- `.github/workflows/terraform-check.yml` defines the current CI formatting and validation checks. Keep changes compatible with it.
- Keep `.terraform.lock.hcl` changes when intentionally changing provider selections; do not edit the lock file by hand.

## Change workflow

1. Inspect the target stack's `README.md`, Terraform files, provider constraints, backend setup, and relevant module callers. Avoid reading Terraform state files or secret-bearing variable files.
2. Make the smallest change that meets the request. Follow existing resource naming, tags, variable validation, and module patterns where they are sound. Every input variable definition must include at least one meaningful `validation` block that enforces its allowed values or constraints; base these constraints on the actual stack, provider, or Azure requirements rather than arbitrary limits.
3. Format and validate the affected configuration:

   ```sh
   terraform fmt -check -recursive
   cd <affected-stack>
   terraform init -backend=false
   terraform validate
   ```

   If validation needs initialized providers, run `terraform init -backend=false` in that stack first. For module-only changes, validate affected callers as well. Do not run `terraform init` against a live backend just to validate code.
4. Review the diff for unintended changes, credentials, generated files, and state. Report commands that could not be run and why.

## Azure and Terraform safety

- Never add credentials, access tokens, private keys, subscription-specific secrets, or populated secret values to code, examples, logs, plans, or commits. Do not print or inspect secret files or `terraform.tfstate*`; use variable names or clearly fake placeholders in documentation.
- Prefer Azure CLI, managed identity, or GitHub OIDC authentication where the stack supports it. Avoid introducing client secrets or embedding credentials in provider configuration.
- Request only the least Azure RBAC/Entra permissions needed, scoped to the narrowest practical resource. Treat role assignments, Microsoft Graph permissions, policy exemptions, and identity changes as security-sensitive; explain their impact and avoid broad or privileged defaults.
- Preserve remote state configuration and locking assumptions. Never delete, overwrite, migrate, or expose state as part of routine code changes.
- `terraform plan` can reveal sensitive values. Do not run it against a real subscription or backend unless the user specifically asks and the required environment is available; never paste its raw output into a response.
- Do not run `terraform apply`, `terraform destroy`, Azure CLI write operations, or other commands that change cloud resources unless the user explicitly requests that operation. For destructive or permission-expanding changes, describe the impact and obtain confirmation before execution.
- Do not silently widen network access, disable security controls, grant administrator roles, or suppress validation to make a plan succeed. Explain trade-offs and use secure defaults.

## Review checklist

- Does every input variable have a meaningful `validation` block, and are variable types, descriptions, outputs, and module callers consistent?
- Are names, locations, tags, resource dependencies, and provider versions consistent with the affected stack?
- Are Azure permissions narrowly scoped and necessary?
- Could the change expose secrets, sensitive outputs, or state?
- Could it replace or destroy resources, change identities or access, or incur significant cost?
- Have formatting and offline validation been run, and are any remaining risks or limitations stated?
