"Version : $((Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').CurrentBuild).$((Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').UBR)  $((Get-Culture).Name)"
"Correctifs : $((Get-HotFix | ForEach-Object HotFixID) -join ' ')"
Get-PSDrive C | ForEach-Object { "Disque C : $([int]($_.Free/1GB)) Go libres" }
"LAPS : $([bool](Get-Command Set-LapsADComputerSelfPermission -ErrorAction SilentlyContinue))  service wuauserv : $((Get-Service wuauserv).StartType)"
Get-ADUser -Filter * -Properties LastLogonDate | ForEach-Object { "$($_.SamAccountName) actif=$($_.Enabled) $($_.DistinguishedName)" }
Get-ADGroup -SearchBase 'OU=LAB,DC=ad,DC=lab,DC=example' -Filter * | ForEach-Object { "groupe $($_.Name)" }
Get-WindowsFeature | Where-Object Installed | ForEach-Object Name | Join-String -Separator ' ' -ErrorAction SilentlyContinue
Get-ChildItem Cert:\LocalMachine\My | ForEach-Object { "cert $($_.Subject) $($_.NotAfter)" }
Get-Volume | Where-Object DriveLetter | ForEach-Object { "$($_.DriveLetter) $($_.FileSystemLabel)" }
