import 'package:raff/core/localization/app_strings.dart';
import 'package:raff/core/theme/app_colors.dart';
import 'package:raff/core/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

/// The wooden plank a row of covers stands on.
class ShelfPlank extends StatelessWidget {
  const ShelfPlank({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 12,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[AppColors.wood, AppColors.woodDark],
        ),
        borderRadius: BorderRadius.circular(4),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Colors.black54,
            blurRadius: 10,
            offset: Offset(0, 6),
          ),
        ],
      ),
    );
  }
}

/// Section heading with a small amber shelf mark.
class ShelfSectionTitle extends StatelessWidget {
  const ShelfSectionTitle({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          width: 5,
          height: 22,
          decoration: BoxDecoration(
            color: AppColors.amber,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: AppTextStyles.textStyle20(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}

/// Maps an internal failure message to a friendly, localized user
/// message. Raw server/developer text is NEVER shown to users.
String friendlyBookError(AppStrings strings, String message) {
  final lower = message.toLowerCase();
  if (lower.contains('quota')) return strings.quotaReached;
  if (lower.contains('internet') ||
      lower.contains('connection') ||
      lower.contains('timeout')) {
    return strings.noInternet;
  }
  return strings.booksUnavailable;
}

/// Honest error state with a friendly localized message and retry.
class ShelfErrorView extends StatelessWidget {
  const ShelfErrorView({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(Icons.cloud_off_rounded, color: AppColors.coral, size: 40),
          const SizedBox(height: 12),
          Text(
            friendlyBookError(strings, message),
            textAlign: TextAlign.center,
            style: AppTextStyles.textStyle16(color: AppColors.muted),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: onRetry,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.coral,
              foregroundColor: AppColors.navy,
            ),
            child: Text(
              strings.retry,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class ShelfEmptyView extends StatelessWidget {
  const ShelfEmptyView({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(Icons.shelves, color: AppColors.wood, size: 44),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.textStyle16(color: AppColors.muted),
          ),
          const SizedBox(height: 14),
          const ShelfPlank(),
        ],
      ),
    );
  }
}

/// Shimmer placeholder shelf while covers load.
class ShelfShimmer extends StatelessWidget {
  const ShelfShimmer({super.key, this.horizontal = true});

  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.navyCard,
      highlightColor: AppColors.navyLight,
      child: horizontal
          ? SizedBox(
              height:
                  172 + 76 * (MediaQuery.textScalerOf(context).scale(14) / 14),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 4,
                separatorBuilder: (context, index) => const SizedBox(width: 16),
                itemBuilder: (context, index) => Container(
                  width: 112,
                  decoration: BoxDecoration(
                    color: AppColors.navyCard,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            )
          : Column(
              children: List<Widget>.generate(
                3,
                (index) => Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 64,
                        height: 92,
                        decoration: BoxDecoration(
                          color: AppColors.navyCard,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Container(height: 16, color: AppColors.navyCard),
                            const SizedBox(height: 10),
                            Container(
                              height: 13,
                              width: 120,
                              color: AppColors.navyCard,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

/// Honest offline label: shown only when results came from the on-device
/// cache (network/quota failure), with the real cache date.
class CacheBanner extends StatelessWidget {
  const CacheBanner({super.key, required this.cachedAt});

  final DateTime? cachedAt;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.navyCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.wood),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.cloud_off_rounded, size: 18, color: AppColors.amber),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              strings.lastUpdated(cachedAt),
              style: AppTextStyles.textStyle14(color: AppColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}

/// Explicit load-more (quota-friendly: never auto-prefetch). Shows the
/// inline error from a failed page without hiding loaded books.
class LoadMoreButton extends StatelessWidget {
  const LoadMoreButton({
    super.key,
    required this.loading,
    required this.onPressed,
    this.error,
  });

  final bool loading;
  final VoidCallback onPressed;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        children: <Widget>[
          if (error != null) ...<Widget>[
            Text(
              friendlyBookError(strings, error!),
              textAlign: TextAlign.center,
              style: AppTextStyles.textStyle14(color: AppColors.coral),
            ),
            const SizedBox(height: 8),
          ],
          OutlinedButton.icon(
            onPressed: loading ? null : onPressed,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.amber,
              side: const BorderSide(color: AppColors.wood),
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: loading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.amber,
                    ),
                  )
                : const Icon(Icons.expand_more_rounded),
            label: Text(
              loading ? strings.loadingMore : strings.loadMore,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}
