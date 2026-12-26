# Windows Server et Active Directory

**À quoi ça sert :** gérer les comptes, les groupes et les règles des postes Windows depuis un seul endroit.

| Serveur dans le lab | Mémoire libre | Page web | Compte |
| --- | --- | --- | --- |
| SRV-AD01 | 2,5 Go, 40 Go de disque | Aucune | Administrator |

## Préparer le serveur

Installer Windows Server 2022 **Standard (Desktop Experience)**. Ensuite, **PowerShell en administrateur**. Adapter les adresses :

```powershell
$carte = (Get-NetAdapter | Where-Object Status -eq Up).Name
New-NetIPAddress -InterfaceAlias $carte -IPAddress 192.0.2.10 -PrefixLength 24 -DefaultGateway 192.0.2.1
Set-DnsClientServerAddress -InterfaceAlias $carte -ServerAddresses 192.0.2.5
Rename-Computer SRV-AD01 -Restart
```

Installer ensuite les mises à jour : commande `sconfig`, choix 6.

## Créer le domaine

```powershell
Install-WindowsFeature AD-Domain-Services, DNS, GPMC -IncludeManagementTools
Install-ADDSForest -DomainName ad.lab.example -DomainNetbiosName LAB -InstallDns
```

Il demande un mot de passe de restauration : le choisir et **le noter**. Le serveur redémarre tout seul.

## Vérifier

```powershell
Get-ADDomain | Select-Object DNSRoot, NetBIOSName
Get-Service NTDS, DNS, Netlogon, KDC
Resolve-DnsName ad.lab.example
dcdiag /q                    # aucune ligne = aucun problème
```

> **Résultat attendu :** `ad.lab.example`, quatre services `Running`, puis une adresse. Attendre quelques minutes après le redémarrage.

## Premiers réglages

**a) Ranger et créer un compte.** Le mot de passe est demandé sans être affiché :

```powershell
$base = "DC=ad,DC=lab,DC=example"
New-ADOrganizationalUnit LAB -Path $base
"Utilisateurs","Groupes","Postes","Serveurs" | ForEach-Object { New-ADOrganizationalUnit $_ -Path "OU=LAB,$base" }
New-ADGroup GG_Supervision -GroupScope Global -Path "OU=Groupes,OU=LAB,$base"
New-ADUser "Jean Test" -SamAccountName jean.test -UserPrincipalName jean.test@ad.lab.example -Path "OU=Utilisateurs,OU=LAB,$base" -Enabled $true -AccountPassword (Read-Host "Mot de passe" -AsSecureString)
Add-ADGroupMember GG_Supervision jean.test
Get-ADGroupMember GG_Supervision | Select-Object Name
```

**b) Une règle de mot de passe pour tous :**

```powershell
Set-ADDefaultDomainPasswordPolicy -Identity ad.lab.example -MinPasswordLength 12 -ComplexityEnabled $true -LockoutThreshold 6 -LockoutDuration 00:15:00 -LockoutObservationWindow 00:15:00
Get-ADDefaultDomainPasswordPolicy
```

**c) Une stratégie de groupe**, qui verrouille l’écran après 15 minutes :

```powershell
New-GPO "Securite de base" | New-GPLink -Target "DC=ad,DC=lab,DC=example"
Set-GPRegistryValue -Name "Securite de base" -Key "HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\System" -ValueName InactivityTimeoutSecs -Type DWord -Value 900
gpupdate /force
```

**d) Faire entrer un PC Windows Pro dans le domaine.** Son DNS doit être l’adresse de SRV-AD01 :

```bash
Add-Computer -DomainName ad.lab.example -Restart
```

> **Si ça bloque :** « The specified domain does not exist » : le DNS du PC ne pointe pas vers SRV-AD01. C’est la cause dans la plupart des cas.

> **Windows Server en français :** le groupe « Domain Admins » s’appelle « Admins du domaine » et le compte « Administrator » devient « Administrateur ».

---

[Toutes les fiches](README.md)
