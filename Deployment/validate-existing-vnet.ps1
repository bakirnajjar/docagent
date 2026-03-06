param(
  [Parameter(Mandatory = $false)]
  [string]$VirtualNetworkResourceId = $env:AZURE_ENV_EXISTING_VNET_RESOURCE_ID,

  [Parameter(Mandatory = $false)]
  [string]$AksSubnetResourceId = $env:AZURE_ENV_EXISTING_AKS_SUBNET_RESOURCE_ID,

  [Parameter(Mandatory = $false)]
  [string]$PrivateEndpointsSubnetResourceId = $env:AZURE_ENV_EXISTING_PEPS_SUBNET_RESOURCE_ID,

  [Parameter(Mandatory = $false)]
  [string]$JumpboxSubnetResourceId = $env:AZURE_ENV_EXISTING_JUMPBOX_SUBNET_RESOURCE_ID,

  [Parameter(Mandatory = $false)]
  [bool]$EnableBastionAndJumpbox = $true
)

$ErrorActionPreference = 'Stop'

function Fail {
  param([string]$Message)
  Write-Host "[ERROR] $Message" -ForegroundColor Red
  exit 1
}

function Warn {
  param([string]$Message)
  Write-Host "[WARN ] $Message" -ForegroundColor Yellow
}

function Info {
  param([string]$Message)
  Write-Host "[INFO ] $Message" -ForegroundColor Cyan
}

function Normalize-Id {
  param([string]$ResourceId)
  if ([string]::IsNullOrWhiteSpace($ResourceId)) {
    return ''
  }

  $value = $ResourceId.Trim()
  if ($value.EndsWith('/')) {
    $value = $value.TrimEnd('/')
  }

  return $value
}

function Get-ParentVnetId {
  param([string]$SubnetResourceId)

  $normalized = Normalize-Id -ResourceId $SubnetResourceId
  if ($normalized -notmatch '(?i)^(.+)/subnets/[^/]+$') {
    return $null
  }

  return $Matches[1]
}

function Get-AzdEnvMap {
  if (-not (Get-Command azd -ErrorAction SilentlyContinue)) {
    return @{}
  }

  $values = azd env get-values 2>$null
  if ($LASTEXITCODE -ne 0 -or -not $values) {
    return @{}
  }

  $map = @{}
  foreach ($line in $values) {
    if ($line -match '^([A-Za-z_][A-Za-z0-9_]*)=(.*)$') {
      $key = $Matches[1]
      $val = $Matches[2]

      # Remove optional surrounding quotes returned by azd env get-values.
      if ($val.Length -ge 2 -and $val.StartsWith('"') -and $val.EndsWith('"')) {
        $val = $val.Substring(1, $val.Length - 2)
      }

      $map[$key] = $val
    }
  }

  return $map
}

function Ensure-AzCliAvailable {
  if (-not (Get-Command az -ErrorAction SilentlyContinue)) {
    Fail "Azure CLI 'az' was not found. Install Azure CLI and run again."
  }

  $null = az account show --only-show-errors 2>$null
  if ($LASTEXITCODE -ne 0) {
    Fail "No active Azure login found. Run 'az login' first."
  }
}

function Ensure-ResourceExists {
  param(
    [string]$ResourceId,
    [string]$Label
  )

  $normalized = Normalize-Id -ResourceId $ResourceId
  $null = az resource show --ids $normalized --only-show-errors 1>$null 2>$null
  if ($LASTEXITCODE -ne 0) {
    Fail "$Label does not exist or is not accessible: $normalized"
  }
}

$VirtualNetworkResourceId = Normalize-Id -ResourceId $VirtualNetworkResourceId
$AksSubnetResourceId = Normalize-Id -ResourceId $AksSubnetResourceId
$PrivateEndpointsSubnetResourceId = Normalize-Id -ResourceId $PrivateEndpointsSubnetResourceId
$JumpboxSubnetResourceId = Normalize-Id -ResourceId $JumpboxSubnetResourceId

$azdEnv = Get-AzdEnvMap
if ([string]::IsNullOrWhiteSpace($VirtualNetworkResourceId) -and $azdEnv.ContainsKey('AZURE_ENV_EXISTING_VNET_RESOURCE_ID')) {
  $VirtualNetworkResourceId = Normalize-Id -ResourceId $azdEnv['AZURE_ENV_EXISTING_VNET_RESOURCE_ID']
}
if ([string]::IsNullOrWhiteSpace($AksSubnetResourceId) -and $azdEnv.ContainsKey('AZURE_ENV_EXISTING_AKS_SUBNET_RESOURCE_ID')) {
  $AksSubnetResourceId = Normalize-Id -ResourceId $azdEnv['AZURE_ENV_EXISTING_AKS_SUBNET_RESOURCE_ID']
}
if ([string]::IsNullOrWhiteSpace($PrivateEndpointsSubnetResourceId) -and $azdEnv.ContainsKey('AZURE_ENV_EXISTING_PEPS_SUBNET_RESOURCE_ID')) {
  $PrivateEndpointsSubnetResourceId = Normalize-Id -ResourceId $azdEnv['AZURE_ENV_EXISTING_PEPS_SUBNET_RESOURCE_ID']
}
if ([string]::IsNullOrWhiteSpace($JumpboxSubnetResourceId) -and $azdEnv.ContainsKey('AZURE_ENV_EXISTING_JUMPBOX_SUBNET_RESOURCE_ID')) {
  $JumpboxSubnetResourceId = Normalize-Id -ResourceId $azdEnv['AZURE_ENV_EXISTING_JUMPBOX_SUBNET_RESOURCE_ID']
}

