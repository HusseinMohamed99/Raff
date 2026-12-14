import 'package:raff/features/Home/data/models/book_model/book_model.dart';
import 'package:raff/features/Home/data/models/book_model/volume_info.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BookModel & VolumeInfo JSON parsing', () {
    test('parses complete JSON and serializes back via toJson', () {
      final json = <String, dynamic>{
        'kind': 'books#volume',
        'id': 'vol-123',
        'etag': 'etag-1',
        'selfLink': 'https://www.googleapis.com/books/v1/volumes/vol-123',
        'volumeInfo': <String, dynamic>{
          'title': 'Clean Code',
          'subtitle': 'A Handbook of Agile Software Craftsmanship',
          'authors': <String>['Robert C. Martin'],
          'publisher': 'Prentice Hall',
          'publishedDate': '2008',
          'description': 'Software craftsmanship guide.',
          'industryIdentifiers': <Map<String, dynamic>>[
            <String, dynamic>{'type': 'ISBN_13', 'identifier': '9780132350884'},
          ],
          'readingModes': <String, dynamic>{'text': true, 'image': false},
          'pageCount': 464,
          'printType': 'BOOK',
          'categories': <String>['Computers'],
          'maturityRating': 'NOT_MATURE',
          'allowAnonLogging': false,
          'contentVersion': '1.0.0',
          'panelizationSummary': <String, dynamic>{
            'containsEpubBubbles': false,
            'containsImageBubbles': false,
          },
          'imageLinks': <String, dynamic>{
            'smallThumbnail': 'https://example.com/small.jpg',
            'thumbnail': 'https://example.com/thumb.jpg',
          },
          'language': 'en',
          'previewLink': 'https://books.google.com/books?id=vol-123',
          'infoLink': 'https://books.google.com/books?id=vol-123&dq=clean',
          'canonicalVolumeLink': 'https://books.google.com/books/about/vol-123',
        },
        'saleInfo': <String, dynamic>{
          'country': 'US',
          'saleability': 'FREE',
          'isEbook': true,
        },
        'accessInfo': <String, dynamic>{
          'country': 'US',
          'viewability': 'ALL_PAGES',
          'embeddable': true,
          'publicDomain': false,
          'textToSpeechPermission': 'ALLOWED',
          'epub': <String, dynamic>{'isAvailable': true},
          'pdf': <String, dynamic>{'isAvailable': false},
          'webReaderLink': 'https://play.google.com/books/reader?id=vol-123',
          'accessViewStatus': 'FULL_PUBLIC_DOMAIN',
          'quoteSharingAllowed': true,
        },
      };

      final book = BookModel.fromJson(json);

      expect(book.id, 'vol-123');
      expect(book.volumeInfo.title, 'Clean Code');
      expect(book.volumeInfo.authors, <String>['Robert C. Martin']);
      expect(
        book.volumeInfo.imageLinks?.thumbnail,
        'https://example.com/thumb.jpg',
      );
      expect(
        book.volumeInfo.previewLink,
        'https://books.google.com/books?id=vol-123',
      );
      expect(book.saleInfo?.isEbook, isTrue);
      expect(book.accessInfo?.epub?.isAvailable, isTrue);

      final roundTrip = BookModel.fromJson(book.toJson());
      expect(roundTrip, book);
    });

    test(
      'handles missing imageLinks, authors, and previewLink without throwing',
      () {
        final json = <String, dynamic>{
          'id': 'vol-minimal',
          'volumeInfo': <String, dynamic>{'title': 'Minimal Book'},
        };

        final book = BookModel.fromJson(json);

        expect(book.id, 'vol-minimal');
        expect(book.volumeInfo.title, 'Minimal Book');
        expect(book.volumeInfo.imageLinks, isNull);
        expect(book.volumeInfo.authors, isNull);
        expect(book.volumeInfo.previewLink, isNull);

        final serialized = book.volumeInfo.toJson();
        expect(serialized['title'], 'Minimal Book');
        expect(serialized['imageLinks'], isNull);
        expect(serialized['authors'], isNull);
        expect(serialized['previewLink'], isNull);
      },
    );

    test('handles empty authors list and partial imageLinks', () {
      final volumeInfo = VolumeInfo.fromJson(<String, dynamic>{
        'title': 'Partial Volume',
        'authors': <dynamic>[],
        'imageLinks': <String, dynamic>{
          'thumbnail': 'https://example.com/only-thumb.jpg',
        },
      });

      expect(volumeInfo.authors, isEmpty);
      expect(volumeInfo.imageLinks?.smallThumbnail, isNull);
      expect(
        volumeInfo.imageLinks?.thumbnail,
        'https://example.com/only-thumb.jpg',
      );
    });

    test('thumbnailUrl upgrades cleartext http cover URLs to https', () {
      final book = BookModel.fromJson(<String, dynamic>{
        'id': 'vol-http',
        'volumeInfo': <String, dynamic>{
          'title': 'HTTP Cover',
          'imageLinks': <String, dynamic>{
            'thumbnail': 'http://books.google.com/books/content?id=123',
          },
        },
      });
      expect(
        book.thumbnailUrl,
        'https://books.google.com/books/content?id=123&zoom=3',
      );
    });
  });
}
