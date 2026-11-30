import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../domain/models/order.dart';
import '../../../domain/models/review.dart';
import '../../../utils/app_exception.dart';
import '../../orders/view_models/orders_view_model.dart';

/// Todas as avaliações do produto ou da loja (Firestore, tempo real).
final reviewsProvider = StreamProvider.autoDispose
    .family<List<Review>, ReviewSubject>(
      (ref, subject) => ref.watch(reviewRepositoryProvider).watch(subject),
    );

/// Tudo que a seção e a tela de avaliações exibem.
class ReviewsData {
  const ReviewsData({
    required this.subject,
    required this.average,
    required this.count,
    required this.summary,
    required this.reviews,
    required this.isLoading,
    this.subjectName,
    this.pendingOrder,
    this.isLoggedIn = false,
  });

  final ReviewSubject subject;

  /// Média e total de todas as avaliações (resumo do produto/loja).
  final double average;
  final int count;

  /// Quantas avaliações por estrela, das mais recentes carregadas.
  final ReviewSummary summary;

  /// Mais recentes primeiro.
  final List<Review> reviews;
  final bool isLoading;

  /// Nome do produto/loja (`null` = não existe mais no catálogo).
  final String? subjectName;

  /// Pedido entregue do usuário que ainda pode avaliar este produto/loja.
  final Order? pendingOrder;
  final bool isLoggedIn;

  bool get isEmpty => count == 0 && reviews.isEmpty;
  bool get canReview => pendingOrder != null;
}

final reviewsDataProvider = Provider.autoDispose
    .family<ReviewsData, ReviewSubject>((ref, subject) {
      final catalog = ref.watch(catalogRepositoryProvider);
      final async = ref.watch(reviewsProvider(subject));
      final reviews = async.value ?? const <Review>[];
      final summary = ReviewSummary.of(reviews);

      String? name;
      var average = 0.0;
      var count = 0;
      if (subject.target == ReviewTarget.product) {
        final product = catalog.productById(subject.id);
        name = product?.name;
        average = product?.rating ?? 0.0;
        count = product?.reviewCount ?? 0;
      } else {
        final store = catalog.storeById(subject.id);
        name = store?.name;
        average = store?.rating ?? 0.0;
        count = store?.reviewCount ?? 0;
      }

      // O resumo do documento soma todas as avaliações; se ainda não foi
      // gravado (dados antigos), usa as avaliações carregadas.
      final useAggregate = count > 0;

      final uid = ref.watch(authStateProvider.select((s) => s.value?.uid));
      final reviewedOrders = {for (final r in reviews) r.orderId};
      Order? pending;
      if (uid != null) {
        final orders = ref.watch(customerOrdersProvider).value ?? const [];
        for (final order in orders) {
          if (order.status != OrderStatus.delivered) continue;
          if (reviewedOrders.contains(order.id)) continue;
          final matches = switch (subject.target) {
            ReviewTarget.store => order.storeId == subject.id,
            ReviewTarget.product => order.items.any(
              (item) => item.productId == subject.id,
            ),
          };
          if (matches) {
            pending = order;
            break;
          }
        }
      }

      return ReviewsData(
        subject: subject,
        average: useAggregate ? average : summary.average,
        count: useAggregate ? count : summary.count,
        summary: summary,
        reviews: reviews,
        isLoading: async.isLoading && reviews.isEmpty,
        subjectName: name,
        pendingOrder: pending,
        isLoggedIn: uid != null,
      );
    });

// ---------------------------------------------------------------------
// Tela "Avaliações": filtro por nota e ordenação.
// ---------------------------------------------------------------------

enum ReviewSort {
  recent('Mais recentes'),
  oldest('Mais antigas'),
  highest('Maiores notas'),
  lowest('Menores notas');

  const ReviewSort(this.label);
  final String label;
}

/// Filtro de tempo das avaliações.
enum ReviewPeriod {
  all('Todo o período', null),
  week('Últimos 7 dias', 7),
  month('Últimos 30 dias', 30),
  quarter('Últimos 3 meses', 90),
  year('Último ano', 365);

  const ReviewPeriod(this.label, this.days);
  final String label;

  /// `null` = sem limite.
  final int? days;

  /// A avaliação feita em [date] entra no período? (Sem data = acabou de
  /// ser enviada, então conta como agora.)
  bool includes(DateTime? date, {DateTime? now}) {
    final limit = days;
    if (limit == null || date == null) return true;
    final reference = now ?? DateTime.now();
    return !date.isBefore(reference.subtract(Duration(days: limit)));
  }
}

class ReviewsFilterState {
  const ReviewsFilterState({
    this.stars,
    this.withComment = false,
    this.sort = ReviewSort.recent,
    this.period = ReviewPeriod.all,
  });

  /// Só avaliações com essa nota (`null` = todas).
  final int? stars;
  final bool withComment;
  final ReviewSort sort;
  final ReviewPeriod period;

  ReviewsFilterState copyWith({
    int? Function()? stars,
    bool? withComment,
    ReviewSort? sort,
    ReviewPeriod? period,
  }) => ReviewsFilterState(
    stars: stars == null ? this.stars : stars(),
    withComment: withComment ?? this.withComment,
    sort: sort ?? this.sort,
    period: period ?? this.period,
  );
}

class ReviewsFilterViewModel extends Notifier<ReviewsFilterState> {
  ReviewsFilterViewModel(this.subject);

