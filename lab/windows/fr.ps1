$ErrorActionPreference='Continue'; [Net.ServicePointManager]::SecurityProtocol='Tls12'
Start-Transcript C:\fr.log -Append
Get-NetAdapter -Physical | Set-DnsClientServerAddress -ServerAddresses 192.0.2.5
Set-TimeZone -Id 'Romance Standard Time'
Resolve-DnsName debian.org -Type A | Select-Object -First 1 | Out-Host
Get-ComputerInfo OsName,OsVersion,OsLanguage | Out-Host
if (Get-Command Install-Language -ErrorAction SilentlyContinue) { 'Install-Language disponible'; Install-Language fr-FR -Verbose } else { 'Install-Language ABSENT' }
Get-WindowsCapability -Online -Name 'Language*fr-FR*' | Format-Table Name,State -AutoSize | Out-Host
Stop-Transcript
