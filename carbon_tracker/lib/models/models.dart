// ─────────────────────────────────────────────────────────────────────────────
// Carbon Emission Factors (science-based: IPCC / EPA / DEFRA / NEPRA)
// ─────────────────────────────────────────────────────────────────────────────
class EmissionFactors {
  // Transport – kg CO2 per km
  static const double car = 0.192; // legacy single-factor; car sub-modes below
  static const double bus = 0.089;
  static const double train = 0.041;

  // Car variants – kg CO2 per km per passenger. (Sources: IPCC AR6,
  // UK DEFRA 2024, IEA EV Outlook.) Carbon is divided among
  // [DailyLog.passengers] in [DailyLog.carbonFromTransport].
  static const double carPetrolAcOff = 0.171;
  static const double carPetrolAcOn = 0.205; // ~20% increase from AC
  static const double carHybrid = 0.120; // blended petrol + regen
  static const double carElectric = 0.060; // grid-mix, ~70% lower than petrol

  /// Returns the kg CO2 per km per passenger for the given car
  /// variant. Unknown values fall back to [car].
  static double carFactor(String? subMode) {
    switch (subMode) {
      case 'PetrolAcOff':
        return carPetrolAcOff;
      case 'PetrolAcOn':
        return carPetrolAcOn;
      case 'Hybrid':
        return carHybrid;
      case 'Electric':
        return carElectric;
      default:
        return car;
    }
  }

  // Other transport modes – kg CO2 per km (per passenger where
  // applicable). Sources: UK DEFRA 2024, IEA EV Outlook, India/Pak
  // auto-rickshaw avg.
  static const double motorcycle = 0.103;
  static const double bicycle = 0.0;
  static const double electricBus = 0.020;
  static const double metroBus = 0.028;
  static const double rickshaw = 0.075;
  // Carpool sub-mode factors (per passenger for the car case).
  static const double carpoolBike = 0.103;
  static const double carpoolCar = 0.171; // matches carPetrolAcOff
  static const double carpoolRickshaw = 0.075;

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

  // Diet – kg CO2 per meal
  static const double mealLow = 0.9;    // plant-based
  static const double mealMedium = 2.0; // veg / poultry
  static const double mealHigh = 3.5;   // meat-heavy

  // Energy – kg CO2 per kWh
  static const double electricity = 0.442; // Pakistan NEPRA grid factor
  static const double gas = 0.202;         // natural gas

  // Flight – kg CO2 per flight hour (economy seat, avg 775 km/hr)
  static const double flightPerHour = 89.0;

  // Plastic – grams per item
  static const int bottleGrams = 25;      // 500 ml PET bottle
  static const int packagingGrams = 18;   // food packaging
  static const int bagGrams = 8;          // single-use bag

  // Plastic avoided – grams per eco-action
  static const int strawAvoided = 2;
  static const int reusableBagAvoided = 8;
  static const int nonPlasticAvoided = 15;
}

// ─────────────────────────────────────────────────────────────────────────────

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

class DailyLog {
  final String date; // yyyy-MM-dd
  String transportMode;     // 'Car'|'Bus'|'Train'|'Bike'|'Rikshaw'|'None'
                            // plus 'Motorcycle'|'Bicycle'|'ElectricBus'
                            // |'MetroBus'|'Carpool'.
  /// Top-level grouping for the transport mode. Derived from
  /// [transportMode] when missing. Persisted to support category
  /// tab navigation on reload.
  String transportCategory; // 'TwoWheeler'|'Car'|'Public'|'Local'|'None'
  String? carSubMode;       // null unless transportMode == 'Car' or
                             // transportMode == 'Carpool'. For Car:
                             // 'PetrolAcOff'|'PetrolAcOn'|'Hybrid'
                             // |'Electric'. For Carpool: 'Bike'|
                             // 'Car'|'Rickshaw'.
  int passengers;           // number of people sharing the trip; carbon
                             // is divided by this for car trips.
  double transportDistance; // km
  String dietType;          // 'Low'|'Medium'|'High'
  int meals;
  List<String> completedHabits;
  int bottlesUsed;
  int packagingUsed;
  int bagsUsed;
  List<String> plasticFreeGoals;

  DailyLog({
    required this.date,
    this.transportMode = 'Car',
    String transportCategory = '',
    this.carSubMode,
    int passengers = 1,
    this.transportDistance = 10,
    this.dietType = 'Medium',
    this.meals = 3,
    List<String>? completedHabits,
    this.bottlesUsed = 0,
    this.packagingUsed = 0,
    this.bagsUsed = 0,
    List<String>? plasticFreeGoals,
  })  : completedHabits = completedHabits ?? [],
        plasticFreeGoals = plasticFreeGoals ?? [],
        // Defensive: passengers must be at least 1.
        passengers = (passengers < 1 ? 1 : passengers),
        transportCategory = transportCategory.isEmpty
            ? categoryFor(transportMode)
            : transportCategory;

  // ── Carbon ──────────────────────────────────────────────────────────────

  /// True for modes where the trip's total carbon is split between
  /// passengers. Car always divides; Carpool divides when the
  /// chosen vehicle is Car or Rickshaw (Bike is solo).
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

  double get carbonFromDiet {
    double perMeal;
    switch (dietType) {
      case 'Low':
        perMeal = EmissionFactors.mealLow;
        break;
      case 'High':
        perMeal = EmissionFactors.mealHigh;
        break;
      default:
        perMeal = EmissionFactors.mealMedium;
    }
    return perMeal * meals;
  }

