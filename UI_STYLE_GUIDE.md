# Valedorn UI style

The shared theme is `resources/ui/valedorn_theme.tres`. Use the theme on the root Control of new interfaces. Use the **Heading** and **Section** variations for Cinzel titles and the **Muted** variation for supporting copy. Source Sans 3 is the default body face. Native controls use bronze edges, square panels, visible focus, and restrained hover and press states.

| Role | Official color |
| --- | --- |
| Obsidian | `#171C1A` |
| Charcoal | `#262C27` |
| Antique Bronze | `#8F7954` |
| Muted Gold | `#C4AA76` |
| Ivory | `#E3DCCB` |
| Parchment | `#CDBB97` |

Class accent colors are Warrior `#975548`, Ranger `#54784D`, Magister `#517FA8`, and Hierophant `#8263A4`. Edit the accent and rarity maps in `scripts/ui/ui_style.gd`. Use class colors as details, with the universal colors for backgrounds and main text. The Health, Energy and XP meters are red, gold and green.

The fonts are packaged offline in `assets/ui/fonts/` with separate SIL OFL notices. The files are the official family distributions from Google Fonts. [Cinzel files](https://github.com/google/fonts/tree/main/ofl/cinzel) · [Source Sans 3 files](https://github.com/google/fonts/tree/main/ofl/sourcesans3)

Use 1920 × 1080 as the logical canvas. Use Containers for readable columns and scrolling on the inventory side. **HUD → Reduced Motion** turns off the menu opening fade. A future settings panel can call `ValHud3D.set_interface_scale()`. Icon artwork should be a transparent render and remain readable at small square sizes.
