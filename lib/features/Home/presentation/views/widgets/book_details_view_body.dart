import 'package:raff/core/localization/app_strings.dart';
import 'package:raff/core/theme/app_colors.dart';
import 'package:raff/core/theme/app_text_styles.dart';
import 'package:raff/core/widgets/book_cover.dart';
import 'package:raff/core/widgets/heart_button.dart';
import 'package:raff/core/widgets/raff_icons.dart';
import 'package:raff/core/widgets/shelf_widgets.dart';
import 'package:raff/features/Home/data/models/book_model/book_model.dart';
import 'package:raff/core/routing/app_router.dart';
import 'package:raff/core/services/tts_service.dart';
import 'package:raff/features/Home/presentation/views/widgets/share_book_dialog.dart';
import 'package:raff/features/Home/presentation/views/widgets/similar_book_list_view.dart';
import 'package:raff/features/Downloads/presentation/views/widgets/download_book_section.dart';
import 'package:raff/features/Library/data/models/favorite_book.dart';
import 'package:raff/features/Library/presentation/view_model/favorites_cubit/favorites_cubit.dart';
import 'package:raff/features/Library/presentation/view_model/favorites_cubit/favorites_state.dart';
import 'package:raff/features/Library/presentation/views/widgets/book_personal_actions.dart';
import 'package:raff/features/Reviews/presentation/views/widgets/book_reviews_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Details with real metadata only: every chip/button below renders solely
/// when the API actually returned that field. No rating, no price.
class BookDetailsViewBody extends StatefulWidget {
  const BookDetailsViewBody({
    super.key,
    required this.bookModel,
    required this.onRetrySimilar,
  });

  final BookModel bookModel;
  final VoidCallback onRetrySimilar;

  @override
  State<BookDetailsViewBody> createState() => _BookDetailsViewBodyState();
}

