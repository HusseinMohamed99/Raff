import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:raff/core/theme/app_colors.dart';
import 'package:raff/core/utils/cover_url.dart';
import 'package:shimmer/shimmer.dart';

/// Every cover in the app goes through here, dressed like a real jacket on
/// the night shelf: hi-res Google Books image (zoom upgraded, page-curl
/// removed), a coral→amber gradient frame, a spine highlight, and — on
/// shelf-sized covers — a bottom title band so even a dark old scan still
/// reads as *this* book, never a blank dark rectangle. Missing/failed
/// covers become a designed jacket: a colour derived from the title, the
/// title and author typeset on it, over a wooden plank.
class BookCover extends StatelessWidget {
  const BookCover({
    super.key,
    required this.imageUrl,
    required this.title,
    this.author,
    this.width,
    this.height,
    this.radius = 10,
  });

  final String? imageUrl;
  final String title;
  final String? author;
  final double? width;
  final double? height;
  final double radius;

  bool get _showBand => (width ?? 0) >= 100 && title.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final url = upgradeCoverUrl(imageUrl);
    final Widget inner = (url == null)
        ? _DesignedJacket(title: title, author: author)
        : Stack(
            fit: StackFit.expand,
            children: <Widget>[
              CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                placeholder: (context, url) => Shimmer.fromColors(
                  baseColor: AppColors.navyCard,
                  highlightColor: AppColors.navyLight,
                  child: const ColoredBox(color: AppColors.navyCard),
                ),
                errorWidget: (context, url, error) =>
                    _DesignedJacket(title: title, author: author),
              ),
              PositionedDirectional(
                start: 0,
                top: 0,
                bottom: 0,
                width: 7,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: <Color>[
                        Colors.black.withValues(alpha: 0.45),
                        Colors.white.withValues(alpha: 0.14),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              if (_showBand)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(10, 16, 10, 8),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[
                          Colors.transparent,
                          AppColors.navy.withValues(alpha: 0.88),
                        ],
                      ),
                    ),
                    child: Text(
                      title.trim(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.cream,
                        fontSize: 12.5,
                        height: 1.35,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
            ],
          );
    return Container(
      width: width,
      height: height,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[AppColors.coral, AppColors.amber, AppColors.wood],
        ),
        borderRadius: BorderRadius.circular(radius + 2),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: inner,
      ),
    );
  }
}

const List<List<Color>> _jacketPalettes = <List<Color>>[
  <Color>[Color(0xff7A2E4D), Color(0xffEF8262)],
  <Color>[Color(0xff14532D), Color(0xffE8A33D)],
  <Color>[Color(0xff1E3A5F), Color(0xff5EC8D8)],
  <Color>[Color(0xff4A1D6B), Color(0xffEF8262)],
  <Color>[Color(0xff6B3410), Color(0xffE8A33D)],
  <Color>[Color(0xff0F4C4C), Color(0xff8FE3C0)],
];

class _DesignedJacket extends StatelessWidget {
  const _DesignedJacket({required this.title, this.author});

  final String title;
  final String? author;

  @override
  Widget build(BuildContext context) {
    final cleanTitle = title.trim();
    final palette =
        _jacketPalettes[cleanTitle.hashCode.abs() % _jacketPalettes.length];
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: palette,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxHeight < 120;
          return Column(
            children: <Widget>[
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 10, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      if (!compact) ...<Widget>[
                        const Icon(
                          Icons.auto_stories_rounded,
                          color: AppColors.cream,
                          size: 22,
                        ),
                        const SizedBox(height: 8),
                      ],
                      Flexible(
                        child: Text(
                          cleanTitle.isEmpty ? 'رفّ' : cleanTitle,
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.cream,
                            fontSize: compact ? 12 : 15,
                            height: 1.4,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      if (!compact &&
                          author != null &&
                          author!.trim().isNotEmpty) ...<Widget>[
                        const SizedBox(height: 6),
                        Text(
                          author!.trim(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.cream.withValues(alpha: 0.85),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Container(
                height: 8,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: <Color>[AppColors.wood, AppColors.woodDark],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
