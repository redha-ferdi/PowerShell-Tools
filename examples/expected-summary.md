# Résultats attendus (calcul indépendant)

Ces résultats sont calculés à partir des entrées fictives de demo.json, pas enregistrés lors d'une exécution PowerShell.

| Disque | Libre | Statut |
|---|---:|---|
| C: | 30 % | OK |
| D: | 8 % | CRITICAL |

| Utilisateur fictif | Statut attendu |
|---|---|
| demo.active | ACTIVE |
| demo.review | INACTIVE_REVIEW, mot de passe sans expiration à examiner |
| demo.new | NEW_NO_LOGON |
| demo.disabled | DISABLED |
