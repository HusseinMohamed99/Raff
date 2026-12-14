import 'package:home_widget/home_widget.dart';

/// Home-screen widget data: current book + yearly goal progress.
/// Android widget ships in-repo; iOS widget target needs Xcode on Mac.
class WidgetService {
  /// Keeps a long book title from pushing the yearly goal off the widget.
  static String truncateTitle(String title, {int maxLength = 60}) {
    final trimmed = title.trim();
    if (trimmed.length <= maxLength) return trimmed;
    return '${trimmed.substring(0, maxLength - 1).trimRight()}…';
  }

  static Future<void> update({
    required String currentBook,
    required int finishedThisYear,
    required int yearlyGoal,
    required bool arabic,
  }) async {
    try {
      await HomeWidget.setAppGroupId('group.com.hsmsoftware.raff');
      await HomeWidget.saveWidgetData<String>(
        'current_book',
        truncateTitle(currentBook),
      );
      await HomeWidget.saveWidgetData<String>(
        'goal_text',
        arabic
            ? 'خلّصت $finishedThisYear من $yearlyGoal السنة دي'
            : 'Finished $finishedThisYear of $yearlyGoal this year',
      );
      await HomeWidget.updateWidget(
        name: 'RaffWidgetProvider',
        androidName: 'RaffWidgetProvider',
        iOSName: 'RaffWidget',
      );
    } catch (_) {
      // Widget is optional; never crash the app for it.
    }
  }
}
