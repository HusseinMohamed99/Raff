import 'package:raff/core/caching/app_cache_store.dart';
import 'package:raff/core/services/api_service.dart';
import 'package:raff/core/services/firebase_service.dart';
import 'package:raff/core/services/reminder_service.dart';
import 'package:raff/features/Home/data/models/repos/home_repo_impl.dart';
import 'package:raff/features/Downloads/data/download_service.dart';
import 'package:raff/features/Reviews/data/reviews_service.dart';
import 'package:raff/features/Sources/data/book_sources.dart';
import 'package:raff/features/Sync/data/cloud_sync_service.dart';
import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

final getIt = GetIt.instance;

void setupLocator(SharedPreferences preferences) {
  getIt.registerSingleton<SharedPreferences>(preferences);
  getIt.registerSingleton<ApiService>(ApiService(Dio()));
  getIt.registerSingleton<FirebaseService>(FirebaseService());
  getIt.registerSingleton<ReminderService>(ReminderService());
  getIt.registerSingleton<CloudSyncService>(CloudSyncService());
  getIt.registerSingleton<ReviewsService>(ReviewsService());
  getIt.registerSingleton<DownloadService>(DownloadService(preferences));
  getIt.registerSingleton<AppCacheStore>(AppCacheStore(preferences));
  getIt.registerSingleton<HomeRepoImpl>(
    HomeRepoImpl(
      getIt.get<ApiService>(),
      cacheStore: getIt.get<AppCacheStore>(),
      gutendex: GutendexService(Dio()),
    ),
  );
}
