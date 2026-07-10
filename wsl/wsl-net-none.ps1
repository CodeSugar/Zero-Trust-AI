# wsl-net-none.ps1 — Profile: NO network access for WSL.
# Blocks ALL outbound traffic from every WSL distro/container via the Windows
# Hyper-V firewall (internet AND LAN). Host<->WSL localhost forwarding keeps
# working. Applies instantly; no WSL restart needed.
# Run as Administrator. Undo with wsl-net-all.ps1.
#Requires -RunAsAdministrator

$WslVmCreatorId = '{40E0AC32-46A5-438A-A0B2-2B479E8F2E90}'
$RulePrefix     = 'ZeroTrustAI-WSL-'

# Drop any rules from the other profiles so profiles switch cleanly.
Get-NetFirewallHyperVRule -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -like "$RulePrefix*" } |
    Remove-NetFirewallHyperVRule

# Default-deny everything leaving WSL.
Set-NetFirewallHyperVVMSetting -Name $WslVmCreatorId -DefaultOutboundAction Block

#Write-Host "WSL network profile: NONE — all outbound traffic from WSL is blocked" -ForegroundColor Yellow
