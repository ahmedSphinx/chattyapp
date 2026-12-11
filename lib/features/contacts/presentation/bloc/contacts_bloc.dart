import 'package:bloc/bloc.dart';
import 'package:chattyapp/features/contacts/domain/repositories/contacts_repository.dart';
import 'package:contacts_service_plus/contacts_service_plus.dart';

import 'contacts_event.dart';
import 'contacts_state.dart';

class ContactsBloc extends Bloc<ContactsEvent, ContactsState> {
  final ContactsRepository contactsRepository;

  ContactsBloc({required this.contactsRepository}) : super(ContactsInitial()) {
    on<GetContactsEvent>(_onGetContacts);
  }

  Future<void> _onGetContacts(
    GetContactsEvent event,
    Emitter<ContactsState> emit,
  ) async {
    emit(ContactsLoading());
    try {
      final deviceContacts = await contactsRepository.getDeviceContacts();
      final appUsersPhones = await contactsRepository.getAppUsersPhoneNumbers();

      final List<Contact> appContacts = [];
      for (var contact in deviceContacts) {
        if (contact.phones != null && contact.phones!.isNotEmpty) {
          for (var phone in contact.phones!) {
            String formattedPhone = phone.value!.replaceAll(RegExp(r'\s+|-|\(|\)'), '');
            if (appUsersPhones.contains(formattedPhone)) {
              appContacts.add(contact);
              break;
            }
          }
        }
      }

      emit(ContactsLoaded(appContacts));
    } catch (e) {
      emit(ContactsError(e.toString()));
    }
  }

  /// Convenience method to match the old Cubit API
  void getContacts() {
    add(const GetContactsEvent());
  }
}
