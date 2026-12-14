import 'package:raff/core/localization/app_strings.dart';
import 'package:raff/core/routing/app_router.dart';
import 'package:raff/core/theme/app_colors.dart';
import 'package:raff/core/theme/app_text_styles.dart';
import 'package:raff/core/widgets/book_cover.dart';
import 'package:raff/core/widgets/shelf_widgets.dart';
import 'package:raff/features/Home/data/models/book_model/book_model.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// A horizontal shelf: covers standing on a wooden plank, one leaning
/// slightly like on a real shelf at home.
class BookShelfRow extends StatelessWidget {
  const BookShelfRow({super.key, required this.books});

  final List<BookModel> books;

  double _rowHeight(BuildContext context, AppStrings strings) {
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    var textHeight = 0.0;
    for (final book in books) {
      final title = book.displayTitle.isEmpty
          ? strings.untitled
          : book.displayTitle;
      final titlePainter = TextPainter(
        text: TextSpan(
          text: title,
          style: AppTextStyles.textStyle14(fontWeight: FontWeight.w700),
        ),
        maxLines: 2,
        textDirection: direction,
        textScaler: scaler,
      )..layout(maxWidth: 112);
      var height = titlePainter.height;
      if (book.displayAuthor.isNotEmpty) {
        final authorPainter = TextPainter(
          text: TextSpan(
            text: book.displayAuthor,
            style: AppTextStyles.textStyle14(color: AppColors.muted),
          ),
          maxLines: 1,
          textDirection: direction,
          textScaler: scaler,
        )..layout(maxWidth: 112);
        height += authorPainter.height;
      }
      if (height > textHeight) textHeight = height;
    }
    // Cover + gap + measured title/author + safety for font metrics.
    return 164 + 8 + textHeight + 4;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Column(
      children: <Widget>[
        SizedBox(
          height: _rowHeight(context, strings),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: books.length,
            separatorBuilder: (context, index) => const SizedBox(width: 18),
            itemBuilder: (context, index) {
              final book = books[index];
              final cover = BookCover(
                imageUrl: book.thumbnailUrl,
                title: book.displayTitle,
                author: book.displayAuthor,
                width: 112,
                height: 164,
              );
              return GestureDetector(
                onTap: () =>
                    GoRouter.of(context)
                        .push(AppRouter.bookDetailsView, extra: book),
                child: SizedBox(
                  width: 112,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      index == 1
                          ? Transform.rotate(
                              angle: -0.04,
                              alignment: Alignment.bottomCenter,
                              child: cover,
                            )
                          : cover,
                      const SizedBox(height: 8),
                      Text(
                        book.displayTitle.isEmpty
                            ? strings.untitled
                            : book.displayTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.textStyle14(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (book.displayAuthor.isNotEmpty)
                        Text(
                          book.displayAuthor,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.textStyle14(
                            color: AppColors.muted,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const ShelfPlank(),
      ],
    );
  }
}
