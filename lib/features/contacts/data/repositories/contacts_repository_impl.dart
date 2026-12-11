import 'package:chattyapp/features/contacts/data/datasources/contacts_local_data_source.dart';
import 'package:chattyapp/features/contacts/data/datasources/contacts_remote_data_source.dart';
import 'package:chattyapp/features/contacts/domain/repositories/contacts_repository.dart';
import 'package:contacts_service_plus/contacts_service_plus.dart';

class ContactsRepositoryImpl implements ContactsRepository {
  final ContactsLocalDataSource localDataSource;
  final ContactsRemoteDataSource remoteDataSource;

  ContactsRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
  });

  @override
  Future<List<Contact>> getDeviceContacts() {
    return localDataSource.getDeviceContacts();
  }

  @override
  Future<List<String>> getAppUsersPhoneNumbers() {
    return remoteDataSource.getAppUsersPhoneNumbers();
  }
}
