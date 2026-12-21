# Chaos Survival : inventaire visuel et ordre de production

**Périmètre :** les cinq arènes, le lobby, les personnages, les animations,
les effets de catastrophe, tous les écrans en jeu et la page Roblox.
Inventaire du candidat GitHub, à partir de la version qui précédait ce lot
(`8e3f75a`). Les défauts de code sont distingués des pistes artistiques :
une piste « à cadrer » ne devient un remplacement qu’après comparaison
dans Roblox, en caméra de jeu. Aucun verdict visuel sur Android n’est
déduit du code. La v125 publique n’inclut pas ce lot.

## 1. Modèles 3D, textures et signes dans le décor

| Priorité | Asset ou famille | Amélioration et réception |
|---|---|---|
| P0 | Alerte sol, cercle, bande, bord létal, glyphes | Même langage de formes et de contrastes sur les cinq arènes. Distinguer une menace active d’un appui éclairé, même en niveaux de gris. |
| P0 | Nez de palier, rebords, sol rétractable | Conserver le travail déjà fait dans #923. Vérifier en Low l’écart entre bord lisible et vrai collider, y compris au rétrécissement et à l’effondrement. |
| P1 | Tous les petits paliers, carénages et trappes de service | Comparer d’abord le mesh proche avec son repli natif. Remplacer les silhouettes cubiques visibles au premier saut ; ne pas doubler les habillages. |
| P1 | Promenades, Sky Spine, ponts et aiguillages | Dessiner raccords, dessous et appuis comme un même ouvrage ; conserver les joints à franchir et les portées visibles. |
| P1 | Dalles de mobilité, consoles coop, boucliers, reliques | Assigner une famille de silhouette, une zone de contact et trois états visibles par interaction : disponible, activée, indisponible. Garder les nouvelles étiquettes Harbor/Towers. |
| P1 | Sol principal et matériaux proches | Classic : acier brossé ; Towers : acier patiné ; Crossroads : béton et marquage ; Orbital : céramique ; Harbor : bois salé et tôle. Pas de métal miroir ni de grain qui noie les alertes. |
| P1 | Classic Grid : radar, balises et bornes de circuit | Rendre le profil du radar identifiable sans néon ; donner aux quatre bornes le même corps avec un repère ordinal lisible. |
| P1 | Tower Run : cabines, tours, treillis, pieds de monte-charge | Travailler le cadre vertical visible au départ, pas la densité à l’horizon ; lisibilité des volets actifs prioritaire. |
| P1 | Crossroads : portiques, aiguillages, bornes Flux et hub | Distinguer marche à suivre, bonus et intersection décorative par des formes. Conserver les quatre voies sans superposition du lot précédent. |
| P1 | Orbital : rampes, anneau, pylônes et céramique du réacteur | Conserver l’anneau et ses ancrages ; détailler les entrées de rampes et l’iris vu de près. Ne pas recouvrir la rosace au sol. |
| P1 | Storm Harbor : grues, treuils, conteneurs, caissons, pontons | Les quatre grues sont déjà retravaillées dans #923. La suite concerne surtout l’accastillage des premiers quais, les liaisons et le bois/métal. |
| P2 | Cargos, barges, stations extérieures et trafic aérien | Une silhouette intermédiaire par côté ; réduire les doublons en Low. N’ajouter un mesh que s’il reste identifiable à distance réelle. |
| P2 | Colonnes, roches extérieures, enseignes, garde-corps | Corriger les raccords vus à hauteur d’avatar ; reléguer les petites variantes hors caméra après lobby et dangers. |
| P1 | Lobby : portail, dalle d’exercice, panneaux et pylônes | L’activité suivante doit être lisible dès l’arrivée ; une seule destination dominante. Vérifier entrée, pratique et attente en FR/EN. |
| P2 | Lobby : sol modulaire, gradins, hologramme profil | Réduire les aplats brillants et mots décoratifs autour du parcours. Garder l’identité d’atelier, sans cacher le bouton suivant. |

## 2. Animation, réaction des personnages et effets

