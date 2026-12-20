# Chaos Survival : des manches plus variées et des objectifs honnêtes

Candidat après la v125 publique. Le cœur du jeu reste le même : survivre
ensemble ou seul avec les bots, sans achat nécessaire. Les dangers, dégâts,
temps de réaction, places de serveur (8) et montants de récompense existants
ne sont pas modifiés.

## Ce qui change en partie

1. **Vote.** Trois dangers de familles différentes si le catalogue disponible
   le permet : esquive, terrain, contrôle du mouvement ou visibilité. Les
   anciens dangers principaux restent exclus selon la règle existante ;
   l'ordre des cartes est mélangé et les votes humains décident toujours.
2. **Fusion Chaos.** La compatibilité et le rejet des paires récentes gardent
   la priorité. Dans trois tirages sur quatre en moyenne, priorité au
   partenaire absent de la dernière manche, puis à un rythme différent.
   Le quart restant garde toutes les paires fraîches compatibles en jeu.
   Une manche annulée pendant READY ne modifie aucun historique.
3. **Défis.** La rotation standard ne saute plus un défi car une manche
   « Points hauts » s'intercale. Les trois manches guidées restent centrées
   sur la survie. « Esquive de justesse » n'apparaît qu'avec les météores,
   les bombes ou l'onde de choc ; « Chasse aux éclats » est écarté si la lave
   rend le sol impraticable. Le HUD et le résultat utilisent la même cible.
4. **Éclats.** Pas de double apparition sur le même support. Un repère de sol
   ne suffit pas : le vrai sol doit encore le soutenir. L'éclat disparaît
   si l'appui cède ou si la lave l'atteint. Aucun nouvel éclat sous quatre
   secondes et aucun nouveau coffre portuaire sous quatorze secondes.
   Une collecte ne donne toujours qu'une seule récompense, et aucun nouveau
   maillage ni lumière n'est ajouté.
5. **Boucliers.** Les deux générateurs conservent désormais chacun leur
   identifiant côté serveur. Avant le correctif, le deuxième déclenchement
   pouvait échouer au moment de nommer le corridor, avant que la protection
   commune soit créée. Avec lave et explosions, les générateurs au sol donnent une
   consigne de montée et se désactivent deux studs avant que la surface de
   lave n'atteigne le sol. Les liens, les réservations IA et l'activation
   suivent l'état réellement jouable ; les anciens timers ne réactivent
   pas le texte de recharge. Les boucliers réduisent les dégâts d'explosion,
   pas ceux de la lave.

## Recette de validation

- Vérifier les trois cartes et le gagnant d'un vrai vote, seul puis à deux.
  Refaire avec une égalité et sans vote humain. Quitter en READY et vérifier
  que la manche annulée ne compte ni pour l'arène ni pour la fusion.
- Avec des profils ayant joué au moins trois manches, observer deux
  cycles d'objectifs. Essayer une manche de lave, une onde de choc,
  une arène stable et un Double Chaos. Rejoindre ensuite avec un profil
  neuf ; comparer la consigne de survie et le résultat.
- Sur Storm Harbor, laisser un éclat actif et vérifier qu'il n'occupe
  le même point qu'aucun autre. Activer deux boucliers pendant une fusion
  lave + météores ou bombes. Le lien doit disparaître avant la submersion ;
  ni prompt ni bot ne doit alors inviter à rester en bas.
- Tester le retrait d'un support et les secondes finales ; vérifier qu'un
  éclat retiré ne paie rien et qu'une collecte normale ne paie qu'une fois.
- Feu vert public uniquement après les vérifications exactes du candidat
  et publication autorisée. Un build Rojo ou une simulation Luau ne
  remplacent ni un vrai serveur Roblox ni un Android physique.

## Coopération : un lien qu'on comprend et dont on voit l'effet

Après la mise en route d'un premier générateur, un autre générateur prêt
affiche **« Liaison disponible / Maintiens pour relier »** tant que le premier
peut encore rester actif après le maintien du bouton. L'invitation se retire
avant l'expiration : aucun nouveau bouton à l'écran, aucun faisceau qui
prétend signaler un trajet sûr. Tous les états (offre, recharge, coupure,
bilan de PV) du bouclier et du corridor sont disponibles en français et
en anglais. Rien ne se déclenche sur la simple présence à côté d'un bot.

