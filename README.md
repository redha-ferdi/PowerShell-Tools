# PowerShell Tools | Redha Ferdi

**pinkred PowerShell & Windows Lab — Redha Ferdi**

*Infrastructure Windows · Automatisation, Active Directory et sécurité*

Windows Server • Active Directory • Automatisation • BUILD & RUN • Reporting

Ce dépôt illustre des méthodes d'administration et d'automatisation inspirées de mon expérience de plus de 20 ans en infrastructures IT, systèmes, réseaux et exploitation critique.

## Boîte à outils

| Outil | Fonction |
|---|---|
| [Export-WindowsHealth.ps1](scripts/Export-WindowsHealth.ps1) | Inventaire système, mémoire, disques, services automatiques en anomalie, événements système |
| [Export-ADAccountReview.ps1](scripts/Export-ADAccountReview.ps1) | Revue des comptes AD, inactivité estimée, comptes désactivés et mots de passe sans expiration |
| [Backup-GpoConfiguration.ps1](scripts/Backup-GpoConfiguration.ps1) | Sauvegarde des GPO dans un emplacement local, manifeste SHA-256 |
| [Test-BackupIntegrity.ps1](scripts/Test-BackupIntegrity.ps1) | Contrôle d'intégrité des fichiers sauvegardés |
| [Invoke-Demo.ps1](scripts/Invoke-Demo.ps1) | Démonstration sur données entièrement fictives |
| [OpsReporting.psm1](modules/OpsReporting.psm1) | Fonctions de calcul et contrôle indépendantes |

Les exemples sont des créations pédagogiques : aucun script interne, inventaire réel ou élément confidentiel d'un ancien employeur n'est publié. Ils ne constituent pas une preuve de déploiement en production.

## Exécution

La démo et les tests fonctionnent sans AD ni Windows sur PowerShell 7. Les scripts de collecte réels ciblent Windows et nécessitent les modules et droits appropriés. Valider d'abord dans un laboratoire autorisé.

```powershell
# Démo : ne contacte aucune infrastructure
pwsh -NoProfile -File ./scripts/Invoke-Demo.ps1
pwsh -NoProfile -File ./tests/Test-OpsReporting.ps1

# Windows : poste ou serveur local
./scripts/Export-WindowsHealth.ps1

# Windows avec RSAT Active Directory : limiter explicitement le périmètre
./scripts/Export-ADAccountReview.ps1 -Server dc.example.invalid -SearchBase 'OU=Demo,DC=example,DC=invalid'

# Windows avec RSAT Group Policy : exemple de domaine fictif
./scripts/Backup-GpoConfiguration.ps1 -Domain example.invalid -Server dc.example.invalid -WhatIf
# Retirer -WhatIf uniquement après validation et autorisation
```

Tous les scripts sont en lecture seule vis-à-vis des services Windows et AD ; la sauvegarde GPO crée uniquement des fichiers locaux. Aucune suppression, désactivation de compte ou modification de registre n'est automatisée.

Les rapports et sauvegardes peuvent être sensibles : dossiers `reports/` et `backups/` exclus de Git. Protéger les chemins par ACL, les chiffrer selon la politique applicable et ne pas les publier.

## Validation

Le workflow GitHub Actions est prévu pour contrôler la syntaxe et exécuter les tests hors ligne. Les assertions PowerShell restent à exécuter et les collecteurs doivent être qualifiés sur Windows/Active Directory avant usage opérationnel.

## Documentation

- [Exploitation et interprétation](docs/operations.md)
- [Résultats attendus de la démo](examples/expected-summary.md)
- [Get-CimInstance](https://learn.microsoft.com/powershell/module/cimcmdlets/get-ciminstance)
- [Get-WinEvent](https://learn.microsoft.com/powershell/module/microsoft.powershell.diagnostics/get-winevent)
- [Get-ADUser](https://learn.microsoft.com/powershell/module/activedirectory/get-aduser)
- [Backup-GPO](https://learn.microsoft.com/powershell/module/grouppolicy/backup-gpo)

Projet personnel de démonstration technique, développé dans le cadre de ma veille technologique et de ma démarche d'amélioration continue.

**Redha Ferdi — Infrastructure & Operations / IT Architecture / Cybersecurity**

**Redha Ferdi | pinkred**
