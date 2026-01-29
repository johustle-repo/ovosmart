import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';

class FB {
  // Firestore root
  static final fs = FirebaseFirestore.instance;
  // RTDB root
  static final rtdb = FirebaseDatabase.instance;

  // Firestore collection for predictions
  static CollectionReference<Map<String, dynamic>> predictions() =>
      fs.collection('egg_predictions');

  // RTDB nodes
  static DatabaseReference sorter() => rtdb.ref('ovosmart/sorter');
  static DatabaseReference commands() => rtdb.ref('ovosmart/commands');

  // Commands helpers
  static Future<void> takePictureOnce() async {
    final ref = commands().child('takePicture');
    await ref.set(true);
    await ref.set(false);
  }

  static Future<void> tareScale() async {
    final ref = commands().child('tareScale');
    await ref.set(true);
    await ref.set(false);
  }

  static Future<void> sendGate(String size) async {
    await commands().child('sortGate').set(size); // "S","M","L","XL"
  }
}
