import 'package:raff/features/Home/data/models/book_model/book_model.dart';

/// A legitimately free offline copy offered by Google Books itself.
class DownloadOffer {
  const DownloadOffer({required this.format, required this.url});

  /// 'epub' or 'pdf'.
  final String format;
  final String url;
}

/// Honest eligibility: a download is offered ONLY when Google Books marks
/// the book public-domain or free AND returns a direct https download
/// link for an available epub/pdf. Google Books sometimes returns the
/// download link over plain http (e.g. public-domain PDFs); such links
/// from trusted Google Books hosts are normalized to https. ACS token
/// links (DRM fulfillment) are never treated as downloads, and nothing
/// is scraped or bypassed.
abstract final class DownloadEligibility {
  static DownloadOffer? offerFor(BookModel book) {
    // Project Gutenberg public-domain full text: real offline download.
    final fullText = book.fullTextUrl;
    if (book.source == BookSource.gutenberg &&
        fullText != null &&
        fullText.startsWith('https://')) {
      return DownloadOffer(format: 'txt', url: fullText);
    }
    final access = book.accessInfo;
    if (access == null) return null;
    final isFree =
        access.publicDomain == true ||
        access.accessViewStatus == 'FULL_PUBLIC_DOMAIN' ||
        book.saleInfo?.saleability == 'FREE';
    if (!isFree) return null;
    final epub = access.epub;
    final epubUrl = epub?.isAvailable == true
        ? _normalizedUrl(epub?.downloadLink)
        : null;
    if (epubUrl != null) {
      return DownloadOffer(format: 'epub', url: epubUrl);
    }
    final pdf = access.pdf;
    final pdfUrl = pdf?.isAvailable == true
        ? _normalizedUrl(pdf?.downloadLink)
        : null;
    if (pdfUrl != null) {
      return DownloadOffer(format: 'pdf', url: pdfUrl);
    }
    return null;
  }

  /// Returns a usable https URL, or null. Https links pass through;
  /// http links are upgraded to https only for trusted Google Books
  /// hosts; every other scheme/host combination is rejected.
  static String? _normalizedUrl(String? url) {
    if (url == null) return null;
    final uri = Uri.tryParse(url.trim());
    if (uri == null || uri.host.isEmpty) return null;
    if (uri.scheme == 'https') return uri.toString();
    if (uri.scheme == 'http' && _isGoogleBooksHost(uri.host)) {
      return uri.replace(scheme: 'https').toString();
    }
    return null;
  }

  static bool _isGoogleBooksHost(String host) {
    final h = host.toLowerCase();
    return h == 'books.google.com' ||
        h.endsWith('.books.google.com') ||
        h.startsWith('books.google.');
  }
}
