import 'package:flutter/services.dart';

import '../models/bluetooth_device.dart';

class DeviceService {
  DeviceService._();

  static const MethodChannel _channel = MethodChannel(
    'com.inf23.device_connect/device',
  );

  static Future<BluetoothSnapshot> bluetoothSnapshot() async {
    final result = await _channel.invokeMapMethod<Object?, Object?>(
      'bluetoothSnapshot',
    );

    if (result == null) {
      throw StateError('Status Bluetooth tidak tersedia.');
    }

    return BluetoothSnapshot.fromMap(result);
  }

  static Future<bool> requestBluetoothPermission() async {
    return await _channel.invokeMethod<bool>('requestBluetoothPermission') ??
        false;
  }

  static Future<void> enableBluetooth() async {
    await _channel.invokeMethod<void>('enableBluetooth');
  }

  static Future<void> disableBluetooth() async {
    await _channel.invokeMethod<void>('disableBluetooth');
  }

  static Future<void> startBluetoothScan() async {
    await _channel.invokeMethod<void>('startBluetoothScan');
  }

  static Future<void> stopBluetoothScan() async {
    await _channel.invokeMethod<void>('stopBluetoothScan');
  }

  static Future<void> pairBluetoothDevice(String address) async {
    await _channel.invokeMethod<void>('pairBluetoothDevice', {
      'address': address,
    });
  }

  static Future<void> connectBluetoothDevice(
    String address,
    String transport,
  ) async {
    await _channel.invokeMethod<void>('connectBluetoothDevice', {
      'address': address,
      'transport': transport,
    });
  }

  static Future<void> disconnectBluetoothDevice(String address) async {
    await _channel.invokeMethod<void>('disconnectBluetoothDevice', {
      'address': address,
    });
  }

  static Future<void> openBluetoothSettings() async {
    await _channel.invokeMethod<void>('openBluetoothSettings');
  }

  static Future<void> openAppSettings() async {
    await _channel.invokeMethod<void>('openAppSettings');
  }
}
