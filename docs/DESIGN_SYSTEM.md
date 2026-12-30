# GoldVault Design System (`docs/DESIGN_SYSTEM.md`)

> Single source of truth for GoldVault's visual language, `ThemeExtension` tokens, UI primitives, accessibility standards, Spanish microcopy, and anti-drift guardrails.

GoldVault adapts best practices from **Apple Human Interface Guidelines**, **Material Design 3** (`ThemeExtension` token architecture), **Shopify Polaris** (forms, empty states, microcopy), **IBM Carbon** (accessibility & spacing discipline), and **Figma anti-drift governance** — while keeping a calm, minimalist fintech aesthetic with **zero extra UI dependencies**.

---

## 1. Token Architecture (`lib/theme/gold_theme.dart`)

### `GVColors` (`ThemeExtension<GVColors>`)
Registered inside `GoldTheme.light` and `GoldTheme.dark`. Always access via `GVColors.of(context)` (which safely falls back to brightness when a test mounts a plain `MaterialApp`). Supports smooth theme transitions via `lerp`.

| Category | Tokens | Usage |
| :--- | :--- | :--- |
| **Surfaces** | `bg`, `card`, `card2`, `navGlass`, `glassBorder`, `glassInnerHighlight` | Page canvas, Bento cards, inset controls, floating glass dock |
| **Text** | `txt`, `mut`, `tertiary`, `placeholder` | Primary, secondary, caption/eyebrow, input hints (WCAG AA >= 4.5:1 verified) |
| **Borders** | `line`, `lineStrong` | Hairline dividers and control outlines |
| **Accents** | `acc`, `acc2`, `ink`, `green`, `red`, `amber`, `blue` | Monochrome primary action + restrained Apple semantic accents |
| **Semantic Pairs** | `positiveBg`/`positiveBorder`, `negativeBg`/`negativeBorder`, `warningBg`/`warningBorder`, `infoBg`/`infoBorder`, `accentBg`/`accentBorder` | Subtle tints for badges, banners, movement icons, danger buttons |
| **States** | `hoverOverlay`, `pressedOverlay`, `focusRing` | Hover tint, press feedback, keyboard focus outline |
| **Specialized** | `anodizedTop`/`Mid`/`Bottom`/`Border`, `darkButtonBg`/`Fg`, `googleButtonBg`/`Fg`/`Border`, `splashBadgeBg`/`Border`, `splashMarkFg`, `toastBg`/`Fg`, `googleRed`/`Yellow`/`Green`/`Blue` | Brand marks, splash emblem, anodized surfaces, floating toasts |

### Closed Scales
- **`GVSpacing`**: `xxs=4`, `xs=6`, `sm=10`, `s12=12`, `s14=14`, `md=16`, `lg=20`, `s24=24`, `xl=28`, `xxl=36` + `screenPadding`, `homePadding`, `cardPadding`, `sheetPadding`.
- **`GVRadius`**: `xs=8`, `squircle=11`, `control=12`, `md=14`, `card=16`, `bento=18`, `xl=24`, `sheet=28`, `pill=999`.
- **`GVTxt`**: 8-tier hierarchy (`display`, `h1`, `h2`, `h3`, `body`, `sm`, `xs`, `xs2`). Always pass `tabular: true` for monetary amounts and balances.
- **`GVMotion`**: `fast` (160ms), `medium` (280ms), `slow` (480ms), `chart` (620ms), `snappySpring`. Always honor `MediaQuery.disableAnimationsOf(context)`.

---

## 2. Canonical Primitives (`lib/design_system/`)

Import via `lib/design_system/design_system.dart` (or legacy barrel `lib/widgets/gv_components.dart`).

