import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raff/core/services/service_locator.dart';
import 'package:raff/core/utils/cover_url.dart';
import 'package:raff/core/widgets/book_cover.dart';
import 'package:raff/features/Home/data/models/book_model/book_model.dart';
import 'package:raff/features/Home/data/models/book_model/image_links.dart';
import 'package:raff/features/Home/data/models/book_model/volume_info.dart';
import 'package:raff/features/Home/data/models/repos/home_repo_impl.dart';
import 'package:raff/features/Library/presentation/view_model/favorites_cubit/favorites_cubit.dart';
import 'package:raff/features/Reader/presentation/views/reader_view.dart';
import 'package:raff/features/Settings/presentation/view_model/settings_cubit/settings_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

BookModel book(String id, {String? cover}) => BookModel(
  id: id,
  volumeInfo: VolumeInfo(
    title: 'كتاب $id',
    authors: const <dynamic>['مؤلف'],
    pageCount: 200,
    imageLinks: cover == null
        ? null
        : ImageLinks(smallThumbnail: cover, thumbnail: cover),
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('cover url upgrade', () {
    test('google books thumbnail becomes hi-res without page curl', () {
      final url = upgradeCoverUrl(
        'http://books.google.com/books/content?id=abc&printsec=frontcover'
        '&img=1&zoom=1&edge=curl&source=gbs_api',
      );
      expect(url, startsWith('https://books.google.com/'));
      expect(url, contains('zoom=3'));
      expect(url, isNot(contains('edge')));
    });

    test('non-google and empty urls pass through safely', () {
      expect(
        upgradeCoverUrl('http://example.com/a.jpg'),
        'https://example.com/a.jpg',
      );
      expect(upgradeCoverUrl(null), isNull);
      expect(upgradeCoverUrl('  '), isNull);
    });

    test('largest image link wins', () {
      const links = ImageLinks(
        smallThumbnail: 's',
        thumbnail: 't',
        medium: 'm',
        extraLarge: 'xl',
      );
      expect(links.best, 'xl');
    });

    test('editions with covers lead the shelf, order otherwise stable', () {
      final books = <BookModel>[
        book('a'),
        book('b', cover: 'https://books.google.com/x?zoom=1'),
        book('c'),
        book('d', cover: 'https://books.google.com/y?zoom=1'),
      ];
      expect(preferCoverBooks(books).map((b) => b.id), <String?>[
        'b',
        'd',
        'a',
        'c',
      ]);
    });
  });

  testWidgets('missing cover is a designed jacket with title and author', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BookCover(
            imageUrl: null,
            title: 'تاريخ آداب اللغة العربية',
            author: 'جرجي زيدان',
            width: 112,
            height: 164,
          ),
        ),
      ),
    );
    expect(find.text('تاريخ آداب اللغة العربية'), findsOneWidget);
    expect(find.text('جرجي زيدان'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reader: page first, save highlight without crash', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    if (!getIt.isRegistered<SharedPreferences>()) {
      getIt.registerSingleton<SharedPreferences>(prefs);
    }
    final settings = SettingsCubit(prefs);
    final favorites = FavoritesCubit(prefs);
    addTearDown(settings.close);
    addTearDown(favorites.close);
    await tester.pumpWidget(
      MaterialApp(
        home: MultiBlocProvider(
          providers: <BlocProvider<dynamic>>[
            BlocProvider<SettingsCubit>.value(value: settings),
            BlocProvider<FavoritesCubit>.value(value: favorites),
          ],
          child: ReaderView(
            bookModel: const BookModel(
              volumeInfo: VolumeInfo(
                title: 'كتاب القارئ',
                authors: <dynamic>['مؤلف'],
                pageCount: 200,
                imageLinks: null,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    // Toolbar is present and the highlight flow opens.
    expect(find.byIcon(Icons.highlight_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.highlight_rounded));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(3));
    await tester.enterText(fields.at(1), 'اقتباس جميل');
    await tester.enterText(fields.at(2), 'ملاحظتي');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(AlertDialog), findsNothing);
  });
}
