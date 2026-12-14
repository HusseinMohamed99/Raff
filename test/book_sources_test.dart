import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raff/features/Downloads/data/download_eligibility.dart';
import 'package:raff/features/Home/data/models/book_model/book_model.dart';
import 'package:raff/features/Home/data/models/book_model/industry_identifier.dart';
import 'package:raff/features/Home/data/models/book_model/volume_info.dart';
import 'package:raff/features/Reader/presentation/views/text_reader_view.dart';
import 'package:raff/features/Sources/data/book_sources.dart';

BookModel googleBook({String title = 'Flatland', String? isbn}) => BookModel(
  id: 'g1',
  volumeInfo: VolumeInfo(
    title: title,
    authors: const ['Edwin Abbott'],
    industryIdentifiers: isbn == null
        ? null
        : [IndustryIdentifier(type: 'ISBN_13', identifier: isbn)],
    imageLinks: null,
  ),
);

void main() {
  group('Open Library enrichment', () {
    test('coverless book with ISBN gains Open Library cover', () {
      final enriched = OpenLibrary.enrichCover(
        googleBook(isbn: '978-0-486-27263-4'),
      );
      expect(enriched.thumbnailUrl, contains('covers.openlibrary.org'));
      expect(enriched.thumbnailUrl, contains('9780486272634'));
    });
    test('book without ISBN is unchanged', () {
      expect(OpenLibrary.enrichCover(googleBook()).hasCover, isFalse);
    });
  });

  group('Gutendex parsing', () {
    test('parses classic with full text and cover', () {
      final book = GutendexService.parseBook({
        'id': 84,
        'title': 'Frankenstein',
        'authors': [
          {'name': 'Shelley, Mary'},
        ],
        'languages': ['en'],
        'subjects': ['Horror'],
        'formats': {
          'text/plain; charset=utf-8':
              'https://www.gutenberg.org/files/84/84-0.txt',
          'image/jpeg': 'https://www.gutenberg.org/cache/epub/84/pg84.jpg',
        },
      });
      expect(book, isNotNull);
      expect(book!.source, BookSource.gutenberg);
      expect(book.fullTextUrl, contains('84-0.txt'));
      expect(book.hasCover, isTrue);
      final offer = DownloadEligibility.offerFor(book);
      expect(offer?.format, 'txt');
    });
    test('rejects books without readable full text', () {
      expect(
        GutendexService.parseBook({
          'id': 1,
          'title': 'X',
          'formats': {'image/jpeg': 'https://example.com/x.jpg'},
        }),
        isNull,
      );
    });
  });

  group('dedupe', () {
    test('same title/author across sources dedupes, first wins', () {
      final gutenberg = GutendexService.parseBook({
        'id': 201,
        'title': 'Flatland',
        'authors': [
          {'name': 'Edwin Abbott'},
        ],
        'formats': {
          'text/plain; charset=utf-8':
              'https://www.gutenberg.org/files/201/201-0.txt',
        },
      })!;
      final merged = dedupeBooks([googleBook(), gutenberg]);
      expect(merged.length, 1);
      expect(merged.first.source, BookSource.googleBooks);
    });
  });

  group('bundled classics fallback', () {
    test('direct Gutenberg URLs for a known classic', () {
      expect(
        BundledClassics.textUrl(84),
        'https://www.gutenberg.org/files/84/84-0.txt',
      );
      expect(
        BundledClassics.coverUrl(84),
        'https://www.gutenberg.org/cache/epub/84/pg84.cover.medium.jpg',
      );
    });
    test('matches by title and by author', () {
      final byTitle = BundledClassics.match('Frankenstein');
      expect(byTitle.single.id, 'gutenberg-84');
      expect(byTitle.single.fullTextUrl, contains('84-0.txt'));
      expect(BundledClassics.match('Jane Austen').single.id, 'gutenberg-1342');
      expect(BundledClassics.match('no such book xyz'), isEmpty);
    });
    test(
      'Gutendex outage falls back to bundled classics after retry',
      () async {
        var calls = 0;
        final dio = Dio()
          ..httpClientAdapter = _FakeAdapter((_) {
            calls++;
            throw DioException(
              requestOptions: RequestOptions(path: '/books/'),
              type: DioExceptionType.badResponse,
            );
          });
        final service = GutendexService(dio, retryDelay: Duration.zero);
        final books = await service.search('Pride and Prejudice');
        expect(calls, 2); // one retry with backoff, then fallback
        expect(books.single.id, 'gutenberg-1342');
        expect(books.single.source, BookSource.gutenberg);
      },
    );
    test('Gutendex success merges bundled match without duplicates', () async {
      final dio = Dio()
        ..httpClientAdapter = _FakeAdapter(
          (_) => ResponseBody.fromString(
            jsonEncode({
              'results': [
                {
                  'id': 84,
                  'title': 'Frankenstein; or, The modern Prometheus',
                  'authors': [
                    {'name': 'Shelley, Mary Wollstonecraft'},
                  ],
                  'languages': ['en'],
                  'formats': {
                    'text/plain; charset=utf-8':
                        'https://www.gutenberg.org/ebooks/84.txt.utf-8',
                  },
                },
              ],
            }),
            200,
            headers: {
              Headers.contentTypeHeader: ['application/json'],
            },
          ),
        );
      final service = GutendexService(dio, retryDelay: Duration.zero);
      final books = await service.search('Frankenstein');
      expect(books.where((b) => b.id == 'gutenberg-84').length, 1);
    });
  });

  group('text reader helpers', () {
    test('strips Gutenberg boilerplate', () {
      const raw =
          'header\n*** START OF THE PROJECT GUTENBERG EBOOK X ***\n'
          'Chapter 1\nbody\n*** END OF THE PROJECT GUTENBERG EBOOK X ***\nlicense';
      final stripped = stripGutenbergBoilerplate(raw);
      expect(stripped, startsWith('Chapter 1'));
      expect(stripped, isNot(contains('license')));
    });
    test('paginates on paragraph boundaries', () {
      final text = List.filled(10, 'word ' * 100).join('\n\n');
      final pages = paginateText(text, 600);
      expect(pages.length, greaterThan(1));
      expect(pages.every((p) => p.isNotEmpty), isTrue);
    });
  });
}

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this._handler);
  final ResponseBody Function(RequestOptions) _handler;
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => _handler(options);
  @override
  void close({bool force = false}) {}
}
