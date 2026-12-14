import 'package:raff/core/localization/app_strings.dart';
import 'package:raff/core/routing/app_router.dart';
import 'package:raff/core/theme/app_colors.dart';
import 'package:raff/core/theme/app_text_styles.dart';
import 'package:raff/core/widgets/book_cover.dart';
import 'package:raff/core/widgets/heart_button.dart';
import 'package:raff/features/Home/data/models/book_model/book_model.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// One book row: cover, real title/author, heart. No fake rating or price.
class BooksListViewItem extends StatelessWidget {
  const BooksListViewItem({super.key, required this.bookModel});

  final BookModel bookModel;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final title = bookModel.displayTitle.isEmpty
        ? strings.untitled
        : bookModel.displayTitle;
    final author = bookModel.displayAuthor.isEmpty
        ? strings.unknownAuthor
        : bookModel.displayAuthor;
    return Semantics(
      button: true,
      label: '$title — $author',
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () =>
            GoRouter.of(context)
                .push(AppRouter.bookDetailsView, extra: bookModel),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: <Widget>[
              BookCover(
                imageUrl: bookModel.thumbnailUrl,
                title: bookModel.displayTitle,
                author: bookModel.displayAuthor,
                width: 64,
                height: 94,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      bookModel.displayTitle.isEmpty
                          ? strings.untitled
                          : bookModel.displayTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.textStyle16(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      bookModel.displayAuthor.isEmpty
                          ? strings.unknownAuthor
                          : bookModel.displayAuthor,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.textStyle14(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              HeartButton(book: bookModel),
            ],
          ),
        ),
      ),
    );
  }
}
