# Transport Categories Expansion Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add 6 new transport modes (Motorcycle, Bicycle, ElectricBus, MetroBus, Rickshaw, Carpool) grouped under 4 category tabs in the Daily Log Transport section, with the existing modes kept working and backward-compatible with old data.

**Architecture:** One new field on `DailyLog` (`transportCategory`) and one new `EmissionFactors.factorFor(mode, subMode)` helper that resolves all 10 modes + the Carpool sub-mode. The Transport section in `daily_log_screen.dart` gains a 4-tab category bar, a dynamic mode grid, and conditional sub-pickers (car sub-mode, carpool vehicle, passengers stepper, bicycle badge). No new dependencies.

**Tech Stack:** Flutter 3.x, Dart 3.x, Provider (existing). `flutter_test` for unit + widget tests.

---

## File Structure

### Modified files
- `lib/models/models.dart` — new field, new emission factors, `factorFor` helper, updated carbon math.
- `lib/screens/daily_log_screen.dart` — new `_category` + `_carpoolVehicle` state, category tab bar, dynamic mode grid, conditional sub-pickers.
- `test/models/daily_log_test.dart` — new test cases (motorcycle, bicycle, electric bus, metro bus, rickshaw, carpool variants, category default).

No new files.

---

## Task 1: Add new emission factors + `factorFor` helper

**Files:**
- Modify: `lib/models/models.dart`

- [ ] **Step 1: Add new constants to `EmissionFactors`**

In `lib/models/models.dart`, find the `EmissionFactors` class. After the existing `carFactor` static method, add:

```dart
  // Other transport modes – kg CO2 per km (per passenger where applicable).
  // Sources: UK DEFRA 2024, IEA EV Outlook, India/Pak auto-rickshaw avg.
  static const double motorcycle = 0.103;
  static const double bicycle = 0.0;
  static const double electricBus = 0.020;
  static const double metroBus = 0.028;
  static const double rickshaw = 0.075;
  // Carpool sub-mode factors (per passenger for the car case).
  static const double carpoolBike = 0.103;
  static const double carpoolCar = 0.171; // matches carPetrolAcOff
  static const double carpoolRickshaw = 0.075;
```

- [ ] **Step 2: Add the `factorFor` helper**

After the new constants, add:

```dart
  /// Returns the kg CO2 per km per passenger for the given [mode].
  /// [carSubMode] is consulted for modes that have a sub-mode
  /// (Car, Carpool). Unknown / null modes return 0.
  static double factorFor(String mode, String? carSubMode) {
    switch (mode) {
      case 'Motorcycle':
        return motorcycle;
      case 'Bicycle':
        return bicycle;
      case 'Car':
        return carFactor(carSubMode);
      case 'Bus':
        return bus;
      case 'ElectricBus':
        return electricBus;
      case 'MetroBus':
        return metroBus;
      case 'Train':
        return train;
      case 'Rikshaw':
        return rickshaw;
      case 'Carpool':
        switch (carSubMode) {
          case 'Bike':
            return carpoolBike;
          case 'Car':
            return carpoolCar;
          case 'Rickshaw':
            return carpoolRickshaw;
        }
        return carpoolCar; // sensible default
      default:
        return 0.0;
    }
  }
```

- [ ] **Step 3: Run analyze**

Run: `D:\flutter\flutter\bin\flutter analyze`
Expected: 0 errors, 0 new warnings.

---

## Task 2: Add `transportCategory` field + carbon math update

**Files:**
- Modify: `lib/models/models.dart`

- [ ] **Step 1: Add the field to `DailyLog`**

Find the `DailyLog` class fields. After `transportMode`, add:

```dart
  /// Top-level grouping for the transport mode. Derived from
  /// [transportMode] when missing. Persisted to support category
  /// tab navigation on reload.
  String transportCategory; // 'TwoWheeler'|'Car'|'Public'|'Local'|'None'
```

- [ ] **Step 2: Update the constructor**

In the `DailyLog` constructor, add a parameter for `transportCategory` (defaulting to empty so the initializer list can derive it). Find the constructor:

