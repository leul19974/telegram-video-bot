import '../../core/constants/enums.dart';

class Device {
  final String id;
  final String name;
  final DevicePlatform platform;
  final String? ipAddress;
  final int? port;
  final DateTime discoveredAt;
  final bool isTrusted;

  Device({
    required this.id,
    required this.name,
    this.platform = DevicePlatform.unknown,
    this.ipAddress,
    this.port,
    DateTime? discoveredAt,
    this.isTrusted = false,
  }) : discoveredAt = discoveredAt ?? DateTime.now();

  Device copyWith({
    String? id,
    String? name,
    DevicePlatform? platform,
    String? ipAddress,
    int? port,
    DateTime? discoveredAt,
    bool? isTrusted,
  }) {
    return Device(
      id: id ?? this.id,
      name: name ?? this.name,
      platform: platform ?? this.platform,
      ipAddress: ipAddress ?? this.ipAddress,
      port: port ?? this.port,
      discoveredAt: discoveredAt ?? this.discoveredAt,
      isTrusted: isTrusted ?? this.isTrusted,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'platform': platform.index,
        'ip_address': ipAddress,
        'port': port,
        'discovered_at': discoveredAt.toIso8601String(),
        'is_trusted': isTrusted ? 1 : 0,
      };

  factory Device.fromMap(Map<String, dynamic> map) => Device(
        id: map['id'] as String,
        name: map['name'] as String,
        platform: DevicePlatform.values[map['platform'] as int],
        ipAddress: map['ip_address'] as String?,
        port: map['port'] as int?,
        discoveredAt: DateTime.parse(map['discovered_at'] as String),
        isTrusted: (map['is_trusted'] as int) == 1,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Device && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
