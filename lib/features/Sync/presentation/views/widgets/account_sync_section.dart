import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:raff/core/extensions/context_extensions.dart';
import 'package:raff/core/services/service_locator.dart';
import 'package:raff/core/theme/app_colors.dart';
import 'package:raff/core/theme/app_text_styles.dart';
import 'package:raff/core/widgets/custom_snack_bar.dart';
import 'package:raff/features/Library/presentation/view_model/favorites_cubit/favorites_cubit.dart';
import 'package:raff/features/Reader/data/page_highlight.dart';
import 'package:raff/features/Sync/data/cloud_sync_service.dart';

/// Optional account + sync block in Settings. Guest-first: signed out it
/// only offers sign-in/sign-up; the shelf never depends on it.
class AccountSyncSection extends StatefulWidget {
  const AccountSyncSection({super.key});

  @override
  State<AccountSyncSection> createState() => _AccountSyncSectionState();
}

class _AccountSyncSectionState extends State<AccountSyncSection> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _busy = false;

  CloudSyncService get _service => getIt.get<CloudSyncService>();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _runSync() async {
    final strings = context.strings;
    final favorites = context.read<FavoritesCubit>();
    final highlightsStore = ReaderHighlightsStore(
      getIt.get<SharedPreferences>(),
    );
    final result = await _service.syncNow(
      localBooks: favorites.state.books,
      localShelves: favorites.state.shelves,
      localGoal: favorites.state.yearlyGoal,
      localHighlights: highlightsStore.loadAll(),
    );
    if (!mounted) return;
    if (result == null) {
      customSnackBar(context, strings.syncFailed);
      return;
    }
    await highlightsStore.saveAll(result.highlights);
    await favorites.applySynced(
      books: result.books,
      shelves: result.shelves,
      yearlyGoal: result.yearlyGoal,
    );
    if (mounted) customSnackBar(context, strings.syncDone);
  }

  Future<void> _authenticate({required bool signUp}) async {
    final strings = context.strings;
    setState(() => _busy = true);
    final error = signUp
        ? await _service.signUp(_email.text, _password.text)
        : await _service.signIn(_email.text, _password.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) {
      customSnackBar(context, strings.authError(error));
      return;
    }
    _password.clear();
    await _runSync();
  }

  Future<void> _confirmDeleteAccount() async {
    final strings = context.strings;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.deleteAccount),
        content: Text(strings.deleteAccountBody),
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
            child: Text(strings.deleteAccount),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    final error = await _service.deleteAccount();
    if (!mounted) return;
    setState(() => _busy = false);
    customSnackBar(
      context,
      error == null ? strings.accountDeleted : strings.authError(error),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    if (!_service.isAvailable) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            strings.accountTitle,
            style: AppTextStyles.textStyle18(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            strings.accountUnavailable,
            style: AppTextStyles.textStyle14(color: AppColors.muted),
          ),
        ],
      );
    }
    return StreamBuilder<User?>(
      stream: _service.authChanges,
      initialData: _service.currentUser,
      builder: (context, snapshot) {
        final user = snapshot.data;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              strings.accountTitle,
              style: AppTextStyles.textStyle18(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            if (user == null) ...<Widget>[
              Text(
                strings.accountGuestBody,
                style: AppTextStyles.textStyle14(color: AppColors.muted),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const <String>[AutofillHints.email],
                decoration: InputDecoration(
                  labelText: strings.emailLabel,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _password,
                obscureText: true,
                autofillHints: const <String>[AutofillHints.password],
                decoration: InputDecoration(
                  labelText: strings.passwordLabel,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  Expanded(
                    child: FilledButton(
                      onPressed: _busy
                          ? null
                          : () => _authenticate(signUp: false),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.coral,
                        foregroundColor: AppColors.navy,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: Text(strings.signIn),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _busy
                          ? null
                          : () => _authenticate(signUp: true),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.amber,
                        side: const BorderSide(color: AppColors.wood),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: Text(strings.signUp),
                    ),
                  ),
                ],
              ),
            ] else ...<Widget>[
              Text(
                strings.signedInAs(user.email ?? ''),
                style: AppTextStyles.textStyle14(color: AppColors.muted),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: _busy ? null : _runSync,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.coral,
                  foregroundColor: AppColors.navy,
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 20,
                  ),
                ),
                icon: const Icon(Icons.sync_rounded),
                label: Text(strings.syncNow),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: <Widget>[
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _service.signOut,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.amber,
                      side: const BorderSide(color: AppColors.wood),
                    ),
                    icon: const Icon(Icons.logout_rounded),
                    label: Text(strings.signOut),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _confirmDeleteAccount,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.coral,
                      side: const BorderSide(color: AppColors.coral),
                    ),
                    icon: const Icon(Icons.person_remove_rounded),
                    label: Text(strings.deleteAccount),
                  ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}
