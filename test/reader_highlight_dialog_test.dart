import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raff/core/localization/locale_cubit.dart';
import 'package:raff/core/services/service_locator.dart';
import 'package:raff/features/Home/data/models/book_model/book_model.dart';
import 'package:raff/features/Home/data/models/book_model/volume_info.dart';
import 'package:raff/features/Library/presentation/view_model/favorites_cubit/favorites_cubit.dart';
import 'package:raff/features/Reader/data/page_highlight.dart';
import 'package:raff/features/Reader/presentation/views/reader_view.dart';
import 'package:raff/features/Settings/presentation/view_model/settings_cubit/settings_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'saving a highlight and note closes the dialog with no exception',
    (tester) async {
      tester.view.physicalSize = const Size(900, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final preferences = await SharedPreferences.getInstance();
      if (!getIt.isRegistered<SharedPreferences>()) {
        getIt.registerSingleton<SharedPreferences>(preferences);
      }
      // No volume id / preview link, so no WebView is created in tests.
      const book = BookModel(
        volumeInfo: VolumeInfo(
          title: 'كتاب للتجربة',
          authors: <String>['مؤلف'],
          imageLinks: null,
          previewLink: null,
          pageCount: 120,
        ),
      );

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: <BlocProvider<dynamic>>[
            BlocProvider<LocaleCubit>(create: (_) => LocaleCubit(preferences)),
            BlocProvider<SettingsCubit>(
              create: (_) => SettingsCubit(preferences),
            ),
            BlocProvider<FavoritesCubit>(
              create: (_) => FavoritesCubit(preferences),
            ),
          ],
          child: const MaterialApp(
            locale: Locale('ar'),
            supportedLocales: <Locale>[Locale('ar'), Locale('en')],
            localizationsDelegates: <LocalizationsDelegate<dynamic>>[
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: ReaderView(bookModel: book),
          ),
        ),
      );
      await tester.pump();

      final addButton = find.text('علّم واكتب ملاحظة');
      await tester.scrollUntilVisible(addButton, 300);
      await tester.ensureVisible(addButton);
      await tester.pumpAndSettle();
      await tester.tap(addButton, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), '12');
      await tester.enterText(fields.at(1), 'جملة تستاهل التمييز');
      await tester.enterText(fields.at(2), 'ملاحظة على الصفحة');

      await tester.tap(find.text('احفظ'));
      // Let the dialog exit animation run to completion: the old code
      // disposed the controllers as soon as showDialog returned, so the
      // still-animating dialog rebuilt a TextField with a disposed
      // controller and crashed here.
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(AlertDialog), findsNothing);
      final saved = ReaderHighlightsStore(preferences).forBook(book.favoriteId);
      expect(saved, hasLength(1));
      expect(saved.single.page, 12);
      expect(saved.single.quote, 'جملة تستاهل التمييز');
      expect(saved.single.note, 'ملاحظة على الصفحة');
      // Drain the saved-snackbar timer before the test ends.
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
