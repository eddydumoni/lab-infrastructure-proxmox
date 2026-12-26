Start-Transcript C:\Lab\ad2.log -Append; $ErrorActionPreference='Continue'
for($i=0;$i -lt 60;$i++){ try { Get-ADDomain | Out-Null; break } catch { Start-Sleep 10 } }
$dn='DC=ad,DC=lab,DC=example'
function OU($n,$p){ if(-not (Get-ADOrganizationalUnit -Filter "Name -eq '$n'" -SearchBase $p -SearchScope OneLevel -ErrorAction SilentlyContinue)){ New-ADOrganizationalUnit -Name $n -Path $p } }
OU 'LAB' $dn; $r="OU=LAB,$dn"; 'Utilisateurs','Administrateurs','Groupes','Serveurs','Postes','Comptes de service' | ForEach-Object { OU $_ $r }
foreach($g in @{N='GG_Admins_Reseau';D='Administration reseau (RADIUS, TACACS+)'},@{N='GG_Admins_Systemes';D='Administration des serveurs'},@{N='GG_Supervision';D='Lecture des outils de supervision'},@{N='GG_DevOps';D='GitLab, Jenkins, AWX'}){ if(-not (Get-ADGroup -Filter "Name -eq '$($g.N)'")){ New-ADGroup -Name $g.N -GroupScope Global -GroupCategory Security -Path "OU=Groupes,$r" -Description $g.D } }
Set-ADDefaultDomainPasswordPolicy -Identity ad.lab.example -MinPasswordLength 12 -ComplexityEnabled $true -PasswordHistoryCount 12 -MaxPasswordAge 180.00:00:00 -LockoutThreshold 6 -LockoutDuration 00:15:00 -LockoutObservationWindow 00:15:00
Enable-ADOptionalFeature 'Recycle Bin Feature' -Scope ForestOrConfigurationSet -Target ad.lab.example -Confirm:$false
if(-not (Get-GPO -Name 'LAB - Securite de base' -ErrorAction SilentlyContinue)){ New-GPO 'LAB - Securite de base' | New-GPLink -Target $dn }
$G='LAB - Securite de base'; function K($k,$v,$x){ Set-GPRegistryValue -Name $G -Key $k -ValueName $v -Type DWord -Value $x | Out-Null }
K 'HKLM\Software\Policies\Microsoft\Windows NT\DNSClient' EnableMulticast 0
K 'HKLM\System\CurrentControlSet\Services\LanmanServer\Parameters' SMB1 0
K 'HKLM\System\CurrentControlSet\Control\Lsa' LmCompatibilityLevel 5
K 'HKLM\System\CurrentControlSet\Control\Lsa' RestrictAnonymous 1
K 'HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\System' InactivityTimeoutSecs 900
K 'HKLM\Software\Policies\Microsoft\Windows\PowerShell\ScriptBlockLogging' EnableScriptBlockLogging 1
K 'HKLM\Software\Policies\Microsoft\Windows\EventLog\Security' MaxSize 196608
foreach($s in '{0CCE922B-69AE-11D9-BED3-505054503030}','{0CCE9215-69AE-11D9-BED3-505054503030}','{0CCE9217-69AE-11D9-BED3-505054503030}','{0CCE9235-69AE-11D9-BED3-505054503030}','{0CCE9237-69AE-11D9-BED3-505054503030}','{0CCE922F-69AE-11D9-BED3-505054503030}'){ auditpol /set /subcategory:$s /success:enable /failure:enable | Out-Null }
Set-DnsServerForwarder -IPAddress 192.0.2.5
if(-not (Get-DnsServerZone | Where-Object ZoneName -eq 'lab.example')){ Add-DnsServerConditionalForwarderZone -Name lab.example -MasterServers 192.0.2.5 -ReplicationScope Forest }
Set-DnsClientServerAddress -InterfaceAlias (Get-NetAdapter -Physical | Select-Object -First 1 -Expand Name) -ServerAddresses 127.0.0.1,192.0.2.5
w32tm /config /manualpeerlist:'0.fr.pool.ntp.org 1.fr.pool.ntp.org' /syncfromflags:manual /reliable:yes /update; Restart-Service w32time
Set-ItemProperty 'HKLM:\System\CurrentControlSet\Control\Terminal Server' fDenyTSConnections 0; Set-ItemProperty 'HKLM:\System\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp' UserAuthentication 1
New-NetFirewallRule -Name LAB-RDP-Bastion -DisplayName 'LAB RDP depuis le bastion' -Direction Inbound -Protocol TCP -LocalPort 3389 -RemoteAddress 192.0.2.15 -Action Allow -ErrorAction SilentlyContinue | Out-Null
New-NetFirewallRule -Name LAB-Metriques -DisplayName 'LAB Prometheus' -Direction Inbound -Protocol TCP -LocalPort 9182 -RemoteAddress 192.0.2.20 -Action Allow -ErrorAction SilentlyContinue | Out-Null
if(-not (Get-Service WazuhSvc -ErrorAction SilentlyContinue)){ Invoke-WebRequest 'https://packages.wazuh.com/4.x/windows/wazuh-agent-4.14.12-1.msi' -OutFile C:\Lab\wazuh.msi -UseBasicParsing; Start-Process msiexec -ArgumentList '/i C:\Lab\wazuh.msi /q WAZUH_MANAGER=192.0.2.21 WAZUH_AGENT_NAME=srv-ad01' -Wait; Start-Service WazuhSvc }
if(-not (Get-Service windows_exporter -ErrorAction SilentlyContinue)){ $u=((Invoke-RestMethod https://api.github.com/repos/prometheus-community/windows_exporter/releases/latest).assets | Where-Object name -match 'amd64.msi$')[0].browser_download_url; Invoke-WebRequest $u -OutFile C:\Lab\we.msi -UseBasicParsing; Start-Process msiexec -ArgumentList '/i C:\Lab\we.msi /q' -Wait }
Unregister-ScheduledTask LabAD2 -Confirm:$false
"RESULTAT domaine=$((Get-ADDomain).DNSRoot) OU=$((Get-ADOrganizationalUnit -Filter *).Count) wazuh=$((Get-Service WazuhSvc).Status) exporter=$((Get-Service windows_exporter).Status)"
Stop-Transcript