```dart
  DailyLog({
    required this.date,
    this.transportMode = 'Car',
    this.carSubMode,
    int passengers = 1,
    ...
  })
```

Add `String transportCategory = ''` to the parameter list, before the closing `})`. Update the initializer list. Find:

```dart
  })  : completedHabits = completedHabits ?? [],
        plasticFreeGoals = plasticFreeGoals ?? [],
        passengers = (passengers < 1 ? 1 : passengers);
```

Replace with:

```dart
  })  : completedHabits = completedHabits ?? [],
        plasticFreeGoals = plasticFreeGoals ?? [],
        passengers = (passengers < 1 ? 1 : passengers),
        transportCategory = transportCategory.isEmpty
            ? categoryFor(transportMode)
            : transportCategory;
```

- [ ] **Step 3: Add the `categoryFor` static helper above the `DailyLog` class**

Above the `class DailyLog {` line, add:

```dart
/// Returns the transport category for a given [mode]. Used to
/// backfill [DailyLog.transportCategory] when a legacy log is
/// loaded without it.
String categoryFor(String mode) {
  switch (mode) {
    case 'Motorcycle':
    case 'Bicycle':
      return 'TwoWheeler';
    case 'Car':
      return 'Car';
    case 'Bus':
    case 'ElectricBus':
    case 'MetroBus':
    case 'Train':
      return 'Public';
    case 'Rikshaw':
    case 'Carpool':
      return 'Local';
    default:
      return 'None';
  }
}
```

- [ ] **Step 4: Update `carbonFromTransport`**

Find:

```dart
  double get carbonFromTransport {
    switch (transportMode) {
      case 'Car':
        final factor = EmissionFactors.carFactor(carSubMode);
        final p = passengers < 1 ? 1 : passengers;
        return transportDistance * factor / p;
      case 'Bus':
        return transportDistance * EmissionFactors.bus;
      case 'Train':
        return transportDistance * EmissionFactors.train;
      default:
        return 0;
    }
  }
```

Replace with:

```dart
  bool get _passengerDivide {
    if (transportMode == 'Car') return true;
    if (transportMode == 'Carpool' &&
        (carSubMode == 'Car' || carSubMode == 'Rickshaw')) {
      return true;
    }
    return false;
  }

  double get carbonFromTransport {
    final factor =
        EmissionFactors.factorFor(transportMode, carSubMode);
    final p = _passengerDivide ? (passengers < 1 ? 1 : passengers) : 1;
    return transportDistance * factor / p;
  }
```

- [ ] **Step 5: Update `toMap`**

Find the `toMap` method's return. After `'transportMode': transportMode,` add:

```dart
      'transportCategory': transportCategory,
```

- [ ] **Step 6: Update `fromMap`**

In the `fromMap` factory, after the `transportMode: m['transportMode'] as String,` line, add:

```dart
      transportCategory: (m['transportCategory'] as String?) ??
          categoryFor(m['transportMode'] as String),
```

- [ ] **Step 7: Update `copyWith`**

Find `copyWith`. Add `String? transportCategory` to the named parameters, and in the returned `DailyLog(...)` add `transportCategory: transportCategory ?? this.transportCategory,`.

- [ ] **Step 8: Run analyze + existing tests**

Run: `D:\flutter\flutter\bin\flutter analyze`
Expected: 0 errors, 0 new warnings.

Run: `D:\flutter\flutter\bin\flutter test test/models/daily_log_test.dart`
Expected: existing 13 tests pass; pre-existing test files unchanged.

---

## Task 3: Tests for new modes and carbon math

**Files:**
- Modify: `test/models/daily_log_test.dart`

- [ ] **Step 1: Add the new test cases**

Open `test/models/daily_log_test.dart` and add a new group at the end (before the closing `}` of `main`):

