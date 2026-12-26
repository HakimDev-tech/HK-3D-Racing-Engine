# Property Shift — Prototype P0

## Design lock

- Genre: 3D physics puzzle / experimentation.
- Camera: third-person.
- Interaction: ray-based property transfer.
- Art direction: stylized low-poly.
- Rendering: Godot 4 Compatibility renderer (OpenGL).
- Budget: strictly $0.
- Primary success criterion: the player keeps experimenting after understanding the objective.

## Interaction model

The device uses a two-click state machine, not click-and-hold:

1. Click a compatible object carrying a property to absorb it.
2. Aim at another compatible object and click again to transfer it.
3. Right-click discards the carried property.

This is intentionally more legible than trying to aim at a second target while holding the same mouse button.

## P0 properties

- Bounce: high physics-material restitution.
- Grip: high friction and strong damping. In P0 this means grip on sloped surfaces, not wall-climbing.
- Heavy: increased rigid-body mass.

Each object carries at most one special property. A transfer replaces the target's previous property. The source becomes neutral.

## Scope

Included:
- one test room;
- third-person CharacterBody3D controller;
- orbit camera;
- center-screen ray;
- absorb / transfer / cancel;
- four rigid-body cubes;
- simple HUD and keyboard/mouse controls.

Not included yet:
- final art or animations;
- sound design;
- save system;
- menus;
- progression;
- challenge-completion triggers;
- wall adhesion;
- additional properties;
- multiplayer.

## Acceptance tests

1. Player movement, jump, camera orbit and mouse capture work.
2. A ray can select only ShiftPhysicsObject instances.
3. Absorbing a property resets the source to neutral.
4. A second click transfers the carried property to the selected target.
5. Right-click cancels the carried property.
6. Bounce visibly changes collision response.
7. Heavy visibly changes mass and momentum response.
8. Grip reduces sliding and rotation on the ramp.
9. The project starts with the Compatibility renderer.
10. Test on the target PC; do not infer performance from editor hardware.

## Known implementation boundary

The first code pass creates the room procedurally at runtime to keep the project asset-free and easy to modify. It is a gameplay scaffold, not a polished or fully validated build.
