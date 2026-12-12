import 'package:uuid/uuid.dart';
import '../models/expense.dart';
import '../services/transaction_parser_service.dart';

class VoiceTransactionService {
  static const _uuid = Uuid();

  static double calculateNetExpense(List<ParsedTransaction> results) {
    final totalNewExpense = results
        .where((r) => r.type == 'expense' && r.amount > 0)
        .fold<double>(0, (sum, r) => sum + r.amount);
    final totalNewIncome = results
        .where((r) => r.type == 'income' && r.amount > 0)
        .fold<double>(0, (sum, r) => sum + r.amount);
    return (totalNewExpense - totalNewIncome).clamp(0.0, double.infinity);
  }

  static List<Expense> buildExpenses(List<ParsedTransaction> results) {
    final expenses = <Expense>[];
    final now = DateTime.now();
    for (final r in results) {
      if (r.amount <= 0) continue;
      expenses.add(
        Expense(
          id: _uuid.v4(),
          title: r.description,
          amount: r.amount.toDouble(),
          date: now,
          category: r.category,
          type: r.type,
        ),
      );
    }
    return expenses;
  }
}
