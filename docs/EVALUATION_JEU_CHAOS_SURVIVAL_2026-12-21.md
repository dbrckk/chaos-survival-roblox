# Évaluation de Chaos Survival

Barème éditorial : 5 = prototype jouable, 7 = bon jeu indépendant, 9 = produit professionnel validé en conditions réelles. Comparaison documentaire entre la publication v125 et le brouillon de la [PR #923](https://github.com/dbrckk/chaos-survival-roblox/pull/923) après le lot boucliers. Ce n'est ni une note issue d'un test de joueurs ni une mesure de FPS. Les quatre axes notés ont le même poids ; le son, les performances et la rétention ne sont pas notés sans mesures ou écoute fiables.

| Axe | v125 | Candidat | Pourquoi |
|---|---:|---:|---|
| Boucle de survie et variété | 7 | 7,5 | Cinq arènes, onze dangers et Solo Rush ; les trajets et le rythme des dangers du candidat se lisent mieux. Les manches doivent encore être observées avec de vrais groupes. |
| Direction artistique et finition visible | 6 | 7,5 | Les silhouettes d'arène existent déjà. Le candidat distingue mieux matières, éclairages, marques au sol et animations. Roblox Studio doit encore confirmer le rendu des assets et des effets superposés. |
| Prise en main et lisibilité mobile | 6 | 7,5 | L'entrée guidée existe sur v125 ; le candidat sépare mieux vote, urgence, temps de survie et raison de l'élimination. Pas de validation sur un téléphone physique. |
| Coopération et envie de rejouer | 6 | 7 | Solo, progression et multijoueur sont en place. Les liaisons de boucliers et le bilan de manche donnent une meilleure raison de se coordonner, mais le retour réel en deuxième manche n'est pas mesuré. |
| **Moyenne arrondie** | **6,3** | **7,4** | **Note provisoire, pas une certification de sortie.** |

La [publication v125](https://github.com/dbrckk/chaos-survival-roblox/actions/runs/50681493723) correspond à la dernière mise à jour observée le 20 décembre 2026 à 21 h 20 UTC dans l'[API Roblox](https://games.roblox.com/v1/games?universeIds=10771083668). Au contrôle du 21 décembre, 10 visites cumulées : trop peu pour conclure sur la rétention ou les revenus. Les tests moteur verts précédents portent sur v125 et/ou `main`, pas sur la tête du brouillon.

## Ce qui ferait vraiment monter la note

1. **Montrer la deuxième manche, pas seulement la première.** Filmer une session vierge : premier geste utile, premier danger, premier KO ou victoire, vrai démarrage de la deuxième manche. Faire observer des joueurs sans les guider. Relever les erreurs récurrentes avant d'ajouter des mécaniques.
2. **Valider les fusions et les interactions à deux.** Mesurer les faux signaux, les traversées, les blocages de bots et les fins de protection dans de vraies parties. Priorité aux dangers qui partagent le sol, notamment lave et impacts.
3. **Mesurer la fluidité sur Android et le mix sur haut-parleur.** Relever les temps d'image et pics lors des impacts, après plusieurs manches ; viser 30 FPS stables sur mobile modeste avant de viser un détail visuel supplémentaire. Écouter en parallèle alertes, pas, musique et sons d'impact, notamment quand plusieurs effets se superposent.
4. **Préparer la présentation publique à partir du jeu.** La description publique annonce encore quatre arènes ; vérifier le contenu réellement accessible dans le prochain build et aligner la fiche. Prendre les visuels directement dans Roblox, puis mesurer l'entrée en partie, la deuxième manche et le retour. Pas d'ajout payant tant que ces signaux sont insuffisants.