```dart
  group('DailyLog expanded transport modes', () {
    test('Motorcycle: factor applied, passengers ignored', () {
      final log = DailyLog(
        date: '2026-06-15',
        transportMode: 'Motorcycle',
        transportDistance: 100,
        passengers: 3,
      );
      // 100 * 0.103 = 10.3 (no division)
      expect(log.carbonFromTransport, closeTo(10.30, 0.001));
    });

    test('Bicycle: zero emissions', () {
      final log = DailyLog(
        date: '2026-06-15',
        transportMode: 'Bicycle',
        transportDistance: 100,
      );
      expect(log.carbonFromTransport, 0.0);
    });

    test('Electric Bus: lower than diesel Bus', () {
      final electric = DailyLog(
        date: '2026-06-15',
        transportMode: 'ElectricBus',
        transportDistance: 50,
      );
      final diesel = DailyLog(
        date: '2026-06-15',
        transportMode: 'Bus',
        transportDistance: 50,
      );
      expect(electric.carbonFromTransport,
          lessThan(diesel.carbonFromTransport));
      // 50 * 0.020 = 1.0
      expect(electric.carbonFromTransport, closeTo(1.00, 0.001));
    });

    test('Metro Bus: factor applied', () {
      final log = DailyLog(
        date: '2026-06-15',
        transportMode: 'MetroBus',
        transportDistance: 50,
      );
      // 50 * 0.028 = 1.4
      expect(log.carbonFromTransport, closeTo(1.40, 0.001));
    });

    test('Rickshaw: factor applied, passengers ignored', () {
      final log = DailyLog(
        date: '2026-06-15',
        transportMode: 'Rikshaw',
        transportDistance: 20,
        passengers: 3,
      );
      // 20 * 0.075 = 1.5
      expect(log.carbonFromTransport, closeTo(1.50, 0.001));
    });

    test('Carpool-Bike: no passenger division (solo)', () {
      final log = DailyLog(
        date: '2026-06-15',
        transportMode: 'Carpool',
        carSubMode: 'Bike',
        transportDistance: 50,
        passengers: 4,
      );
      // 50 * 0.103 = 5.15
      expect(log.carbonFromTransport, closeTo(5.15, 0.001));
    });

    test('Carpool-Car: divides by passengers', () {
      final log = DailyLog(
        date: '2026-06-15',
        transportMode: 'Carpool',
        carSubMode: 'Car',
        transportDistance: 60,
        passengers: 4,
      );
      // 60 * 0.171 / 4 = 2.565
      expect(log.carbonFromTransport, closeTo(2.565, 0.001));
    });

    test('Carpool-Rickshaw: divides by passengers', () {
      final log = DailyLog(
        date: '2026-06-15',
        transportMode: 'Carpool',
        carSubMode: 'Rickshaw',
        transportDistance: 30,
        passengers: 2,
      );
      // 30 * 0.075 / 2 = 1.125
      expect(log.carbonFromTransport, closeTo(1.125, 0.001));
    });

    test('Transport category defaults from mode on construction', () {
      expect(DailyLog(date: '2026-06-15', transportMode: 'Motorcycle')
              .transportCategory,
          'TwoWheeler');
      expect(DailyLog(date: '2026-06-15', transportMode: 'Car')
              .transportCategory,
          'Car');
      expect(DailyLog(date: '2026-06-15', transportMode: 'ElectricBus')
              .transportCategory,
          'Public');
      expect(DailyLog(date: '2026-06-15', transportMode: 'Carpool')
              .transportCategory,
          'Local');
    });

    test('fromMap backfills category when missing (legacy data)', () {
      final m = {
        'date': '2026-06-15',
        'transportMode': 'Motorcycle',
        'transportDistance': 50.0,
        'dietType': 'Low',
        'meals': 2,
        'completedHabits': <String>[],
        'bottlesUsed': 0,
        'packagingUsed': 0,
        'bagsUsed': 0,
        'plasticFreeGoals': <String>[],
      };
      final log = DailyLog.fromMap(m);
      expect(log.transportCategory, 'TwoWheeler');
    });

    test('toMap / fromMap round-trips transportCategory', () {
      final log = DailyLog(
        date: '2026-06-15',
        transportMode: 'Carpool',
        carSubMode: 'Car',
        passengers: 3,
        transportDistance: 40,
      );
      final m = log.toMap();
      expect(m['transportCategory'], 'Local');
      final restored = DailyLog.fromMap(m);
      expect(restored.transportCategory, 'Local');
      expect(restored.carSubMode, 'Car');
      expect(restored.passengers, 3);
    });
  });
```

