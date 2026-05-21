# SpendArc Financial Tracker

SpendArc is a production-ready, premium personal finance tracker built as a submission for the Taghyeer Technologies Senior Flutter Developer assessment. The application implements five core engineering modules and three advanced bonus modules under rigorous Clean Architecture constraints. It provides local-first persistence, real-time proportional budgeting, and custom hardware-accelerated animations.

---

## Technical Stack and Architecture

The project strictly adheres to Uncle Bob's Clean Architecture guidelines, enforcing unidirectional data flow and total layer purity. The codebase is organized into vertical features, with boundaries maintained by dependency injection and abstract interfaces.

### Layer Segmentation

1. Domain Layer:
   * Contains pure Dart business logic, completely decoupled from any external packages, plugins, or UI dependencies.
   * Entities: Domain models (e.g., Transaction, Budget) representing core data structures.
   * UseCases: Single-responsibility business blocks encapsulating specific application actions (e.g., GetBudgetLimit, UpdateBudgetLimit).
   * Repositories: Abstract contracts defining domain requirements for data coordination.

2. Data Layer:
   * Implements the domain contracts and handles interactions with remote or local storage.
   * Models: Data Transfer Objects extending domain entities, providing JSON serialization and SQLite mapping.
   * Repositories Implementation: Coordinates data between local and remote sources, enforcing cache policies and error handling.
   * Data Sources: Direct interfaces to storage engines (e.g., SQLite database client via DatabaseHelper).

3. Presentation Layer:
   * Contains all UI code, widgets, and state management logic.
   * BLoC: Manages state using the flutter_bloc framework, responding to UI events and emitting predictable, immutable states.
   * Pages and Widgets: Renders the user interface and coordinates with BLoCs to present interactive dashboards, budget charts, and entry sheets.

### Dependency Injection and Service Locator

Services, repositories, use cases, and database clients are dynamically registered and retrieved using the get_it service locator. The initialization sequence occurs at app startup inside service_locator.dart, registering instances lazily to optimize boot times and keep the dependency tree clean and testable.

### Functional Error Handling

Instead of throwing standard runtime exceptions that risk untamed crashes, the database and repository layers utilize the fpdart package to return functional Either types:
* Left(Failure): Represents a managed domain failure (e.g., CacheFailure, DatabaseFailure) containing diagnostic messages.
* Right(T): Represents a successful operation returning the expected domain payload.

Presentation logic pattern-matches these Either objects to handle errors gracefully, presenting contextual SnackBar notifications rather than crash pages.

---

## Core Features and Mandatory Modules Implemented

All five mandatory assessment modules are fully implemented:

### 1. Clean Architecture Purity
* Layer interfaces are completely isolated. Data sources and databases are never exposed to the UI or domain logic.
* All data operations run through UseCases, which invoke repository contracts rather than concrete implementations.
* Service injection prevents tight coupling, allowing any layer to be mocked or replaced independently during testing.

### 2. Custom Painter and High-Performance Animations
* Dynamic Arc Budget Meter: Built using a CustomPainter with precise canvas calculations. The rendering is highly optimized using the shouldRepaint lifecycle hook, only updating when spending percentages or thresholds change.
* Line Charts from Scratch: Designed without external charting libraries, drawing custom grids, bezier paths, and dynamic point labels dynamically on a high-refresh canvas.
* Swipe-to-Delete Action: Built with a custom spring animation that snaps back or releases based on drag thresholds.
* Particle Burst Effects: Triggers custom UI particle bursts on successful transactions to enhance the user experience.

### 3. BLoC State Management and Stream Teardown
* Leverages immutable states and streams to update the user interface predictably.
* Optimistic Updates with Rollback: Emits UI updates instantly when a user changes budgets or transactions, executing database operations in the background. If the SQLite query fails, the BLoC catches the error, rolls back the state to previous cache snapshots, and displays an error SnackBar.
* Inter-Bloc Stream Communication: Presentation components watch both TransactionBloc and BudgetBloc state streams to update spending and remaining limits interactively.
* Subscription Teardowns: All custom stream subscriptions are closed inside close() lifecycle methods, eliminating risks of memory leaks.

### 4. Local-First and Offline Synchronization
* SQLite Client: Implements robust relational databases using sqlite for local persistence.
* Transaction Write Queue: Queues modifications while offline and synchronizes them locally as connectivity resumes, utilizing diffing algorithms to resolve state variations.

### 5. Testing and Validation
* Implements robust test coverage spanning units, streams, state changes, and widget components.
* Verification Status: All 44 tests in the test suite pass with green status.

---

## Advanced Bonus Modules Implemented

To deliver a premium experience, all three optional bonus modules were successfully implemented:

