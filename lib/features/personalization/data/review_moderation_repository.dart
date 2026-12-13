import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/personalization.dart';

class ModerationReview {
  ModerationReview.fromJson(Json j)
    : id = j['id'] as String,
      productName = j['product_name'] as String,
      author = j['author_name'] as String,
      body = j['body'] as String,
      status = j['moderation_status'] as String,
      note = j['moderation_note'] as String,
      rating = j['rating'] as int,
      version = j['moderation_version'] as int,
      date = DateTime.parse(j['created_at'] as String);
  final String id, productName, author, body, status, note;
  final int rating, version;
  final DateTime date;
}

class ModerationPage {
  ModerationPage.fromJson(Json j)
    : items = (j['items'] as List)
          .map((v) => ModerationReview.fromJson(Json.from(v as Map)))
          .toList(),
      hasMore = j['has_more'] as bool,
      pending = j['pending_count'] as int;
  final List<ModerationReview> items;
  final bool hasMore;
  final int pending;
}

abstract interface class ReviewModerationRepository {
  Future<ModerationPage> list(String user, String status, int offset);
  Future<void> moderate(
    String user,
    ModerationReview review,
    String status,
    String note,
  );
}

class SupabaseReviewModerationRepository implements ReviewModerationRepository {
  const SupabaseReviewModerationRepository(this.client);
  final SupabaseClient? client;
  Future<dynamic> rpc(String user, String name, Json params) async {
    final backend = client;
    final session = backend?.auth.currentSession;
    if (backend == null || session?.user.id != user) {
      throw const PersonalizationFailure('SF_AUTH_REQUIRED');
    }
    try {
      return await backend
          .rpc<dynamic>(name, params: params)
          .setHeader('Authorization', 'Bearer ${session!.accessToken}')
          .retry(enabled: false)
          .timeout(const Duration(seconds: 25));
    } on PostgrestException catch (e) {
      throw PersonalizationFailure(e.message);
    }
  }

  @override
  Future<ModerationPage> list(String user, String status, int offset) async =>
      ModerationPage.fromJson(
        Json.from(
          await rpc(user, 'list_admin_reviews', {
            'p_status': status,
            'p_offset': offset,
          }) as Map,
        ),
      );
  @override
  Future<void> moderate(
    String user,
    ModerationReview review,
    String status,
    String note,
  ) async {
    await rpc(user, 'moderate_product_review', {
      'p_review_id': review.id,
      'p_status': status,
      'p_expected_version': review.version,
      'p_note': note,
    });
  }
}
