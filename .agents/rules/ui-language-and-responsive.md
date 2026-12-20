---
trigger: glob
globs:
  - "lib/screens/**"
  - "lib/widgets/**"
  - "lib/theme/**"
---

# UI Language, Apple Design & Responsive Layout Rules (`goldvault`)

1. **Language Separation**:
   - **100% Spanish** for all visible UI labels, buttons, empty states, SnackBars, tooltips, and validation hints.
   - **100% English** for Dart identifiers, class/method names, comments, and tests.

2. **Apple Design System Consistency**:
   - Use `GVColors.of(context)`, `GVTxt.*`, `GVRadius.*`, and primitives from `lib/widgets/gv_components.dart` (`GVCard`, `GVPillButton`, `GVSegmentedControl`, `GVTextField`, `GVSquircleIcon`, `GVPillBadge`).
   - Use `tabular: true` for all monetary figures and balances.
   - Honor `MediaQuery.disableAnimationsOf(context)` on all transitions and charts.

3. **360px Mobile Responsive Guarantee**:
   - Never place unbounded `Text` widgets side-by-side inside a `Row` without `Expanded` / `Flexible` / `FittedBox(fit: BoxFit.scaleDown)`.
   - Guard long account names, space names, and large COP amounts with `maxLines: 1, overflow: TextOverflow.ellipsis` or `FittedBox`.
   - Verify no `RenderFlex` overflows occur in widget tests at `360.0px`, `390.0px`, and `1280.0px`.

4. **Platform-Safe Links & Native Features**:
   - Open all external URLs via `openExternalLink(...)` (`lib/widgets/open_link.dart`) so web popups and clipboard fallbacks work reliably.
   - Gate native Android notification listener UI strictly behind `state.supportsBankNotifications`.
