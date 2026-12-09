import '../entities/transaction.dart';
import '../repositories/transaction_repository.dart';

/// Mengambil riwayat transaksi milik user yang sedang login.
class GetTransactions {
  const GetTransactions(this._repository);
  final TransactionRepository _repository;

  Future<List<Transaction>> call(String token) =>
      _repository.fetchTransactions(token);
}
