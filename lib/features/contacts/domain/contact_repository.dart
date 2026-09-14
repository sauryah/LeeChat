import 'package:leechat/core/models/contact.dart';

abstract class ContactRepository {
  Future<List<Contact>> getAllContacts();
  Future<Contact?> getContact(String peerId);
  Future<void> saveContact(Contact contact);
  Future<void> deleteContact(String peerId);
  Future<bool> contactExists(String peerId);
}
