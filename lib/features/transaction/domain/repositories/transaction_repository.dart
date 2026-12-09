import '../entities/transaction.dart';

/// Kontrak sumber data transaksi. Domain hanya mengenal ini, bukan HTTP.
abstract class TransactionRepository {
  Future<List<Transaction>> fetchTransactions(String token);
  void close();
}
