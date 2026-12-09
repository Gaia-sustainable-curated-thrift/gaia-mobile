import '../entities/transaction.dart';

/// Kontrak sumber data transaksi. Domain hanya mengenal ini, bukan HTTP.
abstract class TransactionRepository {
  Future<List<Transaction>> fetchTransactions(String token);
  Future<Transaction> fetchTransaction(String token, int id);
  Future<Transaction> actOnOrder(String token, int id, BuyerOrderAction action);
  void close();
}
