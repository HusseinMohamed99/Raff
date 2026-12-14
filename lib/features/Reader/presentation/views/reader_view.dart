import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:raff/core/extensions/context_extensions.dart';
import 'package:raff/core/theme/app_colors.dart';
import 'package:raff/core/widgets/custom_snack_bar.dart';
import 'package:raff/core/widgets/raff_icons.dart';
import 'package:raff/core/theme/app_text_styles.dart';
import 'package:raff/core/utils/constants.dart';
import 'package:raff/core/widgets/book_cover.dart';
import 'package:raff/features/Home/data/models/book_model/book_model.dart';
import 'package:raff/features/Library/presentation/view_model/favorites_cubit/favorites_cubit.dart';
import 'package:raff/features/Library/presentation/view_model/favorites_cubit/favorites_state.dart';
import 'package:raff/features/Reader/data/page_highlight.dart';
import 'package:raff/features/Reader/data/reader_theme.dart';
import 'package:raff/features/Settings/presentation/view_model/settings_cubit/settings_cubit.dart';
import 'package:raff/features/Settings/presentation/view_model/settings_cubit/settings_state.dart';
import 'package:raff/core/services/service_locator.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// In-app reader: the Google Books preview embedded via WebView (package
/// approved by the owner by name, 2026-12-09), progress tracking, reading
/// settings (font size and line spacing; the page is always night),
/// per-page highlights + notes with export, and bookmarks. Preview
/// availability is publisher-set; when there is no preview link, or the
/// embed fails to load, the UI says so honestly and offers the browser
/// as a fallback. Reader settings style Raff's own text — the preview
/// embed renders its pages its own way and cannot be re-styled here.
class ReaderView extends StatefulWidget {
  const ReaderView({super.key, required this.bookModel});

  final BookModel bookModel;

  @override
  State<ReaderView> createState() => _ReaderViewState();
}

class _ReaderViewState extends State<ReaderView> {
  WebViewController? _previewController;
  bool _previewLoading = true;
  bool _previewFailed = false;
  final DateTime _sessionStart = DateTime.now();
  Timer? _sessionTimer;
  int _sessionMinutes = 0;
  List<int> _bookmarks = <int>[];
  List<PageHighlight> _highlights = <PageHighlight>[];

  String get _bookmarksKey => 'raff_reader_bookmarks_${bookModel.favoriteId}';

  BookModel get bookModel => widget.bookModel;

  ReaderHighlightsStore get _highlightsStore =>
      ReaderHighlightsStore(getIt.get<SharedPreferences>());

  static const List<Color> _highlightColors = <Color>[
    AppColors.amber,
    AppColors.coral,
    AppColors.muted,
  ];