if ([string]::IsNullOrWhiteSpace($VirtualNetworkResourceId)) {
  Fail "VirtualNetworkResourceId is required. Set AZURE_ENV_EXISTING_VNET_RESOURCE_ID or pass -VirtualNetworkResourceId."
}
if ([string]::IsNullOrWhiteSpace($AksSubnetResourceId)) {
  Fail "AksSubnetResourceId is required. Set AZURE_ENV_EXISTING_AKS_SUBNET_RESOURCE_ID or pass -AksSubnetResourceId."
}
if ([string]::IsNullOrWhiteSpace($PrivateEndpointsSubnetResourceId)) {
  Fail "PrivateEndpointsSubnetResourceId is required. Set AZURE_ENV_EXISTING_PEPS_SUBNET_RESOURCE_ID or pass -PrivateEndpointsSubnetResourceId."
}
if ($EnableBastionAndJumpbox -and [string]::IsNullOrWhiteSpace($JumpboxSubnetResourceId)) {
  Fail "JumpboxSubnetResourceId is required when EnableBastionAndJumpbox is true. Set AZURE_ENV_EXISTING_JUMPBOX_SUBNET_RESOURCE_ID or pass -JumpboxSubnetResourceId."
}

if ($VirtualNetworkResourceId -notmatch '(?i)^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft\.Network/virtualNetworks/[^/]+$') {
  Fail "VirtualNetworkResourceId is not a valid VNet resource ID: $VirtualNetworkResourceId"
}

$aksParent = Get-ParentVnetId -SubnetResourceId $AksSubnetResourceId
if (-not $aksParent) {
  Fail "AksSubnetResourceId is not a valid subnet resource ID: $AksSubnetResourceId"
}
$pepsParent = Get-ParentVnetId -SubnetResourceId $PrivateEndpointsSubnetResourceId
if (-not $pepsParent) {
  Fail "PrivateEndpointsSubnetResourceId is not a valid subnet resource ID: $PrivateEndpointsSubnetResourceId"
}

if ($EnableBastionAndJumpbox) {
  $jumpParent = Get-ParentVnetId -SubnetResourceId $JumpboxSubnetResourceId
  if (-not $jumpParent) {
    Fail "JumpboxSubnetResourceId is not a valid subnet resource ID: $JumpboxSubnetResourceId"
  }
}

if ($aksParent.ToLowerInvariant() -ne $VirtualNetworkResourceId.ToLowerInvariant()) {
  Fail "AKS subnet is not in the specified VNet."
}
if ($pepsParent.ToLowerInvariant() -ne $VirtualNetworkResourceId.ToLowerInvariant()) {
  Fail "Private endpoints subnet is not in the specified VNet."
}
if ($EnableBastionAndJumpbox) {
  $jumpParent = Get-ParentVnetId -SubnetResourceId $JumpboxSubnetResourceId
  if ($jumpParent.ToLowerInvariant() -ne $VirtualNetworkResourceId.ToLowerInvariant()) {
    Fail "Jumpbox subnet is not in the specified VNet."
  }
}

Ensure-AzCliAvailable
Ensure-ResourceExists -ResourceId $VirtualNetworkResourceId -Label 'Virtual network'
Ensure-ResourceExists -ResourceId $AksSubnetResourceId -Label 'AKS subnet'
Ensure-ResourceExists -ResourceId $PrivateEndpointsSubnetResourceId -Label 'Private endpoints subnet'
if ($EnableBastionAndJumpbox) {
  Ensure-ResourceExists -ResourceId $JumpboxSubnetResourceId -Label 'Jumpbox subnet'
}

$pepsPolicy = az network vnet subnet show --ids $PrivateEndpointsSubnetResourceId --query privateEndpointNetworkPolicies -o tsv --only-show-errors
if ($LASTEXITCODE -ne 0) {
  Fail "Unable to read private endpoint network policy on private endpoints subnet."
}
if ($pepsPolicy -ne 'Disabled') {
  Fail "Private endpoints subnet must have privateEndpointNetworkPolicies set to 'Disabled'. Current value: '$pepsPolicy'."
}

$aksSubnetPrefix = az network vnet subnet show --ids $AksSubnetResourceId --query addressPrefix -o tsv --only-show-errors
if ([string]::IsNullOrWhiteSpace($aksSubnetPrefix)) {
  $aksSubnetPrefix = az network vnet subnet show --ids $AksSubnetResourceId --query "addressPrefixes[0]" -o tsv --only-show-errors
}
if (-not [string]::IsNullOrWhiteSpace($aksSubnetPrefix)) {
  Info "AKS subnet prefix detected: $aksSubnetPrefix"
  Warn "Ensure this subnet has enough available IP addresses for current and future AKS node scaling."
}

Info 'Existing VNet preflight checks passed.'
exit 0
