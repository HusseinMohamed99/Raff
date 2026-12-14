import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:raff/core/caching/app_cache_store.dart';
import 'package:raff/core/errors/failures.dart';
import 'package:raff/core/services/api_service.dart';
import 'package:raff/core/utils/arabic_books.dart';
import 'package:raff/core/utils/book_categories.dart';
import 'package:raff/features/Home/data/models/book_model/book_model.dart';
import 'package:raff/features/Home/data/models/book_page.dart';
import 'package:raff/features/Home/data/models/repos/home_repo.dart';
import 'package:raff/features/Search/data/models/search_filters.dart';
import 'package:raff/features/Sources/data/book_sources.dart';

/// Google Books implementation. First pages are cached offline; when the
/// network or the daily quota fails, the cached page is served instead
/// (labelled by the UI with «آخر تحديث») rather than an empty shelf.
class HomeRepoImpl implements HomeRepo {
  /// [gutendex] is opt-in: production wiring passes a live service, while
  /// tests that omit it stay fully offline/deterministic (no live network).
  HomeRepoImpl(this.apiService, {this.cacheStore, this.gutendex});

  final GutendexService? gutendex;

  final ApiService apiService;
  final AppCacheStore? cacheStore;

  static const int pageSize = 20;

  @override
  Future<Either<Failure, BookPage>> getFeaturedBooks({
    String? category,
    int startIndex = 0,
    String? language,
  }) => _fetchBooks(
    _subjectEndpoint(
      category,
      orderBy: 'relevance',
      startIndex: startIndex,
      language: language,
    ),
    cacheKey:
        'featured_${category ?? defaultCategoryQuery}_${language ?? 'any'}',
    preferArabic: language == 'ar',
    startIndex: startIndex,
  );

  @override
  Future<Either<Failure, BookPage>> getNewestBooks({
    String? category,
    int startIndex = 0,
    String? language,
  }) => _fetchBooks(
    _subjectEndpoint(
      category,
      orderBy: 'newest',
      startIndex: startIndex,
      language: language,
    ),
    cacheKey: 'newest_${category ?? defaultCategoryQuery}_${language ?? 'any'}',
    preferArabic: language == 'ar',
    startIndex: startIndex,
  );

  @override
  Future<Either<Failure, BookPage>> getSimilarBooks({
    required String category,
    String? excludeId,
  }) async {
    final arabic = containsArabicScript(category);
    final result = await _fetchBooks(
      _subjectEndpoint(
        category,
        orderBy: 'relevance',
        language: arabic ? 'ar' : null,
      ),
      cacheKey: 'similar_${category}_${arabic ? 'ar' : 'any'}',
      preferArabic: arabic,
    );
    return result.map(
      (page) => page.copyWith(
        books: page.books.where((book) => book.id != excludeId).toList(),
      ),
    );
  }

  @override
  Future<Either<Failure, BookPage>> getAuthorBooks({
    required String author,
    String? excludeId,
  }) async {
    final encoded = Uri.encodeQueryComponent('inauthor:${author.trim()}');
    final result = await _fetchBooks(
      'volumes?q=$encoded&filter=free-ebooks&maxResults=$pageSize'
      '&orderBy=relevance',
      cacheKey: 'author_${author.trim().toLowerCase()}',
    );
    return result.map(
      (page) => page.copyWith(
        books: page.books.where((book) => book.id != excludeId).toList(),
      ),
    );
  }

