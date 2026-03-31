import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/contact.dart';

class DatabaseHelper{
  DatabaseHelper._privateConstructor();
  static final DatabaseHelper instance=DatabaseHelper._privateConstructor();
  static Database? _database;

  Future<Database> get database async{
    if(_database != null) return _database!;

    _database = await _iniDatabase(); 
    return _database!;

  }

  Future<Database> _iniDatabase() async {
    String path = await getDatabasesPath();
    return await openDatabase(
      join(path, 'agenda.db'),
      version: 4,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }
  Future _onCreate(Database db, int version) async{
    await db.execute('''
    CREATE TABLE contactos(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      nombre TEXT NOT NULL,
      telefono TEXT NOT NULL,
      telefonos TEXT,
      email TEXT,
      emails TEXT,
      avatarPath TEXT,
      empresa TEXT,
      direccion TEXT,
      fechaNacimiento TEXT
    )
    ''');
  }

  Future _onUpgrade(Database db, int oldVersion, int newVersion) async{
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE contactos ADD COLUMN email TEXT');
      await db.execute('ALTER TABLE contactos ADD COLUMN empresa TEXT');
      await db.execute('ALTER TABLE contactos ADD COLUMN direccion TEXT');
      await db.execute('ALTER TABLE contactos ADD COLUMN fechaNacimiento TEXT');
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE contactos ADD COLUMN telefonos TEXT');
      await db.execute('ALTER TABLE contactos ADD COLUMN emails TEXT');
      await _migrateContactArrays(db);
    }
    if (oldVersion < 4) {
      await db.execute('ALTER TABLE contactos ADD COLUMN avatarPath TEXT');
    }
  }

  Future _migrateContactArrays(Database db) async {
    final rows = await db.query(
      'contactos',
      columns: ['id', 'telefono', 'email'],
    );
    for (final row in rows) {
      final id = row['id'] as int?;
      if (id == null) continue;
      final telefono = (row['telefono'] as String?)?.trim();
      final email = (row['email'] as String?)?.trim();
      final telefonosJson =
          jsonEncode(telefono != null && telefono.isNotEmpty ? [telefono] : <String>[]);
      final emailsJson =
          jsonEncode(email != null && email.isNotEmpty ? [email] : <String>[]);
      await db.update(
        'contactos',
        {
          'telefonos': telefonosJson,
          'emails': emailsJson,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
    }
  }

  Future<int> insertContacto(Contacto contacto) async{
    Database db = await instance.database;

    return await db.insert('contactos', contacto.toMap());
  }

  Future<List<Contacto>> queryAllContactos() async{
    Database db = await instance.database;

    List<Map<String, dynamic>> maps = await db.query('contactos');
    return List.generate(maps.length, (i){
      return Contacto.fromMap(maps[i]);
    });
  }

  Future<int>delete(int id) async{
    Database db = await instance.database;
    return await db.delete('contactos', where: 'id = ?', whereArgs: [id]);
  }

  Future<int>update(Contacto contacto) async{
    Database db = await instance.database;
    return await db.update('contactos', contacto.toMap(), where: 'id = ?', whereArgs: [contacto.id]);
  }


}
