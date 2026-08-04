# Transport Categories Expansion — Design

## Context

The user wants the Transport section of Daily Log to grow from 6 flat options (Car, Bus, Train, Bike, Walk, None) to a category-driven picker with 10 modes across 4 groups:

- **Two-Wheelers:** Motorcycle, Bicycle (0 kg)
- **Cars:** the 4 car variants added in the previous round (Petrol AC Off/On, Hybrid, Electric)
- **Public Transport:** Bus, Electric Bus, Metro Bus / BRT, Train
- **Local Transport:** Rickshaw, Carpool (with a nested vehicle-type picker: Bike / Car / Rickshaw)

All old `transportMode` values (`'Car'`, `'Bus'`, `'Train'`, `'Bike'`, `'Rikshaw'`, `'None'`) continue to load and work. The change is additive — no data loss, no forced re-tagging of historical logs.

## Decisions (from user)

- **UI layout:** 4 category tabs at the top of the Transport section; one category visible at a time. Old logs land on the tab matching their mode.
- **Carpool vehicle type:** 3 options (Bike, Car, Rickshaw). Passengers stepper appears when the vehicle is Car or Rickshaw (so solo Bike = no stepper).
- **Bicycle:** distance field present; carbon always 0; a small "🌱 Zero emissions!" badge under the distance slider.
- **Migration:** old labels keep working. Legacy `carSubMode == null` falls back to the original `car` factor (0.192 kg/km per passenger).

## Architecture

### Data model — `DailyLog`

Add one field, expand the meaning of two existing fields, no other changes:

- `String transportCategory` (new): one of `'TwoWheeler' | 'Car' | 'Public' | 'Local' | 'None'`. Defaults to the category derived from `transportMode` when null.
- `String transportMode` (existing): expanded vocabulary — `'Motorcycle' | 'Bicycle' | 'Car' | 'Bus' | 'ElectricBus' | 'MetroBus' | 'Train' | 'Rikshaw' | 'Carpool' | 'None'`. All previous values still accepted.
- `String? carSubMode` (existing): now used for both `Car` and `Carpool` (when carpool vehicle = Car). Null for non-car modes.
- `int passengers` (existing): now also used for `Carpool` when vehicle is Car or Rickshaw.

### Carbon math

Single helper resolves the factor for any (mode, subMode) tuple:

```dart
// In EmissionFactors
static double factorFor(String mode, String? carSubMode) {
  switch (mode) {
    case 'Motorcycle':  return 0.103;
    case 'Bicycle':     return 0.0;
    case 'Car':         return carFactor(carSubMode); // existing helper
    case 'Bus':         return 0.089;
    case 'ElectricBus': return 0.020;
    case 'MetroBus':    return 0.028;
    case 'Train':       return 0.041;
    case 'Rikshaw':     return 0.075;
    case 'Carpool':
      switch (carSubMode) {
        case 'Bike':     return 0.103; // same as motorcycle
        case 'Car':      return 0.171; // same as petrol default
        case 'Rickshaw': return 0.075;
      }
      return 0.171; // default to car
    default:           return 0.0; // 'None'
  }
}
```

`DailyLog.carbonFromTransport` becomes:

```dart
double get carbonFromTransport {
  final factor = EmissionFactors.factorFor(transportMode, carSubMode);
  final p = _passengerDivide ? (passengers < 1 ? 1 : passengers) : 1;
  return transportDistance * factor / p;
}

bool get _passengerDivide {
  if (transportMode == 'Car') return true;
  if (transportMode == 'Carpool' &&
      (carSubMode == 'Car' || carSubMode == 'Rickshaw')) {
    return true;
  }
  return false;
}
```

### UI structure (Daily Log > Transport)

```
[Section: Transportation]
  Header + sub-title as today

  [Category tab bar: 4 chips, scrollable if narrow]
    Two-Wheelers | Cars | Public Transport | Local Transport
  Active tab highlighted; tapping switches the mode grid below.

  [Mode grid: 2-column chip list of modes in the active category]
    Two-Wheelers:  [Motorcycle 🏍️] [Bicycle 🚲]
    Cars:          [Car 🚗]
    Public:        [Bus 🚌] [Electric Bus ⚡🚌] [Metro Bus 🚐] [Train 🚆]
    Local:         [Rickshaw 🛺] [Carpool 👥]

  Tapping a mode updates _transport, _category, and conditionally
  clears/resets _carSubMode and _passengers.

  [Distance slider — always visible, max 200 km]
  [if Bicycle: "🌱 Zero emissions!" pill]
  [if Car: existing 4 car sub-mode chips (PetrolAcOff/On, Hybrid, Electric)]
  [if Carpool: 3 vehicle-type chips (Bike, Car, Rickshaw)]
  [if needs passengers: Passengers stepper (1..8)]
  [Carbon hint: live preview]
```

`_category` is a new `String` state on `_DailyLogScreenState`, defaulting to the category of the currently-selected mode. Tapping a tab updates `_category` and re-renders the mode grid.

