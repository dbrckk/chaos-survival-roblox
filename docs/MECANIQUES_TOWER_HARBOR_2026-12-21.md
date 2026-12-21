# Deux arènes qui ne se jouent pas pareil

## Tower Run : les quatre ascenseurs donnent accès au parcours

Les dalles cyan ne sont plus au pied de la plateforme haute qu’elles
n’atteignaient pas. Chacune vise maintenant le vrai premier palier de sa
tour. Elle lance le personnage une seule fois : le joueur garde ses
commandes en l’air. À pied, le même palier reste accessible normalement.
Le rythme des ponts et leurs règles de fermeture ne changent pas.

Le serveur calcule l’impulsion vers le vrai palier, en tenant compte de
sa position pendant un rétrécissement et de la gravité appliquée au
personnage. Il refuse un contact hors dalle ou un palier qui perd sa
collision. Humains et bots utilisent le même calcul. En survoltage, le
point visé va un peu plus loin sur la même surface sans hausser l’arc.
Les dalles rétrécissent horizontalement avec le parcours ; un habillage
détaillé bouge avec la dalle ou laisse place au repli natif s’il ne tient
plus sur sa surface.

## Storm Harbor : deux dalles pour charger, une autre pour dépenser

Le délai reste de 14 secondes après la première dalle. Pendant ce délai,
les trois autres montrent « 2e DALLE » uniquement au joueur concerné.
La seconde dalle charge le bonus sans pouvoir le consommer, même si
plusieurs contacts arrivent ou si le joueur reste sur place. Les autres
dalles indiquent alors « BONUS PRÊT ». Le survoltage global ne dépense
toujours pas la charge personnelle. Pas de nouveau gain, prix ni achat.

Le texte est posé sur les dalles existantes, en français et en anglais.
Il ne s’ajoute pas au HUD ni aux alertes de danger. Le délai expire via
le flux de manche déjà utilisé, sans nouvelle boucle.

## Vérification

- Assemblage Rojo et compilation Luau.
- 2 400 trajectoires calculées, avec les définitions de Tower Run,
  quatre échelles, cinq gravités fixes, plusieurs points dans chaque dalle
  et avec ou sans survoltage. Les volumes des plateformes et ponts sont
  utilisés pour contrôler le dégagement dans ce modèle.
- 48 contacts invalides et 316 combinaisons de charge et d’utilisation
  Harbor vérifiés dans Luau.
- La simulation ne remplace pas un saut Roblox avec un avatar réel :
  contrôler la prise en main, les transitions de gravité et les
  retours visuels sur téléphone avant une publication.
