$ErrorActionPreference='Stop'; New-Item C:\Lab -ItemType Directory -Force | Out-Null; icacls C:\Lab /inheritance:r /grant '*S-1-5-32-544:(OI)(CI)F' '*S-1-5-18:(OI)(CI)F' | Out-Null
Start-Transcript C:\Lab\ad1.log -Append
if ($env:COMPUTERNAME -ne 'SRV-AD01') { throw 'Nom de serveur inattendu' }
Install-WindowsFeature AD-Domain-Services,DNS,GPMC,RSAT-ADDS,RSAT-DNS-Server -IncludeManagementTools | Out-Host
Invoke-WebRequest http://192.0.2.5:8000/ad2.ps1 -OutFile C:\Lab\ad2.ps1 -UseBasicParsing
$a=New-ScheduledTaskAction -Execute powershell.exe -Argument '-NoProfile -ExecutionPolicy Bypass -File C:\Lab\ad2.ps1'
$t=New-ScheduledTaskTrigger -AtStartup; $t.Delay='PT2M'
Register-ScheduledTask -TaskName LabAD2 -Action $a -Trigger $t -User SYSTEM -RunLevel Highest -Force | Out-Null
$b=New-Object byte[] 24; [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($b); $d='Ds1!'+[Convert]::ToBase64String($b)
Set-Content C:\Lab\recuperation-ad.txt "Mot de passe de restauration Active Directory (DSRM) : $d"
Stop-Transcript
Install-ADDSForest -DomainName ad.lab.example -DomainNetbiosName LAB -InstallDns -ForestMode WinThreshold -DomainMode WinThreshold -SafeModeAdministratorPassword (ConvertTo-SecureString $d -AsPlainText -Force) -Force