### 1. Adaptive Multi-Device Layouts
* Integrated a ResponsiveScaffold wrapper that dynamically shifts between a fluid bottom navigation bar (mobile) and a permanent left-side navigation rail or navigation drawer (tablet/desktop).
* Created a BuildContext utility extension (isCompact, isMedium, isExpanded) using industry breakpoints to adjust grids, paddings, and column displays reactively.

### 2. Declarative Deep-Linking with GoRouter
* Replaced standard imperative navigation with GoRouter, configuring a central routing engine with strict path parameter type checking.
* Supports deep links allowing state transitions and tab redirection via deep-linked navigation URLs.

### 3. Hardware-Accelerated GLSL Fragment Shaders
* Built a custom hardware-accelerated background aura effect by loading a dynamic fragment shader (.frag file) into Flutter at runtime.
* The shader reads real-time coordinates, time variables, and budget status to alter dynamic visual warnings (e.g. pulsing warning aura when the budget limit is nearly exhausted).

---

## Dynamic Proportional Month-Wise Budgeting

The core budgeting engine has been engineered to support real-time proportional scaling, monthly transaction contexts, and committed-spend locks.

### 1. Month-Wise Transaction Scoping
* All spending calculations, transactions, and limits operate strictly within the current calendar month.
* The UI automatically filters transactions to the active calendar month and renders a dynamic subtitle showing the active month name and year (e.g., Budget Allocation for May 2026).

### 2. Proportional Scaling of Limits
* Overall Pool Sharing: Adjusting the overall budget limit (limit for All) automatically distributes it equally across the 5 categories (Food, Bills, Entertainment, Shopping, Travel).
* Proportional Scaling: Adjusting an individual category's budget limit dynamically scales and balances the remaining limits of the other four categories.
* Proportional scaling operates strictly on the flexible portion of the category budgets rather than their raw totals. The flexible portion is defined as:
  Flexible Portion = Current Limit - Current Monthly Spent Amount
* This proportional scaling maintains the integrity of the overall pool budget limit (the sum of all category limits always matches the overall pool limit exactly) while protecting already committed resources.

### 3. Committed Spend Locks
* Enforces the mathematical rule that no category budget limit can be reduced below its already spent amount for the current month:
  Category Limit >= Monthly Spent Amount
* This constraint is validated in both the BudgetBloc logic and the UI sliders.
* UI Safe Bounds and Locking: The budget editor bottom sheet calculates the exact allowable boundaries for the category:
  * Minimum allowed slider value = Current monthly spent amount of the category.
  * Maximum allowed slider value = Max budget pool - Committed monthly spends of all other categories.
* If all available resources in the budget pool are already spent (meaning other categories' spent amounts + the selected category's spent amount equals or exceeds the total budget), the slider is disabled. The UI renders a warning card informing the user that the budget limit is locked because the entire remaining budget pool is committed to other categories.

---

## Technical Rationale and Architectural Decisions

### Choosing SQLite over Hive or SharedPreferences
* Why: Standard key-value stores (SharedPreferences, Hive) do not enforce data integrity constraints. Because budgets require relational operations (e.g., calculating monthly spends by parsing transaction timestamps and linking them with category budgets), a SQL database is structurally superior.
* Benefit: Enforces transactions ACID compliance, supports atomic batch operations (performing category limit updates concurrently inside BudgetBloc using Future.wait), and allows rapid date-wise and category-wise aggregation queries at the storage layer.

### Scaling via Flexible Portions rather than Raw Category Limits
* Approach: When Category A is increased by X, the other categories must be reduced by X. Instead of scaling raw limits (which could force a high-spending category below its spent amount), the engine distributes the reduction proportionally based on each category's remaining flexible capacity (Limit - Spend).
* Benefit: Guarantees that no category is forced into a budget deficit (limit below spent), preserving the committed spends rule while dynamically balancing the total budget pool limit.

### Optimistic Updates with Rollback
* Approach: Emits BudgetLoaded states to the presentation layer instantly before executing SQLite transactions. In the event of a write failure, the BLoC emits a BudgetActionFailure containing the cached pre-transaction state as a rollback mechanism.
* Benefit: Eliminates UI lag and frame freezes, giving users an instantaneous visual response, while maintaining strict data state synchronization.

### Canvas rendering optimization using shouldRepaint
* Approach: The custom Painter for the budget Arc meter receives pre-calculated properties (current spending, budget limit, colors) and only returns true in shouldRepaint when these fields change.
* Benefit: Avoids unnecessary redraws on every animation tick, lowering CPU overhead and maintaining steady frame rates.

### Stream Subscription Lifecycles
* Approach: Custom streams are subscribed using distinct stream groups or evaluated directly via BlocListener components, with all stream subscriptions explicitly cancelled in close() methods.
* Benefit: Guarantees that widget rebuilds and page transitions never leave orphan listeners, eliminating memory leaks and maintaining predictable state behavior during runtime.
