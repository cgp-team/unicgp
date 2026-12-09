import 'package:flutter_test/flutter_test.dart';
import 'package:unicgp/features/driver/domain/driver_models.dart';
import 'package:unicgp/features/home/domain/home_models.dart';
import 'package:unicgp/features/mall/domain/product.dart';

void main() {
  test('driver fields stay nullable when the backend omits them', () {
    final profile = DriverProfile.fromJson({'driverId': 7, 'name': '司机'});
    final shift = DriverShift.fromJson({'shiftId': 9, 'shiftCode': 'S-09'});

    expect(profile.cargoCapacity, isNull);
    expect(profile.cargoCapacityKg, isNull);
    expect(profile.plateNo, isNull);
    expect(shift.loadedCount, isNull);
    expect(shift.plannedDurationMinutes, isNull);
    expect(shift.stops, isEmpty);
  });

  test('parses real stop order without inventing coordinates or ETA', () {
    final shift = DriverShift.fromJson({
      'shiftId': 1,
      'shiftCode': 'S-01',
      'stops': [
        {'stationId': 2, 'stationName': '中心站', 'sequenceNo': 1},
        {'stationId': 3, 'stationName': '村口站', 'sequenceNo': 2},
      ],
    });

    expect(shift.stops.map((stop) => stop.stationName), ['中心站', '村口站']);
    expect(shift.stops.first.plannedMinutes, isNull);
  });

  test('product parsing keeps missing price and stock unset', () {
    final product = Product.fromJson({'id': 1, 'name': '山货'});

    expect(product.price, isNull);
    expect(product.stock, isNull);
  });

  test('notice parsing rejects a missing title', () {
    expect(
      () => Notice.fromJson({'id': 1}),
      throwsFormatException,
    );
  });
}
