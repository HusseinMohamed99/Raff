import 'package:raff/core/extensions/context_extensions.dart';
import 'package:go_router/go_router.dart';
import 'package:raff/core/localization/locale_cubit.dart';
import 'package:raff/core/routing/app_router.dart';
import 'package:raff/core/theme/app_colors.dart';
import 'package:raff/core/widgets/raff_icons.dart';
import 'package:raff/core/theme/app_text_styles.dart';
import 'package:raff/core/utils/image_assets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Logo mark + app name + language toggle (ع/EN).
class CustomAppBar extends StatelessWidget {
  const CustomAppBar({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return Row(
      children: <Widget>[
        SvgPicture.asset(Assets.imagesLogo, height: 38),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            strings.appTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.textStyle20(fontWeight: FontWeight.w800),
          ),
        ),
        IconButton(
          tooltip: strings.settings,
          onPressed: () => GoRouter.of(context).push(AppRouter.settingsView),
          icon: const RaffIconBadge(
            icon: Icons.tune_rounded,
            size: 38,
            iconSize: 20,
          ),
        ),
        OutlinedButton(
          onPressed: () => context.read<LocaleCubit>().toggle(),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.amber,
            side: const BorderSide(color: AppColors.wood),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            minimumSize: const Size(52, 38),
          ),
          child: Text(
            strings.languageToggleLabel,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}