- [ ] **Step 2: Run the new tests**

Run: `D:\flutter\flutter\bin\flutter test test/models/daily_log_test.dart`
Expected: PASS — 24 tests (13 existing + 11 new) all green.

---

## Task 4: Update UI — category tab bar + dynamic mode grid

**Files:**
- Modify: `lib/screens/daily_log_screen.dart`

- [ ] **Step 1: Add the new state fields and category map**

In `_DailyLogScreenState`, add the new fields after the existing `int _passengers = 1;`:

```dart
  String _category = 'Car';
  String _carpoolVehicle = 'Car';
```

Add a private static map for the reverse lookup. After the existing `_carSubModes` constant list, add:

```dart
  /// All available transport modes, grouped by category. Each entry
  /// is (mode, emoji, label).
  static const _modesByCategory = {
    'TwoWheeler': [
      ('Motorcycle', '🏍️', 'Motorcycle'),
      ('Bicycle', '🚲', 'Bicycle'),
    ],
    'Car': [
      ('Car', '🚗', 'Car'),
    ],
    'Public': [
      ('Bus', '🚌', 'Bus'),
      ('ElectricBus', '⚡🚌', 'Electric Bus'),
      ('MetroBus', '🚐', 'Metro / BRT'),
      ('Train', '🚆', 'Train'),
    ],
    'Local': [
      ('Rikshaw', '🛺', 'Rickshaw'),
      ('Carpool', '👥', 'Carpool'),
    ],
  };

  static const _categories = [
    ('TwoWheeler', 'Two-Wheelers'),
    ('Car', 'Cars'),
    ('Public', 'Public Transport'),
    ('Local', 'Local Transport'),
  ];
```

- [ ] **Step 2: Update `_loadLogForDate`**

In `_loadLogForDate`, after `setState(() {`, add:

```dart
      _category = log?.transportCategory ??
          (log != null ? categoryFor(log.transportMode) : 'Car');
      _carpoolVehicle = log?.carSubMode ?? 'Car';
```

Also add `import '../models/models.dart';` is already present.

- [ ] **Step 3: Update the `_transportCarbon` getter and `_save`**

The existing `_transportCarbon` getter already uses `EmissionFactors.carFactor` only for Car. Update it to use the new helper for clarity:

```dart
  double get _transportCarbon {
    final factor = EmissionFactors.factorFor(_transport, _carSubMode);
    final p = (_transport == 'Car' ||
            (_transport == 'Carpool' &&
                (_carpoolVehicle == 'Car' ||
                    _carpoolVehicle == 'Rickshaw')))
        ? (_passengers < 1 ? 1 : _passengers)
        : 1;
    return _distance * factor / p;
  }
```

In `_save`, after `carSubMode: _transport == 'Car' ? _carSubMode : null,` add:

```dart
      transportCategory: _category,
```

- [ ] **Step 4: Replace the existing mode grid with the new category-driven layout**

Find the existing mode grid inside the Transportation section:

```dart
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 10, mainAxisSpacing: 10,
                  childAspectRatio: 1.2,
                  children: _transportModes.map((m) {
                    final sel = _transport == m.$1;
                    return GestureDetector(
                      onTap: () => setState(() => _transport = m.$1),
                      child: AnimatedContainer(
                        ...
                      ),
                    );
                  }).toList(),
                ),
```

Replace the entire `GridView.count` with the new layout. The replacement renders: a category tab row, then a 2-column grid of the modes in the active category.

