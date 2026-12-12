import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raff/core/localization/locale_cubit.dart';
import 'package:raff/core/services/service_locator.dart';
import 'package:raff/core/theme/app_theme.dart';
import 'package:raff/core/widgets/book_shelf_row.dart';
import 'package:raff/core/widgets/shelf_widgets.dart';
import 'package:raff/features/Home/data/models/book_model/book_model.dart';
import 'package:raff/features/Home/data/models/book_model/volume_info.dart';
import 'package:raff/features/Home/presentation/view_model/featured_books_cubit/featured_books_cubit.dart';
import 'package:raff/features/Home/presentation/view_model/newest_book_cubit/newest_book_cubit.dart';
import 'package:raff/features/Home/presentation/views/home_view.dart';
import 'package:raff/features/Home/presentation/views/widgets/books_list_view_item.dart';
import 'package:raff/features/Library/presentation/view_model/favorites_cubit/favorites_cubit.dart';
import 'package:raff/features/Search/presentation/view_model/search_cubit/search_cubit.dart';
import 'package:raff/features/Settings/presentation/view_model/settings_cubit/settings_cubit.dart';
import 'package:raff/features/Settings/presentation/views/settings_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_home_repo.dart';

const _widths = <double>[320, 360, 390, 402];
const _longArabicTitle =
    'كتاب تاريخ آداب اللغة العربية في العصور الوسطى والحديثة';
const _longAuthor = 'مؤلف عربي باسم طويل جدًا يمتد على السطر كله';

BookModel _book(String id) => BookModel(
  id: id,
  volumeInfo: const VolumeInfo(
    title: _longArabicTitle,
    authors: <String>[_longAuthor],
    imageLinks: null,
  ),
);

void _setSize(WidgetTester tester, double width) {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Widget _app(Widget home, {double textScale = 1}) {
  return MaterialApp(
    theme: AppTheme.dark,
    locale: const Locale('ar'),
    supportedLocales: const <Locale>[Locale('ar'), Locale('en')],
    localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    home: home,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final width in _widths) {
    for (final scale in <double>[1, 1.3, 2]) {
      testWidgets('shelf row no overflow at $width textScale $scale', (
        tester,
      ) async {
        _setSize(tester, width);
        await tester.pumpWidget(
          _app(
            Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: <Widget>[
                    BookShelfRow(
                      books: <BookModel>[_book('1'), _book('2'), _book('3')],
                    ),
                    const ShelfShimmer(),
                  ],
                ),
              ),
            ),
            textScale: scale,
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
      });

      testWidgets('book list item no overflow at $width textScale $scale', (
        tester,
      ) async {
        _setSize(tester, width);
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();
        await tester.pumpWidget(
          _app(
            Scaffold(
              body: BlocProvider<FavoritesCubit>(
                create: (_) => FavoritesCubit(prefs),
                child: BooksListViewItem(bookModel: _book('1')),
              ),
            ),
            textScale: scale,
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
      });
    }
  }

  for (final width in _widths) {
    testWidgets('home shell no overflow at $width large text', (tester) async {
      _setSize(tester, width);
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final repo = FakeHomeRepo(
        books: <BookModel>[_book('1'), _book('2'), _book('3')],
      );
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: <BlocProvider<dynamic>>[
            BlocProvider<LocaleCubit>(create: (_) => LocaleCubit(prefs)),
            BlocProvider<FeaturedBooksCubit>(
              create: (_) => FeaturedBooksCubit(repo)..getFeaturedBooks(),
            ),
            BlocProvider<NewestBookCubit>(
              create: (_) => NewestBookCubit(repo)..getNewestBooks(),
            ),
            BlocProvider<SearchCubit>(create: (_) => SearchCubit(repo, prefs)),
            BlocProvider<FavoritesCubit>(create: (_) => FavoritesCubit(prefs)),
          ],
          child: _app(const HomeView(), textScale: 1.3),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      // Scroll the whole home list to surface below-fold overflows.
      await tester.drag(find.byType(ListView).first, const Offset(0, -600));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('settings no overflow at $width large text', (tester) async {
      _setSize(tester, width);
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      if (!getIt.isRegistered<SharedPreferences>()) {
        setupLocator(prefs);
      }
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: <BlocProvider<dynamic>>[
            BlocProvider<LocaleCubit>(create: (_) => LocaleCubit(prefs)),
            BlocProvider<SettingsCubit>(create: (_) => SettingsCubit(prefs)),
            BlocProvider<FavoritesCubit>(create: (_) => FavoritesCubit(prefs)),
          ],
          child: _app(const SettingsView(), textScale: 1.3),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -800));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }
}
