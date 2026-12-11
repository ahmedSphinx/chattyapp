import 'package:contacts_service_plus/contacts_service_plus.dart';

abstract class ContactsRepository {
  Future<List<Contact>> getDeviceContacts();
  Future<List<String>> getAppUsersPhoneNumbers();
}
