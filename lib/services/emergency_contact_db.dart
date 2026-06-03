import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/contact_model.dart';

class EmergencyContactDb {
  EmergencyContactDb._();

  static final EmergencyContactDb instance = EmergencyContactDb._();

  static const _dbName = 'emergency_contacts.db';
  static const _dbVersion = 1;
  static const _table = 'emergency_contacts';

  Database? _db;

  Future<Database> get database async {
    if (_db != null) {
      return _db!;
    }

    final root = await getDatabasesPath();
    final path = p.join(root, _dbName);
    _db = await openDatabase(
      path,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_table (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            phone TEXT NOT NULL,
            priority INTEGER NOT NULL
          )
        ''');
      },
    );

    return _db!;
  }

  Future<List<ContactModel>> getAllOrdered() async {
    final db = await database;
    final rows = await db.query(_table, orderBy: 'priority ASC, id ASC');
    return rows.map(ContactModel.fromDb).toList(growable: false);
  }

  Future<int> insertContact({
    required String name,
    required String phone,
    required int priority,
  }) async {
    final db = await database;
    return db.insert(_table, {
      'name': name,
      'phone': phone,
      'priority': priority,
    });
  }

  Future<void> updateContact(ContactModel contact) async {
    if (contact.id == null) {
      return;
    }

    final db = await database;
    await db.update(
      _table,
      {
        'name': contact.name,
        'phone': contact.phone,
        'priority': contact.priority,
      },
      where: 'id = ?',
      whereArgs: [contact.id],
    );
  }

  Future<void> deleteById(int id) async {
    final db = await database;
    await db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> replacePriorities(List<ContactModel> contacts) async {
    final db = await database;
    await db.transaction((txn) async {
      for (var index = 0; index < contacts.length; index++) {
        final contact = contacts[index];
        if (contact.id == null) {
          continue;
        }
        await txn.update(
          _table,
          {'priority': index + 1},
          where: 'id = ?',
          whereArgs: [contact.id],
        );
      }
    });
  }
}
