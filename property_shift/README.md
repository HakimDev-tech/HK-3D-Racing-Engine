# Property Shift

Prototype de jeu de puzzle physique 3D construit avec Godot et GDScript.

## Ouvrir le projet

1. Ouvrir Godot.
2. Importer le projet en sélectionnant ce dossier.
3. Vérifier que le renderer est **Compatibility** dans Project Settings > Rendering > Renderer.
4. Lancer `scenes/main.tscn`.

## Commandes

| Action | Contrôle |
|---|---|
| Déplacement | ZQSD / WASD |
| Caméra | Souris |
| Saut | Espace |
| Absorber / transférer | Clic gauche |
| Décharger | Clic droit |
| Réinitialiser | R |
| Libérer la souris | Échap |

## Structure

- `scenes/main.tscn` : scène principale.
- `scripts/main.gd` : construction de la salle, HUD et reset.
- `scripts/player_controller.gd` : déplacement et caméra.
- `scripts/physics_object.gd` : objets et propriétés physiques.
- `scripts/property_device.gd` : rayon et transfert.

## Notes

La salle et les objets sont construits par code : aucun asset externe n'est requis. Le projet utilise le renderer Compatibility pour viser du matériel graphique ancien. Les performances doivent être mesurées sur le PC cible.
