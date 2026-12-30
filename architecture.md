# smarTrack — Complete Application Architecture & Rebuild Specification

This document describes **every technical, visual, data, behavioral, and platform detail** of **smarTrack** so you can rebuild an identical copy from scratch in Flutter/Dart without missing a single token, formula, or interaction.

---

## 1. Project Identity & Toolchain

| Property | Value |
|---|---|
| Display Name | `smarTrack` |
| Dart Package Name | `smartrack` |
| Organization / Namespace | `com.smartrack.smartrack` |
| Version | `1.0.0+1` |
| Description | `smarTrack - Daily expense tracker with local JSON storage` |
| Platforms Configured | `android`, `ios` (iPhone + iPad universal) |
| Storage | 100% offline local JSON file (`smartrack_data.json`) — **no Firebase / no remote DB** |
| State Management | Built-in Flutter `ChangeNotifier` + `InheritedNotifier` (`ExpenseScope`) |
| Charts | Custom `CustomPainter` + animated Flutter widgets (no chart library) |
| Fonts | Native system fonts (Roboto on Android, SF Pro on iOS/iPadOS) with `FontFeature.tabularFigures()` for numbers — zero runtime network calls |
| Flutter SDK (tested) | `3.38.5` (channel `stable`) |
| Dart SDK constraint | `^3.10.4` |
| Lints | `package:flutter_lints/flutter.yaml` (`flutter_lints: ^6.0.0`) |

### Dependencies (`pubspec.yaml`)

```yaml
dependencies:
  flutter:
    sdk: flutter
  cupertino_icons: ^1.0.8
  path_provider: ^2.1.6   # App documents directory for smartrack_data.json
  intl: ^0.20.3           # Currency & date formatting

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^6.0.0

flutter:
  uses-material-design: true
```

No `uuid`, `provider`, `riverpod`, `fl_chart`, `google_fonts`, or `firebase_*` packages are used.

---

## 2. Platform Configuration

### Android

