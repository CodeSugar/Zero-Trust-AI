# wsl-net-all.ps1 — Profile: FULL network access for WSL (Windows default).
# Removes the rules added by wsl-net-none.ps1 / wsl-net-local.ps1 and restores
# the default allow-all outbound policy. Applies instantly.
# Run as Administrator.
#Requires -RunAsAdministrator

$WslVmCreatorId = '{40E0AC32-46A5-438A-A0B2-2B479E8F2E90}'
$RulePrefix     = 'ZeroTrustAI-WSL-'

Get-NetFirewallHyperVRule -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -like "$RulePrefix*" } |
    Remove-NetFirewallHyperVRule

Set-NetFirewallHyperVVMSetting -Name $WslVmCreatorId -DefaultOutboundAction Allow

#Write-Host "WSL network profile: ALL — outbound traffic from WSL is unrestricted (default)." -ForegroundColor Green
