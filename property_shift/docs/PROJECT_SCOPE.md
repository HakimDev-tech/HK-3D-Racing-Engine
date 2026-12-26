# Property Shift — Prototype initial

## Objectif

Construire un prototype solo 3D centré sur l'expérimentation physique. Le joueur absorbe une propriété physique d'un objet et la transfère à un autre objet à l'aide d'un rayon.

## Contraintes techniques

- Budget : 0.
- Cible initiale : Windows 10 x64.
- Matériel de référence : Intel Core i3-4130, Intel HD Graphics 4400, 10 Go de RAM.
- Moteur : Godot 4.x Standard.
- Renderer : Compatibility (OpenGL).
- Langage : GDScript.
- Direction artistique : stylisée, géométrie simple, matériaux sobres.
- Dépendances et assets externes : aucun pour le premier prototype.

## Boucle d'interaction

1. Viser un objet coloré.
2. Clic gauche : absorber sa propriété ; l'objet source devient neutre.
3. Viser un autre objet.
4. Clic gauche : transférer la propriété ; la propriété spéciale précédente de la cible est remplacée.
5. Clic droit : décharger la propriété transportée.
6. R : réinitialiser la salle.

## Propriétés du prototype

- Rebond : restitution physique élevée.
- Adhérence : friction et amortissement élevés.
- Poids : masse multipliée.
- Neutre : comportement standard.

## Contrôles

- ZQSD / WASD : déplacement selon la disposition physique du clavier.
- Souris : caméra orbitale.
- Espace : saut.
- Clic gauche : absorber / transférer.
- Clic droit : décharger.
- R : réinitialiser la salle.
- Échap : libérer / reprendre la souris.

## Critères de validation

- Le projet s'ouvre avec le renderer Compatibility.
- Le personnage se déplace, saute et tourne avec la caméra.
- Le rayon sélectionne les objets interactifs.
- Une absorption neutralise la source.
- Un transfert applique la propriété à la cible.
- Le reset restaure positions et propriétés initiales.
- Le jeu reste jouable à 30 FPS ou plus sur le PC cible.

## Hors périmètre de cette première livraison

- Progression complète et niveaux.
- Sauvegarde.
- Audio final.
- Animations avancées.
- Modèles Blender spécifiques.
- Effets visuels coûteux.
- Menus et système de paramètres.
- Optimisation finale avant mesures réelles.

Le prototype doit être testé sur le matériel cible avant d'ajouter du contenu ou d'augmenter la complexité visuelle.
