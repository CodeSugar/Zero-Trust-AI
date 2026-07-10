# WSL network profiles

Three switchable network profiles for the whole WSL VM (every distro and every
Docker container inside it), enforced from Windows with the **Hyper-V
firewall** — nothing inside WSL can undo them.

| Profile | Script | Effect |
|---|---|---|
| none  | `wsl-net-none.ps1`  | Block **all** outbound traffic from WSL (no internet, no LAN) |
| local | `wsl-net-local.ps1` | Allow only loopback + link-local + private ranges (10/8, 172.16/12, 192.168/16); internet blocked |
| all   | `wsl-net-all.ps1`   | Windows default — unrestricted outbound |

## Requirements

- Windows 11 22H2 or newer, WSL 2.0.9+ (`wsl --version`)
- Elevated (Administrator) PowerShell on **Windows** — these are not run inside WSL

## Usage

From an elevated PowerShell prompt (repo lives inside WSL, so reference it via
`\\wsl.localhost`; adjust distro/path):

```powershell
Set-Location \\wsl.localhost\Ubuntu-24.04\home\cs\Zero-Trust-AI\wsl
powershell -ExecutionPolicy Bypass -File .\wsl-net-none.ps1    # air-gap WSL
powershell -ExecutionPolicy Bypass -File .\wsl-net-local.ps1   # LAN only
powershell -ExecutionPolicy Bypass -File .\wsl-net-all.ps1     # back to default
```

Profiles apply **instantly** to new connections — no WSL restart. Each script
first removes the rules the others created (name prefix `ZeroTrustAI-WSL-`),
so running one always leaves exactly that profile active.

## Notes & caveats

- Host ↔ WSL localhost forwarding is a separate mechanism and keeps working in
  every profile.
- `none`/`local` set the Hyper-V firewall **default outbound action to Block**
  for the WSL VM creator ID (`{40E0AC32-46A5-438A-A0B2-2B479E8F2E90}`); `all`
  sets it back to Allow.
- Under `none`, in-WSL DNS and `docker pull`/model downloads will fail — that
  is the point. Switch to `all` (or `local`, if you use a LAN registry/mirror)
  when you need `scripts/downloadModel.sh` or image builds, then switch back.
- Already-established connections may survive a profile switch; restart the
  affected containers if you need a hard cut.
- Inspect current state: `Get-NetFirewallHyperVVMSetting` and
  `Get-NetFirewallHyperVRule | Where-Object Name -like 'ZeroTrustAI-WSL-*'`.
