# Contrôle qualité
Dernière compilation confirmée avant cycle : e956c8df, run 46208982235, succès (import, smoke test, export Windows). Dix dernières compilations confirmées réussies. Cela ne valide pas les assets privés ni le gameplay complet. Régression intégrale ajoutée, résultats à relever. Tests visuels, navigateur et matériel cible non réalisés. Aucun statut final publiable.

## 29 novembre — état vérifié
- 786eabc : succès GitHub Actions 46318180615 (régression, exports Windows et Web).
- Les assets privés ne sont pas inclus dans les exports CI. Le nouveau contrôle local `tools/audit_local_release.py` vérifie les ressources et signale les animations absentes ; il ne valide pas les performances ni le rendu visuel.
- Les huit modèles de boss sont sélectionnés dans l'inventaire local et restent à rendre. Leur affectation est une proposition artistique, pas une validation du canon.


## 30 novembre — audit RC1
- a1a180b : GitHub Actions 46327629544, succès régression Windows/Web (sans assets privés).
- Retour local utilisateur : jeu fonctionnel, flottement du héros encore visible. Correction RC1 : limite alpha robuste, ombre de contact, filtrage linéaire uniquement sur sprites haute résolution.
- Pause en partie ajoutée ; contrôler clavier et manette en conditions réelles.
- Rejouer : tests répétés ajoutés R3, validés en CI ; test local final nécessaire.
- Audio R3 disponible localement, appréciation artistique non mesurée.
- Bestiaire : intégrateur d'origine ne produit qu'un PNG par ennemi. Les cycles articulés non prouvés restent un écart de qualité.
- Publication : README ancien remplacé ; fichiers privés ignorés, export local et audit distincts. Aucune publication automatique.
- Blocages : validation des assets privés, animations manquantes, jouabilité complète des huit secteurs, performances sur UHD620, droits des ressources, vérification des exports locaux.
- Le moteur est une bêta épinglée ; ne pas migrer de version au dernier moment sans refaire les régressions.