  @override
  Future<Either<Failure, BookPage>> searchBooks(
    String query, {
    SearchFilters filters = const SearchFilters(),
    int startIndex = 0,
  }) async {
    final encodedQuery = Uri.encodeQueryComponent(
      filters.qualifiedQuery(query),
    );
    final orderBy = filters.sort == SearchSort.newest ? 'newest' : 'relevance';
    final result = await _fetchBooks(
      'volumes?q=$encodedQuery&filter=free-ebooks&maxResults=$pageSize'
      '&orderBy=$orderBy'
      '${filters.language == null ? '' : '&langRestrict=${filters.language}'}'
      '${startIndex > 0 ? '&startIndex=$startIndex' : ''}',
      cacheKey:
          'search_${filters.field.name}_${filters.language ?? 'any'}_'
          '${filters.sort.name}_${query.trim().toLowerCase()}',
      startIndex: startIndex,
      preferArabic: filters.language == 'ar',
    );
    // Year window filters the real returned page (no API parameter exists).
    final filtered = result.map(
      (page) =>
          page.copyWith(books: page.books.where(filters.acceptsYear).toList()),
    );
    // Merge Project Gutenberg classics (full text, downloadable) into the
    // first search page, deduped against Google results. Failure is silent:
    // Google results still show honestly on their own.
    if (startIndex == 0 && query.trim().isNotEmpty && gutendex != null) {
      final classics = await gutendex!.search(query.trim());
      if (classics.isNotEmpty) {
        return filtered.map(
          (page) => page.copyWith(
            books: dedupeBooks(<BookModel>[...page.books, ...classics]),
          ),
        );
      }
    }
    return filtered;
  }

  @override
  Future<Either<Failure, BookPage>> getBookByIsbn(String isbn) async {
    final encoded = Uri.encodeQueryComponent('isbn:${isbn.trim()}');
    final result = await _fetchBooks(
      'volumes?q=$encoded&maxResults=1',
      cacheKey: 'isbn_${isbn.trim()}',
    );
    return result.map(
      (page) => page.copyWith(books: page.books.take(1).toList()),
    );
  }

  String _subjectEndpoint(
    String? category, {
    required String orderBy,
    int startIndex = 0,
    String? language,
  }) {
    final subject = (category == null || category.trim().isEmpty)
        ? defaultCategoryQuery
        : category.trim();
    final isArabicQuery = containsArabicScript(subject);
    final encodedQuery = isArabicQuery
        ? Uri.encodeQueryComponent(subject)
        : 'subject:${Uri.encodeQueryComponent(subject)}';
    return 'volumes?q=$encodedQuery&filter=free-ebooks'
        '&maxResults=$pageSize&orderBy=$orderBy'
        '${language == null ? '' : '&langRestrict=$language'}'
        '${startIndex > 0 ? '&startIndex=$startIndex' : ''}';
  }

  Future<Either<Failure, BookPage>> _fetchBooks(
    String endPoint, {
    required String cacheKey,
    int startIndex = 0,
    bool preferArabic = false,
  }) async {
    try {
      final Map<String, dynamic> data = await apiService.get(
        endPoint: endPoint,
      );
      final dynamic items = data['items'];
      final List<BookModel> books = <BookModel>[];
      if (items is List) {
        for (final dynamic book in items) {
          try {
            books.add(BookModel.fromJson(book as Map<String, dynamic>));
          } catch (_) {
            // Skip malformed items so valid books still load.
          }
        }
      }
      final totalItems = data['totalItems'] as int? ?? books.length;
      final page = BookPage(
        books: preferCoverBooks(
          OpenLibrary.enrichAll(
            preferArabic ? preferArabicBooks(books) : books,
          ),
        ),
        totalItems: totalItems,
        startIndex: startIndex,
      );
      if (startIndex == 0) {
        await cacheStore?.savePage(cacheKey, page);
      }
      return right(page);
    } catch (e) {
      // Offline/quota fallback: serve the last real first page, labelled.
      if (startIndex == 0) {
        final cached = cacheStore?.readPage(cacheKey);
        if (cached != null) {
          return right(cached);
        }
      }
      if (e is DioException) {
        return left(ServerFailure.fromDioError(e));
      }
      // Unknown/developer errors never reach the UI verbatim.
      return left(ServerFailure('Books are unavailable right now.'));
    }
  }
}

/// Stable partition: editions with a real cover lead the shelf, coverless
/// scans follow — the shelf never opens on blank dark rectangles.
List<BookModel> preferCoverBooks(List<BookModel> books) {
  final withCover = books.where((book) => book.hasCover).toList();
  if (withCover.isEmpty || withCover.length == books.length) return books;
  return <BookModel>[...withCover, ...books.where((book) => !book.hasCover)];
}
