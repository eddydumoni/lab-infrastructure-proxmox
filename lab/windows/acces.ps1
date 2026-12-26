$ErrorActionPreference='Continue'
if((Get-WindowsCapability -Online -Name OpenSSH.Server*).State -ne 'Installed'){ Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0 | Out-Null }
Start-Service sshd; Set-Service sshd -StartupType Automatic
$k='C:\ProgramData\ssh\administrators_authorized_keys'
Set-Content $k '@CLE@' -Encoding ascii
icacls $k /inheritance:r /grant '*S-1-5-32-544:F' '*S-1-5-18:F' | Out-Null
$c='C:\ProgramData\ssh\sshd_config'; $t=Get-Content $c | Where-Object { $_ -notmatch '^#?PasswordAuthentication' }
Set-Content $c (@('PasswordAuthentication no')+$t) -Encoding ascii
New-ItemProperty 'HKLM:\SOFTWARE\OpenSSH' DefaultShell -Value 'C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe' -PropertyType String -Force | Out-Null
Get-NetFirewallRule -Name 'OpenSSH-Server-In-TCP' -ErrorAction SilentlyContinue | Disable-NetFirewallRule
New-NetFirewallRule -Name LAB-SSH-ADMIN01 -DisplayName 'LAB SSH depuis ADMIN01' -Direction Inbound -Protocol TCP -LocalPort 22 -RemoteAddress 192.0.2.5 -Action Allow -ErrorAction SilentlyContinue | Out-Null
Restart-Service sshd; "SSH : $((Get-Service sshd).Status)"
