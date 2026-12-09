import '../entities/transaction.dart';

/// Kontrak sumber data transaksi. Domain hanya mengenal ini, bukan HTTP.
abstract class TransactionRepository {
  Future<List<Transaction>> fetchTransactions(String token);
  Future<Transaction> fetchTransaction(String token, int id);
  void close();
}
