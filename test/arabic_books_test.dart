import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raff/core/services/api_service.dart';
import 'package:raff/core/utils/arabic_books.dart';
import 'package:raff/core/utils/book_categories.dart';
import 'package:raff/features/Home/data/models/book_model/book_model.dart';
import 'package:raff/features/Home/data/models/book_model/volume_info.dart';
import 'package:raff/features/Home/data/models/repos/home_repo_impl.dart';
import 'package:raff/features/Search/data/models/search_filters.dart';
import 'package:raff/features/Sources/data/book_sources.dart';

class _OfflineGutendex extends GutendexService {
  _OfflineGutendex() : super(Dio());
  @override
  Future<List<BookModel>> search(String query, {int limit = 10}) async =>
      const <BookModel>[];
}

class _FakeApi implements ApiService {
  final List<String> endpoints = <String>[];
  @override
  Future<Map<String, dynamic>> get({required String endPoint}) async {
    endpoints.add(endPoint);
    return <String, dynamic>{
      'totalItems': 2,
      'items': <dynamic>[
        <String, dynamic>{
          'id': 'ar1',
          'volumeInfo': <String, dynamic>{
            'title': 'الأيام',
            'authors': <String>['طه حسين'],
            'language': 'ar',
          },
        },
        <String, dynamic>{
          'id': 'en1',
          'volumeInfo': <String, dynamic>{
            'title': 'Flatland',
            'authors': <String>['Edwin Abbott'],
            'language': 'en',
          },
        },
      ],
    };
  }
}

BookModel _book(String title, {String? language, List<String>? authors}) =>
    BookModel(
      id: title,
      volumeInfo: VolumeInfo(
        title: title,
        language: language,
        authors: authors,
        imageLinks: null,
      ),
    );

void main() {
  test('curated Arabic categories exist with ar restriction and icons', () {
    expect(arabicBookCategories.length, 8);
    expect(
      arabicBookCategories.map((c) => c.arabicLabel),
      containsAll(<String>['أدب عربي', 'شعر عربي', 'كتب أطفال عربية']),
    );
    for (final c in arabicBookCategories) {
      expect(c.language, 'ar');
      expect(c.arabicSection, isTrue);
      expect(containsArabicScript(c.query), isTrue);
    }
    expect(bookCategories.first, arabicBookCategories.first);
  });

  test(
    'Arabic category endpoint uses Arabic query + langRestrict=ar',
    () async {
      final api = _FakeApi();
      final repo = HomeRepoImpl(api, gutendex: _OfflineGutendex());
      final result = await repo.getFeaturedBooks(
        category: 'أدب عربي',
        language: 'ar',
      );
      expect(api.endpoints.single, contains('langRestrict=ar'));
      expect(
        Uri.decodeQueryComponent(api.endpoints.single),
        contains('q=أدب عربي'),
      );
      result.fold(
        (f) => fail(f.message),
        (page) => expect(page.books.map((b) => b.id), <String>['ar1']),
      );
    },
  );

  test('search endpoint carries langRestrict from filters', () async {
    final api = _FakeApi();
    final repo = HomeRepoImpl(api, gutendex: _OfflineGutendex());
    await repo.searchBooks(
      'نجيب محفوظ',
      filters: const SearchFilters(language: 'ar'),
    );
    expect(api.endpoints.single, contains('langRestrict=ar'));
  });

  test('isArabicBook by metadata or Arabic script, prefer keeps Arabic', () {
    expect(isArabicBook(_book('Title', language: 'ar')), isTrue);
    expect(isArabicBook(_book('الأيام')), isTrue);
    expect(
      isArabicBook(_book('Title', authors: <String>['نجيب محفوظ'])),
      isTrue,
    );
    expect(isArabicBook(_book('Flatland', language: 'en')), isFalse);
    final mixed = <BookModel>[_book('Flatland'), _book('الأيام')];
    expect(preferArabicBooks(mixed).single.volumeInfo.title, 'الأيام');
    final none = <BookModel>[_book('Flatland')];
    expect(preferArabicBooks(none), none);
  });
}