```dart
                // Category tab bar
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _categories.map((c) {
                      final sel = _category == c.$1;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () => setState(() => _category = c.$1),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: sel
                                  ? AppColors.primary
                                  : AppColors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: sel
                                    ? AppColors.primary
                                    : AppColors.divider,
                              ),
                            ),
                            child: Text(
                              c.$2,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: sel
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                                color: sel
                                    ? Colors.white
                                    : AppColors.textMedium,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 12),
                // Mode grid for the active category
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.2,
                  children: (_modesByCategory[_category] ?? const [])
                      .map((m) {
                    final sel = _transport == m.$1;
                    return GestureDetector(
                      onTap: () => setState(() {
                        _transport = m.$1;
                        // Reset sub-mode state when switching to a
                        // different mode so we don't carry stale
                        // car sub-mode into Bicycle, etc.
                        if (m.$1 == 'Car') {
                          _carSubMode = _carSubMode.isEmpty
                              ? 'PetrolAcOff'
                              : _carSubMode;
                        } else {
                          _carSubMode = '';
                        }
                        if (m.$1 == 'Carpool') {
                          _carpoolVehicle =
                              _carpoolVehicle.isEmpty
                                  ? 'Car'
                                  : _carpoolVehicle;
                          // Mirror the carpool vehicle into
                          // carSubMode so the existing carbon math
                          // picks it up.
                          _carSubMode = _carpoolVehicle;
                        }
                      }),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        decoration: BoxDecoration(
                          color: sel
                              ? AppColors.primaryLight
                              : AppColors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: sel
                                ? AppColors.primary
                                : AppColors.divider,
                            width: sel ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(m.$2,
                                style: const TextStyle(fontSize: 22)),
                            const SizedBox(height: 4),
                            Text(
                              m.$3,
                              style: TextStyle(
                                fontSize: 11,
                                color: sel
                                    ? AppColors.primaryDark
                                    : AppColors.textMedium,
                                fontWeight: sel
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
```

- [ ] **Step 5: Add the conditional sub-pickers below the distance slider**

Find the existing block that begins with `if (_transport == 'Car') ...[` (the car sub-picker). After it, add the new conditional blocks for Carpool and Bicycle. The full block becomes:

```dart
                if (_transport == 'Car') ...[
                  const SizedBox(height: 14),
                  const _FieldLabelSmall('Car type'),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _carSubModes.map((m) {
                      final sel = _carSubMode == m.$1;
                      return GestureDetector(
                        onTap: () => setState(() => _carSubMode = m.$1),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: sel
                                ? AppColors.primaryLight
                                : AppColors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: sel
                                  ? AppColors.primary
                                  : AppColors.divider,
                              width: sel ? 2 : 1,
                            ),
                          ),
                          child: Text(
                            m.$2,
                            style: TextStyle(
                              fontSize: 12,
                              color: sel
                                  ? AppColors.primaryDark
                                  : AppColors.textMedium,
                              fontWeight: sel
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
                if (_transport == 'Carpool') ...[
                  const SizedBox(height: 14),
                  const _FieldLabelSmall('Vehicle type'),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: const [
                      ('Bike', '🏍️ Bike'),
                      ('Car', '🚗 Car'),
                      ('Rickshaw', '🛺 Rickshaw'),
                    ].map((m) {
                      final sel = _carpoolVehicle == m.$1;
                      return GestureDetector(
                        onTap: () => setState(() {
                          _carpoolVehicle = m.$1;
                          _carSubMode = m.$1; // mirror for carbon math
                        }),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: sel
                                ? AppColors.primaryLight
                                : AppColors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: sel
                                  ? AppColors.primary
                                  : AppColors.divider,
                              width: sel ? 2 : 1,
                            ),
                          ),
                          child: Text(
                            m.$2,
                            style: TextStyle(
                              fontSize: 12,
                              color: sel
                                  ? AppColors.primaryDark
                                  : AppColors.textMedium,
                              fontWeight: sel
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
                if (_transport == 'Bicycle') ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('🌱', style: TextStyle(fontSize: 14)),
                        SizedBox(width: 6),
                        Text(
                          'Zero emissions!',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.primaryDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (_transport == 'Car' ||
                    (_transport == 'Carpool' &&
                        (_carpoolVehicle == 'Car' ||
                            _carpoolVehicle == 'Rickshaw'))) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Icon(Icons.person_outline,
                          size: 16, color: AppColors.textMedium),
                      const SizedBox(width: 6),
                      const Text(
                        'Number of Passengers',
                        style: TextStyle(
                            fontSize: 13, color: AppColors.textMedium),
                      ),
                      const Spacer(),
                      _Stepper(
                        value: _passengers,
                        min: 1,
                        max: 8,
                        onChange: (v) =>
                            setState(() => _passengers = v),
                      ),
                    ],
                  ),
                ],
```

