import '../models/transaction.dart';
import '../models/category.dart';
import '../repositories/investment_repository.dart';

/// Checks whether a transaction's category is linked to an investment and,
/// if so, records the corresponding operation in the portfolio.
///
/// Call this after any categorization event (save, "Usar", bulk apply).
class InvestmentLinkService {
  final InvestmentRepository _investmentRepo;

  InvestmentLinkService(this._investmentRepo);

  Future<void> syncFromTransaction(
    Transaction tx,
    List<Category> allCategories,
  ) async {
    if (tx.categoryId == null || tx.categoryId!.isEmpty) return;

    final matches = allCategories.where((c) => c.id == tx.categoryId).toList();
    if (matches.isEmpty) return;
    final category = matches.first;

    if (!category.hasInvestmentLink) return;

    await _investmentRepo.addOperationFromTransaction(
      investmentId: category.investmentLinkId!,
      txId: tx.id,
      amount: tx.amount,
      txType: tx.type,
      date: tx.date,
      description: tx.description,
      accountId: tx.accountId,
    );
  }
}
