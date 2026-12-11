import 'package:contacts_service_plus/contacts_service_plus.dart';
import 'package:permission_handler/permission_handler.dart';

abstract class ContactsLocalDataSource {
  Future<List<Contact>> getDeviceContacts();
}

class ContactsLocalDataSourceImpl implements ContactsLocalDataSource {
  @override
  Future<List<Contact>> getDeviceContacts() async {
    if (await Permission.contacts.request().isGranted) {
      return await ContactsService.getContacts();
    }
    throw Exception('Contacts permission not granted');
  }
}
