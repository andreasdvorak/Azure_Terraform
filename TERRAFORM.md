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

### Initialize and update providers

Initialize a stack after cloning it or changing its backend configuration:

```sh
terraform init
```

To deliberately select newer provider versions allowed by the configuration constraints and update the lockfile:

```sh
terraform init -upgrade
```

Review the lockfile changes and validate the stack after an upgrade.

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

Each stack declares allowed Terraform and provider versions in its Terraform configuration. Its `.terraform.lock.hcl` records the selected provider versions and checksums so subsequent initializations use the same versions. Keep lockfiles under version control and update them intentionally with `terraform init -upgrade`; review the resulting changes.

Terraform state maps configuration to real resources. Stacks may use Azure Storage as a remote backend. Do not delete, edit, or share state files; protect access to the backend and use the correct stack and environment before planning or applying.
