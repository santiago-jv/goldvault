---
trigger: glob
globs:
  - "lib/screens/**"
  - "lib/widgets/**"
  - "lib/theme/**"
---

# UI Language, Apple Design & Responsive Layout Rules (`goldvault`)

Canonical handbook: [`docs/DESIGN_SYSTEM.md`](../../docs/DESIGN_SYSTEM.md).

1. **Language Separation**:
   - **100% Spanish** for all visible UI labels, buttons, empty states, SnackBars, tooltips, and validation hints.
   - **100% English** for Dart identifiers, class/method names, comments, and tests.

2. **Design System Consistency & Anti-Drift**:
   - Use `GVColors.of(context)` (`ThemeExtension<GVColors>`), `GVTxt.*`, `GVSpacing.*`, `GVRadius.*`, and primitives from `lib/design_system/` (`GVCard`, `GVPillButton`, `GVChip`, `GVSegmentedControl`, `GVTextField`, `GVSquircleIcon`, `GVPillBadge`, `GVListRow`, `GVToggleRow`, `showGVSheet`, `GVSheetContainer`, `showGVConfirmDialog`, `GVDialogFrame`, `showGVToast`, `captureGVToastHandle`, `GVEmptyState`, `GVSkeleton`).
   - NEVER introduce raw `Color(0x...)`, `TextStyle(`, `showModalBottomSheet(`, `AlertDialog(`, `ChoiceChip(`, `Chip(`, `TextField(`, `ScaffoldMessenger`, or numeric `BorderRadius.circular(<n>)` outside `lib/theme/` and `lib/design_system/` (enforced by `test/domain_enums_and_architecture_test.dart`).
   - Use `tabular: true` for all monetary figures and balances.
   - Honor `MediaQuery.disableAnimationsOf(context)` on all transitions, skeletons, and charts.

3. **Accessibility & 360px Mobile Responsive Guarantee**:
   - Maintain WCAG AA contrast (`>= 4.5:1`) for `txt`, `mut`, and `tertiary` against `bg` and `card` (enforced by `test/design_system_responsive_test.dart`).
   - Expose Spanish `Semantics` labels and `Tooltip`s on icon-only controls, KPI cards, charts, and nav tabs.
   - Never place unbounded `Text` widgets side-by-side inside a `Row` without `Expanded` / `Flexible` / `FittedBox(fit: BoxFit.scaleDown)`.
   - Guard long account names, space names, and large COP amounts with `maxLines: 1, overflow: TextOverflow.ellipsis` or `FittedBox`.
   - Verify no `RenderFlex` overflows occur at `360.0px`, `390.0px`, and `1280.0px` in both Light & Dark themes with `TextScaler.linear(1.3)`.

4. **Platform-Safe Links & Native Features**:
   - Open all external URLs via `openExternalLink(...)` (`lib/widgets/open_link.dart`) so web popups and clipboard fallbacks work reliably.
   - Gate native Android notification listener UI strictly behind `state.supportsBankNotifications`.