Le résultat indique les PV réellement préservés pour le joueur quand ils
sont significatifs. Exemple, un impact de 50 devient 21 sous le bouclier :
un joueur à 100 PV en garde 79 et préserve 29 PV ; à 35 PV il en garde 14
et préserve 14 PV. À 8 PV le même impact est encore fatal : le jeu ne réduit
plus la faible santé restante à la place du vrai montant. Une protection
Roblox qui annule déjà toute la perte de PV ne donne aucun crédit au
bouclier. Pas de pièces, XP ou avantage durable ajoutés.

### Vérification spécifique

- Activer un premier générateur, approcher le second puis le relier. Lire
  la consigne sur une interface FR et EN ; laisser expirer et vérifier le
  retour à la consigne d'activation simple si le second n'a pas été utilisé.
- Comparer un impact identique dans un champ, au milieu du corridor, et
  hors protection. Répéter à 100, 35 et 8 PV avec un impact brut de 50,
  puis sous protection d'apparition. Vérifier les PV affichés et l'absence
  de double comptage à l'intersection d'un champ et du corridor.
- Retirer une station (lave ou terrain rétracté), puis passer en spectateur
  et à la manche suivante. Aucune invitation, protection ou statistique
  personnelle de la dernière manche ne doit subsister.

## Rejouer sans se retrouver bloqué entre deux manches

- La durée de vote est fixée quand l'intermission commence. Une arrivée ou
  un départ peut encore changer le mode de la prochaine manche, mais ne
  rallonge pas le vote, ne le rouvre pas et ne masque pas les cartes. Le
  premier passage conserve ses 4 secondes d'orientation puis 8 secondes
  de vote.
- Dès la fermeture du vote, le HUD et le récap du lobby affichent
  **« Préparation de l’arène »**, sans annoncer un temps inventé. Les
  avatars sont préparés en parallèle pendant la construction de la carte.
  Il y a au plus 4 secondes d'attente de préparation depuis le déclenchement
  du lot, pas 4 secondes par joueur, et un chargement natif bloqué ne retient
  pas les autres. Ce délai ne garantit pas la vitesse de construction de
  la carte ni le temps de réplication sur mobile.
- Dès qu'un joueur est réellement placé et accepté, le jeu le considère
  comme participant de la phase READY. Il reçoit les consignes et les
  repères de départ, pas l'indication de spectateur. Un avatar remplacé
  avant le vrai départ n'est pas réadmis sur la seule foi de ses PV :
  il attend la prochaine manche et sa nouvelle position de lobby est
  respectée.
- Une manche annulée pendant READY ne consomme plus une manche
  d'apprentissage et n'ajoute ni partie jouée ni progression de quête.
  La progression démarre avec la liste définitive, y compris si la
  sauvegarde persistante est temporairement indisponible. Le retour des
  autres joueurs au lobby ne dépend pas d'une réapparition native lente.

### Recette de reprise

1. Rejoindre à deux, partir et revenir pendant le vote : les secondes
   descendent, les choix restent stables. Sur un profil neuf, vérifier
   les 4 secondes d'orientation et 8 secondes de vote.
2. En simulation serveur, retenir plusieurs chargements d'avatar plus de
   4 secondes : un avatar déjà prêt doit entrer, sans chargements dupliqués.
   En vraie session Roblox, mesurer aussi la durée de construction et
   l'arrivée du décor près des joueurs, indépendantes du délai ci-dessus.
3. Réinitialiser le seul avatar pendant READY : il reste au lobby sans
   progression ni consommation d'une manche d'apprentissage. Rejouer sans
   reset : un vrai départ compte une fois, les premiers repères sont
   visibles et le joueur n'est pas présenté comme spectateur.
4. Sortir de manche avec plusieurs survivants dont un retour doit
   réapparaître. Les autres doivent pouvoir lancer et voter normalement
   sans attendre ce retour.

## Confort pendant les explosions et les fusions

- Quand la caméra est dans un impact, le volume brillant et ses fumées
  laissent place à une fine trace au sol. Avec **Réduire les mouvements**,
  la trace reste fixe et il n'y a pas de boule lumineuse, lumière locale,
  fumée ni débris de ce contrôleur d'impact. Activer l'option coupe
  immédiatement les effets transitoires déjà affichés. L'onde de choc
  utilise elle aussi une trace discrète plutôt qu'une boule générique.
  Les avertissements avant impact et les zones réellement dangereuses
  gardent leur visibilité et leur rayon d'origine.
