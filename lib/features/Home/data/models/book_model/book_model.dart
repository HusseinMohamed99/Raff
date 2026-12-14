import 'package:equatable/equatable.dart';

import 'package:raff/core/utils/cover_url.dart';

import 'access_info.dart';
import 'sale_info.dart';
import 'volume_info.dart';

class BookModel extends Equatable {
  final String? kind;
  final String? id;
  final String? etag;
  final String? selfLink;
  final VolumeInfo volumeInfo;
  final SaleInfo? saleInfo;
  final AccessInfo? accessInfo;

  const BookModel({
    this.kind,
    this.id,
    this.etag,
    this.selfLink,
    required this.volumeInfo,
    this.saleInfo,
    this.accessInfo,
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
  );

  Map<String, dynamic> toJson() => {
    'kind': kind,
    'id': id,
    'etag': etag,
    'selfLink': selfLink,
    'volumeInfo': volumeInfo.toJson(),
    'saleInfo': saleInfo?.toJson(),
    'accessInfo': accessInfo?.toJson(),
  };

  @override
  List<Object?> get props {
    return [kind, id, etag, selfLink, volumeInfo, saleInfo, accessInfo];
  }
}

/// Null-safe display helpers shared by every shelf.
extension BookModelDisplay on BookModel {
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
