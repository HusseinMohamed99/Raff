import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:raff/core/caching/app_cache_store.dart';
import 'package:raff/core/extensions/context_extensions.dart';
import 'package:raff/core/localization/locale_cubit.dart';
import 'package:raff/core/services/app_config.dart';
import 'package:raff/core/services/quote_service.dart';
import 'package:raff/core/services/reminder_service.dart';
import 'package:raff/core/services/widget_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:raff/core/utils/constants.dart';
import 'package:raff/features/Library/presentation/view_model/favorites_cubit/favorites_cubit.dart';
import 'package:raff/core/services/service_locator.dart';
import 'package:raff/core/theme/app_colors.dart';
import 'package:raff/core/theme/app_text_styles.dart';
import 'package:raff/core/widgets/custom_snack_bar.dart';
import 'package:raff/core/widgets/raff_icons.dart';
import 'package:raff/features/Settings/presentation/view_model/settings_cubit/settings_cubit.dart';
import 'package:raff/features/Settings/presentation/view_model/settings_cubit/settings_state.dart';
import 'package:raff/features/Sync/presentation/views/widgets/account_sync_section.dart';

/// Settings, Night Shelf style: a moonlit hero, then grouped shelf cards
/// with icon badges and tidy rows — no giant outlined-button stack.
/// Raff is dark-only; the reader page keeps its own reading themes.
class SettingsView extends StatefulWidget {
  const SettingsView({super.key});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  bool _quoteEnabled = false;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs) {
      if (mounted) {
        setState(() => _quoteEnabled = prefs.getBool('quote_daily') ?? false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<SettingsCubit, SettingsState>(
          builder: (context, state) {
            final cubit = context.read<SettingsCubit>();
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 36),
              children: <Widget>[
                Row(
                  children: <Widget>[
                    RaffIconButton(
                      icon: Icons.arrow_back_rounded,
                      tooltip: strings.settings,
                      onPressed: () => GoRouter.of(context).pop(),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            strings.settings,
                            style: AppTextStyles.textStyle30(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            strings.settingsSubtitle,
                            style: AppTextStyles.textStyle14(
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _HeroCard(
                  title: strings.appTitle,
                  tagline: strings.tagline,
                  note: strings.darkShelfNote,
                  version: strings.versionLabel(AppConfig.appVersion),
                ),
                const SizedBox(height: 22),

                // Reading & results.
                _GroupCard(
                  icon: Icons.menu_book_rounded,
                  title: strings.settingsReading,
                  children: <Widget>[
                    _RowHeader(
                      icon: Icons.text_fields_rounded,
                      title: strings.readerFontSize,
                      trailing: _ValuePill('${state.readerFontSize.round()}'),
                    ),
                    Slider(
                      value: state.readerFontSize,
                      min: 14,
                      max: 28,
                      divisions: 14,
                      activeColor: AppColors.coral,
                      inactiveColor: AppColors.navyCard,
                      onChanged: cubit.setReaderFontSize,
                    ),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.navy,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.wood.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Text(
                        strings.tagline,
                        style: TextStyle(
                          fontSize: state.readerFontSize,
                          color: AppColors.cream,
                        ),
                      ),
                    ),
                    const _Divider(),
                    _RowHeader(
                      icon: Icons.translate_rounded,
                      title: strings.resultsLanguage,
                    ),
                    const SizedBox(height: 10),
                    RaffChipRail<String>(
                      selected: state.resultsLanguage ?? 'any',
                      onSelected: (lang) =>
                          cubit.setResultsLanguage(lang == 'any' ? null : lang),
                      options: <RaffChipOption<String>>[
                        RaffChipOption<String>(
                          value: 'any',
                          label: strings.filterLanguageAny,
                          icon: Icons.public_rounded,
                        ),
                        RaffChipOption<String>(
                          value: 'ar',
                          label: strings.filterLanguageArabic,
                          icon: Icons.translate_rounded,
                        ),
                        RaffChipOption<String>(
                          value: 'en',
                          label: strings.filterLanguageEnglish,
                          icon: Icons.language_rounded,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Notifications.
                _GroupCard(
                  icon: Icons.notifications_active_rounded,
                  title: strings.settingsAlerts,
                  children: <Widget>[
                    _SwitchRow(
                      icon: Icons.alarm_rounded,
                      title: strings.dailyReminder,
                      value: state.reminderEnabled,
                      onChanged: (enabled) =>
                          _toggleReminder(context, enabled, state),
                    ),
                    if (state.reminderEnabled) ...<Widget>[
                      const _Divider(),
                      _ActionRow(
                        icon: Icons.schedule_rounded,
                        title: strings.reminderTime,
                        trailing: _ValuePill(
                          TimeOfDay(
                            hour: state.reminderHour,
                            minute: state.reminderMinute,
                          ).format(context),
                        ),
                        onTap: () => _pickReminderTime(context, state),
                      ),
                    ],
                    const _Divider(),
                    _SwitchRow(
                      icon: Icons.format_quote_rounded,
                      title: strings.quoteOfDay,
                      subtitle: strings.quoteEnable,
                      value: _quoteEnabled,
                      onChanged: (_) => _toggleQuote(context),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // App.
                _GroupCard(
                  icon: Icons.tune_rounded,
                  title: strings.settingsApp,
                  children: <Widget>[
                    _ActionRow(
                      icon: Icons.language_rounded,
                      title: strings.appLanguage,
                      trailing: _ValuePill(strings.languageToggleLabel),
                      onTap: () => context.read<LocaleCubit>().toggle(),
                    ),
                    const _Divider(),
                    _ActionRow(
                      icon: Icons.widgets_rounded,
                      title: strings.widgetUpdate,
                      onTap: () async {
                        final fav = context.read<FavoritesCubit>().state;
                        await WidgetService.update(
                          currentBook:
                              fav.continueBook?.title ?? strings.appTitle,
                          finishedThisYear: fav.finishedThisYear,
                          yearlyGoal: fav.yearlyGoal,
                          arabic: strings.isArabic,
                        );
                        if (context.mounted) {
                          customSnackBar(context, strings.widgetUpdate);
                        }
                      },
                    ),
                    const _Divider(),
                    _ActionRow(
                      icon: Icons.cleaning_services_rounded,
                      title: strings.clearCache,
                      onTap: () async {
                        await getIt.get<AppCacheStore>().clearAll();
                        if (context.mounted) {
                          customSnackBar(context, strings.cacheCleared);
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Account & sync (its own card, same shelf furniture).
                const _Card(child: AccountSyncSection()),
                const SizedBox(height: 16),

                // About / privacy / support / reset.
                _GroupCard(
                  icon: Icons.auto_stories_rounded,
                  title: strings.aboutRaff,
                  children: <Widget>[
                    Text(
                      '${strings.appTitle} — ${strings.tagline}',
                      style: AppTextStyles.textStyle16(
                        color: AppColors.cream,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      strings.versionLabel(AppConfig.appVersion),
                      style: AppTextStyles.textStyle14(color: AppColors.muted),
                    ),
                    const _Divider(),
                    _ActionRow(
                      icon: Icons.shield_rounded,
                      title: strings.privacyTitle,
                      subtitle: strings.privacyPolicySubtitle,
                      onTap: () =>
                          urlLauncher(context, AppConfig.privacyPolicyUrl),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      strings.privacyBody,
                      style: AppTextStyles.textStyle14(color: AppColors.muted),
                    ),
                    const _Divider(),
                    _ActionRow(
                      icon: Icons.support_agent_rounded,
                      title: strings.supportTitle,
                      subtitle: strings.supportBody,
                      onTap: () => urlLauncher(
                        context,
                        'https://github.com/HusseinMohamed99/Raff/issues',
                      ),
                    ),
                    const _Divider(),
                    _ActionRow(
                      icon: Icons.delete_forever_rounded,
                      title: strings.resetData,
                      danger: true,
                      onTap: () => _confirmReset(context),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context) async {
    final strings = context.strings;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.resetDataConfirmTitle),
        content: Text(strings.resetDataConfirmBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.coral,
              foregroundColor: AppColors.navy,
            ),
            child: Text(strings.resetData),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
    await context.read<FavoritesCubit>().resetAll();
    await getIt.get<AppCacheStore>().clearAll();
    if (context.mounted) {
      customSnackBar(context, strings.dataErased);
    }
  }

  String _reminderBody(BuildContext context) {
    final strings = context.strings;
    final continueBook = context.read<FavoritesCubit>().state.continueBook;
    if (continueBook != null && continueBook.title.isNotEmpty) {
      return strings.reminderContinueBody(continueBook.title);
    }
    return strings.reminderBody;
  }

  Future<void> _toggleQuote(BuildContext context) async {
    final strings = context.strings;
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool('quote_daily') ?? false;
    final service = ReminderService();
    if (enabled) {
      await service.cancelQuote();
      await prefs.setBool('quote_daily', false);
    } else {
      final granted = await service.requestPermission();
      if (!granted) return;
      final quote = quoteForDay(DateTime.now(), arabic: strings.isArabic);
      await service.scheduleDaily(
        hour: 9,
        minute: 0,
        title: strings.quoteOfDay,
        body: '${quote.text} — ${quote.author}',
        id: ReminderService.quoteId,
      );
      await prefs.setBool('quote_daily', true);
    }
    if (mounted) setState(() => _quoteEnabled = !enabled);
    if (context.mounted) {
      customSnackBar(
        context,
        enabled ? strings.quoteDisable : strings.quoteEnable,
      );
    }
  }

  Future<void> _toggleReminder(
    BuildContext context,
    bool enabled,
    SettingsState state,
  ) async {
    final strings = context.strings;
    final cubit = context.read<SettingsCubit>();
    final service = getIt.get<ReminderService>();
    final reminderBody = _reminderBody(context);
    if (!enabled) {
      await service.cancel();
      await cubit.setReminder(enabled: false);
      return;
    }
    final granted = await service.requestPermission();
    if (!granted) {
      if (context.mounted) {
        customSnackBar(context, strings.reminderPermissionDenied);
      }
      return;
    }
    await service.scheduleDaily(
      hour: state.reminderHour,
      minute: state.reminderMinute,
      title: strings.appTitle,
      body: reminderBody,
    );
    await cubit.setReminder(enabled: true);
  }

  Future<void> _pickReminderTime(
    BuildContext context,
    SettingsState state,
  ) async {
    final strings = context.strings;
    final reminderBody = _reminderBody(context);
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: state.reminderHour,
        minute: state.reminderMinute,
      ),
    );
    if (picked == null || !context.mounted) {
      return;
    }
    await getIt.get<ReminderService>().scheduleDaily(
      hour: picked.hour,
      minute: picked.minute,
      title: strings.appTitle,
      body: reminderBody,
    );
    if (context.mounted) {
      await context.read<SettingsCubit>().setReminder(
        enabled: true,
        hour: picked.hour,
        minute: picked.minute,
      );
    }
  }
}

/// Moonlit hero: gradient shelf card with the app identity.
class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.title,
    required this.tagline,
    required this.note,
    required this.version,
  });

  final String title;
  final String tagline;
  final String note;
  final String version;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: <Color>[AppColors.navyCard, AppColors.navyLight],
        ),
        border: Border.all(color: AppColors.wood.withValues(alpha: 0.8)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.coral.withValues(alpha: 0.18),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          const RaffIconBadge(
            icon: Icons.nightlight_round,
            size: 56,
            iconSize: 30,
            filled: true,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: AppTextStyles.textStyle20(fontWeight: FontWeight.w800),
                ),
                Text(
                  tagline,
                  style: AppTextStyles.textStyle14(color: AppColors.muted),
                ),
                const SizedBox(height: 6),
                Text(
                  note,
                  style: const TextStyle(
                    color: AppColors.amber,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(child: _ValuePill(version)),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.navyLight,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.wood.withValues(alpha: 0.55)),
      ),
      child: child,
    );
  }
}

/// A titled group of settings rows on one shelf card.
class _GroupCard extends StatelessWidget {
  const _GroupCard({
    required this.icon,
    required this.title,
    required this.children,
  });

  final IconData icon;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              RaffIconBadge(icon: icon, size: 36, iconSize: 19, filled: true),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.textStyle18(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 14),
    child: Divider(height: 1, color: AppColors.wood.withValues(alpha: 0.35)),
  );
}

class _ValuePill extends StatelessWidget {
  const _ValuePill(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.navyCard,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.amber.withValues(alpha: 0.6)),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: AppColors.amber,
          fontSize: 13,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _RowHeader extends StatelessWidget {
  const _RowHeader({required this.icon, required this.title, this.trailing});

  final IconData icon;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        RaffIconBadge(icon: icon, size: 38, iconSize: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: AppTextStyles.textStyle16(fontWeight: FontWeight.w700),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        RaffIconBadge(icon: icon, size: 38, iconSize: 20, filled: value),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: AppTextStyles.textStyle16(fontWeight: FontWeight.w700),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: AppTextStyles.textStyle14(color: AppColors.muted),
                ),
            ],
          ),
        ),
        Switch(value: value, onChanged: onChanged),
      ],
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.trailing,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final bool danger;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = danger ? AppColors.coral : AppColors.amber;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: <Widget>[
              RaffIconBadge(icon: icon, size: 38, iconSize: 20, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: AppTextStyles.textStyle16(
                        fontWeight: FontWeight.w700,
                        color: danger ? AppColors.coral : null,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: AppTextStyles.textStyle14(
                          color: AppColors.muted,
                        ),
                      ),
                  ],
                ),
              ),
              trailing ??
                  Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.muted,
                    textDirection: Directionality.of(context),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