- Le nombre de sources audio d'explosion qui sonnent en même temps est
  plafonné sur mobile à 2/3/4 en qualité basse/moyenne/haute. Une place
  reste libre pour un impact proche ; une source déjà éloignée peut
  céder la place à celui-ci. Les signatures des météores et des bombes
  restent distinctes. Le bouton Muet coupe aussi les sons d'impact en
  attente, et les annonces de départ ne se rejouent plus quand le
  titre change en cours de manche.
- Les effets, les traces au sol, les secousses et les vibrations portant
  sur un impact n'acceptent que la manche identifiée dans le message
  serveur. Les sons transitoires sont nettoyés en sortant de cette
  manche. La mise au point ne change ni les dégâts, ni les horloges
  d'alerte, ni l'IA et n'ajoute pas de nouvel asset.

### Recette confort

1. Fusion **Météores + Bombes**, caméra collée au sol puis caméra éloignée.
   Vérifier qu'on voit encore le trajet proche et les cercles d'alerte ;
   on doit entendre les deux familles quand elles tombent ensemble.
2. Enchaîner plusieurs impacts éloignés puis en déclencher un à proximité.
   Contrôler le plafond de sources selon la qualité, puis activer Muet
   avant une couche sonore retardée. Basculer Réduire les mouvements
   pendant un impact riche : la boule doit disparaître, pas le danger.
3. Provoquer des événements retardés après le résultat et à la manche
   suivante. Aucun ancien son, arc, débris ou retour haptique. Vérifier
   comme participant puis comme spectateur sur mobile.
4. Le comptage des instances et la simulation valident le budget ; seuls
   un vrai client Roblox et un appareil permettent de mesurer FPS, chauffe,
   confort audio et comportement des alertes.

## Indications de fuite vérifiées quand les dangers se recouvrent

Un cercle de météore ou de bombe n'est plus traité seul. Le chevron
personnel propose une direction de marche qui n'entre pas dans un autre
impact annoncé et qui laisse le temps de sortir des zones déjà occupées,
d'après la vitesse actuelle du personnage et les vraies échéances serveur.
La hauteur compte : un impact situé sous un pont ne condamne pas à tort
le pont. Si la direction directe est obstruée, le guide peut proposer un
écart latéral ; il ne promet pas d'échappatoire s'il n'en valide aucune.

Avant de dessiner le chevron, le client vérifie un sol continu, la place
pour le corps et les zones à éviter : vide entre deux paliers, plateforme
en effondrement, lave ou balayage actif. Le guide de fret à Storm Harbor
utilise la même vérification de marche sur la bande réelle, sans confondre
une autre bande avec celle dont le joueur essaie de sortir. Les sauts
restent libres ; ce guide ne suggère pas un saut qu'il ne peut pas vérifier.
La consigne de danger reste visible sans chevron. Le repère hors écran est
un **!**, pas une flèche qui semblerait indiquer où courir.

Les impacts partagent une seule paire de chevrons, au lieu de créer une
paire pour chaque avertissement. Deux ou trois directions au plus sont
testées physiquement dans la boucle existante ; pas de réseau, de boucle
supplémentaire ni de changement des dégâts ou délais d'alerte.

### Recette de navigation

1. Placer un joueur entre deux impacts dont la sortie radiale directe
   mène dans le second cercle. Vérifier la déviation latérale ou l'absence
   de flèche si les deux délais sont insuffisants.
2. Rejouer au bord, devant un mur, sur des paliers séparés, au-dessus d'un
   impact et avec la lave ou un balayage. Le marqueur reste au niveau du
   support réel et ne recommande pas un passage qui n'a pas été vérifié.
3. À Storm Harbor, quitter un vrai balayage orienté et bloquer la sortie
   avec un autre danger. Le texte de prudence demeure. Avec une onde de
   choc imminente, le signal « Saute ! » garde sa fenêtre existante.
4. Comparer mobile Low et PC sous plusieurs avertissements. La simulation
   vérifie la géométrie et les appels ; elle ne remplace ni une partie
   Roblox ni la mesure des FPS sur téléphone.
