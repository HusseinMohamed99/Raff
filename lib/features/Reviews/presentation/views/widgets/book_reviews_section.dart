import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:raff/core/extensions/context_extensions.dart';
import 'package:raff/core/routing/app_router.dart';
import 'package:raff/core/services/service_locator.dart';
import 'package:raff/core/theme/app_colors.dart';
import 'package:raff/core/theme/app_text_styles.dart';
import 'package:raff/core/widgets/custom_snack_bar.dart';
import 'package:raff/core/widgets/raff_icons.dart';
import 'package:raff/features/Home/data/models/book_model/book_model.dart';
import 'package:raff/features/Reviews/data/book_review.dart';
import 'package:raff/features/Reviews/data/reviews_service.dart';

/// Real reader reviews for one book. The average and count come only
/// from actual Firestore review documents; with none, the section says
/// so plainly and shows no stars. Guests read everything and get a
/// sign-in prompt; signed-in readers rate, edit, delete and report.
class BookReviewsSection extends StatefulWidget {
  const BookReviewsSection({super.key, required this.book});

  final BookModel book;

  @override
  State<BookReviewsSection> createState() => _BookReviewsSectionState();
}

class _BookReviewsSectionState extends State<BookReviewsSection> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _textController = TextEditingController();
  int _rating = 0;
  bool _busy = false;
  bool _formSeededForUid = false;
  int _reloadTick = 0;

  ReviewsService get _service => getIt.get<ReviewsService>();

  String? get _bookId => widget.book.id;

  @override
  void dispose() {
    _nameController.dispose();
    _textController.dispose();
    super.dispose();
  }

  void _seedForm(User? user, BookReview? own) {
    if (_formSeededForUid) return;
    _formSeededForUid = true;
    _nameController.text =
        own?.displayName ?? BookReview.suggestedName(user?.email);
    _textController.text = own?.text ?? '';
    _rating = own?.rating ?? 0;
  }

  Future<void> _save(BookReview? own) async {
    final strings = context.strings;
    setState(() => _busy = true);
    final error = await _service.upsertReview(
      bookId: _bookId,
      displayName: _nameController.text,
      rating: _rating,
      text: _textController.text,
      createdAt: own?.createdAt,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    customSnackBar(
      context,
      error == null
          ? strings.reviewSaved
          : (error == 'invalid' ? strings.reviewInvalid : strings.reviewFailed),
    );
  }

  Future<void> _delete() async {
    final strings = context.strings;
    setState(() => _busy = true);
    final error = await _service.deleteReview(_bookId);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (error == null) {
        _rating = 0;
        _textController.clear();
      }
    });
    customSnackBar(
      context,
      error == null ? strings.reviewDeleted : strings.reviewFailed,
    );
  }

  Future<void> _report(BookReview review) async {
    final strings = context.strings;
    // The dialog owns its controller (disposed in State.dispose, after
    // the exit animation) and returns the typed reason as its result.
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => _ReportReasonDialog(
        title: strings.reviewReport,
        label: strings.reviewReportReason,
        cancelLabel: strings.cancel,
        sendLabel: strings.reviewReportSend,
      ),
    );
    if (reason == null || !mounted) return;
    final error = await _service.reportReview(
      bookId: _bookId,
      reviewUid: review.uid,
      reason: reason,
    );
    if (!mounted) return;
    customSnackBar(
      context,
      error == null ? strings.reviewReported : strings.reviewFailed,
    );
  }

  Widget _stars(int rating, {double size = 18}) => Row(
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      for (var i = 1; i <= 5; i++)
        Icon(
          i <= rating ? Icons.star_rounded : Icons.star_border_rounded,
          size: size,
          color: AppColors.amber,
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            const RaffIconBadge(
              icon: Icons.star_rounded,
              size: 34,
              iconSize: 18,
            ),
            const SizedBox(width: 10),
            Text(
              strings.reviewsTitle,
              style: AppTextStyles.textStyle18(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (!_service.isAvailable || !BookReview.isValidBookId(_bookId))
          Text(
            strings.reviewsUnavailable,
            style: AppTextStyles.textStyle14(color: AppColors.muted),
          )
        else
          StreamBuilder<User?>(
            stream: _service.authChanges,
            initialData: _service.currentUser,
            builder: (context, authSnapshot) {
              final user = authSnapshot.data;
              return StreamBuilder<List<BookReview>>(
                key: ValueKey<int>(_reloadTick),
                stream: _service.watchReviews(_bookId),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          strings.reviewsLoadFailed,
                          style: AppTextStyles.textStyle14(
                            color: AppColors.muted,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => setState(() => _reloadTick++),
                          icon: const Icon(Icons.refresh_rounded),
                          label: Text(strings.retry),
                        ),
                      ],
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: CircularProgressIndicator(color: AppColors.coral),
                    );
                  }
                  final reviews = snapshot.data!;
                  final stats = ReviewStats.fromReviews(reviews);
                  BookReview? own;
                  for (final review in reviews) {
                    if (user != null && review.uid == user.uid) own = review;
                  }
                  _seedForm(user, own);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      if (stats.average == null)
                        Text(
                          strings.reviewsEmpty,
                          style: AppTextStyles.textStyle14(
                            color: AppColors.muted,
                          ),
                        )
                      else
                        Row(
                          children: <Widget>[
                            Text(
                              stats.average!.toStringAsFixed(1),
                              style: AppTextStyles.textStyle30(
                                fontWeight: FontWeight.w800,
                                color: AppColors.amber,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                _stars(stats.average!.round()),
                                Text(
                                  strings.reviewsCount(stats.count),
                                  style: AppTextStyles.textStyle14(
                                    color: AppColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      const SizedBox(height: 14),
                      if (user == null) ...<Widget>[
                        Text(
                          strings.reviewsSignInPrompt,
                          style: AppTextStyles.textStyle14(
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 10),
                        FilledButton.icon(
                          onPressed: () =>
                              GoRouter.of(context).push(AppRouter.settingsView),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.coral,
                            foregroundColor: AppColors.navy,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.login_rounded),
                          label: Text(strings.reviewsGoSignIn),
                        ),
                      ] else ...<Widget>[
                        Text(
                          strings.yourReview,
                          style: AppTextStyles.textStyle16(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: <Widget>[
                            for (var i = 1; i <= 5; i++)
                              IconButton(
                                onPressed: _busy
                                    ? null
                                    : () => setState(() => _rating = i),
                                icon: Icon(
                                  i <= _rating
                                      ? Icons.star_rounded
                                      : Icons.star_border_rounded,
                                  size: 30,
                                  color: AppColors.amber,
                                ),
                              ),
                          ],
                        ),
                        TextField(
                          controller: _nameController,
                          maxLength: BookReview.maxNameLength,
                          decoration: InputDecoration(
                            labelText: strings.reviewNameLabel,
                            border: const OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _textController,
                          maxLines: 3,
                          maxLength: BookReview.maxTextLength,
                          decoration: InputDecoration(
                            labelText: strings.reviewTextLabel,
                            hintText: strings.reviewTextHint,
                            border: const OutlineInputBorder(),
                          ),
                        ),
                        Text(
                          strings.reviewPublicNote,
                          style: AppTextStyles.textStyle14(
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: _busy ? null : () => _save(own),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.coral,
                                  foregroundColor: AppColors.navy,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 13,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                icon: const Icon(Icons.rate_review_rounded),
                                label: Text(
                                  own == null
                                      ? strings.reviewSave
                                      : strings.reviewUpdate,
                                ),
                              ),
                            ),
                            if (own != null) ...<Widget>[
                              const SizedBox(width: 10),
                              OutlinedButton.icon(
                                onPressed: _busy ? null : _delete,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.coral,
                                  side: const BorderSide(
                                    color: AppColors.coral,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 13,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                icon: const Icon(Icons.delete_outline_rounded),
                                label: Text(strings.reviewDelete),
                              ),
                            ],
                          ],
                        ),
                      ],
                      if (reviews.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 18),
                        for (final review in reviews)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.navyCard,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: user != null && review.uid == user.uid
                                      ? AppColors.amber
                                      : AppColors.wood,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Row(
                                    children: <Widget>[
                                      Expanded(
                                        child: Text(
                                          review.displayName,
                                          style: AppTextStyles.textStyle16(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      _stars(review.rating),
                                      if (user != null &&
                                          review.uid != user.uid)
                                        IconButton(
                                          tooltip: strings.reviewReport,
                                          onPressed: () => _report(review),
                                          icon: const Icon(
                                            Icons.flag_outlined,
                                            size: 20,
                                            color: AppColors.muted,
                                          ),
                                        ),
                                    ],
                                  ),
                                  if (review.text.isNotEmpty) ...<Widget>[
                                    const SizedBox(height: 6),
                                    Text(
                                      review.text,
                                      style: AppTextStyles.textStyle14(
                                        color: AppColors.muted,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                      ],
                    ],
                  );
                },
              );
            },
          ),
      ],
    );
  }
}

class _ReportReasonDialog extends StatefulWidget {
  const _ReportReasonDialog({
    required this.title,
    required this.label,
    required this.cancelLabel,
    required this.sendLabel,
  });

  final String title;
  final String label;
  final String cancelLabel;
  final String sendLabel;

  @override
  State<_ReportReasonDialog> createState() => _ReportReasonDialogState();
}

class _ReportReasonDialogState extends State<_ReportReasonDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        maxLines: 3,
        maxLength: 500,
        decoration: InputDecoration(
          labelText: widget.label,
          border: const OutlineInputBorder(),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(widget.cancelLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.coral,
            foregroundColor: AppColors.navy,
          ),
          child: Text(widget.sendLabel),
        ),
      ],
    );
  }
}
