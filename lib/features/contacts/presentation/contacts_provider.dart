import 'package:flutter/foundation.dart';
import 'package:leechat/core/models/contact.dart';
import 'package:leechat/features/contacts/domain/contact_repository.dart';

class ContactsProvider extends ChangeNotifier {
  final ContactRepository _contactRepository;

  List<Contact> _contacts = [];
  bool _isLoading = false;
  String? _errorMessage;

  ContactsProvider({required ContactRepository contactRepository})
      : _contactRepository = contactRepository {
    loadContacts();
  }

  List<Contact> get contacts => List.unmodifiable(_contacts);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadContacts() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _contacts = await _contactRepository.getAllContacts();
    } catch (e) {
      _errorMessage = 'Failed to load contacts: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addContact(Contact contact) async {
    try {
      await _contactRepository.saveContact(contact);
      await loadContacts();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to save contact: $e';
      notifyListeners();
      return false;
    }
  }

  Future<Contact?> getContact(String peerId) async {
    return _contactRepository.getContact(peerId);
  }

  Future<void> deleteContact(String peerId) async {
    try {
      await _contactRepository.deleteContact(peerId);
      await loadContacts();
    } catch (e) {
      _errorMessage = 'Failed to delete contact: $e';
      notifyListeners();
    }
  }
}
