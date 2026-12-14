import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:raff/core/extensions/context_extensions.dart';
import 'package:raff/core/services/service_locator.dart';
import 'package:raff/core/theme/app_colors.dart';
import 'package:raff/features/Home/data/models/book_model/book_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Native full-text reader for Project Gutenberg classics: real pages of
/// text (not a preview), Night Shelf styling, font-size control, and
/// reading position persisted per book. Text is fetched once from the
/// public-domain source and cached in preferences for offline re-reads
/// of already-opened books (bounded to keep storage sane).
class TextReaderView extends StatefulWidget {
  const TextReaderView({super.key, required this.bookModel, this.dio});

  final BookModel bookModel;
  final Dio? dio;

  @override
  State<TextReaderView> createState() => _TextReaderViewState();
}

class _TextReaderViewState extends State<TextReaderView> {
  static const int _pageChars = 2200;
  List<String> _pages = const [];
  int _page = 0;
  double _fontSize = 18;
  bool _loading = true;
  bool _failed = false;

  SharedPreferences get _prefs => getIt.get<SharedPreferences>();
  String get _posKey => 'raff_text_pos_${widget.bookModel.favoriteId}';
  String get _cacheKey => 'raff_text_cache_${widget.bookModel.favoriteId}';

  @override
  void initState() {
    super.initState();
    _page = _prefs.getInt(_posKey) ?? 0;
    _load();
  }

  Future<void> _load() async {
    final cached = _prefs.getString(_cacheKey);
    if (cached != null && cached.isNotEmpty) {
      _setText(cached);
      return;
    }
    try {
      final response = await (widget.dio ?? Dio()).get<String>(
        widget.bookModel.fullTextUrl!,
        options: Options(
          responseType: ResponseType.plain,
          receiveTimeout: const Duration(seconds: 60),
          headers: {'User-Agent': 'Raff/2.10 (free books app)'},
        ),
      );
      final text = stripGutenbergBoilerplate(response.data ?? '');
      if (text.trim().isEmpty) throw const FormatException('empty');
      if (text.length <= 900000) {
        await _prefs.setString(_cacheKey, text);
      }
      _setText(text);
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    }
  }

  void _setText(String text) {
    final pages = paginateText(text, _pageChars);
    if (!mounted) return;
    setState(() {
      _pages = pages;
      _page = _page.clamp(0, pages.isEmpty ? 0 : pages.length - 1);
      _loading = false;
    });
  }

  void _go(int page) {
    setState(() => _page = page.clamp(0, _pages.length - 1));
    _prefs.setInt(_posKey, _page);
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final total = _pages.length;
    final progress = total == 0 ? 0.0 : (_page + 1) / total;
    return Scaffold(
      backgroundColor: AppColors.navy,
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        title: Text(
          widget.bookModel.displayTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.text_decrease),
            onPressed: () =>
                setState(() => _fontSize = (_fontSize - 1).clamp(14, 26)),
          ),
          IconButton(
            icon: const Icon(Icons.text_increase),
            onPressed: () =>
                setState(() => _fontSize = (_fontSize + 1).clamp(14, 26)),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _failed
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      strings.isArabic
                          ? 'النص الكامل ما وصلش. اتأكد من النت وحاول تاني.'
                          : 'The full text could not load. Check your connection and retry.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.cream),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () {
                        setState(() {
                          _loading = true;
                          _failed = false;
                        });
                        _load();
                      },
                      child: Text(strings.isArabic ? 'حاول تاني' : 'Retry'),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              children: [
                LinearProgressIndicator(
                  value: progress,
                  color: AppColors.coral,
                  backgroundColor: AppColors.navyCard,
                ),
                Expanded(
                  child: GestureDetector(
                    onHorizontalDragEnd: (details) {
                      final v = details.primaryVelocity ?? 0;
                      if (v < -200 && _page < total - 1) _go(_page + 1);
                      if (v > 200 && _page > 0) _go(_page - 1);
                    },
                    child: Container(
                      margin: const EdgeInsets.all(16),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.navyCard,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.coral.withValues(alpha: 0.35),
                        ),
                      ),
                      child: SingleChildScrollView(
                        child: SelectableText(
                          _pages[_page],
                          style: TextStyle(
                            color: AppColors.cream,
                            fontSize: _fontSize,
                            height: 1.7,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chevron_left),
                        color: AppColors.cream,
                        onPressed: _page > 0 ? () => _go(_page - 1) : null,
                      ),
                      Text(
                        '${_page + 1} / $total · ${(progress * 100).round()}%',
                        style: const TextStyle(color: AppColors.muted),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_right),
                        color: AppColors.cream,
                        onPressed: _page < total - 1
                            ? () => _go(_page + 1)
                            : null,
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

/// Remove Gutenberg header/footer boilerplate when markers are present.
String stripGutenbergBoilerplate(String text) {
  var result = text.replaceAll('\r\n', '\n');
  final start = RegExp(
    r'\*\*\* START OF (THE|THIS) PROJECT GUTENBERG EBOOK[^\n]*\n',
  ).firstMatch(result);
  if (start != null) result = result.substring(start.end);
  final end = RegExp(r'\*\*\* END OF (THE|THIS) PROJECT GUTENBERG EBOOK')
      .firstMatch(result);
  if (end != null) result = result.substring(0, end.start);
  return result.trim();
}

/// Split into readable pages on paragraph boundaries where possible.
List<String> paginateText(String text, int pageChars) {
  if (text.trim().isEmpty) return const [];
  final pages = <String>[];
  var start = 0;
  while (start < text.length) {
    var end = (start + pageChars).clamp(0, text.length);
    if (end < text.length) {
      final breakAt = text.lastIndexOf('\n\n', end);
      if (breakAt > start + pageChars ~/ 2) end = breakAt;
    }
    pages.add(text.substring(start, end).trim());
    start = end;
    while (start < text.length && text[start] == '\n') {
      start++;
    }
  }
  return pages.where((p) => p.isNotEmpty).toList();
}
