import 'package:dio/dio.dart';
import 'package:raff/features/Home/data/models/book_model/book_model.dart';
import 'package:raff/features/Home/data/models/book_model/image_links.dart';
import 'package:raff/features/Home/data/models/book_model/volume_info.dart';

/// Multi-source merge: Google Books stays the wide/Arabic-modern source,
/// Open Library enriches covers/metadata (free, no key), and Project
/// Gutenberg (via Gutendex) provides public-domain full text that can be
/// read and downloaded for real. Nothing is scraped; every source is
/// credited in the UI via [BookSource] badges.

/// Dedupe across sources by ISBN, else normalized title+first author.
/// First occurrence wins, so Google results keep priority in search.
List<BookModel> dedupeBooks(List<BookModel> books) {
  final seen = <String>{};
  final out = <BookModel>[];
  for (final book in books) {
    final key =
        book.isbn ??
        '${_norm(book.displayTitle)}|${_norm(book.displayAuthor.split(',').first)}';
    if (key.trim() == '|' || seen.add(key)) out.add(book);
  }
  return out;
}

String _norm(String value) => value
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9\u0600-\u06FF]+'), ' ')
    .trim();

abstract final class OpenLibrary {
  /// Deterministic cover URL by ISBN (no request needed to construct).
  static String? coverUrlForIsbn(String? isbn) => isbn == null
      ? null
      : 'https://covers.openlibrary.org/b/isbn/$isbn-L.jpg?default=false';

  /// Enrich a coverless Google book with its Open Library cover by ISBN.
  /// Pure/offline: the image widget falls back to the designed jacket if
  /// Open Library has no cover for that ISBN.
  static BookModel enrichCover(BookModel book) {
    if (book.hasCover) return book;
    final url = coverUrlForIsbn(book.isbn);
    if (url == null) return book;
    final info = book.volumeInfo;
    return book.copyWith(
      volumeInfo: VolumeInfo(
        title: info.title,
        subtitle: info.subtitle,
        authors: info.authors,
        publisher: info.publisher,
        publishedDate: info.publishedDate,
        description: info.description,
        industryIdentifiers: info.industryIdentifiers,
        readingModes: info.readingModes,
        pageCount: info.pageCount,
        printType: info.printType,
        categories: info.categories,
        maturityRating: info.maturityRating,
        allowAnonLogging: info.allowAnonLogging,
        contentVersion: info.contentVersion,
        panelizationSummary: info.panelizationSummary,
        imageLinks: ImageLinks(smallThumbnail: url, thumbnail: url),
        language: info.language,
        previewLink: info.previewLink,
        infoLink: info.infoLink,
        canonicalVolumeLink: info.canonicalVolumeLink,
      ),
    );
  }

  static List<BookModel> enrichAll(List<BookModel> books) =>
      books.map(enrichCover).toList();
}

/// Project Gutenberg catalogue via the free Gutendex API.
class GutendexService {
  GutendexService(this._dio);
  final Dio _dio;
  final Map<String, List<BookModel>> _cache = {};

  Future<List<BookModel>> search(String query, {int limit = 10}) async {
    final key = query.trim().toLowerCase();
    final cached = _cache[key];
    if (cached != null) return cached;
    try {
      final response = await _dio.get<dynamic>(
        'https://gutendex.com/books/',
        queryParameters: {'search': query, 'languages': 'en,ar'},
        options: Options(
          receiveTimeout: const Duration(seconds: 12),
          headers: {'User-Agent': 'Raff/2.10 (free books app)'},
        ),
      );
      final data = response.data;
      final results = data is Map ? data['results'] : null;
      final books = <BookModel>[];
      if (results is List) {
        for (final item in results) {
          if (item is Map) {
            final book = parseBook(Map<String, dynamic>.from(item));
            if (book != null) books.add(book);
          }
          if (books.length >= limit) break;
        }
      }
      _cache[key] = books;
      return books;
    } catch (_) {
      return const []; // Honest fallback: Google results still show.
    }
  }

  /// Parse one Gutendex result into a [BookModel] with full-text URL.
  static BookModel? parseBook(Map<String, dynamic> json) {
    final title = (json['title'] as String?)?.trim();
    if (title == null || title.isEmpty) return null;
    final authors = <String>[];
    final rawAuthors = json['authors'];
    if (rawAuthors is List) {
      for (final a in rawAuthors) {
        if (a is Map && a['name'] is String) authors.add(a['name'] as String);
      }
    }
    final formats = json['formats'] is Map
        ? Map<String, dynamic>.from(json['formats'] as Map)
        : const <String, dynamic>{};
    String? pick(List<String> keys) {
      for (final k in keys) {
        final v = formats[k];
        if (v is String && v.startsWith('https://')) return v;
      }
      // Any text/plain variant.
      for (final e in formats.entries) {
        if (e.key.startsWith('text/plain') &&
            e.value is String &&
            (e.value as String).startsWith('https://')) {
          return e.value as String;
        }
      }
      return null;
    }

    final fullText = pick(const [
      'text/plain; charset=utf-8',
      'text/plain; charset=us-ascii',
    ]);
    if (fullText == null) return null; // Only truly readable books.
    final cover = formats['image/jpeg'] as String?;
    final languages = json['languages'];
    final subjects = json['subjects'];
    return BookModel(
      id: 'gutenberg-${json['id']}',
      source: BookSource.gutenberg,
      fullTextUrl: fullText,
      volumeInfo: VolumeInfo(
        title: title,
        authors: authors,
        description:
            'Public-domain classic from Project Gutenberg. '
            'Read the full text in Raff or download it for offline reading.',
        categories: subjects is List
            ? subjects.whereType<String>().take(3).toList()
            : null,
        imageLinks: cover == null
            ? null
            : ImageLinks(smallThumbnail: cover, thumbnail: cover),
        language: languages is List && languages.isNotEmpty
            ? languages.first.toString()
            : 'en',
        infoLink: 'https://www.gutenberg.org/ebooks/${json['id']}',
      ),
    );
  }
}
