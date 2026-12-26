Start-Transcript C:\fr2.log -Append
'Attente du pack francais...'
while ($true) { $p = Get-WindowsPackage -Online | Where-Object { $_.PackageName -match 'LanguagePack-Package.*fr-FR' -and $_.PackageState -match 'Installed|InstallPending' }; if ($p) { break }; Write-Host -NoNewline '.'; Start-Sleep 20 }
$p | Format-Table PackageName,PackageState -AutoSize | Out-Host
Start-Sleep 60
Set-WinUserLanguageList -LanguageList fr-FR,en-US -Force
Set-WinUILanguageOverride -Language fr-FR
Set-Culture fr-FR
Set-WinSystemLocale fr-FR
Set-WinHomeLocation -GeoId 84
$x = '<gs:GlobalizationServices xmlns:gs="urn:longhornGlobalizationUnattend"><gs:UserList><gs:User UserID="Current" CopySettingsToDefaultUserAcct="true" CopySettingsToSystemAcct="true"/></gs:UserList><gs:MUILanguagePreferences><gs:MUILanguage Value="fr-FR"/><gs:MUIFallback Value="en-US"/></gs:MUILanguagePreferences><gs:LocationPreferences><gs:GeoID Value="84"/></gs:LocationPreferences><gs:SystemLocale Name="fr-FR"/><gs:InputPreferences><gs:InputLanguageID Action="add" ID="040c:0000040c" Default="true"/></gs:InputPreferences><gs:UserLocale><gs:Locale Name="fr-FR" SetAsCurrent="true" ResetAllSettings="false"/></gs:UserLocale></gs:GlobalizationServices>'
Set-Content C:\fr.xml $x -Encoding UTF8
Start-Process control.exe -ArgumentList 'intl.cpl,,/f:"C:\fr.xml"' -Wait; Start-Sleep 10
if ($env:COMPUTERNAME -ne 'SRV-AD01') { Rename-Computer -NewName SRV-AD01 -Force }
Stop-Transcript; Restart-Computer -Force