  double get totalCarbon => carbonFromTransport + carbonFromDiet;

  // ── Plastic ──────────────────────────────────────────────────────────────

  int get plasticGrams =>
      (bottlesUsed * EmissionFactors.bottleGrams) +
      (packagingUsed * EmissionFactors.packagingGrams) +
      (bagsUsed * EmissionFactors.bagGrams);

  int get plasticAvoided {
    int g = 0;
    if (plasticFreeGoals.contains('Refused plastic straw')) {
      g += EmissionFactors.strawAvoided;
    }
    if (plasticFreeGoals.contains('Used own reusable bag')) {
      g += EmissionFactors.reusableBagAvoided;
    }
    if (plasticFreeGoals.contains('Chose non-plastic option')) {
      g += EmissionFactors.nonPlasticAvoided;
    }
    return g;
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  Map<String, dynamic> toMap() => {
        'date': date,
        'transportMode': transportMode,
        'transportCategory': transportCategory,
        'carSubMode': carSubMode,
        'passengers': passengers,
        'transportDistance': transportDistance,
        'dietType': dietType,
        'meals': meals,
        'completedHabits': completedHabits,
        'bottlesUsed': bottlesUsed,
        'packagingUsed': packagingUsed,
        'bagsUsed': bagsUsed,
        'plasticFreeGoals': plasticFreeGoals,
      };

  factory DailyLog.fromMap(Map<String, dynamic> m) => DailyLog(
        date: m['date'] as String,
        transportMode: m['transportMode'] as String,
        transportCategory: (m['transportCategory'] as String?) ??
            categoryFor(m['transportMode'] as String),
        carSubMode: m['carSubMode'] as String?,
        passengers: (m['passengers'] as int?) ?? 1,
        transportDistance: (m['transportDistance'] as num).toDouble(),
        dietType: m['dietType'] as String,
        meals: m['meals'] as int,
        completedHabits: List<String>.from(m['completedHabits'] as List),
        bottlesUsed: m['bottlesUsed'] as int,
        packagingUsed: m['packagingUsed'] as int,
        bagsUsed: m['bagsUsed'] as int,
        plasticFreeGoals: List<String>.from(m['plasticFreeGoals'] as List),
      );

  DailyLog copyWith({
    String? transportMode,
    String? transportCategory,
    String? carSubMode,
    int? passengers,
    double? transportDistance,
    String? dietType,
    int? meals,
    List<String>? completedHabits,
    int? bottlesUsed,
    int? packagingUsed,
    int? bagsUsed,
    List<String>? plasticFreeGoals,
  }) =>
      DailyLog(
        date: date,
        transportMode: transportMode ?? this.transportMode,
        transportCategory: transportCategory ?? this.transportCategory,
        carSubMode: carSubMode ?? this.carSubMode,
        passengers: passengers ?? this.passengers,
        transportDistance: transportDistance ?? this.transportDistance,
        dietType: dietType ?? this.dietType,
        meals: meals ?? this.meals,
        completedHabits: completedHabits ?? List.from(this.completedHabits),
        bottlesUsed: bottlesUsed ?? this.bottlesUsed,
        packagingUsed: packagingUsed ?? this.packagingUsed,
        bagsUsed: bagsUsed ?? this.bagsUsed,
        plasticFreeGoals: plasticFreeGoals ?? List.from(this.plasticFreeGoals),
      );
}

// ─────────────────────────────────────────────────────────────────────────────

class EnergyData {
  double electricityKwh; // monthly kWh
  double gasKwh;         // monthly kWh

  EnergyData({this.electricityKwh = 0, this.gasKwh = 0});

  double get monthlyCarbon =>
      (electricityKwh * EmissionFactors.electricity) +
      (gasKwh * EmissionFactors.gas);

  double get carbonPerDay => monthlyCarbon / 30.0;

  Map<String, dynamic> toMap() => {
        'electricityKwh': electricityKwh,
        'gasKwh': gasKwh,
      };

  factory EnergyData.fromMap(Map<String, dynamic> m) => EnergyData(
        electricityKwh: (m['electricityKwh'] as num).toDouble(),
        gasKwh: (m['gasKwh'] as num).toDouble(),
      );
}

// ─────────────────────────────────────────────────────────────────────────────

class FlightData {
  String date;
  bool isRoundTrip;
  double durationHours;

  FlightData({
    required this.date,
    this.isRoundTrip = true,
    this.durationHours = 1,
  });

  double get carbonKg {
    final base = durationHours * EmissionFactors.flightPerHour;
    return isRoundTrip ? base * 2 : base;
  }

  Map<String, dynamic> toMap() => {
        'date': date,
        'isRoundTrip': isRoundTrip,
        'durationHours': durationHours,
      };

  factory FlightData.fromMap(Map<String, dynamic> m) => FlightData(
        date: m['date'] as String,
        isRoundTrip: m['isRoundTrip'] as bool,
        durationHours: (m['durationHours'] as num).toDouble(),
      );
}

// ─────────────────────────────────────────────────────────────────────────────

class Achievement {
  final String id;
  final String title;
  final String description;
  final String emoji;
  bool earned;
  String? earnedDate;

  Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.emoji,
    this.earned = false,
    this.earnedDate,
  });
}
