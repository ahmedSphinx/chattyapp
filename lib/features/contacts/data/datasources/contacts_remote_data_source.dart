import 'package:cloud_firestore/cloud_firestore.dart';

abstract class ContactsRemoteDataSource {
  Future<List<String>> getAppUsersPhoneNumbers();
}

class ContactsRemoteDataSourceImpl implements ContactsRemoteDataSource {
  final FirebaseFirestore _firestore;

  ContactsRemoteDataSourceImpl(this._firestore);

  @override
  Future<List<String>> getAppUsersPhoneNumbers() async {
    final snapshot = await _firestore.collection('users').get();
    return snapshot.docs.map((doc) => doc.data()['phoneNumber'] as String?).where((phoneNumber) => phoneNumber != null).map((phoneNumber) => phoneNumber!).toList();
  }
}
