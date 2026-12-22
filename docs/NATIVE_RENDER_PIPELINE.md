# Chaos Survival · pipeline de rendu natif

## Ce qui change

- **Éclairage global :** le fichier Rojo fixe `LightingStyle = Realistic`,
  `GlobalShadows = true` et le tone mapper `Default`. Le moteur privilégie
  la distance d’affichage quand sa qualité baisse. Les scripts ne tentent
  plus d’écrire des réglages réservés à Studio. Les ombres solaires sont
  ajustées selon le niveau graphique local, sans ajouter de lampe ni de
  volume d’ombre.
- **Matériaux :** les quatre familles de matériaux approuvés conservent les
  quatre cartes couleur, normale, rugosité et métallicité, avec les fichiers
  et UV existants. Les matériaux natifs restent la solution de repli quand
  une source premium n’est pas chargée, est loin, ou que le budget est
  dépassé. Les décors émissifs et repères de danger gardent leur rôle :
  rien n’est plaqué uniformément sur leurs surfaces ou collisions.
- **Image :** les profils des cinq arènes, les réflexions d’environnement
  et la profondeur atmosphérique sont conservés. Le bloom a un seuil et
  une intensité plafonnés. La profondeur de champ est limitée à l’arrière-plan
  du hall et des résultats sur ordinateur, qualité haute. Ni flou d’action,
  ni effet supplémentaire plein écran pendant la vraie manche.
- **Priorités :** une transition de hall est annulée avant que le contrôleur
  de manche gère la brume, l’exposition et les reflets. L’ordre des états
  de manche empêche un ancien état d’écraser la scène active. Blackout,
  y compris en deuxième position, garde sa courbe de luminosité et ses
  ombres, sans bloom. Les couleurs tactiques, les dégâts et les chemins
  physiques ne changent pas.
- **Coût :** à la première pression mobile, le bloom se réduit et les
  nuages optionnels/rayons s’effacent ; à pression élevée le bloom se
  coupe. Les ombres passent en mode léger sous forte charge, sauf
  Blackout. Le brouillard et le retour matériau de secours restent.
  Aucune boucle de rendu ou texture supplémentaire.

## Ce que Roblox contrôle

Le niveau Realistic, les matériaux et les réflexions natives ne sont ni
un éclairage d’image HDRI importée ni un ray tracing par objet. Le
tone mapper Default est celui du moteur, pas une courbe ACES personnalisée.
Ce projet n’a pas accès aux passes de profondeur/vélocité/historique du
moteur pour imposer TAA, flou vectoriel, ombres de contact en espace écran
ou reflets par lancer de rayons. Le rendu n’ajoute pas de flou global en
guise de remplacement. Aucun skybox HDRI n’a été importé ; toute future
image de ciel doit avoir une provenance et un asset Roblox approuvé.

## Vérification avant publication

1. Vérifier le fichier exporté Rojo : service Lighting, style Realistic,
   un seul ColorGradingEffect de base, quatre familles et cartes PBR.
2. En jeu, comparer la même caméra dans chaque arène (hall, READY,
   manche, résultats), en particulier liseré des plateformes, marches,
   cônes de danger et relief des métaux à contre-jour.
3. Rejouer Blackout seul puis en deuxième position, et RisingLava, sur
   qualité basse et haute. Vérifier que le sol reste lisible et que les
   signes lumineux ne débordent pas sur leur limite.
4. Capturer sur ordinateur et Android des parcours identiques, avec
   résolution/FPS et P95 des temps d’image. Ne pas déduire une amélioration
   GPU d’un build ou d’un audit statique. La simulation de transitions
   et les vérifications de source ne remplacent pas cette étape.

Références : [éclairage global](https://create.roblox.com/docs/environment/lighting),
[post-traitement natif](https://create.roblox.com/docs/environment/post-processing-effects),
[cartes PBR](https://create.roblox.com/docs/art/modeling/texture-specifications).
