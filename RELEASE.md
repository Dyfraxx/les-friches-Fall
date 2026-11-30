# Checklist de publication RC1

## Contrôle local
Fermer Godot. Appliquer le dernier commit validé par CI. Lancer `py -3 tools/audit_local_release.py` depuis game. Le rapport LOCAL_ASSET_QA.json est créé dans le dossier parent. Ne pas confondre audit automatique et validation visuelle.

## Tests réels
- [ ] Les trois héros : contact sol, 4 orientations, tir, esquive, mort.
- [ ] Chaque secteur : décor, collisions, vagues, boss, victoire.
- [ ] Rejouer 3 fois, retour menu, sauvegarde puis relance.
- [ ] Clavier et manette : menus, cartes, pause, toutes les attaques.
- [ ] Musique et effets : menu, combat, volume, reprise.
- [ ] UHD620 : stabilité et fluidité dans les hordes.
- [ ] Windows exporté : lancement sans Godot installé.
- [ ] Web exporté : chargement HTTP, son après interaction, clavier/manette.
- [ ] Vérifier les droits de chaque ressource, crédits MIT/CC0 hérités et créations NOXLY.
- [ ] Validation artistique des ennemis et boss non animés.

## Export
Utiliser tools/build_release_local.py avec le chemin du binaire Godot 4.8-beta3 standard et les templates correspondants installés. Le script importe les ressources, lance la suite headless et exporte localement Windows/Web uniquement si l'audit bloquant et les tests passent. Les avertissements d'animation demandent une validation manuelle explicite. Les exports sont des candidats de publication, pas une mise en ligne.
