# Property Shift

Prototype de jeu de puzzle physique 3D construit avec Godot 4 et GDScript.

## Ouvrir le projet

1. Ouvrir Godot.
2. Importer le projet en sélectionnant le dossier `property_shift`.
3. Vérifier que le renderer est **Compatibility** dans Project Settings > Rendering > Renderer.
4. Lancer le projet avec F5.

## Commandes

| Action | Contrôle |
|---|---|
| Déplacement | Flèches directionnelles |
| Caméra | Souris |
| Saut | Espace |
| Absorber / transférer | X |
| Décharger la propriété transportée | Z |
| Réinitialiser | R |
| Libérer / reprendre la souris | Échap |

La caméra est indépendante de l'orientation du personnage. Le réticule au centre de l'écran indique la direction du rayon. Un objet expérimental ciblé est surligné ; le HUD indique son nom, sa propriété et l'action disponible. Le rayon s'arrête sur le premier collider rencontré et signale les obstacles.

## Défis guidés

1. Transférer REBON de BounceCube vers TargetCube.
2. Transférer ADHÉRENCE de GripCube vers BounceCube.
3. Transférer POIDS de HeavyCube vers GripCube.

Après les trois défis, le laboratoire reste ouvert pour l'expérimentation libre. R restaure les objets, leurs vitesses et propriétés, l'appareil, la cible et la progression.

## Structure

- `scenes/main.tscn` : scène principale.
- `scripts/main.gd` : salle, HUD, défis et reset.
- `scripts/player_controller.gd` : déplacement, caméra et contrôles.
- `scripts/physics_object.gd` : objets, propriétés et feedback visuel.
- `scripts/property_device.gd` : ciblage, rayon et transfert.

## Notes techniques

La salle et les objets sont construits par code : aucun asset externe n'est requis. Le renderer Compatibility, les matériaux PBR simples, les matériaux émissifs et le glow modéré visent le matériel ancien. Le renderer Compatibility ne fournit pas l’ensemble des effets screen-space des rendus Forward+/Mobile : SSAO/SSIL/SSR ne sont donc pas promis ici. Les ombres dynamiques sont volontairement limitées pour préserver les performances sur Intel HD Graphics 4400. Aucun FPS ni résultat visuel ne peut être garanti sans exécution et mesure sur la machine cible. Les propriétés sont appliquées via PhysicsMaterial et les paramètres de masse/amortissement des RigidBody3D. Les transferts valident la cible au moment de l'action, refusent les objets neutres à l'absorption, la source d'origine et les obstacles. Les performances et le comportement doivent encore être validés sur le PC cible ; aucun objectif de FPS n'est considéré comme atteint avant mesure.
