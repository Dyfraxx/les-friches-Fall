# Contrôle qualité
Dernière compilation confirmée avant cycle : e956c8df, run 46208982235, succès (import, smoke test, export Windows). Dix dernières compilations confirmées réussies. Cela ne valide pas les assets privés ni le gameplay complet. Régression intégrale ajoutée, résultats à relever. Tests visuels, navigateur et matériel cible non réalisés. Aucun statut final publiable.

## 29 novembre — état vérifié
- 786eabc : succès GitHub Actions 46318180615 (régression, exports Windows et Web).
- Les assets privés ne sont pas inclus dans les exports CI. Le nouveau contrôle local `tools/audit_local_release.py` vérifie les ressources et signale les animations absentes ; il ne valide pas les performances ni le rendu visuel.
- Les huit modèles de boss sont sélectionnés dans l'inventaire local et restent à rendre. Leur affectation est une proposition artistique, pas une validation du canon.
