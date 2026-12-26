$ErrorActionPreference='Stop'; $d='C:\Lab\sauvegarde'
if(Test-Path $d){ Remove-Item $d -Recurse -Force }; New-Item -ItemType Directory $d,"$d\gpo" | Out-Null
for($i=1; $i -le 5 -and -not (Test-Path "$d\annuaire\Active Directory\ntds.dit"); $i++){ if($i -gt 1){ Start-Sleep 45; Remove-Item "$d\annuaire" -Recurse -Force -ErrorAction SilentlyContinue }; ntdsutil 'activate instance ntds' ifm "create sysvol full $d\annuaire" quit quit | Out-File "$d\ntdsutil.log"; "essai $i" }
if(-not (Test-Path "$d\annuaire\Active Directory\ntds.dit")){ Get-Content "$d\ntdsutil.log" -Tail 5; exit 1 }
Backup-GPO -All -Path "$d\gpo" | Out-Null
Get-DnsServerZone | Where-Object { -not $_.IsAutoCreated -and $_.ZoneType -eq 'Primary' } | ForEach-Object { $f="lab-$($_.ZoneName).txt"; Remove-Item "$env:windir\System32\dns\$f" -ErrorAction SilentlyContinue; Export-DnsServerZone -Name $_.ZoneName -FileName $f; Move-Item "$env:windir\System32\dns\$f" $d }
Get-ADUser -Filter * -Properties MemberOf | Select-Object SamAccountName,Enabled,DistinguishedName | Export-Csv "$d\comptes.csv" -NoTypeInformation -Encoding UTF8
Remove-Item C:\Lab\ad.tgz -ErrorAction SilentlyContinue
$ErrorActionPreference='Continue'; tar.exe -czf C:\Lab\ad.tgz -C $d . ; Remove-Item $d -Recurse -Force
"SAUVEGARDE $([int]((Get-Item C:\Lab\ad.tgz).Length/1MB)) Mo"
