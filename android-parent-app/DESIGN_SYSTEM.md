# Al Omrabi Parent App — Crimson Rebuild

## Direction
The previous UI composition is retired. Keep the established crimson identity, but rebuild layout, hierarchy, navigation, component behavior and motion around a parent-first workflow.

## Visual language
- Brand: original deep crimson palette (do not recolor).
- Foundation: warm off-white canvas, clear white surfaces, restrained warm neutrals.
- Typography: existing embedded IBM Plex Sans Arabic.
- Cards: use fewer, larger, more intentional surfaces; student identity is a primary dossier card, not a generic dashboard tile.
- Data: status colors remain semantic; crimson is reserved for brand and primary actions.
- RTL: all hierarchy and touch targets must be designed for Arabic-first use.

## Interaction and motion
- Student selection uses a horizontal pager with a clear active state and subtle depth.
- Bottom navigation uses a moving linear marker and animated icon state, not repeated rounded pills.
- Screen transitions should feel directional and purposeful; use spring motion for selection and restrained fades/slides for content.
- Pull-to-refresh remains available on the dashboard.
- Avoid looping decoration, gratuitous bouncing, and animation that delays access to information.

## Protected behavior
Do not alter authentication, activation, encrypted session storage, parent-child data isolation, backend RPC/API contracts, notification behavior, app lock, biometric checks, fee visibility rules, or report submission logic.
