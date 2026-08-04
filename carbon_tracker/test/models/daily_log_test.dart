import 'package:flutter_test/flutter_test.dart';
import 'package:carbon_tracker/models/models.dart';

void main() {
  group('DailyLog car variants', () {
    test('Petrol AC off: full factor per km', () {
      final log = DailyLog(
        date: '2026-06-15',
        transportMode: 'Car',
        carSubMode: 'PetrolAcOff',
        transportDistance: 100,
        passengers: 1,
      );
      // 100 km * 0.171 kg/km / 1 pax = 17.10 kg
      expect(log.carbonFromTransport, closeTo(17.10, 0.001));
    });

    test('Petrol AC on is higher than AC off', () {
      final off = DailyLog(
        date: '2026-06-15', transportMode: 'Car',
        carSubMode: 'PetrolAcOff', transportDistance: 50,
      );
      final on = DailyLog(
        date: '2026-06-15', transportMode: 'Car',
        carSubMode: 'PetrolAcOn', transportDistance: 50,
      );
      expect(on.carbonFromTransport, greaterThan(off.carbonFromTransport));
    });

    test('Hybrid is lower than petrol AC on', () {
      final petrol = DailyLog(
        date: '2026-06-15', transportMode: 'Car',
        carSubMode: 'PetrolAcOn', transportDistance: 50,
      );
      final hybrid = DailyLog(
        date: '2026-06-15', transportMode: 'Car',
        carSubMode: 'Hybrid', transportDistance: 50,
      );
      expect(hybrid.carbonFromTransport, lessThan(petrol.carbonFromTransport));
    });

    test('Electric is the lowest of the four', () {
      double carbon(String mode) {
        return DailyLog(
          date: '2026-06-15', transportMode: 'Car',
          carSubMode: mode, transportDistance: 100,
        ).carbonFromTransport;
      }
      expect(carbon('Electric'),
          lessThan(carbon('Hybrid')));
      expect(carbon('Electric'),
          lessThan(carbon('PetrolAcOff')));
      expect(carbon('Electric'),
          lessThan(carbon('PetrolAcOn')));
    });

    test('passenger count divides carbon', () {
      final solo = DailyLog(
        date: '2026-06-15', transportMode: 'Car',
        carSubMode: 'PetrolAcOff', transportDistance: 100,
        passengers: 1,
      );
      final shared4 = DailyLog(
        date: '2026-06-15', transportMode: 'Car',
        carSubMode: 'PetrolAcOff', transportDistance: 100,
        passengers: 4,
      );
      expect(shared4.carbonFromTransport,
          closeTo(solo.carbonFromTransport / 4, 0.001));
    });

    test('passengers < 1 are clamped to 1 (no divide by zero)', () {
      final log = DailyLog(
        date: '2026-06-15', transportMode: 'Car',
        carSubMode: 'PetrolAcOff', transportDistance: 100,
        passengers: 0,
      );
      // 100 * 0.171 / 1 = 17.1 (not Infinity)
      expect(log.carbonFromTransport, closeTo(17.10, 0.001));
      expect(log.passengers, 1);
    });

    test('unknown car sub-mode falls back to legacy factor', () {
      final log = DailyLog(
        date: '2026-06-15', transportMode: 'Car',
        carSubMode: 'Rocket', transportDistance: 100,
        passengers: 1,
      );
      // Legacy factor is 0.192, 100 * 0.192 = 19.2
      expect(log.carbonFromTransport, closeTo(19.20, 0.001));
    });

    test('Bus uses bus factor regardless of carSubMode', () {
      final log = DailyLog(
        date: '2026-06-15', transportMode: 'Bus',
        carSubMode: 'PetrolAcOff', // ignored
        transportDistance: 50,
        passengers: 30, // ignored for bus
      );
      // 50 * 0.089 = 4.45
      expect(log.carbonFromTransport, closeTo(4.45, 0.001));
    });
  });

  group('EmissionFactors.carFactor', () {
    test('returns the right factor for each variant', () {
      expect(EmissionFactors.carFactor('PetrolAcOff'),
          EmissionFactors.carPetrolAcOff);
      expect(EmissionFactors.carFactor('PetrolAcOn'),
          EmissionFactors.carPetrolAcOn);
      expect(EmissionFactors.carFactor('Hybrid'),
          EmissionFactors.carHybrid);
      expect(EmissionFactors.carFactor('Electric'),
          EmissionFactors.carElectric);
    });

    test('null or unknown falls back to legacy car factor', () {
      expect(EmissionFactors.carFactor(null), EmissionFactors.car);
      expect(EmissionFactors.carFactor('Foo'), EmissionFactors.car);
    });
  });

  group('DailyLog serialization with car fields', () {
    test('toMap includes carSubMode and passengers', () {
      final log = DailyLog(
        date: '2026-06-15',
        transportMode: 'Car',
        carSubMode: 'Electric',
        passengers: 2,
        transportDistance: 30,
      );
      final m = log.toMap();
      expect(m['carSubMode'], 'Electric');
      expect(m['passengers'], 2);
    });

    test('fromMap round-trips carSubMode and passengers', () {
      final m = {
        'date': '2026-06-15',
        'transportMode': 'Car',
        'carSubMode': 'Hybrid',
        'passengers': 3,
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
      expect(log.carSubMode, 'Hybrid');
      expect(log.passengers, 3);
    });

    test('fromMap defaults passengers to 1 when missing (legacy data)', () {
      final m = {
        'date': '2026-06-15',
        'transportMode': 'Car',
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
      expect(log.passengers, 1);
      expect(log.carSubMode, isNull);
    });
  });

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
      expect(
          DailyLog(date: '2026-06-15', transportMode: 'Motorcycle')
              .transportCategory,
          'TwoWheeler');
      expect(DailyLog(date: '2026-06-15', transportMode: 'Car')
              .transportCategory,
          'Car');
      expect(
          DailyLog(date: '2026-06-15', transportMode: 'ElectricBus')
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
}