| Priorité | Animation ou effet | Amélioration et réception |
|---|---|---|
| P0 **démarré** | Révélation READY des cinq cartes | Le code lançait un grand disque à l’arrivée de la carte puis relançait à READY. Remplacer par des traits courts, propres à chaque arène, une fois par manche. |
| P0 | Météores : annonce, descente, impact et résidu | Évaluer silhouette et lecture de la zone à hauteur d’avatar. Rendre l’impact spectaculaire sans masquer le prochain saut ; le résidu n’est pas une menace active. |
| P0 | Bombes : charge, flash, anneau et fumée | Distinguer de l’impact météore par la cadence et la forme, y compris en Fusion Chaos. Préserver la destination de fuite au premier plan. |
| P0 | Lave : lèvre, croûte, contact et reflet | Bord qui monte clairement, appuis intacts lisibles. Vérifier le niveau Low avec caméra proche et hauteurs successives. |
| P0 | Effondrement et rétrécissement | Montrer préavis, perte de contact et vide par des formes distinctes. Nettoyer toute pièce décorative qui reste après son support. |
| P1 | Tornade, gel, choc de saut | Tornade : bord du vortex lisible ; gel : transition de mobilité lisible ; choc : privilégier l’onde au halo écran. |
| P1 | Blackout, gravité lunaire, accélération | Préserver le repérage des sols sans changer l’obscurité voulue. Utiliser un accent statique en mouvements réduits plutôt qu’un flash ou une secousse obligatoire. |
| P1 | Avatars et bots : démarrage, virage, arrêt, escalade | Examiner glissement des pieds et changement de plan. Garder les mêmes repères humains et bots ; ne pas substituer une pose décorative au mouvement physique. |
| P1 | Saut, réception, projection, chute et élimination | Rendre le contact visible avec pose et réaction courtes. Supprimer les gestes secondaires qui perturbent le saut suivant. |
| P1 | Sprint et dash ; portes et dalles de mobilité | Vrai départ/impact dans le sens du mouvement, traînée courte et franche. Aucune animation obligatoire pour interpréter l’action. |
| P1 | Volets de Tower Run, aiguillages et rampes Orbital | Début et fin correspondant à l’état physique. Le temps vu doit être le temps réel restant, pas celui d’une animation locale inventée. |
| P2 | Grues, réacteurs, antennes, eau et trafic | Favoriser une grande action par cadre. Vérifier repos, mouvement réduit, disparition d’un propriétaire et lieux éloignés de la caméra. |
| P2 | Victoire, podium, retour au lobby et spectateur | Garder les avatars dans le cadre, révélation rapide et revanche immédiatement lisible. Éviter les coupes décoratives qui bloquent la reprise. |

## 3. Éclairage, écrans et présentation Roblox

| Priorité | Élément | Amélioration et réception |
|---|---|---|
| P0 | HUD catastrophe : prochaine menace, timer, fusion | Hiérarchiser l’alerte, sa forme et sa durée dans une seule zone mobile ; garder place pour le joueur et les boutons. |
| P0 | Alertes à l’écran et direction de fuite | Tester chevauchement de deux menaces, parcours court et hors-champ. Aucune direction si aucun trajet vérifié. |
| P1 | Éclairage : direction, ombres courtes, exposition et brume | Garder les cinq profils du lot précédent. Tester séparation avatar/fond, Blackout seul et en fusion. Diminuer halo périphérique avant d’éclaircir l’ensemble. |
| P1 | Vote des cartes et briefing | Montrer une image en jeu et le choix tactique propre à chaque arène. Préserver petits écrans et libellés français sans abréviations opaques. |
| P1 | Départ, fenêtres d’aide et objectifs sur les dalles | Contrôler qu’une indication optionnelle ne reprend pas la place de l’alerte et que le premier palier apparaît sans tutoriel long. |
| P1 | Bilan, défaite, réussite et progression | Un résultat principal, puis sa cause et l’action suivante. Pas de confettis ou gros panneau pour une alerte, ni plusieurs messages pour la même récompense. |
| P2 | Boutique, inventaire et cosmétiques équipés | Aperçus lisibles sur fond neutre et animations optionnelles, sans cacher les accessoires réellement équipés. Cette passe ne change ni prix ni avantages. |
| P2 | Icône, miniatures, bande-annonce de la page Roblox | Produire à partir d’images **en jeu**. Priorité au duel visuel « avatar + danger + vraie voie », pas à un rendu de décor hors contexte. Pas de publication dans ce lot. |

## Premier lot : l’arrivée en arène

- Classic balaie le quadrillage ; Tower Run lève un accent au pied des
  ascensions ; Crossroads converge sur le carrefour ; Orbital fait
  glisser des traits près de la rosace ; Harbor anime ses marques de quai.
- Un seul déclenchement en READY par numéro de manche et arène ;
  aucune animation rejouée au chargement du décor ou au changement
  de qualité. Les éléments retardés sont invalidés à la sortie de READY.
- **Bas et mouvements réduits :** un trait immobile qui s’estompe.
  **Moyen/Élevé :** au plus 2/4 traits. Plus de disque géant plein écran.
  Hologramme de danger existant conservé sur ordinateur, pas ajouté au mobile.
- Aucune nouvelle lumière, texture, pièce permanente, collision,
  secousse ou attente. Aucun asset externe ajouté.

**Sources :** `MapBuilder`, `ArenaGroundArchitecture`,
`RemainingVisualNativeCensus`, `character-motion-polish`,
`bot-motion-polish`, `hazard-warning-visuals`, `result-survivors`,
`ArenaRevealArt` et le [plan graphique précédent](PLAN_GRAPHIQUE_CHAOS_SURVIVAL_2026-12-20.md).

**Ordre suivant :** comparer météores + bombes en High et Low sur la même
caméra ; reprendre les matériaux réellement visibles au premier saut ;
ensuite animation du personnage et présentation. Vérifier les cinq
premiers départs à 360 px, sous deux menaces et en mouvements réduits.
Distinguer preuve de code, capture Studio et mesure sur téléphone.

**Vérification du lot READY :** compilation Luau et assemblage Rojo.
Simulation de 120 combinaisons (arène, qualité, mouvements réduits,
taille) et du cycle READY : répétitions réseau, arrivée tardive de
l’arène, changement d’option, annulation et retrait du décor. Aucun
rendu natif Roblox ni FPS mesuré pour ce lot.
