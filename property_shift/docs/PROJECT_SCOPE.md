# Property Shift — prototype jouable P0+

## Objectif

Construire un jeu solo 3D d'expérimentation physique. Le joueur absorbe une propriété physique d'un objet et la transfère à un autre à l'aide d'un rayon.

## Contraintes techniques

- Budget : 0.
- Cible initiale : Windows 10 x64.
- Matériel de référence : Intel Core i3-4130, Intel HD Graphics 4400, 10 Go de RAM.
- Moteur : Godot 4.x Standard.
- Renderer : Compatibility.
- Langage : GDScript.
- Direction artistique : stylisée low-poly, géométrie simple et matériaux lisibles.
- Dépendances et assets externes : aucun.

## Boucle d'interaction

1. Orienter la caméra à la souris et placer le réticule sur un objet.
2. X : absorber la propriété ; l'objet source devient neutre.
3. Viser un autre objet.
4. X : transférer la propriété ; la propriété spéciale précédente de la cible est remplacée.
5. Z : décharger la propriété transportée.
6. R : réinitialiser la salle et les défis.

## Contrôles

- Flèches directionnelles : déplacement relatif à l'orientation horizontale de la caméra.
- Souris : caméra orbitale indépendante de la rotation du personnage.
- X : absorber / transférer.
- Z : décharger.
- Espace : saut.
- R : réinitialiser.
- Échap : libérer / reprendre la souris.

## Propriétés

- Rebond : restitution physique élevée.
- Adhérence : friction et amortissement élevés.
- Poids : masse augmentée.
- Neutre : comportement standard.

Chaque propriété dispose d'une couleur, d'un anneau et d'un noyau lumineux. La cible visée est surlignée. Le rayon et son point d'impact changent de couleur selon la propriété transportée.

## Défis guidés

1. Transférer REBON de BounceCube vers TargetCube.
2. Transférer ADHÉRENCE de GripCube vers BounceCube.
3. Transférer POIDS de HeavyCube vers GripCube.

Les défis vérifient la source, la cible et la propriété attendues. Une fois terminés, le laboratoire passe en expérimentation libre. Le reset restaure positions, propriétés et progression.

## Validation requise sur le PC cible

- Le projet s'ouvre avec le renderer Compatibility.
- Les flèches déplacent le personnage sans faire tourner la caméra.
- La souris contrôle la caméra.
- Le réticule, le surlignage et le rayon indiquent la cible.
- X absorbe et transfère ; Z décharge.
- Les trois défis se valident dans l'ordre.
- R restaure l'état initial.
- Mesurer les FPS et vérifier une expérience stable sur Intel HD 4400.

Les changements visuels restent géométriques et sans post-traitement coûteux. Les performances ne sont pas considérées comme validées avant mesure réelle.
