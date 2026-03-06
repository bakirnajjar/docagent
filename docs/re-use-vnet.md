[← Back to *DEPLOYMENT* guide](DeploymentGuide.md)

# Reusing an Existing Virtual Network
To configure your environment to use an existing Virtual Network and subnets, follow these steps:
---
### 1. Go to Azure Portal
Go to https://portal.azure.com

### 2. Locate Your Virtual Network
In the search bar at the top, type "Virtual networks" and open the VNet you want to use.

### 3. Copy Resource IDs
From the VNet **Overview** page, copy the VNet resource ID.

From **Subnets**, open and copy the resource IDs for:
- AKS subnet (used by cluster nodes)
- Private Endpoints subnet (used by private endpoints)
- Jumpbox subnet (used by jumpbox VM)

If you plan to skip Bastion and Jumpbox deployment, you do not need the jumpbox subnet ID.

### 4. Set VNet and Subnet IDs in Your Environment
Run the following commands in your terminal:

```bash
azd env set AZURE_ENV_EXISTING_VNET_RESOURCE_ID '/subscriptions/<subscription-id>/resourceGroups/<resource-group>/providers/Microsoft.Network/virtualNetworks/<vnet-name>'
azd env set AZURE_ENV_EXISTING_AKS_SUBNET_RESOURCE_ID '/subscriptions/<subscription-id>/resourceGroups/<resource-group>/providers/Microsoft.Network/virtualNetworks/<vnet-name>/subnets/<aks-subnet-name>'
azd env set AZURE_ENV_EXISTING_PEPS_SUBNET_RESOURCE_ID '/subscriptions/<subscription-id>/resourceGroups/<resource-group>/providers/Microsoft.Network/virtualNetworks/<vnet-name>/subnets/<private-endpoints-subnet-name>'
azd env set AZURE_ENV_EXISTING_JUMPBOX_SUBNET_RESOURCE_ID '/subscriptions/<subscription-id>/resourceGroups/<resource-group>/providers/Microsoft.Network/virtualNetworks/<vnet-name>/subnets/<jumpbox-subnet-name>'
```

If you want to skip Bastion and Jumpbox creation, set this Bicep parameter to `false` in `infra/main.parameters.json` (and `infra/main.waf.parameters.json` when applicable):

```json
"enableBastionAndJumpbox": {
	"value": false
}
```

### 5. Validate Subnet Configuration
Before deployment, verify these requirements in the existing VNet:
- Subnet IDs are from the same VNet.
- The private endpoints subnet has private endpoint network policies disabled.
- The jumpbox subnet and bastion subnet routing/NSGs allow RDP from Bastion.
- The AKS subnet has enough free IP addresses for node scale-out.

Run the preflight script to validate IDs and required networking settings:

```powershell
.\Deployment\validate-existing-vnet.ps1
```

The script automatically reads values from your active `azd` environment when available.

### 6. Continue Deployment
Proceed with the next steps in the [deployment guide](DeploymentGuide.md).
