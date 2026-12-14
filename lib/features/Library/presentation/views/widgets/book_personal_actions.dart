import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:raff/core/localization/app_strings.dart';
import 'package:raff/core/theme/app_colors.dart';
import 'package:raff/core/theme/app_text_styles.dart';
import 'package:raff/core/widgets/raff_icons.dart';
import 'package:raff/features/Library/data/models/favorite_book.dart';
import 'package:raff/features/Library/presentation/view_model/favorites_cubit/favorites_cubit.dart';
import 'package:raff/features/Library/presentation/view_model/favorites_cubit/favorites_state.dart';

/// Shared text-input dialog (shelf name, note, goal, backup paste).
/// Returns null on cancel; empty string is a valid answer (clears note).
Future<String?> showTextInputDialog(
  BuildContext context, {
  required String title,
  required String hint,
  String initial = '',
  String? confirmLabel,
  bool multiline = false,
  TextInputType? keyboardType,
}) {
  // The dialog owns its controller (disposed in State.dispose, after the
  // exit animation); disposing right after `await showDialog` crashes
  // while the closing dialog still rebuilds its text field.
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => _TextInputDialog(
      title: title,
      hint: hint,
      initial: initial,
      confirmLabel: confirmLabel,
      multiline: multiline,
      keyboardType: keyboardType,
    ),
  );
}

class _TextInputDialog extends StatefulWidget {
  const _TextInputDialog({
    required this.title,
    required this.hint,
    required this.initial,
    required this.confirmLabel,
    required this.multiline,
    required this.keyboardType,
  });

  final String title;
  final String hint;
  final String initial;
  final String? confirmLabel;
  final bool multiline;
  final TextInputType? keyboardType;

  @override
  State<_TextInputDialog> createState() => _TextInputDialogState();
}

class _TextInputDialogState extends State<_TextInputDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return AlertDialog(
      backgroundColor: AppColors.navyCard,
      title: Text(widget.title, style: AppTextStyles.textStyle18()),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLines: widget.multiline ? 6 : 1,
        keyboardType: widget.keyboardType,
        style: AppTextStyles.textStyle16(),
        decoration: InputDecoration(
          hintText: widget.hint,
          hintStyle: AppTextStyles.textStyle14(color: AppColors.muted),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            strings.cancel,
            style: AppTextStyles.textStyle14(color: AppColors.muted),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: Text(
            widget.confirmLabel ?? strings.save,
            style: AppTextStyles.textStyle14(
              color: AppColors.coral,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

/// Bottom sheet for one saved book: progress, personal rating, note and
/// custom-shelf membership. Everything here is the owner's own data.
Future<void> showBookPersonalActions(BuildContext context, FavoriteBook book) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.navyCard,
    isScrollControlled: true,
    builder: (sheetContext) => BlocProvider<FavoritesCubit>.value(
      value: context.read<FavoritesCubit>(),
      child: _PersonalActionsSheet(bookId: book.id),
    ),
  );
}

class _PersonalActionsSheet extends StatelessWidget {
  const _PersonalActionsSheet({required this.bookId});

  final String bookId;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return BlocBuilder<FavoritesCubit, FavoritesState>(
      builder: (context, state) {
        final book = state.byId(bookId);
        if (book == null) {
          return const SizedBox.shrink();
        }
        final cubit = context.read<FavoritesCubit>();
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  book.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.textStyle18(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        strings.progressLabel(
                          book.progressPage,
                          book.pageCount,
                        ),
                        style: AppTextStyles.textStyle14(
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        final text = await showTextInputDialog(
                          context,
                          title: strings.updateProgress,
                          hint: strings.currentPage,
                          initial: '${book.progressPage}',
                          keyboardType: TextInputType.number,
                        );
                        final page = int.tryParse(text ?? '');
                        if (page != null) {
                          await cubit.setProgress(book.id, page);
                        }
                      },
                      child: Text(
                        strings.updateProgress,
                        style: AppTextStyles.textStyle14(
                          color: AppColors.coral,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                if (book.pageCount != null && book.pageCount! > 0)
                  Slider(
                    value: book.progressPage.toDouble(),
                    max: book.pageCount!.toDouble(),
                    activeColor: AppColors.coral,
                    inactiveColor: AppColors.navyLight,
                    onChanged: (value) =>
                        cubit.setProgress(book.id, value.round()),
                  ),
                const SizedBox(height: 8),
                Text(
                  strings.myRating,
                  style: AppTextStyles.textStyle14(color: AppColors.muted),
                ),
                Row(
                  children: <Widget>[
                    for (int star = 1; star <= 5; star++)
                      IconButton(
                        onPressed: () => cubit.setPersonalRating(
                          book.id,
                          book.personalRating == star ? 0 : star,
                        ),
                        icon: Icon(
                          star <= book.personalRating
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          color: AppColors.amber,
                        ),
                      ),
                  ],
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.sticky_note_2_rounded,
                    color: AppColors.amber,
                  ),
                  title: Text(
                    book.note ?? strings.editNote,
                    style: AppTextStyles.textStyle14(
                      color: book.note == null
                          ? AppColors.muted
                          : AppColors.cream,
                    ),
                  ),
                  onTap: () async {
                    final note = await showTextInputDialog(
                      context,
                      title: strings.myNote,
                      hint: strings.noteHint,
                      initial: book.note ?? '',
                      multiline: true,
                    );
                    if (note != null) {
                      await cubit.setNote(book.id, note);
                    }
                  },
                ),
                if (state.shelves.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    strings.addToShelfNamed,
                    style: AppTextStyles.textStyle14(color: AppColors.muted),
                  ),
                  const SizedBox(height: 8),
                  RaffChipRail<String>(
                    selected: null,
                    selectedValues: book.shelfIds.toSet(),
                    onSelected: (id) {
                      if (id != null) cubit.toggleBookShelf(book.id, id);
                    },
                    options: <RaffChipOption<String>>[
                      for (final shelf in state.shelves)
                        RaffChipOption<String>(
                          value: shelf.id,
                          label: shelf.name,
                          icon: Icons.shelves,
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
