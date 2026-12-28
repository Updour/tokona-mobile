# Project Standards & AI Agent Guidelines

## CRITICAL RULE: Line Code Limit (Max 300 LOC)
1. Never write any code file exceeding 300 lines of code (`<= 300 LOC`).
2. If a file is reaching 250 lines, proactively split it into modular sub-files following Clean Architecture and SOLID principles.
3. Every module must be broken down into:
   - Separate Schema & DDL files
   - Dedicated DAOs (Data Access Objects)
   - Granular Sub-Widgets
   - Dedicated Models & DTOs

## Code Quality & Senior Engineering Standards
1. **No Relative Traversal Imports:** Never use relative paths like `../../../*`. Always use package imports: `package:tokona/...`.
2. **No AI Emojis & Cliché Comments:**
   - Never put emojis in code, snackbars, logs, or UI strings unless explicitly requested.
   - Do not write robotic numbered comments like `// 1. Simpan Header`, `// 2. Potong Stok`, `// 3. Masukkan ke Outbox`.
   - Write natural, idiomatic code where class and method names clearly express their purpose.
3. **No Navigation Drawers:** Use Bottom Navigation Bar or Bottom Sheets designed for smartphone ergonomics.
4. **Dynamic RBAC & Navigation:** Bottom navigation and available features must be dynamically driven by Super Admin & Store Owner rules per tenant and role.
5. **Multi-Unit Inventory & HPP:** Products must support multi-tier packaging (Pcs, Bundle, Dus/Karton) with conversion factors and accurate HPP calculations (never apply sales rounding to HPP modal; keep `stock_batches` synced on purchase, receive, sale, and void).

## Ponytail Principle (Minimal & Pragmatic Code)
Before writing new code or adding a dependency, walk this ladder:
1. Does this genuinely need to exist? (Skip speculative features / YAGNI.)
2. Does a helper, DAO, or widget already exist in the codebase? (Reuse it.)
3. Can Dart/Flutter standard APIs handle it cleanly?
4. Can an already-installed package handle it?
5. Only then write the smallest clear implementation that preserves security, error handling, validation, and accessibility.

## UI/UX Pro Rules (Flutter POS Ergonomics)
1. **Theme & Contrast First:** Always use theme tokens (`context.surfaceColor`, `context.subtleBg`, `context.textMain`, `context.textSub`, `AppColors`, `AppTypography`) instead of hardcoded light/dark colors so both light and dark modes stay legible (minimum WCAG contrast 4.5:1).
2. **Touch Targets & Ergonomics:** Minimum 44x44dp tap targets for primary actions; use `SafeArea` and `viewInsets.bottom` on modal bottom sheets so keyboards never cover submit buttons.
3. **Everyday User Copy:** Write short, plain Indonesian labels for non-technical store owners. Hide developer-only fields (URLs, JSON, headers, mappings) behind an explicit `Mode Lanjutan (Admin)` toggle.
4. **Low-RAM (2GB) Performance:** Avoid heavy image decoding on lists, use `ListView.builder` for unbounded lists, keep splash/init non-blocking, and dispose all `TextEditingController`s cleanly.
5. **Pre-Delivery Check:** Verify dark mode legibility, empty/loading/error states, zero overflow on narrow screens, and run `flutter analyze` on touched files.
