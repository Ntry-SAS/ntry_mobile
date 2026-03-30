import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_ble_peripheral/flutter_ble_peripheral.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../auth/auth_service.dart';

late BleService bleServiceInstance;

class BleService extends ChangeNotifier {
  static const _prefKey = 'ble_device_uuid';

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FlutterBlePeripheral _peripheral = FlutterBlePeripheral();
  StreamSubscription<BluetoothAdapterState>? _adapterSub;

  bool _isAdvertising = false;
  bool get isAdvertising => _isAdvertising;

  BleService() {
    authServiceInstance.addListener(_onAuthChanged);
    _adapterSub = FlutterBluePlus.adapterState.listen(_onAdapterStateChanged);
  }

  void _onAdapterStateChanged(BluetoothAdapterState state) {
    if (state == BluetoothAdapterState.off && _isAdvertising) {
      _isAdvertising = false;
      notifyListeners();
    } else if (state == BluetoothAdapterState.on) {
      final uid = authServiceInstance.currentUser?.uid;
      if (uid != null && authServiceInstance.isLoggedIn) {
        initialize(uid);
      }
    }
  }

  void _onAuthChanged() {
    final uid = authServiceInstance.currentUser?.uid;
    if (uid != null && authServiceInstance.isLoggedIn) {
      initialize(uid);
    } else {
      stop();
    }
  }

  Future<void> initialize(String userId) async {
    try {
      final supported = await _peripheral.isSupported;
      if (!supported) return;

      final prefs = await SharedPreferences.getInstance();
      var uuid = prefs.getString(_prefKey);

      if (uuid == null) {
        uuid = const Uuid().v4();
        await prefs.setString(_prefKey, uuid);
        await _firestore.collection('devices').doc(uuid).set({
          'uuid': uuid,
          'ownedBy': userId,
          'platform': Platform.isIOS ? 'ios' : 'android',
          'registeredAt': FieldValue.serverTimestamp(),
          'isRevoked': false,
        });
      }

      await _peripheral.start(
        advertiseData: AdvertiseData(
          serviceUuid: uuid,
          includeDeviceName: true,
        ),
      );

      _isAdvertising = true;
      notifyListeners();
    } catch (e) {
      debugPrint('BleService.initialize error: $e');
    }
  }

  Future<void> stop() async {
    try {
      await _peripheral.stop();
    } catch (_) {}
    _isAdvertising = false;
    notifyListeners();
  }

  @override
  void dispose() {
    authServiceInstance.removeListener(_onAuthChanged);
    _adapterSub?.cancel();
    _peripheral.stop().ignore();
    super.dispose();
  }
}
