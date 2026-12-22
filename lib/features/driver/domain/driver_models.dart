class DriverProfile {
  const DriverProfile({
    required this.driverId,
    required this.name,
    this.mobile,
    this.vehicleId,
    this.plateNo,
    this.cargoCapacity,
    this.cargoCapacityKg,
  });

  final int driverId;
  final String name;
  final String? mobile;
  final int? vehicleId;
  final String? plateNo;
  final int? cargoCapacity;
  final int? cargoCapacityKg;

  factory DriverProfile.fromJson(Map<String, dynamic> json) {
    final id = json['driverId'];
    final name = json['name']?.toString();
    if (id is! num || name == null || name.isEmpty) {
      throw const FormatException('司机档案格式无效');
    }
    return DriverProfile(
      driverId: id.toInt(),
      name: name,
      mobile: json['mobile']?.toString(),
      vehicleId: (json['vehicleId'] as num?)?.toInt(),
      plateNo: json['plateNo']?.toString(),
      cargoCapacity: (json['cargoCapacity'] as num?)?.toInt(),
      cargoCapacityKg: (json['cargoCapacityKg'] as num?)?.toInt(),
    );
  }
}

class DriverStop {
  const DriverStop({
    required this.stationId,
    required this.stationName,
    this.sequenceNo,
    this.plannedMinutes,
  });

  final int stationId;
  final String stationName;
  final int? sequenceNo;
  final int? plannedMinutes;

  Map<String, dynamic> toJson() => {
        'stationId': stationId,
        'stationName': stationName,
        'sequenceNo': sequenceNo,
        'plannedMinutes': plannedMinutes,
      };

  factory DriverStop.fromJson(Map<String, dynamic> json) {
    final id = json['stationId'];
    final name = json['stationName']?.toString();
    if (id is! num || name == null || name.isEmpty) {
      throw const FormatException('经停站格式无效');
    }
    return DriverStop(
      stationId: id.toInt(),
      stationName: name,
      sequenceNo: (json['sequenceNo'] as num?)?.toInt(),
      plannedMinutes: (json['plannedMinutes'] as num?)?.toInt(),
    );
  }
}

class DriverShift {
  const DriverShift({
    required this.shiftId,
    required this.shiftCode,
    this.routeName,
    this.plannedDepartureTime,
    this.plannedDurationMinutes,
    this.status,
    this.statusName,
    this.loadedCount,
    this.currentStationId,
    required this.stops,
  });

  final int shiftId;
  final String shiftCode;
  final String? routeName;
  final String? plannedDepartureTime;
  final int? plannedDurationMinutes;
  final int? status;
  final String? statusName;
  final int? loadedCount;
  final int? currentStationId;
  final List<DriverStop> stops;

  Map<String, dynamic> toJson() => {
        'shiftId': shiftId,
        'shiftCode': shiftCode,
        'routeName': routeName,
        'plannedDepartureTime': plannedDepartureTime,
        'plannedDurationMinutes': plannedDurationMinutes,
        'status': status,
        'statusName': statusName,
        'loadedCount': loadedCount,
        'currentStationId': currentStationId,
        'stops': [for (final stop in stops) stop.toJson()],
      };

  factory DriverShift.fromJson(Map<String, dynamic> json) {
    final id = json['shiftId'];
    final code = json['shiftCode']?.toString();
    if (id is! num || code == null || code.isEmpty) {
      throw const FormatException('班次格式无效');
    }
    return DriverShift(
      shiftId: id.toInt(),
      shiftCode: code,
      routeName: json['routeName']?.toString(),
      plannedDepartureTime: json['plannedDepartureTime']?.toString(),
      plannedDurationMinutes: (json['plannedDurationMinutes'] as num?)?.toInt(),
      status: (json['status'] as num?)?.toInt(),
      statusName: json['statusName']?.toString(),
      loadedCount: (json['loadedCount'] as num?)?.toInt(),
      currentStationId: (json['currentStationId'] as num?)?.toInt(),
      stops: ((json['stops'] as List<dynamic>?) ?? const [])
          .map((item) => DriverStop.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}

class DriverWorkspace {
  const DriverWorkspace({required this.profile, required this.shifts});

  final DriverProfile profile;
  final List<DriverShift> shifts;
}
