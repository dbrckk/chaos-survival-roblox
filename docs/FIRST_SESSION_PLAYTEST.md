# Chaos Survival · validation de la première session à 0 €

**But :** un nouveau joueur comprend quoi faire, fait un geste utile
rapidement, termine une première manche et sait que la suivante démarre
automatiquement. Tester le candidat exact, pas une ancienne version publique.

## Jouer le parcours avant de recruter

| Situation | Vérifier | Ce qui bloque le jalon |
| --- | --- | --- |
| Premier chargement, seul | Le hall explique le but, le vote reste facultatif, la partie démarre contre les bots. | Attente sans action possible ; vote obligatoire pour entrer ; commandes illisibles. |
| Arrivée à mi-manche, écran tactile | La caméra peut rester sur l’avatar. Le mode Entraînement signale une dalle réellement accessible ; marcher dessus donne le vrai boost. Basculer sur Regarder enlève le repère. | Caméra coincée ; repère au-delà d’un obstacle ou récupéré dans la manche suivante. |
| Entrée et premier danger | Le jeu montre où aller et quand agir. Deux humains + bots : ni erreur de roster ni apparition au mauvais endroit. Essayer une manche météores/bombes et une manche à danger de terrain. | Mauvaise consigne qui cause une élimination, messages masqués, critique de contrôle/collision. |
| Élimination → revanche | Comprendre l’élimination, revenir à son avatar, voir le résultat puis commencer la manche suivante sans chercher un bouton caché. | Résultat fantôme, caméra bloquée, manche suivante manquée. |
| Quitter → revenir | Sur un environnement où la sauvegarde est **explicitement** autorisée, vérifier profil et équipement. Hors ligne, vérifier l’état entraînement sans faux gain. | Progression perdue, écrasement ou gain affiché sans sauvegarde. |

Studio Windows/macOS peut ouvrir le `.rbxlx` produit par
`rojo build default.project.json -o ChaosSurvival.rbxlx` pour jouer seul
puis avec **Server & Clients (2)**. Ne pas activer l’accès Studio aux
données de production pour ce parcours. L’émulation tactile vérifie la
mise en page, pas les performances d’un téléphone. Ne pas ouvrir un
test public ou publier une nouvelle version sans décision distincte.

## Observer avant de changer la durée ou d’acheter du trafic

- Premier tour : 10 à 20 essais volontaires sans coaching, en séparant
  Android/ordinateur et arrivée pendant une manche/autre arrivée.
- Expliquer uniquement : « Lance le jeu comme si tu le découvrais.
  Joue ce qui te semble naturel. Arrête quand tu en aurais envie. »
  Observer avant de poser trois questions : *Que voulais-tu faire en
  arrivant ? Qu’est-ce qui a causé ta première élimination ? Qu’est-ce
  qui t’a donné ou retiré l’envie de rejouer ?*
- Pour chaque essai, relever version exacte, appareil, langue,
  phase d’arrivée, geste tenté, temps, cause d’arrêt et entrée (ou non)
  dans la deuxième manche. Utiliser un numéro de session, pas le nom,
  et n’enregistrer aucun joueur sans son accord.
- Relire les événements existants :
  `TimeToClientReadySeconds`, `TimeToFirstUsefulActionSeconds`,
  `TimeFromHUDToUsefulActionSeconds`, `TimeToFirstRoundSeconds`,
  `TimeToFirstCompletionSeconds` et `TimeToSecondRoundSeconds`.
  La première action est un vote valide ou un boost réellement déclenché :
  afficher un repère ne compte pas. Mesurer aussi la proportion des
  arrivants qui ne font **aucune** action utile ; le temps médian seul
  ignore ces départs. Le seuil des 20 s est une cible, pas une promesse.
- Ne pas conclure sur J+1 ou J+7 à partir de répétitions internes ou de
  dix amis. Plus tard, suivre cohortes et volumes distincts dans
  [Analytics](https://create.roblox.com/docs/production/analytics/analytics-dashboard).

**Décision à 0 € :** réparer d’abord les deux problèmes les plus observés,
rejouer le même parcours, puis seulement travailler la fiche publique.
Un pass cosmétique et les pubs restent hors de ce jalon. Les contrôles
GitHub et les simulations ne valent ni jeu réel, ni FPS Android, ni
validation de rétention.