class _BookDetailsViewBodyState extends State<BookDetailsViewBody> {
  bool _descriptionExpanded = false;
  final TtsService _tts = TtsService();
  bool _listening = false;

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  String _statusLabel(AppStrings strings, BookStatus status) {
    switch (status) {
      case BookStatus.shelf:
        return strings.statusShelf;
      case BookStatus.reading:
        return strings.statusReading;
      case BookStatus.finished:
        return strings.statusFinished;
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final book = widget.bookModel;
    final info = book.volumeInfo;
    final previewLink = info.previewLink;
    final description = info.description?.trim();
    final metadata = <String>[
      if (info.pageCount != null && info.pageCount! > 0)
        '${info.pageCount} ${strings.pages}',
      if (info.publisher != null && info.publisher!.isNotEmpty) info.publisher!,
      if (info.publishedDate != null && info.publishedDate!.isNotEmpty)
        info.publishedDate!,
      if (info.language != null && info.language!.isNotEmpty) info.language!,
      ...?info.categories?.where((category) => category.isNotEmpty),
    ];

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: <Widget>[
        Row(
          children: <Widget>[
            IconButton(
              onPressed: () => GoRouter.of(context).pop(),
              icon: Icon(Icons.arrow_back_rounded, color: AppColors.cream),
            ),
            const Spacer(),
            IconButton(
              tooltip: strings.shareBook,
              onPressed: () => showShareBookDialog(context, book),
              icon: const RaffIconBadge(
                icon: Icons.ios_share_rounded,
                size: 38,
                iconSize: 20,
              ),
            ),
            HeartButton(book: book),
          ],
        ),
        const SizedBox(height: 8),
        Center(
          child: BookCover(
            imageUrl: book.thumbnailUrl,
            title: book.displayTitle,
            author: book.displayAuthor,
            width: 176,
            height: 258,
            radius: 14,
          ),
        ),
        const SizedBox(height: 6),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 48),
          child: ShelfPlank(),
        ),
        const SizedBox(height: 22),
        Text(
          book.displayTitle.isEmpty ? strings.untitled : book.displayTitle,
          textAlign: TextAlign.center,
          style: AppTextStyles.textStyle30(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: book.displayAuthor.isEmpty
              ? null
              : () => GoRouter.of(context).push(
                  AppRouter.authorBooksView,
                  extra: <String, String?>{
                    'author': (info.authors?.first ?? '').toString(),
                    'excludeId': book.id,
                  },
                ),
          child: Text(
            book.displayAuthor.isEmpty
                ? strings.unknownAuthor
                : book.displayAuthor,
            textAlign: TextAlign.center,
            style: AppTextStyles.textStyle16(
              color: AppColors.amber,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (metadata.isNotEmpty) ...<Widget>[
          const SizedBox(height: 18),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: metadata
                .map(
                  (item) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.navyCard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.wood),
                    ),
                    child: Text(
                      item,
                      style: AppTextStyles.textStyle14(
                        color: AppColors.amber,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
        const SizedBox(height: 16),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Chip(
            avatar: const Icon(Icons.source_outlined, size: 16),
            label: Text(
              strings.isArabic
                  ? 'المصدر: ${book.source.labelAr}'
                  : 'Source: ${book.source.labelEn}',
            ),
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: <Widget>[
            if ((previewLink != null && previewLink.isNotEmpty) ||
                book.fullTextUrl != null) ...<Widget>[
              Expanded(
                child: FilledButton.icon(
                  onPressed: () =>
                      GoRouter.of(context)
                          .push(AppRouter.readerView, extra: book),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.coral,
                    foregroundColor: AppColors.navy,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.menu_book_rounded),
                  label: Text(
                    book.fullTextUrl != null
                        ? (strings.isArabic
                              ? 'اقرأ الكتاب كامل'
                              : 'Read full book')
                        : strings.readPreview,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: BlocBuilder<FavoritesCubit, FavoritesState>(
                builder: (context, state) {
                  final isFavorite = state.isFavorite(book.favoriteId);
                  return OutlinedButton.icon(
                    onPressed: () =>
                        context.read<FavoritesCubit>().toggle(book),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: isFavorite
                          ? AppColors.coral
                          : AppColors.cream,
                      side: BorderSide(
                        color: isFavorite ? AppColors.coral : AppColors.wood,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: Icon(
                      isFavorite
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                    ),
                    label: Text(
                      isFavorite ? strings.onMyShelf : strings.addToShelf,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        DownloadBookSection(book: book),
        BlocBuilder<FavoritesCubit, FavoritesState>(
          builder: (context, state) {
            final favorite = state.byId(book.favoriteId);
            if (favorite == null) {
              return const SizedBox.shrink();
            }
            return Padding(
              padding: const EdgeInsets.only(top: 18),
              child: Column(
                children: <Widget>[
                  RaffChipRail<BookStatus>(
                    selected: favorite.status,
                    onSelected: (status) {
                      if (status != null) {
                        context.read<FavoritesCubit>().setStatus(
                          favorite.id,
                          status,
                        );
                      }
                    },
                    options: <RaffChipOption<BookStatus>>[
                      RaffChipOption<BookStatus>(
                        value: BookStatus.shelf,
                        label: _statusLabel(strings, BookStatus.shelf),
                        icon: Icons.shelves,
                      ),
                      RaffChipOption<BookStatus>(
                        value: BookStatus.reading,
                        label: _statusLabel(strings, BookStatus.reading),
                        icon: Icons.auto_stories_rounded,
                      ),
                      RaffChipOption<BookStatus>(
                        value: BookStatus.finished,
                        label: _statusLabel(strings, BookStatus.finished),
                        icon: Icons.emoji_events_rounded,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextButton.icon(
                    onPressed: () => showBookPersonalActions(context, favorite),
                    icon: const Icon(
                      Icons.tune_rounded,
                      color: AppColors.amber,
                    ),
                    label: Text(
                      '${strings.updateProgress} • ${strings.myNote} • '
                      '${strings.myRating}',
                      style: AppTextStyles.textStyle14(
                        color: AppColors.amber,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        if (description != null && description.isNotEmpty) ...<Widget>[
          const SizedBox(height: 28),
          ShelfSectionTitle(title: strings.aboutBook),
          const SizedBox(height: 12),
          Text(
            description,
            maxLines: _descriptionExpanded ? null : 5,
            overflow: _descriptionExpanded
                ? TextOverflow.visible
                : TextOverflow.ellipsis,
            style: AppTextStyles.textStyle16(color: AppColors.muted),
          ),
          OutlinedButton.icon(
            onPressed: () async {
              if (_listening) {
                await _tts.stop();
                if (mounted) setState(() => _listening = false);
              } else {
                setState(() => _listening = true);
                await _tts.speak(description, arabicUi: strings.isArabic);
                if (mounted) setState(() => _listening = false);
              }
            },
            icon: Icon(
              _listening
                  ? Icons.stop_circle_rounded
                  : Icons.record_voice_over_rounded,
            ),
            label: Text(
              _listening ? strings.stopListening : strings.listenAloud,
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () =>
                  setState(() => _descriptionExpanded = !_descriptionExpanded),
              child: Text(
                _descriptionExpanded ? strings.readLess : strings.readMore,
                style: AppTextStyles.textStyle14(
                  color: AppColors.coral,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 28),
        BookReviewsSection(book: book),
        const SizedBox(height: 28),
        ShelfSectionTitle(title: strings.similarShelf),
        const SizedBox(height: 16),
        SimilarBooksListView(onRetry: widget.onRetrySimilar),
      ],
    );
  }
}
