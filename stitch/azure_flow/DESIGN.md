# Design System: The Fluid Sanctuary

## 1. Overview & Creative North Star
This design system departs from the rigid, grid-locked structures of traditional health trackers to embrace **"The Fluid Sanctuary."** This North Star prioritizes a sense of calm, renewal, and editorial sophistication. We treat the interface not as a utility, but as a digital ecosystem that mimics the properties of water: transparent, layered, and perpetually in motion.

To move beyond "standard" UI, we utilize intentional asymmetry, overlapping "glass" containers, and high-contrast typographic scales. By rejecting the cluttered density of typical data apps, we create a premium experience where breathing room (negative space) is as functional as the data itself.

---

## 2. Colors: Tonal Depth & The "No-Line" Rule
Our palette is rooted in the depth of the ocean, utilizing a spectrum of blues and aquas to create a refreshing atmosphere.

### The "No-Line" Rule
In this system, **1px solid borders are strictly prohibited for sectioning.** Static lines create visual "noise" that contradicts a calm aesthetic. Boundaries must be defined solely through:
- **Tonal Transitions:** A `surface-container-low` section sitting on a `surface` background.
- **Elevation through Color:** Using `surface-container-highest` to draw the eye to interactive modules.

### Surface Hierarchy & Nesting
Treat the UI as a series of physical layers—like stacked sheets of frosted glass.
- **Base Layer:** `surface` (#f7f9ff).
- **Secondary Content:** `surface-container-low` (#ecf4ff).
- **Interactive Modules:** `surface-container-highest` (#d5e4f6).
- **Floating Elements:** Use `primary_fixed` (#cde5ff) with a 60% opacity and a 20px backdrop-blur to create a "glassmorphism" effect that allows the background "water" patterns to bleed through.

### Signature Textures
Main CTAs and hero visualizations must use a linear gradient:
- **Primary Flow:** `primary` (#006195) to `primary_container` (#007aba) at a 135-degree angle. This provides a professional "soul" and depth that flat hex codes cannot achieve.

---

## 3. Typography: Editorial Authority
We pair **Manrope** (Display & Headlines) with **Plus Jakarta Sans** (Body & Labels) to balance modern geometric character with high-performance legibility.

- **The Display Scale:** Use `display-lg` (3.5rem) sparingly to highlight daily intake progress. It should feel authoritative and monumental.
- **The Body Scale:** `body-md` (0.875rem) serves as our workhorse. Ensure a generous line-height (1.6) to maintain the "calm" aesthetic.
- **Hierarchy through Contrast:** Pair a `headline-sm` with a `label-sm` in all-caps (0.05em tracking) for a sophisticated, editorial "caption" look that guides the user without shouting.

---

## 4. Elevation & Depth: Tonal Layering
Traditional drop shadows are often too "heavy" for a wellness context. We achieve hierarchy through **Tonal Layering.**

- **The Layering Principle:** Depth is achieved by "stacking" surface tiers. Place a `surface_container_lowest` card on a `surface_container_low` background to create a soft, natural lift.
- **Ambient Shadows:** For floating action buttons or critical modals, use a "Hydro-Shadow": `0px 20px 40px rgba(0, 97, 149, 0.08)`. This shadow is tinted with the primary blue, mimicking how light refracts through water.
- **The Ghost Border Fallback:** If a container requires definition against a complex background, use a **Ghost Border**: `outline-variant` (#bfc7d2) at **15% opacity**. Never use a 100% opaque border.

---

## 5. Components: Fluid Primitives

### Buttons
- **Primary:** Rounded `xl` (3rem) corner radius. Use the "Primary Flow" gradient. Text should be `label-md` in `on_primary`.
- **Secondary:** Transparent background with a `Ghost Border` and `primary` text.
- **Interaction:** On hover/press, the `surface_tint` should increase in intensity.

### The Intake Card (Custom Component)
- **Visuals:** Use a `surface_container_lowest` background.
- **Layout:** Asymmetric. Place the "amount" (`headline-lg`) in the top left and the "timestamp" (`label-sm`) in the bottom right. 
- **No Dividers:** Separate list items with a `1.4rem` (Spacing 4) vertical gap instead of lines.

### Inputs & Fields
- **Styling:** Use `surface_container_low` as the field fill. 
- **States:** On focus, the container transitions to `surface_container_high` with a 2px `primary` bottom-only indicator—resembling a water level.

### Progress Visualizations
- **The Wave:** Use the `secondary` (#00687b) and `tertiary` (#006a43) colors for secondary goals (e.g., electrolytes or minerals).
- **Shape:** All bars must have `full` (9999px) rounding to maintain the "organic" feel of the system.

---

## 6. Do’s and Don’ts

### Do:
- **Embrace White Space:** Use the `16` (5.5rem) spacing token for major section margins to create a "luxury" feel.
- **Use Subtlety:** Use `tertiary_fixed_dim` for "Success" states—it’s more organic and "spa-like" than a harsh bright green.
- **Layer Elements:** Allow "wave" background patterns to partially overlap with `surface_container` modules using transparency.

### Don’t:
- **Don't use pure black:** Use `on_surface` (#0e1d29) for all text to keep the contrast soft and readable.
- **Don't use hard corners:** Anything under `1rem` (DEFAULT) rounding is too aggressive for this system. Use `md` and `lg` for most containers.
- **Don't use dividers:** If the content feels messy, increase the spacing scale (e.g., move from `3` to `5`) rather than adding a line.