### Mode → category map

```dart
const _categoryFor = {
  'Motorcycle': 'TwoWheeler',
  'Bicycle':    'TwoWheeler',
  'Car':        'Car',
  'Bus':        'Public',
  'ElectricBus':'Public',
  'MetroBus':   'Public',
  'Train':      'Public',
  'Rikshaw':    'Local',
  'Carpool':    'Local',
  'None':       'None',
};
```

### Files

#### Modified
- `lib/models/models.dart`:
  - Add `String transportCategory` to `DailyLog`.
  - Update `carbonFromTransport` to use `EmissionFactors.factorFor`.
  - Add `_passengerDivide` private getter.
  - Update `toMap` / `fromMap` / `copyWith` for the new field.
- `lib/models/models.dart`:
  - Add 6 new constants (`motorcycle`, `bicycle`, `electricBus`, `metroBus`, `rickshaw`, `carpool*`).
  - Add `EmissionFactors.factorFor(mode, subMode)`.
- `lib/screens/daily_log_screen.dart`:
  - Add `_category` state.
  - Add `_categoryFor` map and `_modesForCategory` getter.
  - Add `_carpoolVehicle` state (one of `'Bike' | 'Car' | 'Rickshaw'`).
  - Replace the existing mode grid with category tabs + dynamic grid.
  - Insert a `TabBar`-like row of 4 buttons (no `TabBar` widget — simple `GestureDetector` chips) at the top of the Transport card.
  - Conditional sub-pickers for Car, Carpool, Bicycle.
  - The car sub-picker continues to appear only when `_transport == 'Car'`.
  - A new carpool-vehicle picker appears when `_transport == 'Carpool'`.
  - The passengers stepper appears when `_transport == 'Car'` OR (`_transport == 'Carpool'` AND `_carpoolVehicle` is `Car` or `Rickshaw`).
  - Bicycle: show a small green pill ("🌱 Zero emissions!") under the distance slider.
- `test/models/daily_log_test.dart`:
  - Add tests for each new mode's factor and carbon math.
  - Add tests for `_passengerDivide` (car always divides; carpool-Bike does not; carpool-Car does; carpool-Rickshaw does).
  - Add tests for `transportCategory` defaulting from `transportMode` when missing in legacy data.
  - Add tests for `toMap`/`fromMap` round-trip including `transportCategory`.

### Out of Scope

- Live pricing from Yango / InDrive / Bykea APIs.
- Real-time ride history.
- Per-ride fare or ETA.
- A new Carpool "share link" feature.

## Tests

`test/models/daily_log_test.dart` — at least 10 new tests:

1. Motorcycle: `100 * 0.103 = 10.3 kg`, passengers ignored.
2. Bicycle: `100 * 0.0 = 0 kg`, no passenger division.
3. Electric Bus: `50 * 0.020 = 1.0 kg`.
4. Metro Bus: `50 * 0.028 = 1.4 kg`.
5. Rickshaw: `20 * 0.075 = 1.5 kg`.
6. Carpool-Bike: 1 passenger, no divide.
7. Carpool-Car with 4 passengers: `60 * 0.171 / 4 = 2.565 kg`.
8. Carpool-Rickshaw with 2 passengers: `30 * 0.075 / 2 = 1.125 kg`.
9. `transportCategory` defaults from `transportMode` when null in legacy data.
10. `toMap` / `fromMap` round-trip for a Car log with all fields.

## Verification

1. `D:\flutter\flutter\bin\flutter analyze` — no new warnings.
2. `D:\flutter\flutter\bin\flutter test` — all new tests pass; pre-existing 3 `ink_sparkle.frag` failures remain.
3. **On-device smoke**:
   - Open Daily Log → tap **Two-Wheelers** tab → pick Motorcycle → enter 50 km → preview shows `5.15 kg`.
   - Pick Bicycle → 50 km → preview shows `0.00 kg` + green "🌱 Zero emissions!" pill.
   - **Cars** tab → Car → choose Electric → 50 km, 2 passengers → preview `1.50 kg`.
   - **Public** tab → pick Electric Bus → 50 km → `1.00 kg`. Pick Metro Bus → 50 km → `1.40 kg`.
   - **Local** tab → Rickshaw → 30 km → `2.25 kg`. Carpool → vehicle Car → 60 km, 4 passengers → `2.57 kg`.
   - Save → check Firestore `dailyLogs/{uid-date}` doc has `transportCategory`, `transportMode`, and the right `carSubMode` / `passengers`.
   - Sign out → sign back in → old logs load with their original category tab selected.

## Open Risks

- Transport section is denser. The category tab bar + dynamic grid + conditional sub-pickers makes this the busiest card on the screen. Mitigation: scroll within the card; the rest of the form is unaffected.
- 10 modes is a lot to remember. Mitigation: clear emoji + short labels.
- The `carSubMode` field is reused for both Car and Carpool. A user reading the data later may be confused. Mitigation: the doc field stores the meaning based on `transportMode`; the tests pin this behavior.