- **`android/app/src/main/AndroidManifest.xml`**
  - `android:label="smarTrack"`
  - Standard single-activity Flutter embedding v2 (`launchMode="singleTop"`, `windowSoftInputMode="adjustResize"`, `hardwareAccelerated="true"`).
  - No extra runtime permissions required (writes exclusively inside the app's sandboxed documents directory via `path_provider`).
- **`android/app/build.gradle.kts`**
  - `namespace = "com.smartrack.smartrack"`
  - `applicationId = "com.smartrack.smartrack"`
  - `compileSdk = flutter.compileSdkVersion`, `minSdk = flutter.minSdkVersion`, `targetSdk = flutter.targetSdkVersion`
  - `sourceCompatibility = JavaVersion.VERSION_17`, `targetCompatibility = JavaVersion.VERSION_17`, `jvmTarget = "17"`
- **`android/gradle/wrapper/gradle-wrapper.properties`**
  - `gradle-8.14-all.zip`
  - Android Gradle Plugin `8.11.1`, Kotlin `2.2.20`
  - Requires **JDK 17–24** when using Gradle `8.14` (JDK 25 requires Gradle `9.1.0+`).
- **`android/gradle.properties`**
  - `org.gradle.jvmargs=-Xmx8G -XX:MaxMetaspaceSize=4G -XX:ReservedCodeCacheSize=512m -XX:+HeapDumpOnOutOfMemoryError`
  - `android.useAndroidX=true`

### iOS / iPadOS (Scaffolded without requiring Xcode on the build machine)

- **`ios/Runner/Info.plist`**
  - `CFBundleDisplayName`: `smarTrack`
  - `CFBundleName`: `smarTrack`
  - `UISupportedInterfaceOrientations`: Portrait, LandscapeLeft, LandscapeRight
  - `UISupportedInterfaceOrientations~ipad`: Portrait, PortraitUpsideDown, LandscapeLeft, LandscapeRight
  - `CADisableMinimumFrameDurationOnPhone`: `true`
  - `UIApplicationSupportsIndirectInputEvents`: `true`
- **`ios/Runner.xcodeproj/project.pbxproj`**
  - `IPHONEOS_DEPLOYMENT_TARGET = 13.0`
  - `TARGETED_DEVICE_FAMILY = "1,2"` (1 = iPhone, 2 = iPad)

> **Important platform note:** Android `.apk` files cannot be installed on iPadOS. Compiling a native iOS `.ipa` requires Xcode (macOS-only, or a cloud macOS CI runner such as GitHub Actions `macos-latest` or Codemagic). Permanent distribution on iPad without 7-day re-signing requires either the paid Apple Developer Program (\$99/yr) or adding a Flutter Web/PWA target.

---

## 3. Directory & File Structure

Total codebase: **16 Dart source files** + **1 test file** (~6,427 lines).

```text
app_try/
├── pubspec.yaml
├── analysis_options.yaml
├── android/
│   ├── app/build.gradle.kts
│   ├── app/src/main/AndroidManifest.xml
│   ├── gradle.properties
│   └── gradle/wrapper/gradle-wrapper.properties
├── ios/
│   ├── Runner/Info.plist
│   └── Runner.xcodeproj/project.pbxproj
├── lib/
│   ├── main.dart                         # App entry, ExpenseController init, MaterialApp & SplashView
│   ├── models/
│   │   └── expense.dart                  # Enums (Category, Payment, Currency, Theme) + Expense, AppSettings, AppData
│   ├── data/
│   │   ├── local_json_store.dart         # JsonStorageAdapter, FileJsonStorageAdapter, MemoryJsonStorageAdapter
│   │   └── seed_data.dart                # 18 realistic sample expenses anchored relative to DateTime.now()
│   ├── state/
│   │   └── expense_controller.dart       # ChangeNotifier, CRUD, undo, JSON I/O, analytics, filters, ExpenseScope
│   ├── theme/
│   │   └── app_theme.dart                # AppColors, AppBreakpoints, AppTheme (light & dark Material 3)
│   ├── utils/
│   │   └── formatters.dart               # AppFormatters (currency, compact currency, dates, file sizes)
│   ├── widgets/
│   │   ├── responsive_shell.dart         # NavigationBar (phone) vs NavigationRail (tablet/iPad) + JSON status pill
│   │   ├── summary_hero_card.dart        # Gradient monthly/daily spending card with animated progress bar
│   │   ├── charts.dart                   # SpendingBarChart + CategoryDonutChart (CustomPainter)
│   │   ├── expense_tile.dart             # Dismissible expense row + EmptyStateView
│   │   └── expense_editor_sheet.dart     # Adaptive Add/Edit form (bottom sheet on phone, dialog on tablet)
│   └── screens/
│       ├── home_screen.dart              # Overview / Dashboard (1-col phone, 2-col Bento tablet/iPad)
│       ├── expenses_screen.dart          # Searchable ledger + Master-Detail split view on wide screens
│       ├── insights_screen.dart          # Week/Month/Year KPIs, donut chart & trend bar chart
│       └── settings_screen.dart          # Budgets, currency, theme, Local JSON inspector/import/export, reset
└── test/
    └── smartrack_test.dart               # 3 storage/state unit tests + 2 responsive widget tests
```

---

## 4. High-Level Architecture

```mermaid
flowchart TD
    Main["main()"] --> Init["ExpenseController.initialize()"]
    Init --> Adapter["JsonStorageAdapter"]
    Adapter --> FileStore["FileJsonStorageAdapter\n(smartrack_data.json)"]
    Adapter --> MemStore["MemoryJsonStorageAdapter\n(tests)"]

    Main --> App["SmarTrackApp\n(ExpenseScope InheritedNotifier)"]
    App --> Shell["ResponsiveShell\n(IndexedStack: 4 Tabs)"]

    Shell --> Home["HomeScreen\n(Overview)"]
    Shell --> Expenses["ExpensesScreen\n(Ledger + iPad Split View)"]
    Shell --> Insights["InsightsScreen\n(Analytics)"]
    Shell --> Settings["SettingsScreen\n(Prefs + JSON Inspector)"]

    Home --> Editor["showExpenseEditor\n(Sheet / Dialog)"]
    Expenses --> Editor
    Home --> Budget["showBudgetDialog"]
    Settings --> Budget

    Home --> Widgets["SummaryHeroCard · SpendingBarChart · ExpenseTile"]
    Insights --> Charts["CategoryDonutChart · SpendingBarChart"]
```

### Layered Responsibilities

1. **Models (`lib/models/expense.dart`)** — Immutable value objects, JSON serialization (`toJson` / `fromJson`), defensive validation, and enum definitions with icons and colors.
2. **Persistence (`lib/data/`)** — Pure JSON file adapter (`FileJsonStorageAdapter`) with atomic writes and corrupt-file backups, plus `MemoryJsonStorageAdapter` for deterministic widget testing and `buildSampleExpenses()` for first-launch sample data.
3. **State (`lib/state/expense_controller.dart`)** — Single source of truth holding `_settings`, `_expenses`, `_storageInfo`, `_isLoading`, `_isSaving`, and `_lastError`. Exposes `ExpenseScope` (`InheritedNotifier<ExpenseController>`) so any descendant widget rebuilds automatically on `notifyListeners()`.
4. **Presentation (`lib/theme/`, `lib/utils/`, `lib/widgets/`, `lib/screens/`)** — Stateless/lightweight stateful widgets strictly separated from disk I/O. Every layout adapts dynamically to `MediaQuery.sizeOf(context).width` so iPad Split View and orientation changes resize smoothly without restarts.

---

## 5. Data Model & Local JSON Storage Specification

### File Location & Naming

- Primary file: `<ApplicationDocumentsDirectory>/smartrack_data.json`
- Atomic temporary write file: `<ApplicationDocumentsDirectory>/smartrack_data.json.tmp`
- Corrupt backup file (if JSON parsing fails on load): `<ApplicationDocumentsDirectory>/smartrack_data.json.corrupt.bak`
- Encoding: Pretty-printed UTF-8 JSON using `JsonEncoder.withIndent('  ')`.

### Root Schema (`AppData`, `version: 1`)

```json
{
  "version": 1,
  "updatedAt": "2026-12-30T17:30:00.000",
  "settings": {
    "currencyCode": "USD",
    "monthlyBudget": 1200.0,
    "dailyBudget": 40.0,
    "themeMode": "system",
    "sampleDataBannerVisible": true
  },
  "expenses": [
    {
      "id": "550e8400-e29b-41d4-a716-446655440000",
      "title": "Coffee & Croissant",
      "amount": 6.75,
      "category": "food",
      "date": "2026-12-30T08:40:00.000",
      "paymentMethod": "card",
      "note": "Morning cafe stop"
    }
  ]
}
```

### Field Rules & Validation (`fromJson`)

- **`AppData`**:
  - `version`: `int`, defaults to `1` (`currentSchemaVersion`).
  - `updatedAt`: ISO-8601 `String`, falls back to `DateTime.now()` if missing/unparseable.
  - `settings`: optional JSON object, falls back to `const AppSettings()` defaults.
  - `expenses`: must be a JSON array if present (throws `FormatException` otherwise); each entry must be a JSON object. Sorted descending by `date` immediately after parsing.
- **`AppSettings`** defaults:
  - `currencyCode`: `'USD'` (unknown codes fall back to `USD`).
  - `monthlyBudget`: `1200.0` (must be finite and `>= 0`; invalid values fall back to `1200.0`).
  - `dailyBudget`: `40.0` (must be finite and `>= 0`; invalid values fall back to `40.0`).
  - `themeMode`: `'system'` (`system` | `light` | `dark`).
  - `sampleDataBannerVisible`: `false` (`true` only when sample data is auto-seeded on first run or loaded via Settings).
- **`Expense`**:
  - `id`: non-empty trimmed `String` (throws `FormatException` if empty).
  - `title`: non-empty trimmed `String` (throws `FormatException` if empty).
  - `amount`: `num` or numeric `String`, parsed to `double`, must be `>= 0` (throws `FormatException` if negative).
  - `category`: mapped via `ExpenseCategory.fromKey`, unknown values fall back to `other`.
  - `date`: valid ISO-8601 `String` (throws `FormatException` if invalid/null).
  - `paymentMethod`: mapped via `PaymentMethod.fromKey`, unknown values fall back to `card`.
  - `note`: `String`, defaults to `''`.

### Persistence & Recovery Flow

```mermaid
sequenceDiagram
    participant UI as Widget / User
    participant Ctrl as ExpenseController
    participant Queue as _saveQueue (Future)
    participant Store as FileJsonStorageAdapter
    participant Disk as smartrack_data.json

    Note over Ctrl,Disk: App Startup
    Ctrl->>Store: load()
    alt File missing or empty
        Store-->>Ctrl: isFirstRun = true
        Ctrl->>Ctrl: Seed 18 sample expenses + banner = true
        Ctrl->>Store: save(snapshot)
    else Valid JSON
        Store-->>Ctrl: AppData (sorted desc by date)
    else Corrupt JSON
        Store->>Disk: copy to smartrack_data.json.corrupt.bak
        Store-->>Ctrl: data = null, recoveryNotice
        Ctrl->>Ctrl: Init empty state + surface error banner
        Ctrl->>Store: save(clean snapshot)
    end

    Note over UI,Disk: Every Mutation (add/edit/delete/settings/import)
    UI->>Ctrl: mutate state
    Ctrl->>Ctrl: Update in-memory list/settings + notifyListeners()
    Ctrl->>Queue: Append snapshot write (isSaving = true)
    Queue->>Store: save(snapshot)
    Store->>Disk: writeAsString(payload, flush: true) -> .tmp
    Store->>Disk: rename .tmp -> smartrack_data.json (fallback: direct write)
    Store-->>Ctrl: StorageInfo(filePath, sizeBytes, lastSaved)
    Ctrl->>Ctrl: isSaving = false + notifyListeners()
```

Key reliability guarantees:
- **Sequential write queue (`_saveQueue`)**: prevents race conditions when users toggle settings or delete items rapidly.
- **Atomic file replacement**: writes to `.tmp` with `flush: true`, then renames over `smartrack_data.json` so a crash mid-write cannot corrupt the file. If `rename` throws `FileSystemException`, falls back to direct write and deletes `.tmp`.
- **Non-destructive corruption handling**: copies unreadable files to `.corrupt.bak` and shows a dismissible warning banner.

---

## 6. Enum & Constant Reference (Exact Values)

### `ExpenseCategory` (10 items)

| `key` | `label` | `shortLabel` | Material `IconData` | Color (Hex) |
|---|---|---|---|---|
| `food` | `Food & Dining` | `Food` | `Icons.restaurant_rounded` | `#E07A5F` |
| `groceries` | `Groceries` | `Groceries` | `Icons.local_grocery_store_rounded` | `#2A9D8F` |
| `transport` | `Transport` | `Transport` | `Icons.directions_bus_rounded` | `#3B82F6` |
| `shopping` | `Shopping` | `Shopping` | `Icons.shopping_bag_rounded` | `#8B5CF6` |
| `bills` | `Bills & Utilities` | `Bills` | `Icons.receipt_long_rounded` | `#F59E0B` |
| `health` | `Health` | `Health` | `Icons.favorite_rounded` | `#EF4444` |
| `entertainment` | `Entertainment` | `Fun` | `Icons.movie_rounded` | `#EC4899` |
| `education` | `Education` | `Education` | `Icons.school_rounded` | `#0EA5E9` |
| `travel` | `Travel` | `Travel` | `Icons.flight_rounded` | `#14B8A6` |
| `other` | `Other` | `Other` | `Icons.grid_view_rounded` | `#64748B` |

### `PaymentMethod` (4 items)

| `key` | `label` | Material `IconData` |
|---|---|---|
| `cash` | `Cash` | `Icons.payments_rounded` |
| `card` | `Card` | `Icons.credit_card_rounded` |
| `mobilePay` | `Mobile Pay` | `Icons.phone_android_rounded` |
| `bank` | `Bank` | `Icons.account_balance_rounded` |

### `CurrencyOption` (10 items)

| `code` | `symbol` | `name` | `decimals` |
|---|---|---|---|
| `USD` | `$` | `US Dollar` | `2` |
| `EUR` | `€` | `Euro` | `2` |
| `GBP` | `£` | `British Pound` | `2` |
| `BDT` | `৳` | `Bangladeshi Taka` | `2` |
| `INR` | `₹` | `Indian Rupee` | `2` |
| `JPY` | `¥` | `Japanese Yen` | `0` |
| `CAD` | `CA$` | `Canadian Dollar` | `2` |
| `AUD` | `A$` | `Australian Dollar` | `2` |
| `SGD` | `S$` | `Singapore Dollar` | `2` |
| `AED` | `AED ` | `UAE Dirham` | `2` |

### `AppThemePreference` (3 items)

| `key` | `label` | `ThemeMode` |
|---|---|---|
| `system` | `System` | `ThemeMode.system` |
| `light` | `Light` | `ThemeMode.light` |
| `dark` | `Dark` | `ThemeMode.dark` |

### Seed Data (`lib/data/seed_data.dart` — 18 records anchored to `now`)

| ID | Days Ago | Time | Title | Amount | Category | Payment | Note |
|---|---:|---:|---|---:|---|---|---|
| `sample-01` | 0 | 08:40 | Coffee & Croissant | `6.75` | `food` | `card` | `Morning cafe stop` |
| `sample-02` | 0 | 09:15 | Metro Day Pass | `5.50` | `transport` | `mobilePay` | `Commute to downtown` |
| `sample-03` | 0 | 12:50 | Lunch Bowl | `14.20` | `food` | `card` | — |
| `sample-04` | 1 | 18:25 | Fresh Market Groceries | `42.60` | `groceries` | `card` | `Fruit, eggs, bread, olive oil` |
| `sample-05` | 1 | 16:10 | Pharmacy Vitamins | `18.40` | `health` | `cash` | — |
| `sample-06` | 2 | 11:05 | Electricity Bill | `64.00` | `bills` | `bank` | `Monthly home utility` |
| `sample-07` | 2 | 19:30 | Cinema Tickets | `24.00` | `entertainment` | `mobilePay` | `Evening movie` |
| `sample-08` | 3 | 21:15 | Ride Share Home | `13.80` | `transport` | `card` | — |
| `sample-09` | 3 | 19:45 | Dinner with Friends | `36.50` | `food` | `card` | `Split check at noodle bar` |
| `sample-10` | 4 | 14:20 | Desk Lamp & Notebook | `31.90` | `shopping` | `card` | — |
| `sample-11` | 5 | 10:10 | Online Course Book | `22.00` | `education` | `bank` | `Flutter architecture guide` |
| `sample-12` | 6 | 17:05 | Weekly Produce Box | `28.75` | `groceries` | `cash` | — |
| `sample-13` | 9 | 09:00 | Mobile Data Plan | `35.00` | `bills` | `bank` | `Recurring monthly bill` |
| `sample-14` | 12 | 07:45 | Train Ticket | `48.00` | `travel` | `card` | `Weekend trip` |
| `sample-15` | 14 | 15:30 | Coffee Beans | `16.50` | `groceries` | `mobilePay` | — |
| `sample-16` | 34 | 13:10 | Running Socks | `14.99` | `shopping` | `card` | — |
| `sample-17` | 36 | 10:00 | Home Internet | `49.00` | `bills` | `bank` | — |
| `sample-18` | 40 | 18:00 | Grocery Restock | `58.20` | `groceries` | `card` | — |

---

## 7. State Controller API (`lib/state/expense_controller.dart`)

### Helper DTOs
- `DailyTotal { DateTime date; double total }`
- `MonthlyTotal { DateTime month; double total }`
- `CategoryTotal { ExpenseCategory category; double total; int count; double share }`

### Properties
- `isLoading` (`bool`, initially `true`)
- `isSaving` (`bool`)
- `lastError` (`String?`)
- `storageInfo` (`StorageInfo?`)
- `settings` (`AppSettings`)
- `currency` (`CurrencyOption`)
- `expenses` (`List<Expense>`, unmodifiable, sorted desc by `date`)
- `now` (`DateTime` from injectable `clock`, defaults to `DateTime.now`)

### Mutations
- `initialize()` — loads local JSON, handles first-run seeding or corrupt-file backup recovery.
- `createId()` — pure-Dart UUID v4 using `Random.secure()` (sets version nibble `0x40`, variant nibble `0x80`).
- `addExpense({title, amount, category, date, paymentMethod, note})` — trims text, inserts, re-sorts desc by `date`, persists.
- `updateExpense(Expense updated)` — replaces by `id`, re-sorts desc by `date`, persists.
- `deleteExpense(String id)` — removes by `id`, returns removed `Expense?` for Undo, persists.
- `restoreExpense(Expense expense)` — idempotently re-adds if `id` absent, re-sorts, persists.
- `duplicateExpense(Expense source)` — clones fields with current `clock()` timestamp and new UUID.
- `updateSettings(AppSettings updated)` — updates settings and persists.
- `dismissSampleBanner()` — sets `sampleDataBannerVisible = false`.
- `clearAllExpenses()` — clears list and hides sample banner.
- `loadSampleData()` — replaces expenses with `buildSampleExpenses(now: clock())` and shows sample banner.
- `resetAllDefaults()` — resets settings to `const AppSettings()` and clears all expenses.
- `exportJsonString()` — returns pretty JSON of current in-memory snapshot.
- `readRawJsonFile()` — reads raw JSON directly from storage adapter.
- `importJsonString(String rawJson)` — validates root object & `AppData.fromJson`, clears sample banner, replaces state, persists, returns imported count. Throws `FormatException` on empty/non-object/invalid JSON.
- `clearError()` — clears `lastError`.

### Analytics & Filtering
- `totalForDay(DateTime day)` / `expensesForDay(DateTime day)`
- `totalForMonth(DateTime month)` / `expensesForMonth(DateTime month)`
- `totalForYear(int year)` / `expensesForYear(int year)`
- `lastNDaysTotals(int days, {DateTime? endDate})` — ascending order from `end - (days-1)` to `end`.
- `dailyTotalsForMonth(DateTime month)` — one `DailyTotal` per calendar day (`1..daysInMonth`).
- `monthlyTotalsForYear(int year)` — one `MonthlyTotal` per month (`1..12`).
- `categoryBreakdown(List<Expense> subset)` — sorted desc by `total`, computes `share = total / grandTotal`.
- `filterExpenses({String query, ExpenseCategory? category, PaymentMethod? paymentMethod, DateTime? month})` — case-insensitive substring match against `title`, `note`, `category.label`, `paymentMethod.label`, and `amount.toStringAsFixed(2)`.
- `groupByDay(List<Expense> items)` — returns `List<MapEntry<DateTime, List<Expense>>>` sorted desc by day.

---

## 8. Design System & Theme (`lib/theme/app_theme.dart`)

### Color Palette (`AppColors`)

| Token | Light | Dark | Usage |
|---|---|---|---|
| Brand / Primary | `#0F766E` (`brand`) | `#2DD4BF` (`brandBright`) | Primary actions, active nav, charts, accents |
| On Primary | `#FFFFFF` | `#062723` | Text/icons on primary fill |
| Brand Dark | `#0B4F4A` | — | Hero gradient start |
| Secondary | `#1E5F5A` | `#5EEAD4` | ColorScheme secondary |
| Warning | `#D97706` | `#D97706` | Near-budget states |
| Danger / Error | `#DC2626` | `#F87171` | Over-budget, destructive buttons, delete swipe |
| Scaffold Background | `#F4F6F5` | `#0C1211` | Root background |
| Card Surface | `#FFFFFF` | `#141E1C` | Cards, nav rail/bar, dialogs |
| Subtle Surface Alt | `#EDF2F0` | `#1C2926` | Inputs, chips, JSON box, badges |
| Border (1px hairline) | `#E0E7E4` | `#243430` | Card borders, dividers, nav separators |
| Text Primary | `#10201C` | `#EBF2F0` | Headlines, body, amounts |
| Text Secondary | `#566863` | `#93A8A2` | Labels, metadata, timestamps |

### Hero Card Gradient (`SummaryHeroCard`)
- Light: `LinearGradient(topLeft → bottomRight)`: `['#0B4F4A', '#0F766E', '#14616C']`, shadow `#0F766E` at `alpha: 0.22`, `blurRadius: 24`, `offset: (0, 10)`.
- Dark: `LinearGradient(topLeft → bottomRight)`: `['#0F3B36', '#0D554E', '#0D3E47']`, no drop shadow.
- Decorative translucent white circles: top-right (`150×150`, `alpha: 0.07`, `right: -36, top: -42`), bottom-left (`130×130`, `alpha: 0.05`, `left: -28, bottom: -52`).
- Budget bar colors: `#5EEAD4` normal (`< 80%`), `#FCD34D` near budget (`80%..100%`), `#FCA5A5` over budget (`> 100%`).

### Radii, Elevation & Typography
- Cards: `elevation: 0`, `borderRadius: 20` (hero: `24`, metric cards: `18`, inner tiles/inputs/buttons: `14`, chips/pills: `999` or `12`, bottom sheet top corners: `26`, dialogs: `24`).
- Typography: Material 3 default system scale with tighter tracking (`headlineMedium`: `w800`, `-0.7`; `headlineSmall`: `w800`, `-0.5`; `titleLarge`: `w700`, `-0.3`; `titleMedium`: `w700`).
- `AppTheme.amountStyle`: adds `FontFeature.tabularFigures()`, `-0.8` letter spacing when `fontSize >= 28`, else `-0.2`.

### Responsive Breakpoints (`AppBreakpoints`)

| Condition | Width | Layout Effect |
|---|---|---|
| Phone | `< 700px` | Bottom `NavigationBar`, floating extended FAB (hidden on Settings tab), bottom sheet editor, `16px` horizontal padding |
| Tablet / iPad Portrait | `700..999px` | Compact `NavigationRail` + small FAB + tooltip JSON icon, centered modal dialog editor (`maxWidth: 540, maxHeight: 760`), `24px` horizontal padding |
| Wide / Bento Grid (`Home`, `Insights`, `Settings`) | `>= 820px` | 2-column Bento / analytics / settings layouts |
| Split View (`Expenses`) | `>= 900px` | Master-Detail split view (`flex: 5` list / `1px` divider / `flex: 4` detail pane) |
| Expanded / iPad Landscape | `>= 1000px` | Extended `NavigationRail` (`minExtendedWidth: 224`) with brand header, full `Add Expense` button, expanded Local JSON status pill, `28px` horizontal padding |
| Insights KPI Row | `>= 660px` | 4 metric cards in 1 row (otherwise 2×2 grid) |

---

## 9. Formatters (`lib/utils/formatters.dart`)

| Method | Behavior |
|---|---|
| `currency(amount, opt)` | `NumberFormat.currency(symbol: opt.symbol, decimalDigits: opt.decimals)` |
| `compactCurrency(amount, opt)` | `>= 1M` → `1.2M`; `>= 10k` → `12k`; `>= 1k` → `1.2k` (drops `.0`); else `0` or `1` decimal |
| `dayHeading(date, {now})` | `Today, MMM d` · `Yesterday, MMM d` · `EEE, MMM d` (same year) · `EEE, MMM d, yyyy` |
| `shortDate(date)` | `MMM d, yyyy` |
| `shortDateTime(date)` | `MMM d, yyyy · h:mm a` |
| `timeOnly(date)` | `h:mm a` |
| `monthYear(date)` | `MMMM yyyy` |
| `shortMonth(date)` | `MMM` |
| `weekdayShort(date)` | `E` |
| `fileSize(bytes)` | `< 1024` → `B`; `< 1MB` → `KB` (1 dec); else `MB` (2 dec) |
| `isSameDay(a, b)` / `isSameMonth(a, b)` / `dateOnly(d)` | Calendar date comparison & midnight normalization |

---

## 10. Widgets & Custom Charts Blueprint

### `ResponsiveShell` (`lib/widgets/responsive_shell.dart`)
- Holds active tab `_index` (`0`: Overview, `1`: Expenses, `2`: Insights, `3`: Settings) inside an `IndexedStack` so scroll/filter state is preserved across tabs.
- Phone nav destinations:
  - Overview (`home_outlined` / `home_rounded`)
  - Expenses (`receipt_long_outlined` / `receipt_long_rounded`)
  - Insights (`pie_chart_outline_rounded` / `pie_chart_rounded`)
  - Settings (`settings_outlined` / `settings_rounded`)
- Wide/tablet rail shows brand square (`40×40`, `radius: 12`, `account_balance_wallet_rounded`), `smarTrack` title + `Daily Expenses` subtitle (when extended), Add Expense CTA at top, and live `Local JSON` record count / `Saving JSON…` indicator at bottom.

### `SummaryHeroCard` (`lib/widgets/summary_hero_card.dart`)
- Header: `Spent in <Month>` + tappable budget pill (`Budget <compact>` or `Set budget`).
- Hero amount: `36px`, `w800`, tabular figures.
- Optional progress bar (when `monthlyBudget > 0`): `8px` tall, `TweenAnimationBuilder` (`520ms`, `easeOutCubic`), shows remaining or over-budget amount + rounded percentage.
- Bottom translucent stats strip (`black @ 0.18`): left = `Today (<count>)`, right = `Left Today` / `Over Today` / `Daily Target` (`Not set` if `dailyBudget <= 0`).

### `SpendingBarChart` (`lib/widgets/charts.dart`)
- Scale max: `max(max(maxData, budgetLine ?? 0) * 1.18, 10.0)`.
- Tapping any bar toggles selection (`_selectedIndex`); default active bar is the last item with `isHighlighted == true`.
- Tooltip header displays colored dot, `tooltipTitle`, and tabular amount (red if `value > budgetLine`).
- Dashed budget line (`_DashedLinePainter`, `dashWidth = 4`, `dashGap = 4`, `strokeWidth = 1.2`) + compact budget label on the right.
- Animated bar heights: `360 + clamp(index * 18, 0, 260) ms`, `easeOutCubic`. Zero-value bars render a `4px` muted stub; positive bars enforce minimum `6px`.
- Bar widths: `6px` when `> 20` bars, `14px` when `> 10` bars, `24px` otherwise.
- Sparse X-axis labels when `data.length > 14`: show first, last, and every 5th day (`(index + 1) % 5 == 0`).

### `CategoryDonutChart` (`lib/widgets/charts.dart`)
- Default size `210×210`, ring stroke `size * 0.115` (`1.24x` when selected), gap `0.032 rad` when `items.length > 1`, starts at `-π/2` (12 o'clock).
- Sweep-in animation: `560ms`, `easeOutCubic`.
- Dimmed non-selected slices fade to `alpha: 0.25`.
- Hit-testing math (`onTapUp`):
  - Center tap (`dist < size * 0.25`) clears selection.
  - Otherwise converts `(dx, dy)` via `atan2(dy, dx) + π/2` (normalized to `[0, 2π)`), walks cumulative `share * 2π`, toggles tapped category.
- Center content: shows `Total` + compact total + category count when idle; shows category icon, `shortLabel`, compact amount, and share `%` when selected.

### `ExpenseTile` & `EmptyStateView` (`lib/widgets/expense_tile.dart`)
- `44×44` rounded category icon badge (`radius: 13`, category tint `alpha: 0.20` dark / `0.13` light).
- Title (`maxLines: 1, ellipsis`) + **single ellipsized metadata `Text`** (`"<shortLabel> · <paymentLabel> · <note>"`) — avoids horizontal `Row` overflow on narrow phones.
- Right column: `-<formattedAmount>` + time (or short date when `showDate` is true).
- Optional swipe-to-delete (`Dismissible`, `endToStart`, red background + trash icon).

### `ExpenseEditorForm` & `showExpenseEditor` (`lib/widgets/expense_editor_sheet.dart`)
- Uses `showDialog` on tablets (`>= 700px`) and `showModalBottomSheet` (`isScrollControlled: true`, `useSafeArea: true`, `maxHeight: 0.92 * screenHeight`) on phones.
- Fields:
  - Amount (`autofocus: !_isEditing`, numeric decimal input allowing `^\d*\.?\d{0,2}`, currency prefix, validator `> 0`)
  - Title (capitalized sentences, non-empty validator)
  - Category (10 `ChoiceChip` items in `Wrap`)
  - Date & Time pickers (`showDatePicker` from `2015` to `now + 365 days`, `showTimePicker`)
  - Payment Method (4 `ChoiceChip` items in `Wrap`)
  - Optional note (1–2 lines)
- Edit mode adds trash icon in header (deletes with Undo snackbar).

---

## 11. Screen Specifications

### 1. Overview (`lib/screens/home_screen.dart`)
- Header: `smarTrack · <EEEE, MMM d>` (brand hidden when rail is visible; date wrapped in `Flexible` with ellipsis), dynamic greeting (`Good morning` `<12`, `Good afternoon` `<17`, `Good evening` `>=17`), tappable `JSON` / `Saving` badge pill (opens Settings).
- Conditional banners:
  - Storage error banner (dismissible).
  - Sample data notice banner (`Showing sample expenses saved in local JSON.` + `Clear sample` confirm dialog + dismiss `×`).
- Cards: `SummaryHeroCard`, `Quick Add` horizontal chips (`Food`, `Groceries`, `Transport`, `Shopping`, `Bills`, `Health`), `Last 7 Days` bar chart (`height: 168`, budget line = `dailyBudget`), `Top Categories` (top 4 categories for current month with progress bars), `Recent Expenses` (up to 7 entries with `See all` link and swipe-to-delete + Undo).
- Layout `>= 820px`: Left (`flex: 6`) = Hero + Quick Add + Last 7 Days; Right (`flex: 5`) = Top Categories + Recent Expenses.

### 2. Expenses (`lib/screens/expenses_screen.dart`)
- Header: `Expenses`, `<count> entries · <filteredTotal>`, `All months` / `<MMM yyyy>` toggle button with `<` / `>` chevrons.
- Filter bar: live search `TextField` + payment method `PopupMenuButton` + horizontal `All` + 10 category `ChoiceChip`s + conditional `Reset filters` button.
- Grouped day list: day heading + daily subtotal + rounded card containing `ExpenseTile` rows separated by indented dividers; swipe-to-delete with Undo snackbar.
- Split view (`>= 900px`): left pane (`flex: 5`) keeps list visible and highlights active row; right pane (`flex: 4`) shows `_ExpenseDetailPane` with icon, title, category, large amount, Date & Time, Payment Method, Note, Day Total (`<n> items`), plus `Edit`, `Duplicate`, and `Delete Expense` buttons.

### 3. Insights (`lib/screens/insights_screen.dart`)
- Period selector: `SegmentedButton` (`Week` / `Month` / `Year`) + `<` / `>` switcher for Month/Year.
  - `Week`: last 7 days, `avgDivisor = 7`, `budgetLine = dailyBudget`.
  - `Month`: daily bars for selected month, `avgDivisor = currentDay` (if current month) else `daysInMonth`, `budgetLine = dailyBudget`.
  - `Year`: 12 monthly bars (`J..D`), `avgDivisor = currentMonth` (if current year) else `12`, `budgetLine = monthlyBudget`.
- 4 KPI cards (`Total Spent`, `Daily Avg` / `Monthly Avg`, `Peak Day` / `Peak Month`, `Top Category`).
- Empty state card when subset is empty; otherwise `CategoryDonutChart` + ranked clickable breakdown list, and `SpendingBarChart` (`height: 210`, `barRadius: 4` for Month else `8`). Side-by-side (`flex: 5` / `flex: 6`) at `>= 820px`.

### 4. Settings (`lib/screens/settings_screen.dart`)
- Exports shared `showBudgetDialog(context)` (edits monthly & daily budgets; `0` disables).
- **Budgets & Currency**: Monthly Budget, Daily Target, Currency picker `SimpleDialog` (10 currencies).
- **Appearance**: Theme Mode `SegmentedButton` (`System` / `Light` / `Dark`).
- **Local JSON Storage**: stat chips (`Records`, `File Size`, `Mode: Offline`), selectable monospace file path + `Last saved` timestamp, and buttons:
  - `View JSON` (reads raw file, scrollable `SelectableText` dialog with `Copy`)
  - `Copy Backup` (copies `exportJsonString()` to clipboard)
  - `Import JSON` (paste dialog, validates via `importJsonString`, displays inline error on failure)
- **Data Management** (each guarded by confirmation `AlertDialog`):
  - `Load Sample Data`
  - `Clear All Expenses` (destructive)
  - `Reset App Defaults` (destructive)
- **About footer**: `smarTrack · v1.0.0` summary card.
- Layout `>= 820px`: Left = Budgets & Currency + Appearance; Right = Local JSON Storage + Data Management; full-width footer below.

---

## 12. Automated Tests (`test/smartrack_test.dart`)

Five tests covering persistence, recovery, business logic, and responsive layouts:

1. **Real-disk persistence across restarts** — uses `Directory.systemTemp` + `FileJsonStorageAdapter`, confirms first-run seeding creates `smartrack_data.json`, changes currency (`BDT`), budgets, dark theme, adds an expense, restarts a fresh `ExpenseController` on the same directory, asserts every field and JSON `version == 1`.
2. **Corrupt JSON recovery** — writes `{not valid json!!!` to `smartrack_data.json`, asserts app initializes safely with empty list, sets `lastError`, and preserves exact corrupt bytes in `smartrack_data.json.corrupt.bak`.
3. **Export, import, delete, and undo restore** — verifies full JSON round-trip, `deleteExpense` + `restoreExpense`, `totalForDay`, and `FormatException` on invalid JSON import.
4. **Phone layout (`390×844`)** — asserts `NavigationBar` shown (`NavigationRail` hidden), taps `Add Expense`, fills amount & title, taps `Save Expense`, confirms entry saved.
5. **iPad landscape layout (`1194×834`)** — asserts extended `NavigationRail` + `Local JSON` pill shown (`NavigationBar` hidden), switches to `Expenses` (asserts Master-Detail `Duplicate` & `Delete Expense`), `Insights` (`Category Breakdown`), and `Settings` (`Local JSON Storage` & `View JSON`).

---

## 13. Rebuild-From-Scratch Checklist

1. **Scaffold project**
   ```bash
   flutter create --platforms=android,ios --project-name=smartrack --org=com.smartrack --description="smarTrack - Daily expense tracker with local JSON storage" .
   ```
2. **Add dependencies**
   ```bash
   flutter pub add path_provider intl
   ```
3. **Set exact app display names**
   - `android/app/src/main/AndroidManifest.xml`: `android:label="smarTrack"`
   - `ios/Runner/Info.plist`: `CFBundleDisplayName` and `CFBundleName` → `smarTrack`
   - Verify `ios/Runner.xcodeproj/project.pbxproj` has `TARGETED_DEVICE_FAMILY = "1,2";`
4. **Create `lib/` modules in dependency order**
   1. `lib/models/expense.dart`
   2. `lib/utils/formatters.dart`
   3. `lib/data/local_json_store.dart`
   4. `lib/data/seed_data.dart`
   5. `lib/state/expense_controller.dart`
   6. `lib/theme/app_theme.dart`
   7. `lib/widgets/summary_hero_card.dart`
   8. `lib/widgets/charts.dart`
   9. `lib/widgets/expense_tile.dart`
   10. `lib/widgets/expense_editor_sheet.dart`
   11. `lib/screens/settings_screen.dart` (exports `showBudgetDialog`)
   12. `lib/screens/home_screen.dart`
   13. `lib/screens/expenses_screen.dart`
   14. `lib/screens/insights_screen.dart`
   15. `lib/widgets/responsive_shell.dart`
   16. `lib/main.dart`
5. **Replace boilerplate test** with `test/smartrack_test.dart`.
6. **Verify**
   ```bash
   flutter analyze
   flutter test
   JAVA_HOME=/Library/Java/JavaVirtualMachines/temurin-17.jdk/Contents/Home flutter build apk --debug
   ```
   *(Adjust `JAVA_HOME` to your local JDK 17 path if Gradle reports a JDK 25 incompatibility.)*
7. **Preview in Android Studio** — open the project folder, select an Android emulator or device, and press **Run**. No Xcode installation is needed for Android development or editing the Dart/iOS template files.
