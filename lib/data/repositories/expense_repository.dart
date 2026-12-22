import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import '../database/app_database.dart';

class ExpenseRepository {
  final AppDatabase db;
  final _uuid = const Uuid();

  ExpenseRepository(this.db);

  Future<void> saveExpense({
    String? expenseId,
    required DateTime date,
    String? cowId,
    required String category,
    required double amount,
    required String description,
    String? receiptPhotoPath,
  }) async {
    final id = expenseId ?? _uuid.v4();
    await db.into(db.expenses).insertOnConflictUpdate(
          ExpensesCompanion.insert(
            expenseId: id,
            expenseDate: date,
            cowId: Value(cowId),
            category: category,
            amount: amount,
            description: description,
            receiptPhotoPath: Value(receiptPhotoPath),
            updatedAt: Value(DateTime.now()),
          ),
        );
    await db.enqueueSync('expenses', id, 'UPSERT');
  }

  Stream<List<Expense>> watchRecentExpenses() {
    return (db.select(db.expenses)
          ..where((t) => t.isDeleted.equals(false))
          ..orderBy([(t) => OrderingTerm.desc(t.expenseDate)])
          ..limit(20))
        .watch();
  }

  Future<void> softDeleteExpense(String expenseId) async {
    await (db.update(db.expenses)..where((t) => t.expenseId.equals(expenseId)))
        .write(ExpensesCompanion(
      isDeleted: const Value(true),
      updatedAt: Value(DateTime.now()),
    ));
    await db.enqueueSync('expenses', expenseId, 'DELETE');
  }
}