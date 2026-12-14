import 'dart:typed_data';

import 'package:raff/core/errors/failures.dart';
import 'package:raff/core/services/api_service.dart';
import 'package:raff/features/Home/data/models/book_model/book_model.dart';
import 'package:raff/features/Home/data/models/repos/home_repo_impl.dart';
import 'package:raff/features/Sources/data/book_sources.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _OfflineGutendex extends GutendexService {
  _OfflineGutendex() : super(Dio());
  @override
  Future<List<BookModel>> search(String query, {int limit = 10}) async =>
      const <BookModel>[];
}

class _FakeApiService implements ApiService {
  _FakeApiService({this.handler});

  final Future<Map<String, dynamic>> Function(String endPoint)? handler;
  final List<String> requestedEndpoints = <String>[];

  @override
  Future<Map<String, dynamic>> get({required String endPoint}) async {
    requestedEndpoints.add(endPoint);
    if (handler != null) {
      return handler!(endPoint);
    }
    return <String, dynamic>{};
  }
}

Map<String, dynamic> _validBookJson(String id, String title) =>
    <String, dynamic>{
      'id': id,
      'volumeInfo': <String, dynamic>{
        'title': title,
        'authors': <String>['Author $id'],
      },
    };

void main() {
  group('HomeRepoImpl', () {
    test(
      'returns parsed books with correct Google Books query params',
      () async {
        final apiService = _FakeApiService(
          handler: (_) async => <String, dynamic>{
            'items': <dynamic>[
              _validBookJson('1', 'Book One'),
              _validBookJson('2', 'Book Two'),
            ],
          },
        );
        final repo = HomeRepoImpl(apiService, gutendex: _OfflineGutendex());

        final newest = await repo.getNewestBooks();
        final featured = await repo.getFeaturedBooks();
        final similar = await repo.getSimilarBooks(category: 'Computers');

        expect(newest.isRight(), isTrue);
        newest.fold((failure) => fail('Expected Right, got $failure'), (page) {
          expect(page.books.length, 2);
          expect(page.books[0].id, '1');
          expect(page.books[1].volumeInfo.title, 'Book Two');
        });

        expect(featured.isRight(), isTrue);
        expect(similar.isRight(), isTrue);
        expect(apiService.requestedEndpoints, <String>[
          'volumes?q=subject:computers&filter=free-ebooks&maxResults=20'
              '&orderBy=newest',
          'volumes?q=subject:computers&filter=free-ebooks&maxResults=20'
              '&orderBy=relevance',
          'volumes?q=subject:Computers&filter=free-ebooks&maxResults=20'
              '&orderBy=relevance',
        ]);
      },
    );

    test('category endpoints query the tapped subject', () async {
      final apiService = _FakeApiService();
      final repo = HomeRepoImpl(apiService, gutendex: _OfflineGutendex());

      await repo.getFeaturedBooks(category: 'fiction');
      await repo.getNewestBooks(category: 'history');

      expect(apiService.requestedEndpoints, <String>[
        'volumes?q=subject:fiction&filter=free-ebooks&maxResults=20'
            '&orderBy=relevance',
        'volumes?q=subject:history&filter=free-ebooks&maxResults=20'
            '&orderBy=newest',
      ]);
    });

    test('similar books exclude the book itself', () async {
      final apiService = _FakeApiService(
        handler: (_) async => <String, dynamic>{
          'items': <dynamic>[
            _validBookJson('1', 'Book One'),
            _validBookJson('2', 'Book Two'),
          ],
        },
      );
      final repo = HomeRepoImpl(apiService, gutendex: _OfflineGutendex());

      final result = await repo.getSimilarBooks(
        category: 'Biography & Autobiography',
        excludeId: '1',
      );

      result.fold((failure) => fail('Expected Right, got $failure'), (page) {
        expect(page.books.length, 1);
        expect(page.books.single.id, '2');
      });
      expect(
        apiService.requestedEndpoints.single,
        'volumes?q=subject:Biography+%26+Autobiography&filter=free-ebooks'
        '&maxResults=20&orderBy=relevance',
      );
    });

    test('search encodes the free-text query', () async {
      final apiService = _FakeApiService();
      final repo = HomeRepoImpl(apiService, gutendex: _OfflineGutendex());

      await repo.searchBooks('clean code & more');

      expect(
        apiService.requestedEndpoints.single,
        'volumes?q=clean+code+%26+more&filter=free-ebooks&maxResults=20'
        '&orderBy=relevance',
      );
    });

    test(
      'search without injected Gutendex stays offline (Google only)',
      () async {
        final apiService = _FakeApiService(
          handler: (_) async => <String, dynamic>{
            'items': <dynamic>[_validBookJson('1', 'Frankenstein')],
          },
        );
        final result = await HomeRepoImpl(apiService)
            .searchBooks('Frankenstein');
        result.fold(
          (failure) => fail('Expected Right, got $failure'),
          (page) => expect(page.books.map((b) => b.id), <String>['1']),
        );
      },
    );

    test('stubbed Gutendex merges bundled classic deterministically', () async {
      final apiService = _FakeApiService(
        handler: (_) async => <String, dynamic>{
          'items': <dynamic>[_validBookJson('1', 'Some Book')],
        },
      );
      final dio = Dio()..httpClientAdapter = _ThrowingAdapter();
      final repo = HomeRepoImpl(
        apiService,
        gutendex: GutendexService(dio, retryDelay: Duration.zero),
      );
      final result = await repo.searchBooks('Frankenstein');
      result.fold(
        (failure) => fail('Expected Right, got $failure'),
        (page) => expect(
          page.books.map((b) => b.id),
          containsAll(<String>['1', 'gutenberg-84']),
        ),
      );
    });

    test('returns empty list when data["items"] is null', () async {
      final apiService = _FakeApiService(
        handler: (_) async => <String, dynamic>{'items': null},
      );
      final repo = HomeRepoImpl(apiService, gutendex: _OfflineGutendex());

      final result = await repo.getFeaturedBooks();

      result.fold(
        (failure) => fail('Expected Right, got $failure'),
        (page) => expect(page.books, isEmpty),
      );
    });

    test('skips malformed items while keeping valid books', () async {
      final apiService = _FakeApiService(
        handler: (_) async => <String, dynamic>{
          'items': <dynamic>[
            _validBookJson('1', 'Good Book First'),
            <String, dynamic>{'id': 'bad-missing-volumeInfo'},
            'not-a-map',
            _validBookJson('2', 'Good Book Second'),
          ],
        },
      );
      final repo = HomeRepoImpl(apiService, gutendex: _OfflineGutendex());

      final result = await repo.getNewestBooks();

      result.fold((failure) => fail('Expected Right, got $failure'), (page) {
        expect(page.books.length, 2);
        expect(page.books[0].id, '1');
        expect(page.books[1].id, '2');
      });
    });

    test(
      'handles DioException with null response or null message safely',
      () async {
        final nullResponseApi = _FakeApiService(
          handler: (_) async => throw DioException(
            requestOptions: RequestOptions(path: '/volumes'),
            type: DioExceptionType.badResponse,
          ),
        );
        final nullMessageApi = _FakeApiService(
          handler: (_) async => throw DioException(
            requestOptions: RequestOptions(path: '/volumes'),
            type: DioExceptionType.unknown,
          ),
        );

        final res1 = await HomeRepoImpl(nullResponseApi).getFeaturedBooks();
        final res2 = await HomeRepoImpl(nullMessageApi).getFeaturedBooks();

        res1.fold(
          (failure) => expect(failure, isA<ServerFailure>()),
          (_) => fail('Expected Left failure'),
        );
        res2.fold(
          (failure) =>
              expect(failure.message, 'Books are unavailable right now.'),
          (_) => fail('Expected Left failure'),
        );
      },
    );
  });
}

class _ThrowingAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => throw DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
  );
  @override
  void close({bool force = false}) {}
}
