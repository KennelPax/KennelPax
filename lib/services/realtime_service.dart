import 'package:firebase_database/firebase_database.dart';

class RealtimeService {
  static final _db = FirebaseDatabase.instance.ref();

  static DatabaseReference foodRef =
      _db.child('devices/foodSensor_01');

  static DatabaseReference tempRef =
      _db.child('devices/envSensor_01');

  static DatabaseReference camRef =
      _db.child('devices/cam_01');
}
