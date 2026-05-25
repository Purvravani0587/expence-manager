# ExpenseIQ — Premium Offline Expense Manager

A production-ready, offline-first Flutter expense manager app with a premium glassmorphism UI, built without Firebase.

---

## Features

| Feature | Details |
|---|---|
| **Income & Expenses** | Add, edit, delete transactions with categories |
| **Wallet Management** | Multiple wallets (Cash, Bank, Credit Card, etc.) |
| **Budget Planner** | Set monthly budgets per category with progress tracking |
| **Analytics** | Pie charts, bar charts, line charts, monthly trends |
| **Transaction History** | Grouped by date, searchable, filterable |
| **Export Reports** | CSV export with date range picker, shareable |
| **Dark / Light Mode** | Persistent theme toggle |
| **Offline Support** | 100% local — Hive database, no internet required |
| **Splash Screen** | Animated logo with smooth transitions |

---

## Tech Stack

- **Flutter** — UI framework
- **Dart** — Language
- **Hive** — Local NoSQL database (offline-first)
- **Provider** — State management
- **fl_chart** — Charts (pie, bar, line)
- **shared_preferences** — Theme persistence
- **google_fonts** — Poppins typography
- **csv + share_plus** — Report export & sharing
- **intl** — Date/currency formatting
- **uuid** — Unique IDs

---

## Project Structure

```
lib/
├── core/
│   ├── constants/       # App constants, categories, icons
│   ├── theme/           # Dark & light themes, colors, gradients
│   └── utils/           # Currency & date formatters
├── data/
│   ├── models/          # Hive models (Transaction, Wallet, Budget)
│   └── repositories/    # Data access layer
├── providers/           # ChangeNotifier providers
├── screens/
│   ├── splash/          # Animated splash screen
│   ├── home/            # Dashboard + bottom nav
│   ├── add_transaction/ # Add/edit transaction form
│   ├── history/         # Transaction history with search
│   ├── budget/          # Monthly budget planner
│   ├── analytics/       # Charts & insights
│   ├── wallet/          # Wallet management
│   ├── reports/         # CSV export
│   └── settings/        # Theme toggle, app info
└── widgets/
    ├── cards/           # TransactionCard, WalletCard
    ├── charts/          # PieChart, BarChart, LineChart
    └── common/          # GlassCard, GradientButton, AnimatedCounter
```

---

## Getting Started

### Prerequisites
- Flutter SDK ≥ 3.12.0
- Dart SDK ≥ 3.0.0

### Run

```bash
flutter pub get
flutter run
```

### Build (Android)

```bash
flutter build apk --release
```

### Build (iOS)

```bash
flutter build ios --release
```

---

## Architecture

Clean architecture with separation of concerns:

- **Models** — Hive-annotated data classes with `.g.dart` adapters
- **Repositories** — All database operations isolated here
- **Providers** — Business logic, state, and repository orchestration
- **Screens** — Pure UI, consume providers via `context.watch` / `context.read`
- **Widgets** — Reusable, stateless UI components

---

## Database Schema

### TransactionModel (typeId: 1)
| Field | Type | Description |
|---|---|---|
| id | String | UUID |
| title | String | Transaction name |
| amount | double | Amount |
| type | TransactionType | income / expense |
| category | String | Category name |
| date | DateTime | Transaction date |
| note | String? | Optional note |
| walletId | String | Associated wallet |

### WalletModel (typeId: 2)
| Field | Type | Description |
|---|---|---|
| id | String | UUID |
| name | String | Wallet name |
| balance | double | Current balance |
| icon | String | Emoji icon |
| colorValue | int | Color as int |
| isDefault | bool | Default wallet flag |

### BudgetModel (typeId: 3)
| Field | Type | Description |
|---|---|---|
| id | String | UUID |
| category | String | Expense category |
| limit | double | Budget limit |
| month | int | Month (1–12) |
| year | int | Year |

---

## UI Design

- **Glassmorphism** cards with `BackdropFilter` blur
- **Gradient** buttons and balance cards
- **Animated** number counters
- **Dismissible** transaction cards (swipe to delete)
- **Responsive** layout for all screen sizes
- **Poppins** font via Google Fonts

---

## License

MIT License — free to use and modify.
