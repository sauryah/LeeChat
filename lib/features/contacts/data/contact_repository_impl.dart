import 'package:leechat/core/database/app_database.dart';
import 'package:leechat/core/models/contact.dart';
import 'package:leechat/features/contacts/domain/contact_repository.dart';
import 'package:sqflite/sqflite.dart';

class ContactRepositoryImpl implements ContactRepository {
  final AppDatabase _database;

  ContactRepositoryImpl({required AppDatabase database}) : _database = database;

  @override
  Future<List<Contact>> getAllContacts() async {
    final db = await _database.database;
    final results = await db.query(
      'contacts',
      orderBy: 'display_name ASC',
    );
    return results.map((row) => Contact.fromMap(row)).toList();
  }

  @override
  Future<Contact?> getContact(String peerId) async {
    final db = await _database.database;
    final results = await db.query(
      'contacts',
      where: 'peer_id = ?',
      whereArgs: [peerId],
      limit: 1,
    );
    if (results.isEmpty) return null;
    return Contact.fromMap(results.first);
  }

  @override
  Future<void> saveContact(Contact contact) async {
    final db = await _database.database;
    await db.insert(
      'contacts',
      contact.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteContact(String peerId) async {
    final db = await _database.database;
    await db.delete(
      'contacts',
      where: 'peer_id = ?',
      whereArgs: [peerId],
    );
  }

  @override
  Future<bool> contactExists(String peerId) async {
    final contact = await getContact(peerId);
    return contact != null;
  }
}
