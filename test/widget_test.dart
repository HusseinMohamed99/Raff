import 'package:raff/core/localization/locale_cubit.dart';
import 'package:raff/core/services/api_service.dart';
import 'package:raff/core/widgets/book_cover.dart';
import 'package:raff/features/Home/data/models/book_model/book_model.dart';
import 'package:raff/features/Home/data/models/book_model/volume_info.dart';
import 'package:raff/features/Home/data/models/repos/home_repo_impl.dart';
import 'package:raff/features/Home/presentation/view_model/featured_books_cubit/featured_books_cubit.dart';
import 'package:raff/features/Home/presentation/view_model/newest_book_cubit/newest_book_cubit.dart';
import 'package:raff/features/Home/presentation/view_model/similar_books_cubit/similar_books_cubit.dart';
import 'package:raff/features/Home/presentation/view_model/similar_books_cubit/similar_books_state.dart';
import 'package:raff/features/Home/presentation/views/home_view.dart';
import 'package:raff/features/Home/presentation/views/widgets/books_list_view_item.dart';
import 'package:raff/features/Home/presentation/views/widgets/featured_book_list_view.dart';
import 'package:raff/features/Home/presentation/views/widgets/similar_book_list_view.dart';
import 'package:raff/features/Library/presentation/view_model/favorites_cubit/favorites_cubit.dart';
import 'package:raff/features/Search/presentation/view_model/search_cubit/search_cubit.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_home_repo.dart';

void main() {
  const emptyAuthorNoPreviewBook = BookModel(
    id: 'test-1',
    volumeInfo: VolumeInfo(
      title: 'Test Book',
      authors: <String>[],
      imageLinks: null,
      previewLink: null,
    ),
  );

  testWidgets('shell renders Arabic tabs and toggles to English', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final preferences = await SharedPreferences.getInstance();
    final repo = FakeHomeRepo();

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: <BlocProvider<dynamic>>[
          BlocProvider<LocaleCubit>(
            create: (context) => LocaleCubit(preferences),
          ),
          BlocProvider<FeaturedBooksCubit>(
            create: (context) => FeaturedBooksCubit(repo)..getFeaturedBooks(),
          ),
          BlocProvider<NewestBookCubit>(
            create: (context) => NewestBookCubit(repo)..getNewestBooks(),
          ),
          BlocProvider<SearchCubit>(
            create: (context) => SearchCubit(repo, preferences),
          ),
          BlocProvider<FavoritesCubit>(
            create: (context) => FavoritesCubit(preferences),
          ),
        ],
        child: BlocBuilder<LocaleCubit, Locale>(
          builder: (context, locale) {
            return MaterialApp(
              locale: locale,
              supportedLocales: const <Locale>[Locale('ar'), Locale('en')],
              localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              home: const HomeView(),
            );
          },
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Arabic-first shell: الرئيسية / بحث / رفّي.
    expect(find.text('الرئيسية'), findsOneWidget);
    expect(find.text('بحث'), findsOneWidget);
    expect(find.text('رفّي'), findsOneWidget);
    expect(find.text('على الرفّ المميز'), findsOneWidget);

    await tester.tap(find.text('EN'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Search'), findsOneWidget);
    expect(find.text('My Shelf'), findsOneWidget);
    expect(preferences.getString('raff_locale'), 'en');
  });

  testWidgets('BooksListViewItem renders safely when authors is empty', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final preferences = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BlocProvider<FavoritesCubit>(
            create: (context) => FavoritesCubit(preferences),
            child: const BooksListViewItem(bookModel: emptyAuthorNoPreviewBook),
          ),
        ),
      ),
    );

    expect(find.text('Test Book'), findsWidgets); // list title + jacket
    expect(find.text('Unknown author'), findsOneWidget);
    expect(find.byType(BookCover), findsOneWidget);
  });

  testWidgets('FeaturedBooksListView shows clear error instead of loading '
      'when API key is empty', (WidgetTester tester) async {
    final cubit = FeaturedBooksCubit(
      HomeRepoImpl(ApiService(Dio(), apiKey: '')),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BlocProvider<FeaturedBooksCubit>.value(
            value: cubit..getFeaturedBooks(),
            child: const FeaturedBooksListView(),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Friendly user message only — never developer instructions.
    expect(find.textContaining('GOOGLE_BOOKS_API_KEY'), findsNothing);
    expect(find.textContaining('--dart-define'), findsNothing);
    expect(find.textContaining('Books are unavailable'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);

    await cubit.close();
  });

  testWidgets(
    'SimilarBooksListView renders fallback covers with null imageLinks',
    (WidgetTester tester) async {
      final cubit = _StubSimilarBooksCubit(const <BookModel>[
        emptyAuthorNoPreviewBook,
        emptyAuthorNoPreviewBook,
      ]);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BlocProvider<SimilarBooksCubit>.value(
              value: cubit,
              child: SimilarBooksListView(onRetry: () {}),
            ),
          ),
        ),
      );

      expect(find.byType(BookCover), findsNWidgets(2));
      await cubit.close();
    },
  );
}

class _StubSimilarBooksCubit extends Cubit<SimilarBooksState>
    implements SimilarBooksCubit {
  _StubSimilarBooksCubit(List<BookModel> books)
    : super(SimilarBooksLoaded(books));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
