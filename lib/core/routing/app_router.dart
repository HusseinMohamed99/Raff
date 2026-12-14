import 'package:raff/core/services/service_locator.dart';
import 'package:raff/features/Home/data/models/book_model/book_model.dart';
import 'package:raff/features/Home/data/models/repos/home_repo_impl.dart';
import 'package:raff/features/Home/presentation/view_model/similar_books_cubit/similar_books_cubit.dart';
import 'package:raff/features/Home/presentation/views/book_details_view.dart';
import 'package:raff/features/Home/presentation/views/home_view.dart';
import 'package:raff/features/Discovery/presentation/views/author_books_view.dart';
import 'package:raff/features/Downloads/presentation/views/downloads_view.dart';
import 'package:raff/features/Insights/presentation/views/insights_view.dart';
import 'package:raff/features/Isbn/presentation/views/isbn_scan_view.dart';
import 'package:raff/features/Onboarding/presentation/views/onboarding_view.dart';
import 'package:raff/features/Reader/presentation/views/reader_view.dart';
import 'package:raff/features/Reader/presentation/views/text_reader_view.dart';
import 'package:raff/features/Search/presentation/views/search_view.dart';
import 'package:raff/features/Settings/presentation/views/settings_view.dart';
import 'package:raff/features/Splash/presentation/views/splash_view.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

abstract class AppRouter {
  static const homeView = '/homeView';
  static const bookDetailsView = '/bookDetailsView';
  static const searchView = '/searchView';
  static const settingsView = '/settingsView';
  static const readerView = '/readerView';
  static const authorBooksView = '/authorBooksView';
  static const onboardingView = '/onboardingView';
  static const downloadsView = '/downloadsView';
  static const isbnScanView = '/isbnScanView';
  static const insightsView = '/insightsView';

  static final router = GoRouter(
    routes: <RouteBase>[
      GoRoute(path: '/', builder: (context, state) => const SplashView()),
      GoRoute(
        path: onboardingView,
        builder: (context, state) => const OnboardingView(),
      ),
      GoRoute(path: homeView, builder: (context, state) => const HomeView()),
      GoRoute(
        path: bookDetailsView,
        builder: (context, state) => BlocProvider<SimilarBooksCubit>(
          create: (context) => SimilarBooksCubit(getIt.get<HomeRepoImpl>()),
          child: BookDetailsView(bookModel: state.extra as BookModel),
        ),
      ),
      GoRoute(
        path: searchView,
        builder: (context, state) => const SearchView(),
      ),
      GoRoute(
        path: settingsView,
        builder: (context, state) => const SettingsView(),
      ),
      GoRoute(
        path: readerView,
        builder: (context, state) {
          final book = state.extra as BookModel;
          // Gutenberg classics open in the native full-text reader.
          return book.fullTextUrl != null
              ? TextReaderView(bookModel: book)
              : ReaderView(bookModel: book);
        },
      ),
      GoRoute(
        path: downloadsView,
        builder: (context, state) => const DownloadsView(),
      ),
      GoRoute(
        path: isbnScanView,
        builder: (context, state) => const IsbnScanView(),
      ),
      GoRoute(
        path: insightsView,
        builder: (context, state) => const InsightsView(),
      ),
      GoRoute(
        path: authorBooksView,
        builder: (context, state) {
          final extra = state.extra as Map<String, String?>;
          return AuthorBooksView(
            author: extra['author'] ?? '',
            excludeId: extra['excludeId'],
          );
        },
      ),
    ],
  );
}
