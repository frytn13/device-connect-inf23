class BluetoothDeviceInfo {
  const BluetoothDeviceInfo({
    required this.address,
    required this.name,
    required this.type,
    required this.bond,
    required this.connection,
    required this.systemConnected,
    this.transport,
    this.rssi,
    this.error,
  });

  final String address;
  final String name;
  final String type;
  final String bond;
  final String connection;
  final bool systemConnected;
  final String? transport;
  final int? rssi;
  final String? error;

  bool get isPaired => bond == 'paired';

  bool get isPairing => bond == 'pairing';

  bool get isConnected => connection == 'connected';

  bool get isConnecting => connection == 'connecting';

  bool get isAnyConnected => isConnected || systemConnected;

  bool get supportsGatt => type == 'BLE' || type == 'Dual' || type == 'Unknown';

  bool get supportsSpp =>
      type == 'Classic' || type == 'Dual' || type == 'Unknown';

  String get statusLabel {
    if (isConnected) {
      return 'Terhubung (${transport?.toUpperCase() ?? 'App'})';
    }

    if (isConnecting) {
      return 'Menghubungkan...';
    }

    if (systemConnected) {
      return 'Audio sistem terhubung';
    }

    if (isPairing) {
      return 'Memasangkan...';
    }

    if (isPaired) {
      return 'Sudah dipasangkan';
    }

    return 'Tersedia';
  }

  factory BluetoothDeviceInfo.fromMap(Map<Object?, Object?> map) {
    return BluetoothDeviceInfo(
      address: map['address'] as String? ?? '',
      name: map['name'] as String? ?? 'Perangkat tanpa nama',
      type: map['type'] as String? ?? 'Unknown',
      bond: map['bond'] as String? ?? 'unpaired',
      connection: map['connection'] as String? ?? 'idle',
      systemConnected: map['systemConnected'] as bool? ?? false,
      transport: map['transport'] as String?,
      rssi: (map['rssi'] as num?)?.toInt(),
      error: map['error'] as String?,
    );
  }
}

class BluetoothSnapshot {
  const BluetoothSnapshot({
    required this.supported,
    required this.permissionGranted,
    required this.enabled,
    required this.state,
    required this.scanStage,
    required this.scanMessage,
    required this.devices,
    required this.hasAppConnection,
    required this.canDisableDirectly,
  });

  final bool supported;
  final bool permissionGranted;
  final bool enabled;
  final String state;
  final String scanStage;
  final String scanMessage;
  final List<BluetoothDeviceInfo> devices;
  final bool hasAppConnection;
  final bool canDisableDirectly;

  bool get scanning => scanStage != 'idle';

  bool get transitioning => state == 'turningOn' || state == 'turningOff';

  factory BluetoothSnapshot.fromMap(Map<Object?, Object?> map) {
    final rawDevices = map['devices'] as List<Object?>? ?? const <Object?>[];

    final devices = rawDevices
        .whereType<Map<Object?, Object?>>()
        .map(BluetoothDeviceInfo.fromMap)
        .toList();

    devices.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );

    return BluetoothSnapshot(
      supported: map['supported'] as bool? ?? false,
      permissionGranted: map['permissionGranted'] as bool? ?? false,
      enabled: map['enabled'] as bool? ?? false,
      state: map['state'] as String? ?? 'unknown',
      scanStage: map['scanStage'] as String? ?? 'idle',
      scanMessage: map['scanMessage'] as String? ?? '',
      devices: devices,
      hasAppConnection: map['hasAppConnection'] as bool? ?? false,
      canDisableDirectly: map['canDisableDirectly'] as bool? ?? false,
    );
  }
}
