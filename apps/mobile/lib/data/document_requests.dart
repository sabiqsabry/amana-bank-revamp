/// In-memory store behind the document-request extension methods of [BankingRepository]. One store per
/// repository instance (Expando), so the mock and any other implementer keep compiling.
library;

import '../domain/documents.dart';

class AccountsCardsStore {
  final List<DocRequest> requests = [];
  final Set<String> blockedCards = {};
  int seq = 0;
}

final Expando<AccountsCardsStore> _stores = Expando('accounts-cards');

AccountsCardsStore storeFor(Object repo) => _stores[repo] ??= AccountsCardsStore();
