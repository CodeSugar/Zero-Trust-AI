# wsl-net-local.ps1 — Profile: LOCAL network only for WSL.
# Blocks outbound internet from every WSL distro/container but allows loopback,
# link-local and private (RFC1918) ranges — i.e. your LAN and the WSL NAT
# gateway (so DNS via the host resolver still works, public IPs don't).
# Applies instantly; no WSL restart needed.
# Run as Administrator. Undo with wsl-net-all.ps1.
#Requires -RunAsAdministrator

$WslVmCreatorId = '{40E0AC32-46A5-438A-A0B2-2B479E8F2E90}'
$RulePrefix     = 'ZeroTrustAI-WSL-'

# Drop any rules from the other profiles so profiles switch cleanly.
Get-NetFirewallHyperVRule -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -like "$RulePrefix*" } |
    Remove-NetFirewallHyperVRule

# Default-deny, then punch holes for local ranges only.
Set-NetFirewallHyperVVMSetting -Name $WslVmCreatorId -DefaultOutboundAction Block

New-NetFirewallHyperVRule `
    -Name "${RulePrefix}Allow-Local" `
    -DisplayName 'Zero-Trust-AI: WSL outbound to local/private ranges only' `
    -Direction Outbound `
    -VMCreatorId $WslVmCreatorId `
    -Action Allow `
    -RemoteAddresses 127.0.0.0/8, 10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16, 169.254.0.0/16 |
    Out-Null

#Write-Host "WSL network profile: LOCAL-ONLY — private/LAN ranges allowed, internet blocked." -ForegroundColor Yellow
