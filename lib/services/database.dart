import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import '../models/template.dart';
import '../models/bill.dart';
import '../models/party.dart';

class DatabaseService {
  static Database? _db;

  static Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  static Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = '$dbPath/bill_app.db';

    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE templates (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            data TEXT NOT NULL,
            createdAt TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE bills (
            id TEXT PRIMARY KEY,
            templateId TEXT NOT NULL,
            billNumber INTEGER NOT NULL,
            data TEXT NOT NULL,
            isDelivered INTEGER DEFAULT 0,
            isPaid INTEGER DEFAULT 0,
            pdfPath TEXT,
            createdAt TEXT NOT NULL,
            updatedAt TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE parties (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            data TEXT NOT NULL,
            createdAt TEXT NOT NULL
          )
        ''');
      },
    );
  }

  // Templates
  static Future<void> saveTemplate(BillTemplate template) async {
    final db = await database;
    await db.insert(
      'templates',
      {
        'id': template.id,
        'name': template.name,
        'data': jsonEncode(template.toJson()),
        'createdAt': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<List<BillTemplate>> getTemplates() async {
    final db = await database;
    final rows = await db.query('templates', orderBy: 'name ASC');
    return rows.map((r) => BillTemplate.fromJson(jsonDecode(r['data'] as String))).toList();
  }

  static Future<BillTemplate?> getTemplate(String id) async {
    final db = await database;
    final rows = await db.query('templates', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return BillTemplate.fromJson(jsonDecode(rows.first['data'] as String));
  }

  // Bills
  static Future<void> saveBill(Bill bill) async {
    final db = await database;
    await db.insert(
      'bills',
      {
        'id': bill.id,
        'templateId': bill.templateId,
        'billNumber': bill.billNumber,
        'data': jsonEncode(bill.toJson()),
        'isDelivered': bill.isDelivered ? 1 : 0,
        'isPaid': bill.isPaid ? 1 : 0,
        'pdfPath': bill.pdfPath,
        'createdAt': bill.createdAt.toIso8601String(),
        'updatedAt': bill.updatedAt.toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<List<Bill>> getBills({String? templateId, String? partyName}) async {
    final db = await database;
    String? where;
    List<dynamic>? whereArgs;

    if (templateId != null) {
      where = 'templateId = ?';
      whereArgs = [templateId];
    }

    final rows = await db.query('bills',
        where: where, whereArgs: whereArgs, orderBy: 'createdAt DESC');
    return rows.map((r) => Bill.fromJson(jsonDecode(r['data'] as String))).toList();
  }

  static Future<Bill?> getBill(String id) async {
    final db = await database;
    final rows = await db.query('bills', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return Bill.fromJson(jsonDecode(rows.first['data'] as String));
  }

  static Future<void> toggleDelivered(String id, bool value) async {
    final bill = await getBill(id);
    if (bill == null) return;
    bill.isDelivered = value;
    bill.updatedAt = DateTime.now();
    await saveBill(bill);
  }

  static Future<void> togglePaid(String id, bool value) async {
    final bill = await getBill(id);
    if (bill == null) return;
    bill.isPaid = value;
    bill.updatedAt = DateTime.now();
    await saveBill(bill);
  }

  static Future<void> deleteBill(String id) async {
    final db = await database;
    await db.delete('bills', where: 'id = ?', whereArgs: [id]);
  }

  static Future<int> getNextBillNumber(String templateId) async {
    final db = await database;
    final result = await db.rawQuery(
        'SELECT MAX(billNumber) as maxNum FROM bills WHERE templateId = ?',
        [templateId]);
    final maxNum = result.first['maxNum'] as int?;
    return (maxNum ?? 0) + 1;
  }

  // Parties
  static Future<void> saveParty(Party party) async {
    final db = await database;
    await db.insert(
      'parties',
      {
        'id': party.id,
        'name': party.name,
        'data': jsonEncode(party.toJson()),
        'createdAt': party.createdAt.toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<List<Party>> getParties() async {
    final db = await database;
    final rows = await db.query('parties', orderBy: 'name ASC');
    return rows.map((r) => Party.fromJson(jsonDecode(r['data'] as String))).toList();
  }

  static Future<void> deleteParty(String id) async {
    final db = await database;
    await db.delete('parties', where: 'id = ?', whereArgs: [id]);
  }
}
