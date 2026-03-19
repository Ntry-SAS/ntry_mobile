import 'package:cloud_firestore/cloud_firestore.dart';

  class DeviceData {
    final String deviceId;
    final String? deviceName;
    final String? bleUUID;
    final String? firmwareVersion;
    final DateTime? lastSeen;
    final String? macAddress;
    final String? lockId;

    const DeviceData({
      required this.deviceId,
      this.deviceName,
      this.bleUUID,
      this.firmwareVersion,
      this.lastSeen,
      this.macAddress,
      this.lockId,
    });

    factory DeviceData.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
      final data = doc.data() ?? {};
      final raw = data['lastSeen'];

      return DeviceData(
        deviceId: doc.id,
        deviceName: data['deviceName'] as String?,
        bleUUID: data['bleUUID'] as String?,
        firmwareVersion: data['firmwareVersion'] as String?,
        lastSeen: (data['lastSeen'] as Timestamp?)?.toDate(),
        macAddress: data['macAddress'] as String?,
        lockId: data['lockId'] as String?,
      );
    }

  }

  class DeviceHelper{
    final FirebaseFirestore _firestore = FirebaseFirestore.instance;

      Future<DeviceData?> getDevice(String deviceId) async{
        try{
          final doc = await _firestore.collection('devices').doc(deviceId).get();
          if(!doc.exists) return null;
          return DeviceData.fromDoc(doc); 
        } catch(e){
          print("Error fetching device: $e");
          return null;
        }
      }
    
    Future<DeviceData?> getDeviceByLockId(String lockId) async{
      try{
        final query = await _firestore
        .collection('devices')
        .where('lockId', isEqualTo: lockId)
        .limit(1)
        .get();
        if(query.docs.isEmpty) return null;
        return DeviceData.fromDoc(query.docs.first);
      }catch(e){
        print("Error fetching device by lockId: $e");
        return null;
    }

  }
  }