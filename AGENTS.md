# UI Design Rules — Minimalist, Non-Verbal First

## Core Principle
Show, don't tell. The UI must feel like a premium native app, NOT documentation or a tutorial.
If an icon, position, or state already communicates meaning, DO NOT add visible text.

## Hard Label Budget (Strict)
1. Max 1 primary label per card/section.
2. Max 4–6 words per empty state. Never add explanatory sub-sentences.
3. NO subtitles/descriptions inside theme toggles, segmented controls, dropdowns, or mode pickers.
   - BAD: "Light Mode — Clean, bright interface"
   - GOOD: "Light" (icon + label only)
4. NO redundant badges:
   - Do not add "TODAY" next to "Daily Focus"
   - Do not add "WEEKLY" next to weekly metrics
   - Do not add "DARK" badge inside a menu where Dark Mode already has a checkmark
5. NO filler headers like "Live Metrics", "Overview", "Details" unless it is a primary page title.
6. NO micro-copy explaining what a standard UI control does.
7. Use `aria-label` / `title` / `Semantics` / `Tooltip` for accessibility — not visible text.

## Architecture Rule
- Never create a `subtitle` or `badge` prop unless explicitly requested in the feature spec.

## Visual Language
- Icons > text labels for secondary actions.
- Use spacing, contrast, and hierarchy instead of boxes and pills around everything.
- Avoid "badge soup": remove decorative pills with no interaction.
- Active state must be shown via color/icon/stroke, not extra text.

## Empty States
- 1 icon + 1 short line (max 4 words) + 1 action button. Nothing else.

## Review Rule
Before returning code, audit all rendered strings and delete at least 40% of non-essential text.
