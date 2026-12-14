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
  bool _immersive = false;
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
        bookId: bookModel.favoriteId,
        store: _highlightsStore,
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

  Widget _sheetShell({required String title, required Widget child}) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColors.muted.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: AppTextStyles.textStyle18(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 14),
            Flexible(child: child),
          ],
        ),
      ),
    );
  }

  Future<void> _showHighlightsSheet(int progress) {
    final strings = context.strings;
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.navyCard,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => _sheetShell(
          title: strings.readerHighlights,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (_highlights.isEmpty)
                  Text(
                    strings.noHighlights,
                    style: AppTextStyles.textStyle14(color: AppColors.muted),
                  )
                else
                  for (final highlight in _highlights)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: InkWell(
                        onTap: () async {
                          Navigator.of(sheetContext).pop();
                          await _editHighlight(
                            existing: highlight,
                            currentPage: progress,
                          );
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.navyLight,
                            borderRadius: BorderRadius.circular(16),
                            border: Border(
                              right: BorderSide(
                                color: _highlightColors[highlight.colorIndex],
                                width: 4,
                              ),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                strings.bookmarkPage(highlight.page),
                                style: AppTextStyles.textStyle14(
                                  color: _highlightColors[highlight.colorIndex],
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              if (highlight.quote.isNotEmpty) ...<Widget>[
                                const SizedBox(height: 6),
                                Text(
                                  '«${highlight.quote}»',
                                  style: const TextStyle(
                                    color: AppColors.cream,
                                    fontSize: 16,
                                    height: 1.6,
                                  ),
                                ),
                              ],
                              if (highlight.note.isNotEmpty) ...<Widget>[
                                const SizedBox(height: 6),
                                Text(
                                  '📝 ${highlight.note}',
                                  style: AppTextStyles.textStyle14(
                                    color: AppColors.muted,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                const SizedBox(height: 6),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () async {
                          Navigator.of(sheetContext).pop();
                          await _editHighlight(currentPage: progress);
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.coral,
                          foregroundColor: AppColors.navy,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.add_rounded),
                        label: Text(strings.addHighlight),
                      ),
                    ),
                    if (_highlights.isNotEmpty) ...<Widget>[
                      const SizedBox(width: 10),
                      IconButton.filledTonal(
                        tooltip: strings.exportHighlights,
                        onPressed: _shareHighlights,
                        icon: const Icon(Icons.ios_share_rounded),
                      ),
                      IconButton.filledTonal(
                        tooltip: strings.copyHighlights,
                        onPressed: _copyHighlights,
                        icon: const Icon(Icons.copy_rounded),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showProgressSheet({
    required int progress,
    required int? total,
    required bool onShelf,
    required ValueChanged<int> onPage,
  }) {
    final strings = context.strings;
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.navyCard,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          var page = progress;
          return _sheetShell(
            title: strings.updateProgress,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  strings.progressLabel(page, total),
                  style: AppTextStyles.textStyle16(fontWeight: FontWeight.w800),
                ),
                if (total != null && total > 0)
                  Slider(
                    value: page.toDouble().clamp(0, total.toDouble()),
                    max: total.toDouble(),
                    activeColor: AppColors.coral,
                    onChanged: onShelf
                        ? (value) {
                            setSheetState(() => page = value.round());
                            onPage(page);
                          }
                        : null,
                  ),
                Text(
                  strings.sessionMinutes(_sessionMinutes),
                  style: AppTextStyles.textStyle14(color: AppColors.muted),
                ),
                const SizedBox(height: 6),
                Text(
                  strings.readerPositionNote,
                  style: AppTextStyles.textStyle14(color: AppColors.muted),
                ),
                const SizedBox(height: 16),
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
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: onShelf
                          ? () async {
                              await _toggleBookmark(page);
                              setSheetState(() {});
                            }
                          : null,
                      icon: Icon(
                        _bookmarks.contains(page)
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
                    style: AppTextStyles.textStyle14(color: AppColors.muted),
                  )
                else
                  RaffChipRail<int>(
                    selected: null,
                    onSelected: (bookmark) {
                      if (bookmark != null && onShelf) {
                        setSheetState(() => page = bookmark);
                        onPage(bookmark);
                      }
                    },
                    options: <RaffChipOption<int>>[
                      for (final bookmark in _bookmarks)
                        RaffChipOption<int>(
                          value: bookmark,
                          label: strings.bookmarkPage(bookmark),
                          icon: Icons.bookmark_rounded,
                          onLongPress: () async {
                            await _toggleBookmark(bookmark);
                            setSheetState(() {});
                          },
                        ),
                    ],
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showAboutSheet(SettingsState settings) {
    final strings = context.strings;
    final description = bookModel.volumeInfo.description?.trim();
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.navyCard,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) => _sheetShell(
        title: bookModel.displayTitle.isEmpty
            ? strings.untitled
            : bookModel.displayTitle,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  BookCover(
                    imageUrl: bookModel.thumbnailUrl,
                    title: bookModel.displayTitle,
                    author: bookModel.displayAuthor,
                    width: 84,
                    height: 124,
                    radius: 10,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      bookModel.displayAuthor.isEmpty
                          ? strings.unknownAuthor
                          : bookModel.displayAuthor,
                      style: AppTextStyles.textStyle16(
                        color: AppColors.muted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                (description == null || description.isEmpty)
                    ? strings.noDescription
                    : description,
                style: TextStyle(
                  fontSize: settings.readerFontSize,
                  height: settings.readerLineSpacing,
                  color: AppColors.cream,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                strings.readerHonestNote,
                style: AppTextStyles.textStyle14(color: AppColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _toolbarButton({
    required IconData icon,
    required String label,
    required VoidCallback? onPressed,
    bool active = false,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                icon,
                size: 24,
                color: active ? AppColors.coral : AppColors.cream,
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: active ? AppColors.coral : AppColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final info = bookModel.volumeInfo;
    final previewLink = info.previewLink;
    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, settings) {
        return BlocBuilder<FavoritesCubit, FavoritesState>(
          builder: (context, state) {
            final favorite = state.byId(bookModel.favoriteId);
            final progress =
                favorite?.progressPage ??
                (state.continueBook?.id == bookModel.favoriteId
                    ? state.continueBook!.progressPage
                    : 0);
            final total = info.pageCount;
            final fraction = (total != null && total > 0)
                ? (progress / total).clamp(0.0, 1.0)
                : 0.0;
            void setPage(int page) {
              if (favorite != null) {
                context.read<FavoritesCubit>().setProgress(favorite.id, page);
              }
            }

            return Scaffold(
              backgroundColor: AppColors.navy,
              bottomNavigationBar: _immersive
                  ? null
                  : SafeArea(
                      child: Container(
                        margin: const EdgeInsets.fromLTRB(14, 6, 14, 12),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          color: AppColors.navyCard,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: AppColors.coral.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          children: <Widget>[
                            _toolbarButton(
                              icon: _bookmarks.contains(progress)
                                  ? Icons.bookmark_rounded
                                  : Icons.bookmark_border_rounded,
                              label: strings.readerBookmarks,
                              active: _bookmarks.contains(progress),
                              onPressed: favorite == null
                                  ? null
                                  : () => _toggleBookmark(progress),
                            ),
                            _toolbarButton(
                              icon: Icons.highlight_rounded,
                              label: strings.addHighlight,
                              onPressed: () =>
                                  _editHighlight(currentPage: progress),
                            ),
                            _toolbarButton(
                              icon: Icons.format_quote_rounded,
                              label: strings.readerHighlights,
                              onPressed: () => _showHighlightsSheet(progress),
                            ),
                            _toolbarButton(
                              icon: Icons.menu_book_rounded,
                              label: strings.updateProgress,
                              onPressed: () => _showProgressSheet(
                                progress: progress,
                                total: total,
                                onShelf: favorite != null,
                                onPage: setPage,
                              ),
                            ),
                            _toolbarButton(
                              icon: Icons.tune_rounded,
                              label: strings.readerSettings,
                              onPressed: _showReaderSettings,
                            ),
                          ],
                        ),
                      ),
                    ),
              body: SafeArea(
                child: Column(
                  children: <Widget>[
                    if (!_immersive) ...<Widget>[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 8, 14, 0),
                        child: Row(
                          children: <Widget>[
                            IconButton(
                              onPressed: () => GoRouter.of(context).pop(),
                              icon: const Icon(
                                Icons.arrow_back_rounded,
                                color: AppColors.cream,
                              ),
                            ),
                            Expanded(
                              child: InkWell(
                                onTap: () => _showAboutSheet(settings),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      bookModel.displayTitle.isEmpty
                                          ? strings.untitled
                                          : bookModel.displayTitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.textStyle16(
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    Text(
                                      bookModel.displayAuthor.isEmpty
                                          ? strings.unknownAuthor
                                          : bookModel.displayAuthor,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.textStyle14(
                                        color: AppColors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Chip(
                              avatar: const Icon(
                                Icons.timer_rounded,
                                size: 16,
                                color: AppColors.amber,
                              ),
                              label: Text('$_sessionMinutes'),
                              backgroundColor: AppColors.navyCard,
                              side: BorderSide.none,
                              labelStyle: const TextStyle(
                                color: AppColors.cream,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            IconButton(
                              tooltip: strings.readerTitle,
                              onPressed: () =>
                                  setState(() => _immersive = true),
                              icon: const Icon(
                                Icons.fullscreen_rounded,
                                color: AppColors.cream,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
                        child: InkWell(
                          onTap: () => _showProgressSheet(
                            progress: progress,
                            total: total,
                            onShelf: favorite != null,
                            onPage: setPage,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Text(
                                      strings.progressLabel(progress, total),
                                      style: AppTextStyles.textStyle14(
                                        color: AppColors.muted,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${(fraction * 100).round()}%',
                                    style: const TextStyle(
                                      color: AppColors.amber,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: fraction,
                                  minHeight: 7,
                                  backgroundColor: AppColors.navyCard,
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                        AppColors.coral,
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (favorite == null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                          child: FilledButton.icon(
                            onPressed: () => context
                                .read<FavoritesCubit>()
                                .toggle(bookModel),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.coral,
                              foregroundColor: AppColors.navy,
                              minimumSize: const Size.fromHeight(46),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            icon: const Icon(Icons.favorite_border_rounded),
                            label: Text(
                              '${strings.addToShelf} · ${strings.addToShelfToTrack}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                    ],
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          _immersive ? 0 : 14,
                          0,
                          _immersive ? 0 : 14,
                          _immersive ? 0 : 8,
                        ),
                        child: Stack(
                          children: <Widget>[
                            Positioned.fill(
                              child: Container(
                                padding: const EdgeInsets.all(2.5),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: <Color>[
                                      AppColors.coral,
                                      AppColors.amber,
                                      AppColors.wood,
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    _immersive ? 0 : 22,
                                  ),
                                  boxShadow: <BoxShadow>[
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.5,
                                      ),
                                      blurRadius: 18,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                    _immersive ? 0 : 20,
                                  ),
                                  child:
                                      (_previewController != null &&
                                          !_previewFailed)
                                      ? Stack(
                                          fit: StackFit.expand,
                                          children: <Widget>[
                                            WebViewWidget(
                                              controller: _previewController!,
                                            ),
                                            if (_previewLoading)
                                              ColoredBox(
                                                color: AppColors.navyCard,
                                                child: Center(
                                                  child: Column(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: <Widget>[
                                                      const CircularProgressIndicator(
                                                        color: AppColors.coral,
                                                      ),
                                                      const SizedBox(
                                                        height: 12,
                                                      ),
                                                      Text(
                                                        strings.previewLoading,
                                                        style:
                                                            AppTextStyles.textStyle14(
                                                              color: AppColors
                                                                  .muted,
                                                            ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                          ],
                                        )
                                      : ColoredBox(
                                          color: AppColors.navyCard,
                                          child: Center(
                                            child: SingleChildScrollView(
                                              padding: const EdgeInsets.all(28),
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                children: <Widget>[
                                                  BookCover(
                                                    imageUrl:
                                                        bookModel.thumbnailUrl,
                                                    title:
                                                        bookModel.displayTitle,
                                                    author:
                                                        bookModel.displayAuthor,
                                                    width: 130,
                                                    height: 190,
                                                    radius: 14,
                                                  ),
                                                  const SizedBox(height: 20),
                                                  Text(
                                                    _previewFailed
                                                        ? strings.previewFailed
                                                        : strings
                                                              .previewUnavailable,
                                                    textAlign: TextAlign.center,
                                                    style:
                                                        AppTextStyles.textStyle16(
                                                          color:
                                                              AppColors.muted,
                                                        ),
                                                  ),
                                                  const SizedBox(height: 18),
                                                  Wrap(
                                                    spacing: 10,
                                                    runSpacing: 10,
                                                    alignment:
                                                        WrapAlignment.center,
                                                    children: <Widget>[
                                                      if (_previewFailed)
                                                        OutlinedButton.icon(
                                                          onPressed: () =>
                                                              setState(
                                                                _loadPreview,
                                                              ),
                                                          icon: const Icon(
                                                            Icons
                                                                .refresh_rounded,
                                                          ),
                                                          label: Text(
                                                            strings
                                                                .retryPreview,
                                                          ),
                                                        ),
                                                      if (previewLink != null &&
                                                          previewLink
                                                              .isNotEmpty)
                                                        FilledButton.icon(
                                                          onPressed: () =>
                                                              urlLauncher(
                                                                context,
                                                                previewLink,
                                                              ),
                                                          style:
                                                              FilledButton.styleFrom(
                                                                backgroundColor:
                                                                    AppColors
                                                                        .coral,
                                                                foregroundColor:
                                                                    AppColors
                                                                        .navy,
                                                              ),
                                                          icon: const Icon(
                                                            Icons
                                                                .open_in_browser_rounded,
                                                          ),
                                                          label: Text(
                                                            strings
                                                                .openPreviewExternal,
                                                          ),
                                                        ),
                                                      OutlinedButton.icon(
                                                        onPressed: () =>
                                                            _showAboutSheet(
                                                              settings,
                                                            ),
                                                        icon: const Icon(
                                                          Icons
                                                              .menu_book_rounded,
                                                        ),
                                                        label: Text(
                                                          strings.readerTitle,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                ),
                              ),
                            ),
                            if (_immersive)
                              PositionedDirectional(
                                top: 10,
                                end: 10,
                                child: IconButton.filledTonal(
                                  onPressed: () =>
                                      setState(() => _immersive = false),
                                  icon: const Icon(
                                    Icons.fullscreen_exit_rounded,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// Highlight editor owning its controllers: disposed in [State.dispose],
/// after the dialog exit animation — never synchronously on save (that
/// crashed with "TextEditingController was used after being disposed").
class _HighlightDialog extends StatefulWidget {
  const _HighlightDialog({
    required this.existing,
    required this.currentPage,
    required this.bookId,
    required this.store,
  });

  final PageHighlight? existing;
  final int currentPage;
  final String bookId;
  final ReaderHighlightsStore store;

  @override
  State<_HighlightDialog> createState() => _HighlightDialogState();
}

class _HighlightDialogState extends State<_HighlightDialog> {
  late final TextEditingController _pageController;
  late final TextEditingController _quoteController;
  late final TextEditingController _noteController;
  late int _colorIndex;

  static const List<Color> _colors = <Color>[
    AppColors.amber,
    AppColors.coral,
    AppColors.muted,
  ];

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

  InputDecoration _decoration(String label, [String? hint]) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: AppColors.navyLight,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.coral, width: 1.6),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final existing = widget.existing;
    return AlertDialog(
      backgroundColor: AppColors.navyCard,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Row(
        children: <Widget>[
          const RaffIconBadge(icon: Icons.highlight_rounded, size: 38),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              existing == null ? strings.addHighlight : strings.editHighlight,
              style: AppTextStyles.textStyle18(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            TextField(
              controller: _pageController,
              keyboardType: TextInputType.number,
              decoration: _decoration(strings.highlightPageLabel),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _quoteController,
              maxLines: 3,
              maxLength: PageHighlight.maxQuoteLength,
              decoration: _decoration(
                strings.highlightQuoteLabel,
                strings.highlightQuoteHint,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              maxLines: 3,
              maxLength: PageHighlight.maxNoteLength,
              decoration: _decoration(
                strings.highlightNoteLabel,
                strings.highlightNoteHint,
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
                for (var i = 0; i < _colors.length; i++)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 10),
                    child: InkWell(
                      onTap: () => setState(() => _colorIndex = i),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: _colors[i],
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
        if (existing != null)
          TextButton(
            onPressed: () async {
              final navigator = Navigator.of(context);
              await widget.store.remove(existing.id);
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
            final page = int.tryParse(_pageController.text.trim());
            final now = DateTime.now();
            final highlight = PageHighlight(
              id:
                  existing?.id ??
                  '${widget.bookId}_${now.microsecondsSinceEpoch}',
              bookId: widget.bookId,
              page: page ?? -1,
              quote: _quoteController.text.trim(),
              note: _noteController.text.trim(),
              colorIndex: _colorIndex,
              createdAt: existing?.createdAt ?? now,
              updatedAt: now,
            );
            final navigator = Navigator.of(context);
            final ok = await widget.store.upsert(highlight);
            if (!mounted) return;
            if (ok) {
              navigator.pop(true);
            } else if (context.mounted) {
              customSnackBar(context, strings.highlightInvalid);
            }
          },
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.coral,
            foregroundColor: AppColors.navy,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: Text(strings.save),
        ),
      ],
    );
  }
}
