import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:raff/features/Downloads/data/download_eligibility.dart';
import 'package:raff/features/Downloads/data/downloaded_book.dart';
import 'package:raff/features/Home/data/models/book_model/book_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Why a download did not produce a stored copy. Surfaced honestly in
/// the UI instead of one generic failure message.
enum DownloadFailure {
  /// Book has no legitimately free copy (should not normally be tapped).
  ineligible,

  /// Connection/timeout/server error — retrying may work.
  network,

  /// Google Books refused or no longer serves the file (403/404/410).
  unavailable,

  /// Response was not a real PDF/EPUB (e.g. an HTML interstitial or
  /// bot-check page saved under a book extension).
  invalidFile,
}

class DownloadResult {
  const DownloadResult.success(this.item) : failure = null;
  const DownloadResult.failed(this.failure) : item = null;

  final DownloadedBook? item;
  final DownloadFailure? failure;
  bool get isSuccess => item != null;
}

/// Offline copies of legitimately free books, stored under the app
/// documents directory (`raff_downloads/`) with metadata in preferences.
/// Only [DownloadEligibility] offers are ever downloaded.
class DownloadService {
  DownloadService(
    this._preferences, {
    Dio? dio,
    Future<Directory> Function()? documentsDirectory,
  }) : _dio = dio ?? Dio(),
       _documentsDirectory =
           documentsDirectory ?? getApplicationDocumentsDirectory;

  static const String storageKey = 'raff_downloads';

  /// Google Books download endpoints reject/redirect non-browser
  /// clients (Dart's default `Dart/<ver> (dart:io)` user agent gets a
  /// bot-check interstitial or 403). Present as a normal Android
  /// browser, like the embedded preview already does.
  static const String userAgent =
      'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36';

  final SharedPreferences _preferences;
  final Dio _dio;
  final Future<Directory> Function() _documentsDirectory;

  List<DownloadedBook> list() {
    final raw = _preferences.getString(storageKey);
    if (raw == null || raw.isEmpty) return const <DownloadedBook>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const <DownloadedBook>[];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(DownloadedBook.fromJson)
          .where((d) => d.bookId.isNotEmpty && d.filePath.isNotEmpty)
          .toList()
        ..sort((a, b) => b.downloadedAt.compareTo(a.downloadedAt));
    } catch (_) {
      return const <DownloadedBook>[];
    }
  }

  DownloadedBook? byBookId(String bookId) {
    for (final item in list()) {
      if (item.bookId == bookId) return item;
    }
    return null;
  }

  int get totalSizeBytes =>
      list().fold<int>(0, (sum, item) => sum + item.sizeBytes);

  /// Downloads the free offer for [book]. Validates the payload is a
  /// real PDF/EPUB before keeping it; partial/invalid files removed.
  Future<DownloadResult> download(BookModel book) async {
    final offer = DownloadEligibility.offerFor(book);
    final bookId = book.favoriteId;
    if (offer == null || bookId.isEmpty) {
      return const DownloadResult.failed(DownloadFailure.ineligible);
    }
    final existing = byBookId(bookId);
    if (existing != null && await File(existing.filePath).exists()) {
      return DownloadResult.success(existing);
    }
    final Directory dir;
    try {
      final docs = await _documentsDirectory();
      dir = Directory('${docs.path}/raff_downloads');
      await dir.create(recursive: true);
    } catch (_) {
      return const DownloadResult.failed(DownloadFailure.network);
    }
    final safeId = bookId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final path = '${dir.path}/$safeId.${offer.format}';

    // One retry on transient failures (connection, timeout, 429/5xx).
    DownloadFailure? failure;
    for (var attempt = 0; attempt < 2; attempt++) {
      failure = await _attempt(offer, path);
      if (failure != DownloadFailure.network) break;
    }
    return _finish(book, bookId, offer, path, failure);
  }

  Future<DownloadResult> _finish(
    BookModel book,
    String bookId,
    DownloadOffer offer,
    String path,
    DownloadFailure? failure,
  ) async {
    if (failure != null) {
      await _deleteQuietly(path);
      return DownloadResult.failed(failure);
    }
    final file = File(path);
    final size = await file.length();
    final item = DownloadedBook(
      bookId: bookId,
      title: book.displayTitle,
      author: book.displayAuthor.isEmpty ? null : book.displayAuthor,
      thumbnail: book.thumbnailUrl,
      format: offer.format,
      filePath: path,
      sizeBytes: size,
      downloadedAt: DateTime.now(),
    );
    await _save(<DownloadedBook>[
      item,
      ...list().where((d) => d.bookId != bookId),
    ]);
    return DownloadResult.success(item);
  }

  /// Returns null on a validated download, else the failure kind.
  Future<DownloadFailure?> _attempt(DownloadOffer offer, String path) async {
    try {
      final response = await _dio.download(
        offer.url,
        path,
        options: Options(
          headers: <String, String>{
            'User-Agent': userAgent,
            'Accept': 'application/pdf,application/epub+zip,application/octet-stream,*/*',
            'Accept-Language': 'en-US,en;q=0.9,ar;q=0.8',
            'Referer': 'https://books.google.com/',
          },
          followRedirects: true,
          maxRedirects: 10,
          receiveTimeout: const Duration(minutes: 5),
          sendTimeout: const Duration(seconds: 30),
        ),
      );
      final status = response.statusCode ?? 0;
      if (status == 403 || status == 404 || status == 410) {
        return DownloadFailure.unavailable;
      }
      if (status < 200 || status >= 300) return DownloadFailure.network;
      final file = File(path);
      if (!await file.exists() || await file.length() <= 0) {
        return DownloadFailure.invalidFile;
      }
      final head = await file
          .openRead(0, 8)
          .fold<List<int>>(<int>[], (all, chunk) => all..addAll(chunk));
      if (!_hasValidMagic(head, offer.format)) {
        return DownloadFailure.invalidFile;
      }
      return null;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 403 || status == 404 || status == 410) {
        return DownloadFailure.unavailable;
      }
      return DownloadFailure.network;
    } catch (_) {
      return DownloadFailure.network;
    }
  }

  static bool _hasValidMagic(List<int> head, String format) {
    if (format == 'txt') {
      // Gutenberg plain text: reject HTML error pages, accept real text.
      final text = String.fromCharCodes(head).trimLeft().toLowerCase();
      return head.isNotEmpty && !text.startsWith('<');
    }
    if (format == 'pdf') {
      // %PDF
      return head.length >= 4 &&
          head[0] == 0x25 &&
          head[1] == 0x50 &&
          head[2] == 0x44 &&
          head[3] == 0x46;
    }
    // EPUB is a ZIP container: PK\x03\x04
    return head.length >= 4 &&
        head[0] == 0x50 &&
        head[1] == 0x4B &&
        head[2] == 0x03 &&
        head[3] == 0x04;
  }

  Future<void> _deleteQuietly(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }

  Future<void> delete(String bookId) async {
    final item = byBookId(bookId);
    if (item != null) await _deleteQuietly(item.filePath);
    await _save(list().where((d) => d.bookId != bookId).toList());
  }

  Future<void> _save(List<DownloadedBook> items) => _preferences.setString(
    storageKey,
    jsonEncode(items.map((d) => d.toJson()).toList()),
  );
}
