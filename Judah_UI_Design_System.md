# Judah — UI & Design System Specification

**Audience:** Implementing model / developer. This is the visual companion to the *Flutter + SQLite Implementation Guide*. It defines the **design language**: color, typography, spacing, elevation, the full **component library** (buttons, navigation, chips, cards, inputs), **iconography**, **motion**, and **screen-by-screen layouts**. All tokens are given as concrete values and as Flutter `ThemeData`/`ColorScheme` so they drop into `core/theme/`.

**Design intent:** Judah is a calm, confident, money-aware tool for a shop owner using it dozens of times a day. The look is **clean, high-contrast, and fast to scan** — big readable numbers, clear status colors (paid / low / owed), generous tap targets, and restrained motion. Brand feel: **emerald green (growth, money, trust) + a warm gold accent (value)**, on soft off-white surfaces.

---

## 1. Color system

### 1.1 Brand & accent

| Token | Hex | Use |
|---|---|---|
| `primary` | `#1B7A43` | Brand green — primary buttons, active nav, key actions |
| `primaryDark` | `#115E33` | Pressed states, gradients |
| `primaryBright` | `#2A9D58` | Highlights, chart lines |
| `primaryContainer` | `#D7F0E1` | Tonal buttons, selected nav pill, soft backgrounds |
| `primaryTint` | `#EFF8F2` | Section backgrounds, hover |
| `accent` | `#E0A02E` | Gold accent — value highlights, small CTAs, stars |
| `accentContainer` | `#FBEFD3` | Accent chip background |

### 1.2 Semantic / status (drives the whole app's meaning)

| Token | Hex | Meaning across the app |
|---|---|---|
| `success` | `#1E8E5A` | **Paid** sale · **In-stock** · positive profit |
| `warning` | `#E0A02E` | **Low stock** · **Partial** payment |
| `danger` | `#D14343` | **Credit owed** · **Out of stock** · negative profit |
| `info` | `#2F77C2` | Neutral info, links, secondary stats |
| `successBg` | `#E2F3EA` | Tinted background for success chips |
| `warningBg` | `#FBEFD3` | Tinted background for warning chips |
| `dangerBg` | `#FBE4E4` | Tinted background for danger chips |

> **Consistency rule:** these three status colors (green/amber/red) mean the same thing everywhere — payment state, stock state, and profit direction. Never reuse them decoratively.

### 1.3 Neutrals — Light theme

| Token | Hex | Use |
|---|---|---|
| `background` | `#F6F8F6` | App scaffold background (warm off-white, faint green) |
| `surface` | `#FFFFFF` | Cards, sheets, app bar |
| `surface2` | `#EEF2EE` | Inset areas, disabled fills, dividers' fill |
| `border` | `#E1E6E1` | Card borders, dividers, input outlines |
| `textStrong` | `#16201A` | Balances, headings, primary numbers |
| `textBody` | `#2E3A32` | Body text |
| `textMuted` | `#647067` | Secondary labels, captions |
| `textFaint` | `#97A29A` | Placeholders, disabled text |

### 1.4 Neutrals — Dark theme

| Token | Hex |
|---|---|
| `background` | `#0E1411` |
| `surface` | `#16201A` |
| `surface2` | `#1E2A22` |
| `border` | `#2A382F` |
| `textStrong` | `#EAF1EC` |
| `textBody` | `#D2DCD6` |
| `textMuted` | `#9DABA1` |
| `primary` (lightened) | `#3FB570` |
| `accent` (lightened) | `#EEBE5E` |

### 1.5 Flutter implementation

`core/theme/app_colors.dart`:

