# Guide d'exploitation

## Prérequis

- Windows Health : PowerShell sur Windows, droits de lecture CIM et événements système.
- AD : Windows avec RSAT Active Directory, compte de consultation autorisé, serveur et OU explicitement ciblés. Utilisation recommandée depuis Windows PowerShell 5.1 si les modules RSAT ne sont pas nativement compatibles avec PowerShell 7.
- GPO : module GroupPolicy de RSAT et droits de lecture et sauvegarde des objets visés. Répertoire local protégé, espace disponible.
- Variables et seuils à adapter aux politiques internes.

## Interpréter les rapports

| Point | Limite et action |
|---|---|
| Espace disque | Le seuil est une hypothèse. Contrôler tendances, croissance et volumes spécifiques avant nettoyage. |
| Services automatiques arrêtés | Certains sont déclenchés à la demande : comparer à la politique et au rôle serveur avant intervention. |
| Événements système | Collecte bornée, sans message détaillé. Un plafond atteint signifie rapport potentiellement incomplet ; une erreur de collecte n'est pas assimilée à absence d'événements. |
| Inactivité AD | LastLogonDate dérive de lastLogonTimestamp, répliqué et approximatif. Tenir compte du délai de mise à jour, des comptes techniques, de congés et des autres sources. Ne pas désactiver uniquement sur ce rapport. |
| Mots de passe non expirants | Signal de revue, pas une vulnérabilité certaine. Vérifier type de compte et politique, notamment les comptes de service gérés. |
| GPO | La sauvegarde des objets ne remplace pas un PRA AD complet. Liens, filtres WMI, dépendances et environnement de restauration doivent être documentés séparément. |

## Sauvegarde et intégrité

Commencer par `-WhatIf` ; exécuter ensuite dans un répertoire protégé après autorisation. Vérifier les fichiers via :

```powershell
./scripts/Test-BackupIntegrity.ps1 -BackupDirectory ./backups/gpo/<dossier-generé>
```

Un manifeste SHA-256 local détecte des écarts accidentels, mais ne prouve pas l'authenticité face à un acteur capable de modifier à la fois fichier et manifeste. Conserver une copie du manifeste en stockage indépendant et protégé ; tester la restauration GPO en environnement isolé selon les procédures approuvées. Le script ne réalise aucune restauration.

Les exports CSV neutralisent certains préfixes de formule ; ne pas considérer pour autant les fichiers non fiables comme sûrs dans un tableur. Ne jamais publier les exports et sauvegardes réels.