  @override
  void initState() {
    super.initState();
    _loadPreview();
    _bookmarks =
        (getIt.get<SharedPreferences>().getStringList(_bookmarksKey) ??
                const <String>[])
            .map(int.tryParse)
            .whereType<int>()
            .toList()
          ..sort();
    _highlights = _highlightsStore.forBook(bookModel.favoriteId);
    _sessionTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) {
        setState(
          () => _sessionMinutes = DateTime.now()
              .difference(_sessionStart)
              .inMinutes,
        );
      }
    });
  }

  @override
  void dispose() {
    _sessionTimer?.cancel();
    super.dispose();
  }

  void _refreshHighlights() {
    if (!mounted) return;
    setState(
      () => _highlights = _highlightsStore.forBook(bookModel.favoriteId),
    );
  }

  Future<void> _toggleBookmark(int page) async {
    setState(() {
      if (_bookmarks.contains(page)) {
        _bookmarks.remove(page);
      } else {
        _bookmarks = <int>[..._bookmarks, page]..sort();
      }
    });
    await getIt.get<SharedPreferences>().setStringList(
      _bookmarksKey,
      _bookmarks.map((page) => '$page').toList(),
    );
  }

  /// Builds the embeddable Google Books preview URL from the real volume
  /// id when present; otherwise falls back to the API preview link.
  Uri? get _previewUri {
    final id = bookModel.id;
    if (id != null && id.isNotEmpty) {
      return Uri.https('books.google.com', '/books', <String, String>{
        'id': id,
        'pg': 'PA1',
        'jscmd': 'SearchWithinVolume2',
        'output': 'embed',
      });
    }
    final link = bookModel.volumeInfo.previewLink;
    final uri = link == null ? null : Uri.tryParse(link);
    return (uri != null && uri.scheme == 'https') ? uri : null;
  }

  void _loadPreview() {
    final uri = _previewUri;
    if (uri == null) return;
    _previewLoading = true;
    _previewFailed = false;
    _previewController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (mounted) setState(() => _previewLoading = false);
          },
          onWebResourceError: (error) {
            // Sub-resource errors are common inside the embed; only a
            // main-frame failure means the preview itself did not load.
            if (error.isForMainFrame ?? false) {
              if (mounted) {
                setState(() {
                  _previewLoading = false;
                  _previewFailed = true;
                });
              }
            }
          },
        ),
      )
      ..loadRequest(uri);
  }

  Future<void> _showReaderSettings() {
    final strings = context.strings;
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.navyCard,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => BlocBuilder<SettingsCubit, SettingsState>(
        builder: (context, state) {
          final cubit = context.read<SettingsCubit>();
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      const RaffIconBadge(icon: Icons.tune_rounded),
                      const SizedBox(width: 12),
                      Text(
                        strings.readerSettings,
                        style: AppTextStyles.textStyle18(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    strings.readerFontSize,
                    style: AppTextStyles.textStyle14(
                      color: AppColors.muted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Row(
                    children: <Widget>[
                      IconButton(
                        onPressed: () =>
                            cubit.setReaderFontSize(state.readerFontSize - 1),
                        icon: const Icon(Icons.text_decrease_rounded),
                      ),
                      Expanded(
                        child: Slider(
                          value: state.readerFontSize,
                          min: 14,
                          max: 28,
                          divisions: 14,
                          activeColor: AppColors.coral,
                          label: state.readerFontSize.round().toString(),
                          onChanged: cubit.setReaderFontSize,
                        ),
                      ),
                      IconButton(
                        onPressed: () =>
                            cubit.setReaderFontSize(state.readerFontSize + 1),
                        icon: const Icon(Icons.text_increase_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  RaffChipRail<double>(
                    caption: strings.readerLineSpacingLabel,
                    captionIcon: Icons.format_line_spacing_rounded,
                    selected:
                        ReaderLineSpacing.presets.contains(
                          state.readerLineSpacing,
                        )
                        ? state.readerLineSpacing
                        : null,
                    onSelected: (spacing) {
                      if (spacing != null) {
                        cubit.setReaderLineSpacing(spacing);
                      }
                    },
                    options: <RaffChipOption<double>>[
                      RaffChipOption<double>(
                        value: ReaderLineSpacing.compact,
                        label: strings.spacingCompact,
                      ),
                      RaffChipOption<double>(
                        value: ReaderLineSpacing.normal,
                        label: strings.spacingNormal,
                      ),
                      RaffChipOption<double>(
                        value: ReaderLineSpacing.relaxed,
                        label: strings.spacingRelaxed,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    strings.readerSettingsNote,
                    style: AppTextStyles.textStyle14(color: AppColors.muted),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _editHighlight({
    PageHighlight? existing,
    required int currentPage,
  }) async {
    final strings = context.strings;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => _HighlightDialog(
        existing: existing,
        currentPage: currentPage,
        colors: _highlightColors,
        onDelete: existing == null
            ? null
            : () => _highlightsStore.remove(existing.id),
        onSave: (page, quote, note, colorIndex) {
          final now = DateTime.now();
          return _highlightsStore.upsert(
            PageHighlight(
              id:
                  existing?.id ??
                  '${bookModel.favoriteId}_${now.microsecondsSinceEpoch}',
              bookId: bookModel.favoriteId,
              page: page ?? -1,
              quote: quote,
              note: note,
              colorIndex: colorIndex,
              createdAt: existing?.createdAt ?? now,
              updatedAt: now,
            ),
          );
        },
      ),
    );
    if (saved == true && mounted) {
      _refreshHighlights();
      customSnackBar(context, strings.highlightSaved);
    }
  }

  String get _exportText => buildHighlightsExport(
    title: bookModel.displayTitle,
    author: bookModel.displayAuthor,
    highlights: _highlights,
    isArabic: context.isArabic,
  );

  Future<void> _shareHighlights() async {
    if (_highlights.isEmpty) return;
    await SharePlus.instance.share(ShareParams(text: _exportText));
  }

  Future<void> _copyHighlights() async {
    if (_highlights.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: _exportText));
    if (mounted) customSnackBar(context, context.strings.highlightsCopied);
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final info = bookModel.volumeInfo;
    final description = info.description?.trim();
    final previewLink = info.previewLink;
    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, settings) {
        return Scaffold(
          backgroundColor: ReaderNightTheme.pageColor,
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: <Widget>[
                Row(
                  children: <Widget>[
                    IconButton(
                      onPressed: () => GoRouter.of(context).pop(),
                      icon: Icon(
                        Icons.arrow_back_rounded,
                        color: ReaderNightTheme.textColor,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        strings.readerTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.textStyle20(
                          fontWeight: FontWeight.w800,
                          color: ReaderNightTheme.textColor,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: strings.readerSettings,
                      onPressed: _showReaderSettings,
                      icon: const RaffIconBadge(
                        icon: Icons.tune_rounded,
                        size: 38,
                        iconSize: 20,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Center(
                  child: BookCover(
                    imageUrl: bookModel.thumbnailUrl,
                    title: bookModel.displayTitle,
                    width: 140,
                    height: 205,
                    radius: 14,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  bookModel.displayTitle.isEmpty
                      ? strings.untitled
                      : bookModel.displayTitle,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.textStyle30(
                    fontWeight: FontWeight.w800,
                    color: ReaderNightTheme.textColor,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  bookModel.displayAuthor.isEmpty
                      ? strings.unknownAuthor
                      : bookModel.displayAuthor,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.textStyle16(
                    color: ReaderNightTheme.mutedColor,
                  ),
                ),
                const SizedBox(height: 24),
                BlocBuilder<FavoritesCubit, FavoritesState>(
                  builder: (context, state) {
                    final favorite = state.byId(bookModel.favoriteId);
                    final progress =
                        favorite?.progressPage ??
                        (state.continueBook?.id == bookModel.favoriteId
                            ? state.continueBook!.progressPage
                            : 0);
                    final total = info.pageCount;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          strings.progressLabel(progress, total),
                          style: AppTextStyles.textStyle14(
                            color: ReaderNightTheme.mutedColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (total != null && total > 0)
                          Slider(
                            value: progress.toDouble(),
                            max: total.toDouble(),
                            activeColor: AppColors.coral,
                            onChanged: favorite == null
                                ? null
                                : (value) => context
                                      .read<FavoritesCubit>()
                                      .setProgress(favorite.id, value.round()),
                          ),
                        if (favorite == null) ...<Widget>[
                          Text(
                            strings.addToShelfToTrack,
                            style: AppTextStyles.textStyle14(
                              color: ReaderNightTheme.mutedColor,
                            ),
                          ),
                          const SizedBox(height: 8),
                          FilledButton.icon(
                            onPressed: () => context
                                .read<FavoritesCubit>()
                                .toggle(bookModel),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.coral,
                              foregroundColor: AppColors.navy,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: const Icon(Icons.favorite_border_rounded),
                            label: Text(strings.addToShelf),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Text(
                          strings.sessionMinutes(_sessionMinutes),
                          style: AppTextStyles.textStyle14(
                            color: ReaderNightTheme.mutedColor,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          strings.readerPositionNote,
                          style: AppTextStyles.textStyle14(
                            color: ReaderNightTheme.mutedColor,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: <Widget>[
                            const RaffIconBadge(
                              icon: Icons.bookmark_rounded,
                              size: 34,
                              iconSize: 18,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                strings.readerBookmarks,
                                style: AppTextStyles.textStyle16(
                                  fontWeight: FontWeight.w800,
                                  color: ReaderNightTheme.textColor,
                                ),
                              ),
                            ),
                            TextButton.icon(
                              onPressed: favorite == null
                                  ? null
                                  : () => _toggleBookmark(progress),
                              icon: Icon(
                                _bookmarks.contains(progress)
                                    ? Icons.bookmark_rounded
                                    : Icons.bookmark_border_rounded,
                                color: AppColors.coral,
                              ),
                              label: Text(strings.addBookmark),
                            ),
                          ],
                        ),
                        if (_bookmarks.isEmpty)
                          Text(
                            strings.noBookmarks,
                            style: AppTextStyles.textStyle14(
                              color: ReaderNightTheme.mutedColor,
                            ),
                          )
                        else
                          RaffChipRail<int>(
                            selected: null,
                            onSelected: (page) {
                              if (page != null && favorite != null) {
                                context.read<FavoritesCubit>().setProgress(
                                  favorite.id,
                                  page,
                                );
                              }
                            },
                            options: <RaffChipOption<int>>[
                              for (final page in _bookmarks)
                                RaffChipOption<int>(
                                  value: page,
                                  label: strings.bookmarkPage(page),
                                  icon: Icons.bookmark_rounded,
                                  onLongPress: () => _toggleBookmark(page),
                                ),
                            ],
                          ),
                        const SizedBox(height: 20),
                        Row(
                          children: <Widget>[
                            const RaffIconBadge(
                              icon: Icons.highlight_rounded,
                              size: 34,
                              iconSize: 18,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                strings.readerHighlights,
                                style: AppTextStyles.textStyle16(
                                  fontWeight: FontWeight.w800,
                                  color: ReaderNightTheme.textColor,
                                ),
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () =>
                                  _editHighlight(currentPage: progress),
                              icon: const Icon(
                                Icons.add_rounded,
                                color: AppColors.coral,
                              ),
                              label: Text(strings.addHighlight),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (_highlights.isEmpty)
                          Text(
                            strings.noHighlights,
                            style: AppTextStyles.textStyle14(
                              color: ReaderNightTheme.mutedColor,
                            ),
                          )
                        else ...<Widget>[
                          for (final highlight in _highlights)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: InkWell(
                                onTap: () => _editHighlight(
                                  existing: highlight,
                                  currentPage: progress,
                                ),
                                borderRadius: BorderRadius.circular(16),
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: ReaderNightTheme.cardColor,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border(
                                      right: BorderSide(
                                        color:
                                            _highlightColors[highlight
                                                .colorIndex],
                                        width: 4,
                                      ),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        strings.bookmarkPage(highlight.page),
                                        style: AppTextStyles.textStyle14(
                                          color:
                                              _highlightColors[highlight
                                                  .colorIndex],
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      if (highlight.quote.isNotEmpty) ...[
                                        const SizedBox(height: 6),
                                        Text(
                                          '«${highlight.quote}»',
                                          style: TextStyle(
                                            fontSize: settings.readerFontSize,
                                            height: settings.readerLineSpacing,
                                            color: ReaderNightTheme.textColor,
                                          ),
                                        ),
                                      ],
                                      if (highlight.note.isNotEmpty) ...[
                                        const SizedBox(height: 6),
                                        Text(
                                          '📝 ${highlight.note}',
                                          style: AppTextStyles.textStyle14(
                                            color: ReaderNightTheme.mutedColor,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: _shareHighlights,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.coral,
                                    foregroundColor: AppColors.navy,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  icon: const Icon(Icons.ios_share_rounded),
                                  label: Text(strings.exportHighlights),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _copyHighlights,
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: ReaderNightTheme.textColor,
                                    side: BorderSide(
                                      color: ReaderNightTheme.mutedColor,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  icon: const Icon(Icons.copy_rounded),
                                  label: Text(strings.copyHighlights),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                if (_previewController != null && !_previewFailed) ...<Widget>[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(
                      height: 520,
                      child: Stack(
                        children: <Widget>[
                          WebViewWidget(controller: _previewController!),
                          if (_previewLoading)
                            ColoredBox(
                              color: AppColors.navyCard,
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    const CircularProgressIndicator(
                                      color: AppColors.coral,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      strings.previewLoading,
                                      style: AppTextStyles.textStyle14(
                                        color: AppColors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ] else
                  Text(
                    _previewFailed
                        ? strings.previewFailed
                        : strings.previewUnavailable,
                    style: AppTextStyles.textStyle14(
                      color: ReaderNightTheme.mutedColor,
                    ),
                  ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    if (_previewFailed)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => setState(_loadPreview),
                          icon: const Icon(Icons.refresh_rounded),
                          label: Text(strings.retryPreview),
                        ),
                      ),
                    if (_previewFailed &&
                        previewLink != null &&
                        previewLink.isNotEmpty)
                      const SizedBox(width: 10),
                    if (previewLink != null && previewLink.isNotEmpty)
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => urlLauncher(context, previewLink),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.coral,
                            foregroundColor: AppColors.navy,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.open_in_browser_rounded),
                          label: Text(
                            strings.openPreviewExternal,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  strings.readerHonestNote,
                  style: AppTextStyles.textStyle14(
                    color: ReaderNightTheme.mutedColor,
                  ),
                ),
                const SizedBox(height: 28),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: ReaderNightTheme.cardColor,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    (description == null || description.isEmpty)
                        ? strings.noDescription
                        : description,
                    style: TextStyle(
                      fontSize: settings.readerFontSize,
                      height: settings.readerLineSpacing,
                      color: ReaderNightTheme.textColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Highlight/note editor dialog. It owns its [TextEditingController]s and
/// disposes them in [State.dispose], which runs only after the dialog
/// route's exit animation finishes. Disposing them right after
/// `await showDialog(...)` (the old code) crashed with "A
/// TextEditingController was used after being disposed" because the
/// closing dialog still rebuilds its text fields during the animation.
class _HighlightDialog extends StatefulWidget {
  const _HighlightDialog({
    required this.existing,
    required this.currentPage,
    required this.colors,
    required this.onSave,
    required this.onDelete,
  });

  final PageHighlight? existing;
  final int currentPage;
  final List<Color> colors;
  final Future<bool> Function(
    int? page,
    String quote,
    String note,
    int colorIndex,
  )
  onSave;
  final Future<void> Function()? onDelete;

  @override
  State<_HighlightDialog> createState() => _HighlightDialogState();
}

class _HighlightDialogState extends State<_HighlightDialog> {
  late final TextEditingController _pageController;
  late final TextEditingController _quoteController;
  late final TextEditingController _noteController;
  late int _colorIndex;

  @override
  void initState() {
    super.initState();
    _pageController = TextEditingController(
      text: '${widget.existing?.page ?? widget.currentPage}',
    );
    _quoteController = TextEditingController(text: widget.existing?.quote);
    _noteController = TextEditingController(text: widget.existing?.note);
    _colorIndex = widget.existing?.colorIndex ?? 0;
  }

  @override
  void dispose() {
    _pageController.dispose();
    _quoteController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final existing = widget.existing;
    return AlertDialog(
      title: Text(
        existing == null ? strings.addHighlight : strings.editHighlight,
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            TextField(
              controller: _pageController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: strings.highlightPageLabel,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _quoteController,
              maxLines: 3,
              maxLength: PageHighlight.maxQuoteLength,
              decoration: InputDecoration(
                labelText: strings.highlightQuoteLabel,
                hintText: strings.highlightQuoteHint,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              maxLines: 3,
              maxLength: PageHighlight.maxNoteLength,
              decoration: InputDecoration(
                labelText: strings.highlightNoteLabel,
                hintText: strings.highlightNoteHint,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              strings.highlightColorLabel,
              style: AppTextStyles.textStyle14(color: AppColors.muted),
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                for (var i = 0; i < widget.colors.length; i++)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 10),
                    child: InkWell(
                      onTap: () => setState(() => _colorIndex = i),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: widget.colors[i],
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _colorIndex == i
                                ? AppColors.cream
                                : Colors.transparent,
                            width: 3,
                          ),
                        ),
                        child: _colorIndex == i
                            ? const Icon(
                                Icons.check_rounded,
                                size: 18,
                                color: AppColors.navy,
                              )
                            : null,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: <Widget>[
        if (existing != null && widget.onDelete != null)
          TextButton(
            onPressed: () async {
              final navigator = Navigator.of(context);
              await widget.onDelete!();
              if (mounted) navigator.pop(true);
            },
            child: Text(
              strings.deleteHighlight,
              style: const TextStyle(color: AppColors.coral),
            ),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(strings.cancel),
        ),
        FilledButton(
          onPressed: () async {
            final navigator = Navigator.of(context);
            final messenger = ScaffoldMessenger.of(context);
            final ok = await widget.onSave(
              int.tryParse(_pageController.text.trim()),
              _quoteController.text.trim(),
              _noteController.text.trim(),
              _colorIndex,
            );
            if (!mounted) return;
            if (ok) {
              navigator.pop(true);
            } else {
              messenger.showSnackBar(
                SnackBar(content: Text(strings.highlightInvalid)),
              );
            }
          },
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.coral,
            foregroundColor: AppColors.navy,
          ),
          child: Text(strings.save),
        ),
      ],
    );
  }
}