  final ReviewSubject subject;

  @override
  ReviewsFilterState build() => const ReviewsFilterState();

  /// Toca de novo na mesma nota para tirar o filtro.
  void selectStars(int? stars) => state = state.copyWith(
    stars: () => stars == state.stars ? null : stars,
  );

  void showAll() =>
      state = state.copyWith(stars: () => null, withComment: false);

  void setPeriod(ReviewPeriod period) =>
      state = state.copyWith(period: period);

  void toggleWithComment() =>
      state = state.copyWith(withComment: !state.withComment);

  void setSort(ReviewSort sort) => state = state.copyWith(sort: sort);
}

final reviewsFilterViewModelProvider = NotifierProvider.autoDispose
    .family<ReviewsFilterViewModel, ReviewsFilterState, ReviewSubject>(
      ReviewsFilterViewModel.new,
    );

/// Avaliações depois do filtro e da ordenação.
final visibleReviewsProvider = Provider.autoDispose
    .family<List<Review>, ReviewSubject>((ref, subject) {
      final filter = ref.watch(reviewsFilterViewModelProvider(subject));
      final reviews = ref
          .watch(reviewsDataProvider(subject))
          .reviews
          .where((r) {
            if (!filter.period.includes(r.createdAt)) return false;
            if (filter.stars != null && r.rating != filter.stars) return false;
            if (filter.withComment && !r.hasComment) return false;
            return true;
          })
          .toList();
      switch (filter.sort) {
        case ReviewSort.recent:
          break; // já vem das mais recentes
        case ReviewSort.oldest:
          reviews.sort((a, b) {
            final at = a.createdAt, bt = b.createdAt;
            if (at == null || bt == null) return at == null ? 1 : -1;
            return at.compareTo(bt);
          });
        case ReviewSort.highest:
          reviews.sort((a, b) => b.rating.compareTo(a.rating));
        case ReviewSort.lowest:
          reviews.sort((a, b) => a.rating.compareTo(b.rating));
      }
      return reviews;
    });

// ---------------------------------------------------------------------
// Escrever avaliação (uma por pedido entregue).
// ---------------------------------------------------------------------

class ReviewComposerState {
  const ReviewComposerState({
    this.rating = 0,
    this.comment = '',
    this.error,
    this.isSaving = false,
  });

  /// 0 = ainda não escolheu.
  final int rating;
  final String comment;
  final String? error;
  final bool isSaving;

  static const maxComment = 500;

  ReviewComposerState copyWith({
    int? rating,
    String? comment,
    String? Function()? error,
    bool? isSaving,
  }) => ReviewComposerState(
    rating: rating ?? this.rating,
    comment: comment ?? this.comment,
    error: error == null ? this.error : error(),
    isSaving: isSaving ?? this.isSaving,
  );
}

class ReviewComposerViewModel extends Notifier<ReviewComposerState> {
  ReviewComposerViewModel(this.subject);

  final ReviewSubject subject;

  @override
  ReviewComposerState build() => const ReviewComposerState();

  void setRating(int rating) => state = state.copyWith(
    rating: rating < 1 ? 1 : (rating > 5 ? 5 : rating),
    error: () => null,
  );

  void setComment(String comment) => state = state.copyWith(comment: comment);

  /// Envia a avaliação do pedido entregue. Devolve `true` se deu certo;
  /// senão preenche `error`.
  Future<bool> submit() async {
    if (state.isSaving) return false;
    if (state.rating == 0) {
      state = state.copyWith(error: () => 'Escolha de 1 a 5 estrelas.');
      return false;
    }
    final comment = state.comment.trim();
    if (comment.length > ReviewComposerState.maxComment) {
      state = state.copyWith(
        error: () =>
            'O comentário pode ter até ${ReviewComposerState.maxComment} '
            'caracteres.',
      );
      return false;
    }
    final user = ref.read(currentUserProvider).value;
    if (user == null) {
      state = state.copyWith(error: () => 'Entre na sua conta para avaliar.');
      return false;
    }
    if (!ref.read(emailVerifiedProvider)) {
      state = state.copyWith(
        error: () => 'Confirme seu e-mail (no Perfil) para avaliar.',
      );
      return false;
    }
    final order = ref.read(reviewsDataProvider(subject)).pendingOrder;
    if (order == null) {
      state = state.copyWith(
        error: () => 'Só dá para avaliar depois de receber um pedido.',
      );
      return false;
    }

    state = state.copyWith(isSaving: true, error: () => null);
    final keepAlive = ref.keepAlive();
    try {
      final firstName = user.name.trim().split(RegExp(r'\s+')).first;
      await ref
          .read(reviewRepositoryProvider)
          .submitFor(
            subject,
            Review(
              orderId: order.id,
              customerId: user.id,
              customerName: firstName.isEmpty ? 'Cliente' : firstName,
              rating: state.rating,
              comment: comment,
            ),
          );
      if (ref.mounted) state = const ReviewComposerState();
      return true;
    } on AppException catch (e) {
      if (ref.mounted) {
        state = state.copyWith(isSaving: false, error: () => e.message);
      }
      return false;
    } finally {
      keepAlive.close();
    }
  }
}

final reviewComposerViewModelProvider = NotifierProvider.autoDispose
    .family<ReviewComposerViewModel, ReviewComposerState, ReviewSubject>(
      ReviewComposerViewModel.new,
    );
