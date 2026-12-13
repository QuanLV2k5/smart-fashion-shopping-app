import 'widgets/review_stars.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/services/supabase_provider.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/shop_page_scaffold.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../catalog/presentation/widgets/catalog_widgets.dart';
import '../data/review_moderation_repository.dart';
import '../domain/personalization.dart';
import 'personalization_providers.dart';

final reviewModerationRepositoryProvider = Provider<ReviewModerationRepository>(
  (ref) =>
      SupabaseReviewModerationRepository(ref.watch(supabaseClientProvider)),
);
final adminReviewsProvider = FutureProvider.autoDispose
    .family<ModerationPage, ({String status, int offset})>((ref, key) {
      final user = ref.watch(authenticatedUserIdProvider);
      if (user == null) throw const PersonalizationFailure('SF_AUTH_REQUIRED');
      return ref
          .watch(reviewModerationRepositoryProvider)
          .list(user, key.status, key.offset);
    }, retry: (_, _) => null);

class AdminReviewsPage extends ConsumerStatefulWidget {
  const AdminReviewsPage({super.key});
  @override
  ConsumerState<AdminReviewsPage> createState() => _AdminReviewsPageState();
}

class _AdminReviewsPageState extends ConsumerState<AdminReviewsPage> {
  String status = 'pending';
  int offset = 0;
  final busy = <String>{};
  String? message;
  Future<void> moderate(ModerationReview review, String target) async {
    final user = ref.read(authenticatedUserIdProvider);
    if (user == null) return;
    var note = '';
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          target == 'approved' ? 'Duyệt đánh giá?' : 'Chưa duyệt đánh giá?',
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                target == 'approved'
                    ? 'Đánh giá sẽ hiển thị công khai trên sản phẩm.'
                    : 'Đánh giá không hiển thị công khai. Hãy ghi rõ lý do để người mua biết.',
              ),
              const SizedBox(height: 16),
              TextField(
                onChanged: (value) => note = value,
                maxLength: 500,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Phản hồi từ shop (không bắt buộc)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Để sau'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, note.trim()),
            child: Text(target == 'approved' ? 'Duyệt' : 'Xác nhận'),
          ),
        ],
      ),
    );
    if (!mounted ||
        result == null ||
        ref.read(authenticatedUserIdProvider) != user) {
      return;
    }
    setState(() => busy.add(review.id));
    try {
      await ref
          .read(reviewModerationRepositoryProvider)
          .moderate(user, review, target, result);
      if (!mounted || ref.read(authenticatedUserIdProvider) != user) return;
      setState(
        () => message = target == 'approved'
            ? 'Đã duyệt và công khai đánh giá.'
            : 'Đã cập nhật kết quả duyệt.',
      );
      ref.invalidate(adminReviewsProvider);
      ref.invalidate(reviewsProvider);
    } catch (e) {
      if (mounted) setState(() => message = personalizationMessage(e));
    } finally {
      if (mounted) setState(() => busy.remove(review.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = adminReviewsProvider((status: status, offset: offset));
    final state = ref.watch(provider);
    final page = state.asData?.value;
    return ShopPageScaffold(
      title: 'Quản lý đánh giá',
      showBack: false,
      onBack: () => context.go('/admin'),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(provider);
          try {
            await ref.read(provider.future);
          } catch (_) {}
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Đánh giá từ người mua',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              '${page?.pending ?? '—'} đánh giá đang chờ duyệt',
              style: const TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                spacing: 8,
                children: [
                  for (final entry in const {
                    'pending': 'Chờ duyệt',
                    'approved': 'Đã công khai',
                    'rejected': 'Chưa duyệt',
                    'all': 'Tất cả',
                  }.entries)
                    ChoiceChip(
                      label: Text(entry.value),
                      selected: status == entry.key,
                      onSelected: (_) => setState(() {
                        status = entry.key;
                        offset = 0;
                        message = null;
                      }),
                    ),
                ],
              ),
            ),
            if (message != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: ShopNotice(message!),
              ),
            if (state.isLoading) const LinearProgressIndicator(),
            if (state.hasError)
              CatalogMessage(
                title: 'Chưa tải được đánh giá',
                message: personalizationMessage(state.error),
                error: true,
                action: 'Thử lại',
                onAction: () => ref.invalidate(provider),
              ),
            if (page?.items.isEmpty == true)
              const Padding(
                padding: EdgeInsets.only(top: 20),
                child: CatalogMessage(
                  title: 'Chưa có đánh giá trong mục này',
                  message: 'Đánh giá từ đơn đã giao sẽ xuất hiện tại đây để bạn kiểm tra.',
                ),
              ),
            for (final review in page?.items ?? <ModerationReview>[])
              Container(
                margin: const EdgeInsets.only(top: 14),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.outline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      review.productName,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    ReviewStars(review.rating),
                    Text(
                      review.author,
                      style: const TextStyle(color: AppColors.muted),
                    ),
                    const SizedBox(height: 10),
                    if (review.body.isNotEmpty) Text(review.body),
                    const SizedBox(height: 12),
                    Text(
                      switch (review.status) {
                        'pending' => 'Chờ duyệt',
                        'approved' => 'Đã công khai',
                        _ => 'Chưa được duyệt',
                      },
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (review.note.isNotEmpty)
                      Text('Phản hồi: ${review.note}'),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (review.status != 'approved')
                          FilledButton.icon(
                            onPressed: busy.contains(review.id)
                                ? null
                                : () => moderate(review, 'approved'),
                            icon: const Icon(Icons.check_rounded, size: 18),
                            label: const Text('Duyệt'),
                          ),
                        if (review.status != 'rejected')
                          OutlinedButton(
                            onPressed: busy.contains(review.id)
                                ? null
                                : () => moderate(review, 'rejected'),
                            child: const Text('Chưa duyệt'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            if (offset > 0 || page?.hasMore == true)
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: offset > 0
                          ? () => setState(() => offset -= 20)
                          : null,
                      child: const Text('Trang trước'),
                    ),
                  ),
                  Expanded(
                    child: TextButton(
                      onPressed: page?.hasMore == true
                          ? () => setState(() => offset += 20)
                          : null,
                      child: const Text('Trang sau'),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
