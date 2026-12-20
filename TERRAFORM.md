# Terraform

Terraform describes infrastructure as code. It compares the configuration with its state and the resources in Azure, then proposes changes in a plan before applying them.

## Common workflow

Run Terraform commands from the directory of the stack you want to use.

```sh
cd <stack>
terraform init
terraform fmt -check -recursive
terraform validate
terraform plan -var-file="./env/dev.tfvars" -var-file=../secrets.tfvars
terraform apply -var-file="./env/dev.tfvars" -var-file=../secrets.tfvars
```

- `init` downloads the required providers and configures the stack's backend.
- `fmt` checks Terraform formatting. To format files, run `terraform fmt -recursive`.
- `validate` checks the configuration after initialization.
- `plan` previews proposed changes; review it before applying.
- `apply` changes Azure resources.
- `destroy` deletes resources managed by the selected state. Use it only when that is intended.

## Validation and linting

For a formatting check only, run this single command from the repository root:

```sh
terraform fmt -check -recursive
```

It reports formatting problems without changing files. To format the files instead, run `terraform fmt -recursive` and review the diff.

For a full configuration validation, initialize and validate each stack. These commands do not connect to the Azure backend or change Azure resources; `init` may download providers and therefore needs internet access.

```sh
failed=0
for stack in AKS Backend_preparation Linux_VM Manage_EntraID Orchestrator Policies; do
  echo "Validating $stack"
  if terraform -chdir="$stack" init -backend=false -lockfile=readonly; then
    if ! terraform -chdir="$stack" validate; then
      failed=1
    fi
  else
    failed=1
  fi
done

if [ "$failed" -eq 0 ]; then
  echo "All checks passed."
else
  echo "Some checks failed; review the output above."
fi
test "$failed" -eq 0
```

- `terraform init -backend=false -lockfile=readonly` initializes provider plugins for validation without configuring the remote backend or modifying the lockfile.
- `terraform validate` checks the configuration and provider schemas. Local modules are validated through their calling stacks, such as `Orchestrator`.
- `python3 scripts/check_environment.py` runs the repository preflight, including formatting and stack validation, and reports available tool/provider updates.

The GitHub Actions workflow currently runs formatting and validation. This repository does not currently configure a separate linter such as TFLint. `terraform plan` is a further environment-dependent check that can access Azure and the configured state backend; review its output before applying.

### Update providers

First check for available updates from the repository root:

```sh
python3 scripts/check_environment.py
```

The script reports available releases. Review the target provider's release notes and compatibility before changing a version. Provider versions are pinned exactly in each stack's `provider.tf`; change the relevant `required_providers` version there to the intended release.

```sh
cd AKS
# Edit the intended version in provider.tf first.
terraform version
terraform init -upgrade -backend=false
```

`terraform init -upgrade` updates provider selections; it does not install or
upgrade the Terraform CLI. The CLI must satisfy the stack's `required_version`
constraint before `init` can run. For example, the `Azure_DevOps` stack pins
Terraform to exactly `1.17.3`, so install or select that CLI version first if
`terraform version` reports a different version.

`-backend=false` avoids connecting to or changing a remote state backend. Terraform updates `.terraform.lock.hcl` automatically with the selected provider versions and checksums; do not edit the lockfile by hand. Review the changes, then format and validate:

```sh
cd ..
terraform fmt -check -recursive
terraform -chdir=AKS validate
```

Repeat the version edit and initialization for each stack that uses that provider. Before running a plan, initialize the stack's normal backend using its README or `run.sh`.

For a major upgrade, change the exact version in `required_providers` deliberately, read the provider's migration guide, then validate and review a plan before applying. In particular, AzureRM 5 no longer automatically registers Azure Resource Providers by default (unlike the previous `legacy` behavior). Ensure the namespaces required by the stack are registered in the subscription before applying, for example by checking `az provider list --query "[?registrationState=='Registered'].namespace" --output table` with a suitably privileged account. See the [AzureRM 5.0 upgrade guide](https://registry.terraform.io/providers/hashicorp/azurerm/5.16.0/docs/guides/5.0-upgrade-guide).

### Update Terraform CLI

Provider updates do not update the Terraform CLI. Check the active version with
`terraform version`; if it does not satisfy the stack's `required_version`,
install or select a compatible version using the instructions in
[INSTALL.md](./INSTALL.md). For an exact constraint such as
`required_version = "= 1.17.3"`, the CLI must be precisely that version.
Update `terraform_version` in
[`.github/workflows/terraform-check.yml`](./.github/workflows/terraform-check.yml)
so CI uses the intended version as well. Change a stack's `required_version`
only when deliberately changing its supported Terraform CLI version.

### Plan, apply, and destroy

Use the correct environment variable file for the stack:

```sh
terraform plan -var-file="./env/dev.tfvars" -var-file=../secrets.tfvars
terraform apply -var-file="./env/dev.tfvars" -var-file=../secrets.tfvars
terraform destroy -var-file="./env/dev.tfvars" -var-file=../secrets.tfvars
```

Review the plan before applying. `apply` and `destroy` change Azure resources; `destroy` removes resources managed by the selected state.

### Workspaces

Some stacks use Terraform workspaces to keep separate state per environment. Check the stack README first: other stacks select environments through `env/*.tfvars` or `run.sh`, and workspaces are not interchangeable with those mechanisms.

```sh
terraform workspace list
terraform workspace new dev
terraform workspace select dev
terraform workspace show
```

Select the intended workspace before running `plan`, `apply`, or `destroy`.

### Terraform console

The console evaluates expressions against the initialized configuration and current state:

```sh
terraform console -var-file="./env/dev.tfvars" -var-file=../secrets.tfvars
```

At the `>` prompt, enter an expression relevant to the stack, such as `var.location`, then type `exit` to leave the console.

### Debug logging

Terraform debug logs can contain sensitive configuration or values. Enable them only when needed and protect the resulting file:

```sh
export TF_LOG=DEBUG
export TF_LOG_PATH=terraform.log
terraform plan -var-file="./env/dev.tfvars" -var-file=../secrets.tfvars
unset TF_LOG TF_LOG_PATH
```

In PowerShell, use `$env:TF_LOG = "DEBUG"` and `$env:TF_LOG_PATH = "terraform.log"`; remove them afterward with `Remove-Item Env:TF_LOG, Env:TF_LOG_PATH`.

For stacks that provide a `run.sh`, use its environment/action interface instead. For example:

```sh
cd Policies
./run.sh prod plan
```

The available environments and actions depend on the stack. Read its README and inspect the plan before applying.

## Variables and environments

Stacks commonly keep non-secret environment-specific values in `env/<environment>.tfvars`. A root-level `secrets.tfvars` may be passed separately for credentials. Do not commit populated `.tfvars` files; see [INSTALL.md](./INSTALL.md).

## Providers, lockfiles, and state

Each stack pins its provider versions exactly in `required_providers` in `provider.tf`. Terraform also maintains that stack's `.terraform.lock.hcl`, which records the selected versions and package checksums. Keep lockfiles under version control, but do not edit them manually; change the exact version in `provider.tf` and let `terraform init -upgrade` update the generated lockfile.

Terraform state maps configuration to real resources. Stacks may use Azure Storage as a remote backend. Do not delete, edit, or share state files; protect access to the backend and use the correct stack and environment before planning or applying.