```dart
import 'package:flutter/material.dart';

class AppColors {
  // Brand
  static const primary        = Color(0xFF1B7A43);
  static const primaryDark    = Color(0xFF115E33);
  static const primaryBright  = Color(0xFF2A9D58);
  static const primaryContainer = Color(0xFFD7F0E1);
  static const primaryTint    = Color(0xFFEFF8F2);
  static const accent         = Color(0xFFE0A02E);
  static const accentContainer= Color(0xFFFBEFD3);

  // Status
  static const success = Color(0xFF1E8E5A);
  static const warning = Color(0xFFE0A02E);
  static const danger  = Color(0xFFD14343);
  static const info    = Color(0xFF2F77C2);
  static const successBg = Color(0xFFE2F3EA);
  static const warningBg = Color(0xFFFBEFD3);
  static const dangerBg  = Color(0xFFFBE4E4);

  // Neutrals (light)
  static const background = Color(0xFFF6F8F6);
  static const surface    = Color(0xFFFFFFFF);
  static const surface2   = Color(0xFFEEF2EE);
  static const border     = Color(0xFFE1E6E1);
  static const textStrong = Color(0xFF16201A);
  static const textBody   = Color(0xFF2E3A32);
  static const textMuted  = Color(0xFF647067);
  static const textFaint  = Color(0xFF97A29A);
}
```

