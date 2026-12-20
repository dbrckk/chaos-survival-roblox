# Chaos Survival : direction graphique et plan d’exécution

**Objectif :** une arène reconnaissable sans lire son nom, un danger lisible
sans connaître le jeu et une image qui reste nette en qualité basse sur
Android. Le repère n’est pas le nombre de nouveaux maillages : c’est ce
qu’un joueur voit lorsqu’il doit choisir son prochain saut.

## Point de départ vérifié

La v125 reste la version publique. Le candidat de gameplay `69c79304`
([PR #922](https://github.com/dbrckk/chaos-survival-roblox/pull/922)) a
réussi le [build](https://github.com/dbrckk/chaos-survival-roblox/actions/runs/50690303217)
et les [sept suites moteur](https://github.com/dbrckk/chaos-survival-roblox/actions/runs/50690320418).
Ces résultats ne valident ni la qualité visuelle, ni la fluidité sur Redmi.
Les cinq arènes ont déjà des structures, des directions solaires et des
matériaux différents. Le code confirme cependant qu’en manche une seule
teinte catastrophe recouvrait les cinq : les profils ne tenaient pas
compte de l’arène pour la couleur de la brume, des nuages et du filtre.

## Signature à conserver dans chaque arène

| Arène | Silhouette et matière de référence | Traitement de l’image |
|---|---|---|
| Classic Grid | Radar, nervures de terrain, métal brossé | Bleu acier, lumière blanche propre, fond bleuté |
| Tower Run | Gaine de monte-charge et grands cadres verticaux, acier usé | Jour diffus, brume acier verdâtre qui détache les tours |
| Crossroads | Aiguillages, passerelles croisées, béton résiné | Mauve de fin de journée, sol neutre, signalétique claire |
| Orbital | Grand anneau et cœur du réacteur, céramique et métal émaillé | Air turquoise fin, peu de nuages, anneau à contre-jour |
| Storm Harbor | Portiques et grues, bois mouillé et acier salé | Brume marine vert-gris, contraste au quai, silhouette sèche des grues |

L’orange et le rouge francs doivent rester des signaux de danger, pas
de grandes masses de décor proches des pieds. Une alerte garde sa forme
et son signe même sans couleur. Cela vaut aussi lorsqu’un second danger
arrive, et pour le profil « Réduire les mouvements ».

## Ordre de réalisation

1. **Composer l’image en manche (premier lot intégré).** Garder un premier
   plan peu teinté, une identité dans le ciel et les plans lointains,
   et la couleur prononcée sur le danger lui-même. En Fusion Chaos,
   limiter l’accumulation de filtres et de halos. Ne pas éclaircir
   artificiellement le Blackout. Le lot réemploie le post-traitement
   existant (aucun nouveau filtre, éclairage, effet réseau ou asset).
2. **Renforcer deux scènes de référence.** D’abord, les grues de Storm
   Harbor vues depuis le premier palier ; ensuite, l’anneau d’Orbital
   vu en approche du réacteur. Travailler cadrage, vides entre structures
   et profondeur en masquant le décor superflu avant d’ajouter des détails.
   Comparer les modèles déjà approuvés et leurs replis Low ; renforcer
   uniquement ceux clairement visibles depuis la caméra de jeu. Le [premier lot d’assets](ASSETS_HARBOR_ORBITAL_2026-12-21.md)
   reprend les quatre grues et les deux lectures du réacteur, sans
   accroître le nombre de pièces ni dépendre d’un nouvel upload.
3. **Réviser les trois niveaux de matière.** Au sol : grain discret et
   bord net. À moyenne distance : grands assemblages, joints et reflets
   cohérents. À l’horizon : silhouettes, pas de détails minuscules.
   Réutiliser les PBR déjà approuvés lorsqu’ils font une différence
   visible. N’introduire aucun upload ou achat sans décisions séparées.
   Le [lot sols et repères](REPERES_ET_SOLS_ARENES_2026-12-21.md) a
   corrigé les marquages et le contraste des premiers paliers des cinq
   arènes. Les captures Roblox restent à faire.
4. **Donner une scène forte aux catastrophes sans recouvrir les appuis.**
   Premier duo : météores + bombes, ensuite lave dans un autre décor,
   puis Blackout et onde de choc. Chaque effet se lit d’abord par sa
   forme, puis par sa couleur, son son et ses retombées. Les effets
   décoratifs doivent céder en Low, pas les cercles ni les repères utiles.
5. **Polir la présentation à partir de vrais plans.** Soigner l’arrivée,
   les coupes, la révélation d’arène et le cadre de victoire sans bloquer
   les commandes. Une fois les plans validés, tirer des captures réelles
   l’iconographie et les miniatures Roblox. Ne pas substituer un concept
   ou une image générée à ce que le joueur verra.

## Réception visuelle et performance

- **Comparer à caméra égale :** même trajet de départ, même focale, même
  arène, même catastrophe, même niveau Low/High. Capturer READY, premier
  saut et gros impact en vue de joueur, puis la silhouette entière en
  spectateur. Utiliser la [recette Studio existante](AI_VISUAL_QA_15_FRAMES.md)
  pour les preuves 3D ; elle ne remplace pas un essai sur téléphone.
- **Échantillon minimal avant une note visuelle :** les cinq départs en Low ;
  Harbor et Orbital en Low + High pendant la même paire météores/bombes ;
  une scène stable et une scène Blackout (seul puis en deuxième position) ;
  contraste des avatars et paliers en mouvement. Contrôler à largeur
  360 px, et avec mouvements réduits. Une direction de fuite lisible
  prime sur la densité de décor.
- **Budgets de décision :** aucun nouvel objet décoratif transitoire en Low
  sans échange explicite ; comparer les décomptes de lumières, pièces et
  effets avant/après. Sur Android physique, viser un 30 FPS stable en Low
  et refuser une dégradation des temps d’image lents ou de la chauffe
  après 20 minutes face au même build de référence. Ce sont des objectifs,
  pas des mesures disponibles. Aucun score « pro » sur une simulation.
- **Premier lot :** vérifier que la même catastrophe n’efface plus le
  traitement de chaque arène, que les halos ne mangent pas les chevrons,
  que les annonces de début ne se rejouent pas lors du Rush final,
  et que le Blackout conserve son comportement. Pas de modification
  du décor physique, des délais, de la caméra de jeu ou des dégâts.
