import 'package:sqflite/sqflite.dart';
import '../models/sync_item_model.dart';

class SyncParams {
  final String dbPath;
  final List<Map<String, dynamic>> queuedItemsRaw;

  SyncParams({required this.dbPath, required this.queuedItemsRaw});
}

Future<bool> runBackgroundSync(SyncParams params) async {
  Database? db;
  try {
    db = await openDatabase(params.dbPath);
    final queuedItems = params.queuedItemsRaw.map((map) => SyncItemModel.fromMap(map)).toList();

    for (final item in queuedItems) {
      await Future.delayed(const Duration(milliseconds: 300));
      
      if (item.action == 'CREATE') {
        await db.update(
          'transactions',
          {'isSynced': 1},
          where: 'id = ?',
          whereArgs: [item.transactionId],
        );
      } else if (item.action == 'DELETE') {}
      
      await db.delete(
        'sync_queue',
        where: 'id = ?',
        whereArgs: [item.id],
      );
    }
    return true;
  } catch (e) {
    return false;
  } finally {
    if (db != null) {
      await db.close();
    }
  }
}