`core/theme/app_theme.dart` (extends the build guide's `AppTheme`):

```dart
import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppTheme {
  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      surface: AppColors.surface,
      error: AppColors.danger,
      brightness: Brightness.light,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      fontFamily: 'Inter',
      textTheme: AppType.textTheme,            // see Section 2
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border),
        ),
        margin: EdgeInsets.zero,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textStrong,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
        ),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.border, thickness: 1, space: 1),
    );
  }
  // static ThemeData get dark => ... (mirror with Section 1.4 values)
}
```

---

## 2. Typography

**Font:** **Inter** (clean, neutral, excellent for numbers). Bundle it as an asset or use `google_fonts`. Enable **tabular figures** for any money/number so columns align.

| Style | Size / Weight / Tracking | Use |
|---|---|---|
| `balance` | 32 / w700 / −0.5 | Hero numbers (today's sales, big totals) |
| `h1` | 24 / w700 / −0.2 | Screen titles |
| `h2` | 20 / w600 | Section headers |
| `title` | 17 / w600 | Card titles, product names |
| `body` | 15 / w400 / 1.45 line | Default text |
| `bodyStrong` | 15 / w600 | Inline emphasis, prices in lists |
| `label` | 14 / w600 / +0.2 | Buttons, nav labels |
| `caption` | 13 / w400 | Secondary info, dates |
| `micro` | 11 / w700 / +0.6 / UPPERCASE | Status chips, badges |

```dart
class AppType {
  static const _f = 'Inter';
  static const tabular = [FontFeature.tabularFigures()];

  static const balance = TextStyle(fontFamily: _f, fontSize: 32, fontWeight: FontWeight.w700,
      letterSpacing: -0.5, fontFeatures: tabular, color: AppColors.textStrong);
  static const h1 = TextStyle(fontFamily: _f, fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.textStrong);
  static const h2 = TextStyle(fontFamily: _f, fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.textStrong);
  static const title = TextStyle(fontFamily: _f, fontSize: 17, fontWeight: FontWeight.w600, color: AppColors.textStrong);
  static const body = TextStyle(fontFamily: _f, fontSize: 15, height: 1.45, color: AppColors.textBody);
  static const bodyStrong = TextStyle(fontFamily: _f, fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textStrong);
  static const label = TextStyle(fontFamily: _f, fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 0.2);
  static const caption = TextStyle(fontFamily: _f, fontSize: 13, color: AppColors.textMuted);
  static const micro = TextStyle(fontFamily: _f, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.6);

  static TextTheme get textTheme => const TextTheme(
    displaySmall: balance, headlineMedium: h1, titleLarge: h2,
    titleMedium: title, bodyMedium: body, labelLarge: label, bodySmall: caption,
  );
}
```

---

## 3. Spacing, radius, elevation

**Spacing scale (4-pt base):** `4, 8, 12, 16, 20, 24, 32, 40`. Screen horizontal padding = **16**. Gap between cards = **12**. Inside-card padding = **16**.

**Corner radius:** chips/badges = full (`999`), buttons = **12**, inputs = **12**, cards = **16**, bottom sheets = **24** (top corners only), FAB = **18** (squircle) or full circle.

**Elevation (use soft, low shadows — not Material's default heavy ones):**

```dart
class AppShadows {
  static const card = [
    BoxShadow(color: Color(0x0F14281E), blurRadius: 3, offset: Offset(0, 1)),
    BoxShadow(color: Color(0x0A000000), blurRadius: 2, offset: Offset(0, 1)),
  ];
  static const raised = [
    BoxShadow(color: Color(0x1A14281E), blurRadius: 16, offset: Offset(0, 6)),
  ];
}
```

Cards prefer a **1px border + tiny shadow** rather than heavy elevation — keeps the UI flat and crisp.

---

## 4. Component library

### 4.1 Buttons

| Variant | Fill | Text | Height | Use |
|---|---|---|---|---|
| **Primary** | `primary` | white | 52 | Main action (Save, Charge, Add) |
| **Tonal** | `primaryContainer` | `primaryDark` | 48 | Secondary action |
| **Outline** | transparent + 1.5px `border` | `primary` | 48 | Tertiary / cancel-ish |
| **Text** | none | `primary` | 44 | Low-emphasis inline |
| **Destructive** | `danger` | white | 48 | Delete, archive |
| **Icon** | `surface2` circle | `textBody` | 40×40 | Toolbar actions |

Specs: radius 12, label style `AppType.label`, horizontal padding 20, full-width on forms. **Pressed:** darken fill ~8% (primary → `primaryDark`). **Disabled:** fill `surface2`, text `textFaint`. Min tap target 48.

```dart
// core/widgets/primary_button.dart
class PrimaryButton extends StatelessWidget {
  final String label; final VoidCallback? onPressed; final IconData? icon; final bool loading;
  const PrimaryButton({super.key, required this.label, this.onPressed, this.icon, this.loading = false});
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 52, width: double.infinity,
    child: FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: AppType.label,
      ),
      onPressed: loading ? null : onPressed,
      child: loading
        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
        : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
            Text(label),
          ]),
    ),
  );
}
```

### 4.2 Status chips & badges

A single reusable `StatusChip` drives every status in the app (payment, stock, etc.). Pill shape, `micro` uppercase text, tinted background + solid text/dot.

| State | Text | Bg / Text |
|---|---|---|
| Paid | PAID | `successBg` / `success` |
| Partial | PARTIAL | `warningBg` / `warning` (darkened) |
| Credit | CREDIT | `dangerBg` / `danger` |
| In stock | `12 in stock` | `successBg` / `success` |
| Low stock | `LOW · 3 left` | `warningBg` / `warning` |
| Out of stock | OUT | `dangerBg` / `danger` |

```dart
class StatusChip extends StatelessWidget {
  final String text; final Color bg; final Color fg; final bool pulse;
  const StatusChip({super.key, required this.text, required this.bg, required this.fg, this.pulse = false});
  @override
  Widget build(BuildContext context) {
    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 6, height: 6, decoration: BoxDecoration(color: fg, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(text.toUpperCase(), style: AppType.micro.copyWith(color: fg)),
      ]),
    );
    return pulse ? Pulse(child: chip) : chip; // Pulse from the animation system
  }
}
```

The app-bar **low-stock badge**: a bell icon with a small red count bubble, wrapped in `Pulse` when count > 0.

### 4.3 Cards

- **Metric card** (dashboard): label (`caption` muted) on top, big `balance`/`h1` number below via `AnimatedCount`, optional small status delta and an icon in a tinted circle top-right. Padding 16, radius 16, 1px border.
- **List tile card** (product/sale/credit row): leading icon or thumbnail (44 rounded square, tinted), title + subtitle, trailing value + status chip. Whole tile tappable with a ripple.
- **Section card:** groups related rows with a header row.

### 4.4 Inputs

- Text field: filled white, 12 radius, 1px `border`, focus = 1.6px `primary`, label above field (not floating) in `caption`. Error text in `danger`.
- **Quantity stepper:** `[−]  2  [+]` — two 36×36 tonal icon buttons flanking a centered number; used in the cart.
- **Search bar:** rounded-full, `surface2` fill, leading search icon, used at top of Product/New-Sale screens.
- **Segmented control** (payment type): three segments Paid / Partial / Credit; selected segment fills `primary` white, others transparent.
- **Amount field:** large right-aligned numeric input with the currency symbol prefix, `balance` style.

### 4.5 Bottom sheets & dialogs

- Bottom sheet: top radius 24, drag handle (32×4 `border` pill), padding 20, content then a sticky `PrimaryButton`. Used for payment, repayment, restock, add-expense.
- Dialog: radius 20, title `title`, body `body`, actions right-aligned (Text cancel + Primary confirm). Destructive confirms use the danger button.
- Snackbar: floating, radius 12, dark `textStrong` bg, white text; success ones get a leading check, errors a leading warning in the status color.

### 4.6 Empty, loading, error states

- **Empty:** centered muted icon in a `primaryTint` circle, a short line in `title`, a one-line hint in `caption`, and a primary CTA (e.g. "Add your first product").
- **Loading:** shimmer skeleton cards (animated gradient sweeping `surface2` → `surface`), matching the real card layout — never a bare spinner on list screens.
- **Error:** muted illustration, message, and a "Retry" outline button.

---

## 5. Navigation

### 5.1 Structure

A **bottom navigation bar with a docked central "New Sale" button** — selling is the most frequent action, so it gets the prominent center spot.

```
┌─────────────────────────────────────────────┐
│  Dashboard   Products   ( + )   Credit  Reports│
│     ▲ active                                  │
└─────────────────────────────────────────────┘
              New Sale (raised, primary)
```

- **4 flat destinations** + **1 central raised FAB**:
  1. **Dashboard** — `Icons.space_dashboard_outlined` / filled when active
  2. **Products** — `Icons.inventory_2_outlined`
  3. **New Sale** (center FAB) — `Icons.add` / `Icons.point_of_sale`, primary fill, white, raised with `AppShadows.raised`
  4. **Credit** — `Icons.account_balance_wallet_outlined`
  5. **Reports** — `Icons.bar_chart_rounded`
- **Expenses** lives under a "More"/overflow from Dashboard or as a card action (keeps the bar to 5 slots).

### 5.2 Style

- Bar background `surface`, top hairline `border`, height ~68 (+ safe area).
- **Selected item:** icon switches to filled variant in `primary`, label `label` style in `primary`, and a soft `primaryContainer` pill behind the icon (Material 3 `NavigationBar` indicator).
- **Unselected:** outline icon + label in `textMuted`.
- Center FAB: 56 circle (or 18-radius squircle), `primary`, white icon, notched into the bar (`BottomAppBar` + `FloatingActionButtonLocation.centerDocked`), pressed → `primaryDark`.

### 5.3 App bar

- Background `surface`, no shadow until scrolled (then 0.5 hairline).
- Left: screen title (`h1`) or back button on pushed screens.
- Right actions: **search** (where relevant) and the **low-stock bell** with pulsing red count badge.

### 5.4 Page transitions

Pushed screens (forms, detail) use a **fade-through + subtle scale/slide-up** (`Motion.base`, `easeOutCubic`) from the animation system. Detail screens share a **`Hero`** on the product name/thumbnail. Tab switches in the shell are an instant `IndexedStack` (preserves scroll state) with a quick fade on the body.

```dart
// shell skeleton
Scaffold(
  body: IndexedStack(index: _index, children: _pages),
  floatingActionButton: FloatingActionButton(
    backgroundColor: AppColors.primary, foregroundColor: Colors.white,
    onPressed: _openNewSale, child: const Icon(Icons.add, size: 28),
  ),
  floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
  bottomNavigationBar: BottomAppBar(
    color: AppColors.surface, shape: const CircularNotchedRectangle(), notchMargin: 8,
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
      _NavItem(Icons.space_dashboard_outlined, 'Dashboard', 0),
      _NavItem(Icons.inventory_2_outlined, 'Products', 1),
      const SizedBox(width: 56), // gap for the FAB
      _NavItem(Icons.account_balance_wallet_outlined, 'Credit', 2),
      _NavItem(Icons.bar_chart_rounded, 'Reports', 3),
    ]),
  ),
);
```

---

## 6. Iconography

- Use **Material Symbols (Rounded)** for a friendly, consistent set. Key mappings:
  - Add product / new sale → `add`, `point_of_sale`
  - Stock / products → `inventory_2`, `box`
  - Low stock → `warning_amber`, bell `notifications`
  - Credit / owed → `account_balance_wallet`, `handshake`
  - Expense → `receipt_long`, `payments`
  - Reports → `bar_chart`, `trending_up` / `trending_down`
  - Restock → `add_box`
- Icon sizes: 20 in buttons/chips, 24 in nav/app bar, 28 center FAB, 32–40 in empty states. Default icon color `textBody`; active/brand `primary`; status icons take their semantic color.

---

## 7. Motion (ties to the animation system)

Reuse the tokens from the build guide (`Motion.fast/base/slow`, `easeOutCubic`). Apply per surface:

| Surface | Motion |
|---|---|
| List items | `FadeSlideIn`, staggered 40ms |
| Metric numbers | `AnimatedCount` count-up |
| Low-stock badge / chip | `Pulse` loop |
| Cart add/remove | `AnimatedList` slide |
| Stock value after sale | `AnimatedSwitcher` slide-fade |
| Credit progress bar | `TweenAnimationBuilder` width |
| Charts | fl_chart entrance animation |
| Sale success | check icon `ScaleTransition` |
| Page push | fade-through + slide-up |

Keep it **subtle and quick** — motion confirms actions and guides the eye; it never blocks the owner mid-task.

---

## 8. Screen layouts (wireframes)

### 8.1 Dashboard
```
┌──────────────────────────────────────┐
│ Judah                       🔍   🔔3  │  app bar (bell pulses)
│                                        │
│  Today                                 │  h2
│  ┌───────────────┐ ┌───────────────┐   │
│  │ Sales         │ │ Cash received │   │  metric cards
│  │ $1,240   ↑    │ │ $980          │   │  (AnimatedCount)
│  └───────────────┘ └───────────────┘   │
│  ┌───────────────┐ ┌───────────────┐   │
│  │ Owed (credit) │ │ Low stock     │   │
│  │ $430  →       │ │ 3 items  ⚠ →  │   │  link to screens
│  └───────────────┘ └───────────────┘   │
│  Profit (today)              $610 ↑    │  success color
│                                        │
│  Last 7 days        ▁▂▅▃▇▆▄            │  fl_chart line/bar
│                                        │
│  Top products                          │
│  • Sugar 1kg ........... $320          │
│  • Cooking oil ......... $210          │
└──────────────────────────────────────┘
 [Dashboard] Products (+) Credit Reports
```

### 8.2 Products list
```
┌──────────────────────────────────────┐
│ Products                    🔍   🔔3  │
│ ┌────────────────────────────────────┐│
│ │ 🔍  Search products                ││  search bar
│ └────────────────────────────────────┘│
│ ┌────────────────────────────────────┐│
│ │ [▦] Sugar 1kg            $40        ││  list tile card
│ │     Groceries        ● 12 in stock ││  status chip
│ ├────────────────────────────────────┤│
│ │ [▦] Cooking oil          $55        ││
│ │     Groceries        ● LOW · 3 left ││  amber, pulsing
│ ├────────────────────────────────────┤│
│ │ [▦] Matches              $5         ││
│ │     Sundry           ● OUT          ││  red
│ └────────────────────────────────────┘│
│                              ⊕ Add     │  (FAB add)
└──────────────────────────────────────┘
```

### 8.3 New Sale
```
┌──────────────────────────────────────┐
│ ← New Sale                            │
│ ┌────────────────────────────────────┐│
│ │ 🔍 Add product…                    ││
│ └────────────────────────────────────┘│
│  Cart                                  │
│  Sugar 1kg     [−] 2 [+]    $80   ✕   │  qty stepper
│  Cooking oil   [−] 1 [+]    $55   ✕   │
│ ───────────────────────────────────── │
│  Total                       $135      │  balance style (AnimatedCount)
│  [  Paid  | Partial | Credit ]         │  segmented control
│  ┌────────────────────────────────────┐│
│  │            Charge  $135            ││  PrimaryButton (sticky)
│  └────────────────────────────────────┘│
└──────────────────────────────────────┘
```
Tapping Charge with Partial/Credit opens the payment **bottom sheet** (amount paid + customer fields + live balance), then a success check animates.

### 8.4 Credit (receivables)
```
┌──────────────────────────────────────┐
│ Credit                       🔔3      │
│  Total outstanding          $430      │  balance, danger tint
│  ┌────────────────────────────────────┐│
│  │ Abebe        owes  $120   ● OPEN   ││  card
│  │ ▓▓▓▓▓▓░░░░  paid $80 of $200       ││  progress bar (animated)
│  │              [ Record payment ]     ││
│  ├────────────────────────────────────┤│
│  │ Sara         owes  $310   ● OPEN   ││
│  │ ▓▓░░░░░░░░  paid $40 of $350        ││
│  └────────────────────────────────────┘│
│                          ⊕ Add credit  │  manual credit (FAB)
└──────────────────────────────────────┘
```

### 8.5 Reports
```
┌──────────────────────────────────────┐
│ Reports          [ This month ▾ ]     │  period picker
│  Best sellers                          │
│  1. Sugar 1kg      120 units  $4,800   │  ranked + bar
│  2. Cooking oil     80 units  $4,400   │
│  Slow / not selling                    │
│  • Notebooks        0 units    ⚠       │  red flag
│  • Batteries        2 units    ⚠       │
│  Sales summary                         │
│  ┌───────┐ ┌───────┐ ┌───────┐         │  stat cards
│  │ 312   │ │$18,400│ │ $59   │         │
│  │ sales │ │revenue│ │ avg   │         │
│  └───────┘ └───────┘ └───────┘         │
│  Expenses by category   ◓ donut        │  fl_chart
└──────────────────────────────────────┘
```

---

## 9. Accessibility & quality checklist

- Min tap target **48×48**; nav items and steppers comply.
- Text contrast ≥ 4.5:1 (the neutral/status pairs above are chosen to pass on `surface`).
- Don't rely on color alone for status — always pair the color with **text + a dot/icon** (the `StatusChip` does this).
- Support system text scaling; layouts use flexible widgets, not fixed heights for text.
- Provide a **dark theme** (Section 1.4) and follow the system setting.
- Currency/number alignment via tabular figures; right-align numbers in lists.

---

## 10. Hand-off summary (what to implement)

1. Add `AppColors`, `AppType`, `AppShadows`, and the full `AppTheme.light` / `.dark` to `core/theme/`.
2. Bundle **Inter** (or `google_fonts`) and **Material Symbols Rounded**.
3. Build the shared widgets: `PrimaryButton`, `TonalButton`, `OutlineButton`, `StatusChip`, `MetricCard`, `ListTileCard`, `QtyStepper`, `SearchField`, `SegmentedPayment`, `AppBottomSheet`, `EmptyState`, `ShimmerCard`.
4. Build the **HomeShell** navigation (4 destinations + central New Sale FAB, notched bar).
5. Apply the **screen layouts** in Section 8 to each feature from the build guide.
6. Wire the **motion table** (Section 7) into each surface.

*All values here are deliberate and consistent with the implementation guide. Colors carry fixed meaning (green = paid/in-stock/profit, amber = low/partial, red = owed/out) — keep them semantic, not decorative.*
