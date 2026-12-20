# Environment setup

These steps prepare a local machine to work with the Terraform stacks in this repository.

## Install prerequisites

- Install [Terraform CLI](https://developer.hashicorp.com/terraform/install).
- Install [Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli).
- Install Python 3 to run the repository preflight script.
- Install Git to work with the repository and verify ignored files.

For AKS administration, `kubectl` is also useful. Linux VM access may require an SSH client.

## Sign in to Azure

Sign in with the Azure CLI:

```sh
az login
az account list --output table
az account set --subscription "<SUBSCRIPTION_ID>"
az account show --output table
az account list-locations --output table
```

The Terraform provider authentication method and required permissions depend on the stack. Some stacks use a service principal and require Azure RBAC or Microsoft Entra permissions; Microsoft Graph application permissions may also require administrator consent. Use the least privileges needed for the target stack and environment, and see that stack's README before assigning roles.

## Configure local variables and credentials

Create the environment-specific `env/<environment>.tfvars` files required by the stack. If the stack expects `secrets.tfvars`, create it in the repository root with the required credentials, for example:

```hcl
client_id       = "<CLIENT_ID>"
client_secret   = "<CLIENT_SECRET>"
tenant_id       = "<TENANT_ID>"
subscription_id = "<SUBSCRIPTION_ID>"
```

Use real values only in your local, ignored files or an approved secret store. Never commit credentials or populated `.tfvars` files. The repository `.gitignore` excludes these files.

The `Azure_DevOps` stack is an exception: its provider reads the PAT from the
`AZDO_PERSONAL_ACCESS_TOKEN` environment variable, not from `secrets.tfvars`.
Set it in the same shell used to run Terraform:

```sh
read -rsp "Azure DevOps PAT: " AZDO_PERSONAL_ACCESS_TOKEN
printf '\n'
export AZDO_PERSONAL_ACCESS_TOKEN
```

Do not put the PAT in any `.tfvars` file.

Stacks using an Azure Storage backend also require the configured storage account, container, and permissions to access them. See [Backend_preparation](./Backend_preparation/README.md). The preflight script validates configurations without connecting to a live backend.

## Run the environment checks

From the repository root, run:

```sh
python3 scripts/check_environment.py
```

The script checks for Terraform, Azure CLI, a CLI login context, and the root `secrets.tfvars` file; verifies that the secrets file is ignored and not tracked by Git; reports available Terraform, Azure CLI, and provider updates; and checks formatting and configuration validation for the stacks.

Update checks require internet access. Terraform validation initializes with `-backend=false -lockfile=readonly`, so it does not connect to a remote state backend or change Azure resources. The script does not check whether Azure permissions are sufficient, whether the backend is reachable, or whether every required variable file is complete. Resolve any reported failures before running a plan.