- [ ] **Step 6: Remove the now-unused `_transportModes` constant**

The old `_transportModes` list is no longer referenced. Delete it from the class (search for `static const _transportModes = [` and remove the whole declaration including the trailing `];`).

- [ ] **Step 7: Run analyze + full test suite**

Run: `D:\flutter\flutter\bin\flutter analyze`
Expected: 0 errors, 0 new warnings.

Run: `D:\flutter\flutter\bin\flutter test`
Expected: 79 pass / 3 fail (pre-existing `ink_sparkle.frag` failures).

---

## Task 5: Final verification

- [ ] **Step 1: Run analyzer one more time**

Run: `D:\flutter\flutter\bin\flutter analyze`
Expected: 0 errors, 0 new warnings.

- [ ] **Step 2: Run full test suite**

Run: `D:\flutter\flutter\bin\flutter test`
Expected: 79 pass / 3 fail (pre-existing). Net new tests: 11 (from Task 3). All pass.

- [ ] **Step 3: On-device smoke**

Run: `D:\flutter\flutter\bin\flutter run -d <device-id>`

Walk through:
- Daily Log tab → **Two-Wheelers** category visible by default? No — the loaded mode might be Car. Tap each category and verify the right modes appear.
- Motorcycle: enter 50 km → preview shows `5.15 kg`.
- Bicycle: enter 50 km → preview shows `0.00 kg` + green "🌱 Zero emissions!" pill.
- **Cars** → Car → choose Electric → 50 km, 2 passengers → `1.50 kg`.
- **Public** → Electric Bus → 50 km → `1.00 kg`. Metro Bus → `1.40 kg`.
- **Local** → Rickshaw → 30 km → `2.25 kg`. Carpool → vehicle Car → 60 km, 4 passengers → `2.57 kg`. Carpool → vehicle Bike → 50 km, 4 passengers → `5.15 kg` (no division).
- Save → check Firestore `dailyLogs/{uid-date}` doc has `transportCategory: "Local"` (or whichever), `transportMode: "Carpool"`, `carSubMode: "Car"`, `passengers: 4`.
- Sign out → sign back in → the saved log loads with the right category tab pre-selected.

---

## Self-Review Notes

**Spec coverage:**
- 10 modes + Carpool: Tasks 1, 2, 3, 4.
- 4 category tabs: Task 4.
- Backward compatibility (old `Car/Bus/Train/Bike/Rikshaw/None` work): Task 2 (constructor defaults + `categoryFor` helper + `fromMap` backfill).
- Bicycle 0 kg + pill: Tasks 2, 4.
- Carpool nested vehicle type: Tasks 1, 2, 4.
- Passengers divide where appropriate: Task 2 (`_passengerDivide`).
- Tests: Task 3 (11 new).

**Type consistency:**
- `EmissionFactors.factorFor(mode, subMode)` defined Task 1; used in `DailyLog.carbonFromTransport` Task 2; used in `daily_log_screen._transportCarbon` Task 4.
- `categoryFor(mode)` defined Task 2; used in `DailyLog` constructor and `fromMap` Task 2; used in `_loadLogForDate` Task 4.
- `_modesByCategory` map keys match the `categoryFor` return values.

**Placeholders:** none.

**Risks:** the Transport card is now dense. Acceptable; the rest of the form is unaffected.
