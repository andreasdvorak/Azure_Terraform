[![Azure](https://img.shields.io/badge/Azure-0078D4?logo=microsoftazure&logoColor=white)](https://azure.microsoft.com/)
[![Terraform](https://img.shields.io/badge/Terraform-844FBA?logo=terraform&logoColor=white)](https://developer.hashicorp.com/terraform)

# Azure Terraform

This repository contains independent Terraform stacks for managing Azure resources, reusable Terraform modules, and helper scripts. Each stack is initialized and run from its own directory.

## Terraform stacks

| Stack | Purpose |
| --- | --- |
| [AKS](./AKS/README.md) | Deploy and administer an Azure Kubernetes Service cluster. |
| [Azure_DevOps](./Azure_DevOps/README.md) | Create a project in an existing Azure DevOps organization. |
| [Linux_VM](./Linux_VM/README.md) | Deploy Linux virtual machines and their supporting network resources. |
| [Manage_EntraID](./Manage_EntraID/README.md) | Manage Microsoft Entra ID groups and related access configuration. |
| [Policies](./Policies/README.md) | Define and assign Azure policies, including allowed locations and VM sizes. |
| [Orchestrator](./Orchestrator/README.md) | Compose reusable modules into an environment using shared remote state. |
| [Backend_preparation](./Backend_preparation/README.md) | Create Azure Storage resources for Terraform remote state. |
| [Reconstruction_state_file](./Reconstruction_state_file/README.md) | Guidance and helper script for importing resources when reconstructing Terraform state. |

## Shared modules

The [`modules/`](./modules/) directory contains reusable modules for Key Vault, Linux VMs, Log Analytics, monitoring, and networking.

## Getting started

- [Install and prepare the local environment](./INSTALL.md)
- [Terraform concepts and common commands](./TERRAFORM.md)
- Run the repository preflight checks with `python3 scripts/check_environment.py`.

The GitHub Actions workflow in [`.github/workflows/terraform-check.yml`](./.github/workflows/terraform-check.yml) checks formatting and validates Terraform configurations.