| Primitive | File | Replaces | Purpose |
| :--- | :--- | :--- | :--- |
| `GVCard` | `gv_surfaces.dart` | Raw bordered `Container` | Elevated Bento surface with optional `anodized` and `semanticLabel` |
| `GVSquircleIcon` | `gv_surfaces.dart` | Manual icon boxes | Consistent squircle icon tiles |
| `GVPillBadge` | `gv_surfaces.dart` | Manual status pills | Status, bank, FX, and cycle tags |
| `GVSectionHeader` | `gv_surfaces.dart` | Manual header rows | Eyebrow + title + optional trailing action |
| `GVListRow` / `GVToggleRow` | `gv_surfaces.dart` | Duplicated settings rows, raw `Switch` | Settings/cycle rows and adaptive switches |
| `GVPillButton` | `gv_buttons.dart` | Custom buttons | `primary`, `dark`, `secondary`, `danger` full-capsule CTAs |
| `GVChip` | `gv_buttons.dart` | `ChoiceChip`, `Chip`, `_selectPill` | `choice`, `filter`, and deletable `tag` capsule chips |
| `GVSegmentedControl<T>` | `gv_buttons.dart` | Custom tab toggles | Sliding thumb switcher with accessible `selected` roles |
| `GVMonthStepper` | `gv_buttons.dart` | Manual month headers | Accessible `< Mes Año >` selector with tooltips |
| `GVTextField` | `gv_inputs.dart` | Raw `TextField` | Label, helper, inline `errorText`, focus ring, multiline, and `isDisplayAmount` |
| `showGVSheet` / `GVSheetContainer` | `gv_sheets.dart` | `showModalBottomSheet` | Uniform `GVRadius.sheet`, drag handle, `maxWidth: 520`, safe area, reduced motion |
| `showGVConfirmDialog` / `showGVFormDialog` / `GVDialogFrame` | `gv_dialogs.dart` | `AlertDialog` | Standard & destructive confirmations + inline creation dialogs |
| `showGVToast` / `captureGVToastHandle` | `gv_feedback.dart` | `ScaffoldMessenger.of` | Semantic floating toast (`info`, `success`, `error`, `warning`) |
| `GVEmptyState` | `gv_feedback.dart` | Ad hoc empty cards | Icon + title + optional subtitle/CTA |
| `GVSkeleton` / `GVSkeletonBox` | `gv_feedback.dart` | Bare spinners | Zero-dependency pulsing loading placeholders |
| `GVSyncBanner` | `gv_feedback.dart` | — | Offline / pending cloud write recovery strip |
| `GVGlassDock` | `gv_navigation.dart` | — | Floating Apple HIG glass capsule dock with double specular border |
| `GVMovementRow` | `gv_navigation.dart` | — | Swipeable movement row with undo toast and `Semantics` summary |

---

## 3. Accessibility & Responsive Rules

1. **Contrast**: `txt`, `mut`, and `tertiary` MUST achieve **>= 4.5:1** contrast against both `bg` and `card` in light and dark modes (enforced in `test/design_system_responsive_test.dart`).
2. **Keyboard & Focus**: Use `GVSpringTap`, `GVTextField`, `GVPillButton`, `GVChip`, and `GVSegmentedControl`, which include keyboard activation (`ActivateIntent`) and visible `c.focusRing` highlights on Web/Desktop.
3. **Semantics & Tooltips**: Every icon-only control, KPI card, chart, and navigation tab must expose a clear Spanish `Semantics` label or `Tooltip`.
4. **360px & Text Scaling**: Zero `RenderFlex` overflows across `360x780`, `390x844`, and `1280x800` in Light & Dark modes at `TextScaler.linear(1.3)`.
5. **Reduced Motion**: Every transition, spring, shimmer, and chart animation must respect `MediaQuery.disableAnimationsOf(context)`.

---

## 4. Spanish Microcopy Guidelines

- **Buttons**: Short, clear action verbs (`Guardar movimiento`, `Crear cuenta`, `Eliminar`, `Entendido`, `Reintentar`).
- **Empty States**: State neutrally what is missing + optional next step (`Aún no has definido metas de ahorro.` / `Sin gastos registrados este mes.`).
- **Errors**: Tell the user what went wrong and how to fix it (`Ingresa un monto válido en pesos, por ejemplo 25.000.`). Never expose raw stack traces.
- **Financial Clarity**: Keep canonical labels consistent with [.agents/rules/financial-business-rules.md](../.agents/rules/financial-business-rules.md) (`Disponible real`, `Libre al cierre`, `Saldo líquido`, `Deuda total`, `Cajita / Bolsillo`).

---

## 5. Anti-Drift Guardrails

Automated static tests in `test/domain_enums_and_architecture_test.dart` **fail CI** if any code outside `lib/theme/` or `lib/design_system/` introduces:
- Literal `Color(0x...)` hex colors (outside `lib/theme/`).
- Raw `TextStyle(` constructors (outside `lib/theme/`).
- Direct `showModalBottomSheet(` or `AlertDialog(` calls.
- Raw `ChoiceChip(`, `Chip(`, or `TextField(` widgets.
- Direct `ScaffoldMessenger` calls.
- Hardcoded numeric `BorderRadius.circular(<n>)` or `Radius.circular(<n>)` values.
