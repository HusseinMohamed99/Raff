import 'package:equatable/equatable.dart';

import 'package:raff/core/utils/cover_url.dart';

import 'access_info.dart';
import 'sale_info.dart';
import 'volume_info.dart';

enum BookSource { googleBooks, openLibrary, gutenberg }

extension BookSourceLabel on BookSource {
  String get labelAr => switch (this) {
    BookSource.googleBooks => 'Google Books',
    BookSource.openLibrary => 'Open Library',
    BookSource.gutenberg => 'Project Gutenberg',
  };
  String get labelEn => labelAr;
}

class BookModel extends Equatable {
  final String? kind;
  final String? id;
  final String? etag;
  final String? selfLink;
  final VolumeInfo volumeInfo;
  final SaleInfo? saleInfo;
  final AccessInfo? accessInfo;
  final BookSource source;
  final String? fullTextUrl;

  const BookModel({
    this.kind,
    this.id,
    this.etag,
    this.selfLink,
    required this.volumeInfo,
    this.saleInfo,
    this.accessInfo,
    this.source = BookSource.googleBooks,
    this.fullTextUrl,
  });

  factory BookModel.fromJson(Map<String, dynamic> json) => BookModel(
    kind: json['kind'] as String?,
    id: json['id'] as String?,
    etag: json['etag'] as String?,
    selfLink: json['selfLink'] as String?,
    volumeInfo: VolumeInfo.fromJson(json['volumeInfo'] as Map<String, dynamic>),
    saleInfo: json['saleInfo'] == null
        ? null
        : SaleInfo.fromJson(json['saleInfo'] as Map<String, dynamic>),
    accessInfo: json['accessInfo'] == null
        ? null
        : AccessInfo.fromJson(json['accessInfo'] as Map<String, dynamic>),
    source: BookSource.values.firstWhere(
      (e) => e.name == json['source'],
      orElse: () => BookSource.googleBooks,
    ),
    fullTextUrl: json['fullTextUrl'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'kind': kind,
    'id': id,
    'etag': etag,
    'selfLink': selfLink,
    'volumeInfo': volumeInfo.toJson(),
    'saleInfo': saleInfo?.toJson(),
    'accessInfo': accessInfo?.toJson(),
    'source': source.name,
    'fullTextUrl': fullTextUrl,
  };

  @override
  List<Object?> get props {
    return [
      kind,
      id,
      etag,
      selfLink,
      volumeInfo,
      saleInfo,
      accessInfo,
      source,
      fullTextUrl,
    ];
  }
}

/// Null-safe display helpers shared by every shelf.
extension BookModelCopy on BookModel {
  BookModel copyWith({
    VolumeInfo? volumeInfo,
    BookSource? source,
    String? fullTextUrl,
  }) => BookModel(
    kind: kind,
    id: id,
    etag: etag,
    selfLink: selfLink,
    volumeInfo: volumeInfo ?? this.volumeInfo,
    saleInfo: saleInfo,
    accessInfo: accessInfo,
    source: source ?? this.source,
    fullTextUrl: fullTextUrl ?? this.fullTextUrl,
  );
}

extension BookModelDisplay on BookModel {
  String? get isbn {
    for (final i in volumeInfo.industryIdentifiers ?? const []) {
      final v = i.identifier?.replaceAll(RegExp(r'[^0-9Xx]'), '');
      if (v != null && (v.length == 13 || v.length == 10)) return v;
    }
    return null;
  }

  String get displayTitle {
    final title = volumeInfo.title?.trim();
    return (title == null || title.isEmpty) ? '' : title;
  }

  String get displayAuthor {
    final authors = volumeInfo.authors;
    if (authors == null || authors.isEmpty) {
      return '';
    }
    return authors.map((author) => author.toString()).join(', ');
  }

  String? get thumbnailUrl => upgradeCoverUrl(volumeInfo.imageLinks?.best);

  bool get hasCover => thumbnailUrl != null;

  /// Stable identity for favorites: API id, falling back to the title.
  String get favoriteId => id ?? displayTitle;
}
