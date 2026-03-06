## [Optional]: Customizing resource names 

By default this template will use the environment name as the prefix to prevent naming collisions within Azure. The parameters below show the default values. You only need to run the statements below if you need to change the values. 

> To override any of the parameters, run `azd env set <PARAMETER_NAME> <VALUE>` before running `azd up`. On the first azd command, it will prompt you for the environment name. Be sure to choose 3-20 characters alphanumeric unique name. 

## Parameters

| Name                            | Type   | Default Value     | Purpose                                                                                             |
| ------------------------------- | ------ | ----------------- | --------------------------------------------------------------------------------------------------- |
| `AZURE_ENV_NAME`                | string | `dkm`           | Used as a prefix for all resource names to ensure uniqueness across environments.                   |
| `AZURE_ENV_ENTERPRISE_NAME_BASE` | string | `ATR-AEN-CA-PRD-01` | Enterprise naming base used for service names. Example output: `AKS-ATR-AEN-CA-PRD-01`, `cosmos-atr-aen-ca-prd-01`, `srch-atr-aen-ca-prd-01`. |
| `AZURE_LOCATION`                | string | `<User selects during deployment>`   | Location of the Azure resources. Controls where the infrastructure will be deployed.                |
| `AZURE_ENV_OPENAI_LOCATION`     | string | `<User selects during deployment>`   | Location for Azure OpenAI resources. Can be different from AZURE_LOCATION for optimized AI service placement. |
| `AZURE_ENV_MODEL_DEPLOYMENT_TYPE` | string | `GlobalStandard` | Defines the deployment type for the AI model (e.g., Standard, GlobalStandard).                     |
| `AZURE_ENV_MODEL_NAME`          | string | `gpt-4.1`          | Specifies the name of the GPT model to be deployed.                                                |
| `AZURE_ENV_MODEL_CAPACITY`       | int | `100`      | Sets the GPT model capacity.                                                |
| `AZURE_ENV_MODEL_VERSION`       | string | `2024-08-06`      | Version of the GPT model to be used for deployment.                                                |
| `AZURE_ENV_EMBEDDING_MODEL_NAME`          | string | text-embedding-3-large          | Sets the name of the embedding model to use.                                                |                        
| `AZURE_ENV_EMBEDDING_MODEL_VERSION`            | string | `200`          | *(empty)*                                                   |
| `AZURE_ENV_EMBEDDING_MODEL_CAPACITY`            | string | Configure capacity for embedding models (in thousands).         | Set the capacity for embedding models (in thousands).                                                   |
| `AZURE_ENV_LOG_ANALYTICS_WORKSPACE_ID` | string  | Guide to get your [Existing Workspace ID](/docs/re-use-log-analytics.md) | Set this if you want to reuse an existing Log Analytics Workspace instead of creating a new one.     |
| `AZURE_ENV_EXISTING_VNET_RESOURCE_ID` | string | *(empty)* | Existing Virtual Network resource ID to reuse for private networking. If empty, a new VNet is created. |
| `AZURE_ENV_EXISTING_AKS_SUBNET_RESOURCE_ID` | string | *(empty)* | Existing subnet resource ID used by AKS node pool when reusing an existing VNet. |
| `AZURE_ENV_EXISTING_PEPS_SUBNET_RESOURCE_ID` | string | *(empty)* | Existing subnet resource ID used for all private endpoints when reusing an existing VNet. |
| `AZURE_ENV_EXISTING_JUMPBOX_SUBNET_RESOURCE_ID` | string | *(empty)* | Existing subnet resource ID used by the jumpbox VM NIC when reusing an existing VNet. |
| `enableBastionAndJumpbox` | bool | `true` | Optional Bicep parameter in `infra/main.parameters.json` and `infra/main.waf.parameters.json`. Set to `false` to skip Bastion and Jumpbox resources. |
| `AZURE_ENV_VM_ADMIN_USERNAME`  | string | `take(newGuid(), 20)`               | The administrator username for the virtual machine.         |
| `AZURE_ENV_VM_ADMIN_PASSWORD`  | string | `newGuid()`               | The administrator password for the virtual machine.         |
| `AZURE_ENV_ENABLE_TELEMETRY`    | bool   | `true`            | Enables telemetry for monitoring and diagnostics.                                                  |
---

## How to Set a Parameter

To customize any of the above values, run the following command **before** `azd up`:

```bash
azd env set <PARAMETER_NAME> <VALUE>
```

Set the Log Analytics Workspace Id if you need to reuse the existing workspace which is already existing
```shell
azd env set AZURE_ENV_LOG_ANALYTICS_WORKSPACE_ID '/subscriptions/<subscription-id>/resourceGroups/<resource-group>/providers/Microsoft.OperationalInsights/workspaces/<workspace-name>'
```

Set the Virtual Network and subnet IDs if you want to reuse an existing VNet
```shell
azd env set AZURE_ENV_EXISTING_VNET_RESOURCE_ID '/subscriptions/<subscription-id>/resourceGroups/<resource-group>/providers/Microsoft.Network/virtualNetworks/<vnet-name>'
azd env set AZURE_ENV_EXISTING_AKS_SUBNET_RESOURCE_ID '/subscriptions/<subscription-id>/resourceGroups/<resource-group>/providers/Microsoft.Network/virtualNetworks/<vnet-name>/subnets/<aks-subnet-name>'
azd env set AZURE_ENV_EXISTING_PEPS_SUBNET_RESOURCE_ID '/subscriptions/<subscription-id>/resourceGroups/<resource-group>/providers/Microsoft.Network/virtualNetworks/<vnet-name>/subnets/<private-endpoints-subnet-name>'
azd env set AZURE_ENV_EXISTING_JUMPBOX_SUBNET_RESOURCE_ID '/subscriptions/<subscription-id>/resourceGroups/<resource-group>/providers/Microsoft.Network/virtualNetworks/<vnet-name>/subnets/<jumpbox-subnet-name>'
```

Run preflight validation for existing VNet/subnet IDs before deployment
```powershell
.\Deployment\validate-existing-vnet.ps1
```

To skip Bastion and Jumpbox creation, set this parameter to false in `infra/main.parameters.json` (and `infra/main.waf.parameters.json` if you use WAF settings):
```json
"enableBastionAndJumpbox": {
	"value": false
}
```

**Example:**

```bash
azd env set AZURE_LOCATION westus2
```

```bash
azd env set AZURE_ENV_ENTERPRISE_NAME_BASE ATR-AEN-CA-PRD-01
```
