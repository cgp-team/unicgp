part of 'demo_store.dart';

extension DemoStoreAppState on DemoStore {
  Map<String, dynamic> _appStateSnapshot() => {
        'version': 1,
        'addresses': [for (final address in addresses) address.toJson()],
        'cargoOrders': [for (final order in cargoOrders) order.toJson()],
        'shifts': [for (final shift in shifts) shift.toJson()],
        'feedback': [for (final entry in feedback) entry.toJson()],
      };

  void _restoreAppState(String value) {
    final snapshot = Map<String, dynamic>.from(jsonDecode(value) as Map);
    if (snapshot['version'] != 1) return;
    if (snapshot['addresses'] is List) {
      addresses
        ..clear()
        ..addAll([
          for (final item in snapshot['addresses'] as List)
            AddressEntry.fromJson(Map<String, dynamic>.from(item as Map)),
        ]);
    }
    if (snapshot['cargoOrders'] is List) {
      cargoOrders
        ..clear()
        ..addAll([
          for (final item in snapshot['cargoOrders'] as List)
            CargoOrder.fromJson(Map<String, dynamic>.from(item as Map)),
        ]);
    }
    if (snapshot['shifts'] is List) {
      shifts = [
        for (final item in snapshot['shifts'] as List)
          DriverShift.fromJson(Map<String, dynamic>.from(item as Map)),
      ];
    }
    if (snapshot['feedback'] is List) {
      feedback
        ..clear()
        ..addAll([
          for (final item in snapshot['feedback'] as List)
            FeedbackEntry.fromJson(Map<String, dynamic>.from(item as Map)),
        ]);
    }
  }
}
