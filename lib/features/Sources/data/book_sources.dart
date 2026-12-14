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
    final titleKey =
        '${_norm(book.displayTitle)}|${_norm(book.displayAuthor.split(',').first)}';
    final keys = <String>{
      if (book.isbn != null) book.isbn!,
      if (book.id != null) 'id:${book.id}',
      if (titleKey.trim() != '|') titleKey,
    };
    if (keys.isEmpty || !keys.any(seen.contains)) {
      seen.addAll(keys);
      out.add(book);
    }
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

/// Bundled public-domain classics with direct Project Gutenberg URLs.
/// Gutendex returned HTTP 503 on 2026-12-14 and blocked the whole classics
/// trial, so search/reader/download must work with Gutendex fully down:
/// these real Gutenberg ids resolve straight to gutenberg.org text/cover
/// files (verified live 2026-12-14 for ids 84 and 1342).
abstract final class BundledClassics {
  static const List<(int, String, String)> catalogue = [
    (
      84,
      'Frankenstein; or, The Modern Prometheus',
      'Mary Wollstonecraft Shelley',
    ),
    (1342, 'Pride and Prejudice', 'Jane Austen'),
    (11, "Alice's Adventures in Wonderland", 'Lewis Carroll'),
    (1661, 'The Adventures of Sherlock Holmes', 'Arthur Conan Doyle'),
    (98, 'A Tale of Two Cities', 'Charles Dickens'),
    (1400, 'Great Expectations', 'Charles Dickens'),
    (2701, 'Moby Dick; or, The Whale', 'Herman Melville'),
    (345, 'Dracula', 'Bram Stoker'),
    (174, 'The Picture of Dorian Gray', 'Oscar Wilde'),
    (
      43,
      'The Strange Case of Dr. Jekyll and Mr. Hyde',
      'Robert Louis Stevenson',
    ),
    (120, 'Treasure Island', 'Robert Louis Stevenson'),
    (76, 'Adventures of Huckleberry Finn', 'Mark Twain'),
    (74, 'The Adventures of Tom Sawyer', 'Mark Twain'),
    (1184, 'The Count of Monte Cristo', 'Alexandre Dumas'),
    (135, 'Les Misérables', 'Victor Hugo'),
    (2600, 'War and Peace', 'Leo Tolstoy'),
    (2554, 'Crime and Punishment', 'Fyodor Dostoevsky'),
    (4300, 'Ulysses', 'James Joyce'),
    (64317, 'The Great Gatsby', 'F. Scott Fitzgerald'),
    (996, 'Don Quixote', 'Miguel de Cervantes Saavedra'),
    (829, "Gulliver's Travels", 'Jonathan Swift'),
    (55, 'The Wonderful Wizard of Oz', 'L. Frank Baum'),
    (514, 'Little Women', 'Louisa May Alcott'),
    (1232, 'The Prince', 'Niccolò Machiavelli'),
  ];

  static String textUrl(int id) =>
      'https://www.gutenberg.org/files/$id/$id-0.txt';
  static String coverUrl(int id) =>
      'https://www.gutenberg.org/cache/epub/$id/pg$id.cover.medium.jpg';

  static BookModel bookFor((int, String, String) entry) {
    final (id, title, author) = entry;
    final cover = coverUrl(id);
    return BookModel(
      id: 'gutenberg-$id',
      source: BookSource.gutenberg,
      fullTextUrl: textUrl(id),
      volumeInfo: VolumeInfo(
        title: title,
        authors: [author],
        description:
            'Public-domain classic from Project Gutenberg. '
            'Read the full text in Raff or download it for offline reading.',
        categories: const ['Classics'],
        imageLinks: ImageLinks(smallThumbnail: cover, thumbnail: cover),
        language: 'en',
        infoLink: 'https://www.gutenberg.org/ebooks/$id',
      ),
    );
  }

  /// Match by normalized title/author words; every query word must appear.
  static List<BookModel> match(String query, {int limit = 10}) {
    final words = _norm(query).split(' ').where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return const [];
    return catalogue
        .where((e) {
          final tokens = _norm('${e.$2} ${e.$3}').split(' ');
          return words.every(
            (w) =>
                tokens.any((t) => t == w || (w.length >= 4 && t.startsWith(w))),
          );
        })
        .take(limit)
        .map(bookFor)
        .toList();
  }
}

/// Project Gutenberg catalogue via the free Gutendex API, with retry and a
/// bundled-classics fallback so an outage never empties the classics.
class GutendexService {
  GutendexService(this._dio, {this.retryDelay = const Duration(seconds: 2)});
  final Dio _dio;
  final Duration retryDelay;
  final Map<String, List<BookModel>> _cache = {};

  Future<List<BookModel>> search(String query, {int limit = 10}) async {
    final key = query.trim().toLowerCase();
    final cached = _cache[key];
    if (cached != null) return cached;
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final response = await _dio.get<dynamic>(
          'https://gutendex.com/books/',
          queryParameters: {'search': query, 'languages': 'en,ar'},
          options: Options(
            receiveTimeout: const Duration(seconds: 15),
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
        // Merge bundled matches (deduped) so known classics always appear.
        final merged = dedupeBooks([
          ...books,
          ...BundledClassics.match(query, limit: limit),
        ]).take(limit).toList();
        _cache[key] = merged;
        return merged;
      } catch (_) {
        if (attempt == 0) await Future<void>.delayed(retryDelay);
      }
    }
    // Gutendex down (e.g. its 2026-12-14 HTTP 503): bundled classics with
    // direct gutenberg.org URLs still read/download for real.
    final fallback = BundledClassics.match(query, limit: limit);
    _cache[key] = fallback;
    return fallback;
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
