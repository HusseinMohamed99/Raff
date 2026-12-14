import 'package:flutter/material.dart';

/// Bilingual (Arabic-first) UI strings. Arabic is the default locale;
/// English is one tap away in the app bar. Directionality follows the
/// MaterialApp locale, so RTL/LTR flips automatically.
class AppStrings {
  const AppStrings(this.isArabic);

  final bool isArabic;

  factory AppStrings.fromLocale(Locale locale) =>
      AppStrings(locale.languageCode != 'en');

  static AppStrings of(BuildContext context) =>
      AppStrings.fromLocale(Localizations.localeOf(context));

  String _pick(String arabic, String english) => isArabic ? arabic : english;

  String get appName => _pick('رفّ', 'Raff');
  String get appTitle => 'Raff — رفّ';
  String get tagline =>
      _pick('رفّك اللي شايل كل كتبك', 'Your shelf, holding all your books');
  String get languageToggleLabel => isArabic ? 'EN' : 'ع';

  // Bottom navigation.
  String get navHome => _pick('الرئيسية', 'Home');
  String get navSearch => _pick('بحث', 'Search');
  String get navShelf => _pick('رفّي', 'My Shelf');

  // Home.
  String get greeting => _pick('مساء الخير', 'Good evening');
  String get greetingSubtitle => _pick(
    'أهلًا بيك على رفّك، إيه اللي هتحطه عليه النهاردة؟',
    'Welcome to your shelf — what will you put on it today?',
  );
  String get searchHint =>
      _pick('دوّر على كتاب أو مؤلف…', 'Search for a book or author…');
  String get featuredShelf =>
      _pick('على الرفّ المميز', 'On the featured shelf');
  String get newestShelf =>
      _pick('لسه واصل الرفّ', 'Just arrived on the shelf');
  String get emptyShelf =>
      _pick('الرفّ ده فاضي دلوقتي.', 'This shelf is empty right now.');
  String get retry => _pick('حاول تاني', 'Try again');
  String get somethingWentWrong => _pick(
    'حصلت مشكلة وإحنا بنجيب الكتب.',
    'Something went wrong loading books.',
  );
  String get booksUnavailable => _pick(
    'الكتب مش متاحة دلوقتي. حاول تاني بعد شوية، ورفّك المحفوظ شغال عادي.',
    'Books are unavailable right now. Try again in a bit — your saved '
        'shelf still works.',
  );
  String get noInternet => _pick(
    'مفيش اتصال بالنت. اتأكد من الاتصال وحاول تاني.',
    'No internet connection. Check your connection and try again.',
  );

  // Search.
  String get searchTitle => _pick('ابحث في الرفوف', 'Search the shelves');
  String get searchSubtitle => _pick(
    'بحث حقيقي في كتب جوجل المجانية',
    'Real search across free Google Books',
  );
  String get recentSearches => _pick('آخر عمليات بحث', 'Recent searches');
  String get clearAll => _pick('امسح الكل', 'Clear all');
  String get searchEmpty => _pick(
    'الرفّ ده فاضي… جرّب كلمة تانية أو تصنيف مختلف.',
    'This shelf is empty… try another word or a different category.',
  );
  String get searchIdle => _pick(
    'اكتب اسم كتاب أو مؤلف وهنّدور عليه في الرفوف.',
    'Type a book or author name and we will search the shelves.',
  );

  // Pagination / offline cache.
  String get loadMore => _pick('حمّل المزيد', 'Load more');
  String get loadingMore => _pick('بنحمّل…', 'Loading…');
  String lastUpdated(DateTime? at) {
    if (at == null) {
      return _pick(
        'نسخة محفوظة — آخر تحديث غير معروف',
        'Saved copy — last update unknown',
      );
    }
    final date =
        '${at.year}-${at.month.toString().padLeft(2, '0')}-'
        '${at.day.toString().padLeft(2, '0')}';
    return _pick(
      'نسخة محفوظة على جهازك — آخر تحديث $date',
      'Saved on your device — last updated $date',
    );
  }

  String get quotaReached => _pick(
    'كوتا الكتب لليوم خلصت. جرّب تاني بكرة، ورفّك المحفوظ شغال عادي.',
    "Today's book quota is used up. Try again tomorrow — your saved "
        'shelf still works.',
  );

  // Advanced search filters.
  String get filterFieldAll => _pick('الكل', 'All');
  String get filterFieldTitle => _pick('العنوان', 'Title');
  String get filterFieldAuthor => _pick('المؤلف', 'Author');
  String get filterFieldIsbn => 'ISBN';
  String get filterLanguageAny => _pick('أي لغة', 'Any language');
  String get filterLanguageArabic => _pick('عربي', 'Arabic');
  String get filterLanguageEnglish => _pick('إنجليزي', 'English');
  String get sortRelevance => _pick('الأكثر صلة', 'Most relevant');
  String get sortNewest => _pick('الأحدث', 'Newest');
  String get yearAny => _pick('أي سنة', 'Any year');
  String get yearFrom2020 => _pick('2020 فأحدث', '2020 or newer');
  String get yearFrom2010 => _pick('2010–2019', '2010–2019');
  String get yearBefore2010 => _pick('قبل 2010', 'Before 2010');
  String get filtersTitle => _pick('الفلاتر', 'Filters');
  String get filterFieldCaption => _pick('ابحث في', 'Search in');
  String get filterLanguageCaption => _pick('اللغة', 'Language');
  String get filterSortCaption => _pick('الترتيب', 'Sort by');
  String get filterYearCaption => _pick('سنة النشر', 'Publication year');
  String get applyFilters => _pick('طبّق الفلاتر', 'Apply filters');
  String get resetFilters => _pick('صفّر الكل', 'Reset all');
  String get clearFilter => _pick('شيل الفلتر', 'Clear filter');
  String get noActiveFilters =>
      _pick('من غير فلاتر — كل الكتب', 'No filters — all books');
  String get close => _pick('اقفل', 'Close');
  String currentResults(int count) =>
      _pick('النتائج الحالية: $count', 'Current results: $count');

  // Details.
  String get readPreview => _pick('اقرأ المعاينة', 'Read preview');
  String get addToShelf => _pick('حطه على رفّي', 'Put it on my shelf');
  String get onMyShelf => _pick('على رفّي', 'On my shelf');
  String get similarShelf => _pick('على نفس الرفّ', 'On the same shelf');
  String get aboutBook => _pick('عن الكتاب', 'About this book');
  String get readMore => _pick('اقرأ أكتر', 'Read more');
  String get readLess => _pick('اقرأ أقل', 'Read less');
  String get pages => _pick('صفحة', 'pages');
  String get couldNotLaunch =>
      _pick('معرفناش نفتح الرابط', 'Could not open the link');
  String get unknownAuthor => _pick('مؤلف غير معروف', 'Unknown author');
  String get untitled => _pick('بدون عنوان', 'Untitled');

  // My shelf (library).
  String get shelfTitle => _pick('رفّي', 'My Shelf');
  String get shelfSubtitle =>
      _pick('مكتبتك المحفوظة على جهازك', 'Your library, saved on this device');
  String get statusShelf => _pick('على رفّي', 'On my shelf');
  String get statusReading => _pick('بقراه دلوقتي', 'Reading now');
  String get statusFinished => _pick('خلّصته', 'Finished');
  String get filterAll => _pick('الكل', 'All');
  String get shelfEmpty => _pick(
    'رفّك لسه فاضي. دوس على القلب جنب أي كتاب وهييجي يقف هنا.',
    'Your shelf is still empty. Tap the heart next to any book and it will '
        'come stand here.',
  );
  String get shelfFilterEmpty =>
      _pick('مفيش كتب هنا لسه.', 'No books here yet.');
  String get removeFromShelf => _pick('شيله من رفّي', 'Remove from my shelf');
  String get changeStatus => _pick('غيّر الحالة', 'Change status');

  // Continue reading / progress / goal / stats.
  String get continueReading => _pick('كمّل قراءة', 'Continue reading');
  String progressLabel(int page, int? total) => total == null
      ? _pick('وصلت لصفحة $page', 'Reached page $page')
      : _pick('صفحة $page من $total', 'Page $page of $total');
  String get updateProgress => _pick('حدّث تقدمك', 'Update progress');
  String get currentPage => _pick('الصفحة الحالية', 'Current page');
  String get save => _pick('احفظ', 'Save');
  String get cancel => _pick('إلغاء', 'Cancel');
  String get readingGoal => _pick('هدف القراءة', 'Reading goal');
  String goalProgress(int done, int goal) => _pick(
    'خلّصت $done من $goal كتاب السنة دي',
    'Finished $done of $goal books this year',
  );
  String get setGoal => _pick('حدّد هدفك', 'Set your goal');
  String get goalBooksPerYear => _pick('كتب في السنة', 'Books per year');
  String streakLabel(int days) => _pick(
    days == 1 ? 'يوم قراءة ورا بعض' : '$days أيام قراءة ورا بعض',
    days == 1 ? '1-day reading streak' : '$days-day reading streak',
  );
  String get noStreakYet => _pick(
    'ابدأ القراءة النهاردة واعمل أول سلسلة',
    'Read today to start your first streak',
  );

  // Custom shelves / notes / personal rating.
  String get myShelves => _pick('رفوفي', 'My shelves');
  String get newShelf => _pick('رفّ جديد', 'New shelf');
  String get shelfName => _pick('اسم الرفّ', 'Shelf name');
  String get renameShelf => _pick('غيّر الاسم', 'Rename');
  String get deleteShelf => _pick('احذف الرفّ', 'Delete shelf');
  String get addToShelfNamed => _pick('حطه على رفّ', 'Put on a shelf');
  String get myNote => _pick('ملاحظتي', 'My note');
  String get noteHint =>
      _pick('اكتب ملاحظتك عن الكتاب…', 'Write your note about this book…');
  String get myRating => _pick('تقييمي الشخصي', 'My personal rating');
  String get editNote => _pick('عدّل الملاحظة', 'Edit note');

  // Backup.
  String get backup => _pick('نسخة احتياطية', 'Backup');
  String get exportBackup => _pick('تصدير الرفّ', 'Export shelf');
  String get importBackup => _pick('استيراد رفّ', 'Import shelf');
  String get exportHint => _pick(
    'هننسخ رفّك كله كنص JSON — الصقه في مكان آمن عندك.',
    'Your whole shelf will be copied as JSON text — paste it somewhere safe.',
  );
  String get importHint => _pick(
    'الصق نص النسخة الاحتياطية هنا. الاستيراد هيبدّل رفّك الحالي.',
    'Paste the backup text here. Importing replaces your current shelf.',
  );
  String get copied => _pick('اتنسخ ✅', 'Copied ✅');
  String get importDone => _pick('الرفّ اتستورد ✅', 'Shelf imported ✅');
  String get importFailed => _pick(
    'النص ده مش نسخة احتياطية صالحة من رفّ.',
    'That text is not a valid Raff backup.',
  );
  String get importConfirm => _pick('استورد وبدّل', 'Import & replace');

  // Settings / reader / discovery / share / reminder.
  String get settings => _pick('الإعدادات', 'Settings');
  String get settingsSubtitle => _pick(
    'رفّ الليل على ذوقك، من غير لفّ ودوران',
    'Your night shelf, tuned your way',
  );
  String get settingsReading => _pick('القراءة والنتائج', 'Reading & results');
  String get settingsAlerts => _pick('التنبيهات', 'Notifications');
  String get settingsApp => _pick('التطبيق', 'App');
  String get appLanguage => _pick('لغة التطبيق', 'App language');
  String get darkShelfNote => _pick(
    'رفّ ليلي دايمًا — دي هويته',
    'Raff is always a night shelf — that is its identity',
  );
  String get readerFontSize => _pick('حجم خط القارئ', 'Reader font size');
  String get resultsLanguage => _pick('لغة النتائج', 'Results language');
  String get clearCache => _pick('مسح الكاش', 'Clear cache');
  String get cacheCleared => _pick('الكاش اتمسح ✅', 'Cache cleared ✅');
  String get dailyReminder =>
      _pick('تذكير قراءة يومي', 'Daily reading reminder');
  String get reminderTime => _pick('وقت التذكير', 'Reminder time');
  String get reminderBody => _pick(
    'رفّك مستنيك — كمّل قراءة النهاردة 📚',
    'Your shelf is waiting — keep reading today 📚',
  );
  String get reminderPermissionDenied => _pick(
    'الإشعارات مقفولة من إعدادات الجهاز، فعّلها عشان التذكير يوصلك.',
    'Notifications are off in device settings — enable them for reminders.',
  );
  String get readerTitle => _pick('القارئ', 'Reader');
  String get openPreviewExternal =>
      _pick('افتح المعاينة في المتصفح', 'Open preview in browser');
  String get readerHonestNote => _pick(
    'المعاينة اللي فوق جاية من Google Books وبتتعرض جوه رفّ. توفرها وعدد صفحاتها بيحدده الناشر، فممكن كتاب يبقى من غير معاينة أصلًا.',
    'The preview above comes from Google Books, shown inside Raff. '
        'Availability and page count are set by the publisher, so some '
        'books have no preview at all.',
  );
  String get previewLoading => _pick('بنحمّل المعاينة…', 'Loading preview…');
  String get previewFailed => _pick(
    'المعاينة ما حمّلتش جوه التطبيق. جرّب تاني أو افتحها في المتصفح.',
    'The preview did not load in-app. Retry, or open it in the browser.',
  );
  String get previewUnavailable => _pick(
    'مفيش معاينة متاحة للكتاب ده من Google Books.',
    'No preview is available for this book from Google Books.',
  );
  String get retryPreview => _pick('حاول تاني', 'Retry');
  String get noDescription => _pick(
    'مفيش وصف متاح للكتاب ده من Google Books.',
    'No description is available for this book from Google Books.',
  );
  String get bookOfTheDay => _pick('كتاب اليوم', 'Book of the day');
  String get suggestionsForYou =>
      _pick('مقترحات على ذوق رفّك', 'Suggested for your shelf');
  String get authorBooks => _pick('كتب المؤلف', "Author's books");
  String get shareBook => _pick('شارك الكتاب', 'Share book');
  String get copyShareText => _pick('انسخ نص المشاركة', 'Copy share text');
  String get shareViaWhatsApp => _pick('واتساب', 'WhatsApp');
  String get shareViaEmail => _pick('إيميل', 'Email');
  String get shareAsImage => _pick('شارك كصورة', 'Share as image');
  String get shareImageFailed => _pick(
    'مشاركة الصورة ما اشتغلتش، جرّب نسخ النص.',
    'Image sharing did not work — try copying the text.',
  );
  String shareText(String title, String author, String? link) {
    final by = author.isEmpty ? '' : _pick(' — $author', ' — $author');
    final url = (link == null || link.isEmpty) ? '' : '\n$link';
    return _pick(
      '📚 $title$by\nمن رفّ — رفّك اللي شايل كل كتبك$url',
      '📚 $title$by\nFrom Raff — your shelf, holding all your books$url',
    );
  }

  // Onboarding (first run).
  String get onboardingSkip => _pick('تخطّي', 'Skip');
  String get onboardingNext => _pick('التالي', 'Next');
  String get onboardingStart => _pick('ابدأ القراءة', 'Start reading');
  String get onboarding1Title =>
      _pick('رفّك اللي شايل كل كتبك', 'Your shelf, holding all your books');
  String get onboarding1Body => _pick(
    'تصفّح كتب مجانية حقيقية من Google Books بتصنيفات جاهزة وبحث متقدم.',
    'Browse real free books from Google Books with ready categories and advanced search.',
  );
  String get onboarding2Title =>
      _pick('رتّب قراءتك على ذوقك', 'Organize reading your way');
  String get onboarding2Body => _pick(
    'رفوف بأسماء من اختيارك، ملاحظات وتقييم شخصي، وتقدم قراءة وهدف سنوي.',
    'Shelves you name, notes and personal ratings, reading progress and a yearly goal.',
  );
  String get onboarding3Title =>
      _pick('اقرأ جوه التطبيق', 'Read inside the app');
  String get onboarding3Body => _pick(
    'معاينة الكتاب بتتعرض جوه رفّ لما الناشر يسمح، ورفّك محفوظ على جهازك ويشتغل من غير نت.',
    'Book previews show inside Raff when the publisher allows, and your shelf stays on your device and works offline.',
  );

  // Library search & sort.
  String get librarySearchHint => _pick('دوّر في رفّك…', 'Search your shelf…');
  String get sortLibrary => _pick('ترتيب', 'Sort');
  String get sortRecent => _pick('الأحدث فتحًا', 'Recently opened');
  String get sortTitle => _pick('العنوان أ–ي', 'Title A–Z');
  String get sortRating => _pick('تقييمي', 'My rating');
  String get sortProgress => _pick('تقدم القراءة', 'Reading progress');
  String get librarySearchEmpty => _pick(
    'مفيش كتاب على رفّك بيطابق بحثك.',
    'No book on your shelf matches your search.',
  );

  // Settings: about / privacy / support / reset.
  String get aboutRaff => _pick('عن رفّ', 'About Raff');
  String versionLabel(String version) =>
      _pick('الإصدار $version', 'Version $version');
  String get privacyTitle => _pick('الخصوصية', 'Privacy');
  String get privacyPolicySubtitle =>
      _pick('اقرأ سياسة الخصوصية كاملة', 'Read the full privacy policy');
  String get privacyBody => _pick(
    'رفّك وملاحظاتك وتقدمك محفوظة على جهازك، والحساب اختياري: لو سجّلت دخول بتتزامن نسخة من رفّك لحسابك بس عشان توصله من أجهزتك، وتقدر تحذف الحساب والنسخة دي في أي وقت. لو نشرت تقييمًا لكتاب، تقييمك والاسم اللي اخترته بيظهروا علنًا لقرّاء رفّ وتقدر تحذفه في أي وقت. الكتب وبياناتها من Google Books، والأغلفة ممكن تتحسّن من Open Library، والكلاسيكيات كاملة النص من Project Gutenberg، وكل ده بيحتاج نت. متابعة الأعطال والتحديثات عن بُعد بتشتغل بس لو المطوّر فعّلها بمفاتيحه.',
    'Your shelf, notes and progress live on your device, and an account is optional: if you sign in, a copy of your shelf syncs to your account only so your devices can reach it, and you can delete the account and that copy anytime. If you publish a book review, your review and chosen name are shown publicly to Raff readers and you can delete it anytime. Books and data come from Google Books, covers may be enriched by Open Library, and full-text classics come from Project Gutenberg; all need internet. Crash reporting and remote updates run only if the developer enabled them with his keys.',
  );
  String get supportTitle => _pick('الدعم', 'Support');
  String get supportBody => _pick(
    'لقيت مشكلة أو عندك اقتراح؟ افتح بلاغ على GitHub وهنشوفه.',
    'Found a problem or have a suggestion? Open an issue on GitHub.',
  );
  String get resetData => _pick('مسح كل بياناتي', 'Erase all my data');
  String get resetDataConfirmTitle => _pick('متأكد؟', 'Are you sure?');
  String get resetDataConfirmBody => _pick(
    'هيتمسح رفّك ورفوفك وملاحظاتك وتقدمك وهدفك من الجهاز نهائيًا. اعمل نسخة احتياطية الأول لو عايز ترجعهم.',
    'Your shelf, shelves, notes, progress and goal will be permanently erased from this device. Export a backup first if you want them back.',
  );
  String get dataErased => _pick('بياناتك اتمسحت ✅', 'Your data was erased ✅');
  String reminderContinueBody(String title) =>
      _pick('كمّل «$title» النهاردة 📚', 'Continue "$title" today 📚');
  String get readerBookmarks => _pick('علاماتي', 'My bookmarks');
  String get addBookmark => _pick('علّم الصفحة دي', 'Bookmark this page');
  String bookmarkPage(int page) => _pick('صفحة $page', 'Page $page');
  String get noBookmarks => _pick(
    'لسه مفيش علامات. علّم صفحة عشان ترجعلها بسرعة.',
    'No bookmarks yet. Mark a page to jump back to it.',
  );
  String sessionMinutes(int minutes) =>
      _pick('جلسة القراءة: $minutes دقيقة', 'Reading session: $minutes min');

  // Reader pro: settings, highlights & notes, export.
  String get readerSettings => _pick('إعدادات القراءة', 'Reading settings');
  String get readerLineSpacingLabel => _pick('تباعد السطور', 'Line spacing');
  String get spacingCompact => _pick('مضغوط', 'Compact');
  String get spacingNormal => _pick('عادي', 'Normal');
  String get spacingRelaxed => _pick('واسع', 'Relaxed');
  String get readerSettingsNote => _pick(
    'الإعدادات دي بتتطبق على نص رفّ (الوصف وعلاماتك وملاحظاتك). معاينة Google Books بتعرض صفحاتها بشكلها هي ومش بتتغير من هنا.',
    'These settings style Raff\'s own text (description, your highlights and notes). The Google Books preview renders its pages its own way and cannot be re-styled from here.',
  );
  String get readerHighlights =>
      _pick('علاماتي وملاحظاتي', 'My highlights & notes');
  String get addHighlight => _pick('علّم واكتب ملاحظة', 'Highlight & note');
  String get editHighlight => _pick('عدّل العلامة', 'Edit highlight');
  String get highlightPageLabel => _pick('رقم الصفحة', 'Page number');
  String get highlightQuoteLabel =>
      _pick('الاقتباس (انسخه من الصفحة)', 'Quote (copy it from the page)');
  String get highlightQuoteHint =>
      _pick('الصق هنا الجملة اللي عجبتك…', 'Paste the line you loved here…');
  String get highlightNoteLabel => _pick('ملاحظتك', 'Your note');
  String get highlightNoteHint =>
      _pick('إيه اللي خلّى الصفحة دي مهمة؟', 'What made this page matter?');
  String get highlightColorLabel => _pick('لون العلامة', 'Highlight colour');
  String get highlightInvalid => _pick(
    'اكتب اقتباس أو ملاحظة على الأقل، وراجع رقم الصفحة.',
    'Write a quote or a note at least, and check the page number.',
  );
  String get highlightSaved => _pick('اتحفظت ✅', 'Saved ✅');
  String get deleteHighlight => _pick('احذف العلامة', 'Delete highlight');
  String get noHighlights => _pick(
    'لسه مفيش علامات على الكتاب ده. وانت بتقرأ، علّم الصفحة واكتب اللي لمسك فيها.',
    'No highlights on this book yet. While reading, mark a page and write what touched you.',
  );
  String get exportHighlights => _pick('صدّر علاماتي', 'Export my highlights');
  String get copyHighlights => _pick('انسخ العلامات', 'Copy highlights');
  String get highlightsCopied =>
      _pick('علاماتك اتنسخت ✅', 'Highlights copied ✅');
  String get readerPositionNote => _pick(
    'مكانك في القراءة بيتحفظ على جهازك، ولو مسجّل دخول بيتزامن مع علاماتك وملاحظاتك على أجهزتك.',
    'Your reading position is saved on this device, and when signed in it syncs with your highlights and notes across your devices.',
  );
  String get addToShelfToTrack => _pick(
    'حط الكتاب على رفّك عشان نحفظ مكانك وتقدمك.',
    'Put the book on your shelf so we can save your place and progress.',
  );

  // Remote Config gates (maintenance / force update).
  String get maintenanceTitle =>
      _pick('الرفّ بيترتّب دلوقتي', 'The shelf is being tidied up');
  String get maintenanceBody => _pick(
    'بنعمل صيانة سريعة على رفّ، ارجع كمان شوية وهتلاقي كل كتبك مكانها.',
    'We are doing quick maintenance on Raff. '
        'Come back in a little while — your books will be right here.',
  );
  String get forceUpdateTitle =>
      _pick('في نسخة أحدث من رفّ', 'A newer Raff is waiting');
  String get forceUpdateBody => _pick(
    'النسخة اللي معاك بقت قديمة ومش مدعومة. حدّث التطبيق عشان تكمّل قراءة.',
    'This version is no longer supported. '
        'Please update the app to keep reading.',
  );

  // Optional account + cloud sync (guest-first).
  String get accountTitle => _pick('حسابك والمزامنة', 'Your account & sync');
  String get accountGuestBody => _pick(
    'رفّ شغال بالكامل من غير حساب. لو عملت حساب، رفّك ورفوفك وملاحظاتك وتقدمك هيتزامنوا على أجهزتك.',
    'Raff works fully without an account. With one, your shelf, shelves, notes and progress sync across your devices.',
  );
  String get accountUnavailable => _pick(
    'المزامنة لسه مش مفعّلة في النسخة دي. رفّك محفوظ على جهازك وشغال عادي.',
    'Sync is not enabled in this build yet. Your shelf stays on your device and works as usual.',
  );
  String get emailLabel => _pick('البريد الإلكتروني', 'Email');
  String get passwordLabel => _pick('كلمة السر', 'Password');
  String get signIn => _pick('تسجيل الدخول', 'Sign in');
  String get signUp => _pick('إنشاء حساب', 'Create account');
  String get signOut => _pick('تسجيل الخروج', 'Sign out');
  String get syncNow => _pick('زامن دلوقتي', 'Sync now');
  String get syncDone => _pick('اتزامن ✅', 'Synced ✅');
  String get syncFailed => _pick(
    'المزامنة ما كملتش. اتأكد من النت وحاول تاني، رفّك على جهازك زي ما هو.',
    'Sync did not finish. Check your connection and retry — your on-device shelf is unchanged.',
  );
  String signedInAs(String email) =>
      _pick('مسجّل دخول بـ $email', 'Signed in as $email');
  String get deleteAccount => _pick('حذف الحساب', 'Delete account');
  String get deleteAccountBody => _pick(
    'هيتمسح حسابك ونسخة رفّك المتزامنة نهائيًا. اللي على جهازك هيفضل زي ما هو.',
    'Your account and synced shelf copy will be permanently deleted. What is on this device stays.',
  );
  String get accountDeleted => _pick('الحساب اتمسح ✅', 'Account deleted ✅');
  String authError(String key) {
    switch (key) {
      case 'invalid-email':
        return _pick(
          'البريد الإلكتروني مش مظبوط.',
          'That email looks invalid.',
        );
      case 'weak-password':
        return _pick(
          'كلمة السر ضعيفة، خليها ٦ حروف أو أكتر.',
          'Password is too weak — use at least 6 characters.',
        );
      case 'email-in-use':
        return _pick(
          'البريد ده له حساب أصلًا، سجّل دخول.',
          'That email already has an account — sign in instead.',
        );
      case 'wrong-credentials':
        return _pick(
          'البريد أو كلمة السر مش مظبوطين.',
          'Email or password is incorrect.',
        );
      case 'network':
        return _pick(
          'مفيش اتصال. اتأكد من النت وحاول تاني.',
          'No connection. Check the internet and retry.',
        );
      case 'requires-recent-login':
        return _pick(
          'سجّل خروج ودخول تاني الأول، وبعدين احذف الحساب.',
          'Sign out and back in first, then delete the account.',
        );
      case 'unavailable':
        return accountUnavailable;
      default:
        return _pick(
          'حصلت مشكلة، حاول تاني.',
          'Something went wrong — please retry.',
        );
    }
  }

  // Offline downloads (legitimately free copies only).
  String get downloadsTitle => _pick('تنزيلاتي', 'My downloads');
  String get downloadOffline =>
      _pick('نزّله للقراءة من غير نت', 'Download for offline reading');
  String get downloadUnavailable => _pick(
    'مفيش نسخة مجانية قابلة للتنزيل للكتاب ده من Google Books.',
    'Google Books offers no free downloadable copy of this book.',
  );
  String get downloading => _pick('بننزّل…', 'Downloading…');
  String get downloadDone => _pick('اتنزّل ✅', 'Downloaded ✅');
  String get downloadFailed => _pick(
    'التنزيل ما كملش. اتأكد من النت وحاول تاني.',
    'Download did not finish. Check your connection and retry.',
  );
  String get downloadFailedUnavailable => _pick(
    'Google Books مش بيقدّم الملف ده للتنزيل دلوقتي. جرّب كتاب تاني أو حاول بعدين.',
    'Google Books is not serving this file for download right now. Try another book or retry later.',
  );
  String get downloadFailedInvalid => _pick(
    'اللي وصل مش ملف كتاب صالح، فما حفظناهوش. حاول تاني بعد شوية.',
    'What arrived was not a valid book file, so it was not saved. Please retry later.',
  );
  String get downloadedBadge => _pick('منزّل على جهازك', 'On your device');
  String get openDownload => _pick('افتح النسخة', 'Open copy');
  String get deleteDownload => _pick('احذف النسخة', 'Delete copy');
  String get downloadsEmpty => _pick(
    'لسه مفيش تنزيلات. الكتب المجانية المتاحة للتنزيل هتلاقي زرها في صفحة الكتاب.',
    'No downloads yet. Books with a free downloadable copy show the button on their page.',
  );
  String downloadsStorage(String size) =>
      _pick('المساحة المستخدمة: $size', 'Storage used: $size');

  // Real reviews & ratings (Firestore, signed-in writers, public read).
  String get reviewsTitle => _pick('تقييمات القرّاء', 'Reader reviews');
  String get reviewsEmpty => _pick(
    'لسه مفيش تقييمات حقيقية للكتاب ده. أول تقييم ممكن يكون تقييمك.',
    'No real reviews for this book yet. Yours could be the first.',
  );
  String get reviewsUnavailable => _pick(
    'التقييمات لسه مش مفعّلة في النسخة دي.',
    'Reviews are not enabled in this build yet.',
  );
  String get reviewsLoadFailed => _pick(
    'معرفناش نحمّل التقييمات دلوقتي. اتأكد من النت وحاول تاني.',
    'Could not load reviews right now. Check your connection and retry.',
  );
  String reviewsCount(int count) => _pick(
    count == 1 ? 'تقييم حقيقي واحد' : '$count تقييم حقيقي',
    count == 1 ? '1 real review' : '$count real reviews',
  );
  String get reviewsSignInPrompt => _pick(
    'سجّل دخول عشان تقيّم الكتاب وتكتب رأيك. التقييمات اللي هنا حقيقية من قرّاء رفّ.',
    'Sign in to rate this book and write your review. The reviews here are real ones from Raff readers.',
  );
  String get reviewsGoSignIn => _pick('تسجيل الدخول', 'Sign in');
  String get yourReview => _pick('تقييمك', 'Your review');
  String get reviewNameLabel =>
      _pick('اسمك اللي هيظهر مع التقييم', 'Name shown with your review');
  String get reviewTextLabel => _pick('رأيك في الكتاب', 'Your review');
  String get reviewTextHint =>
      _pick('إيه اللي عجبك أو ما عجبكش؟', 'What did you love, or not?');
  String get reviewSave => _pick('انشر تقييمي', 'Publish my review');
  String get reviewUpdate => _pick('حدّث تقييمي', 'Update my review');
  String get reviewDelete => _pick('احذف تقييمي', 'Delete my review');
  String get reviewSaved =>
      _pick('تقييمك اتنشر ✅', 'Your review is published ✅');
  String get reviewDeleted => _pick('تقييمك اتحذف', 'Your review was deleted');
  String get reviewInvalid => _pick(
    'اختار عدد النجوم واكتب اسمك اللي هيظهر.',
    'Pick a star rating and write the name to show.',
  );
  String get reviewFailed => _pick(
    'ما كملتش. اتأكد من النت وحاول تاني.',
    'That did not go through. Check your connection and retry.',
  );
  String get reviewReport => _pick('بلّغ عن التقييم', 'Report review');
  String get reviewReportReason => _pick('سبب البلاغ', 'Reason for reporting');
  String get reviewReportSend => _pick('ابعت البلاغ', 'Send report');
  String get reviewReported =>
      _pick('بلاغك وصل، شكرًا ✅', 'Your report was sent — thank you ✅');
  String get reviewPublicNote => _pick(
    'تقييمك واسمك اللي اخترته هيظهروا لكل قرّاء رفّ، وتقدر تعدّلهم أو تحذفهم في أي وقت.',
    'Your review and chosen name will be visible to all Raff readers; you can edit or delete them anytime.',
  );

  // ISBN scan / manual entry.
  String get isbnScanTitle => _pick('امسح الرقم الدولي', 'Scan ISBN');
  String get isbnScanHint => _pick(
    'وجّه الكاميرا للباركود اللي على ضهر الكتاب.',
    'Point the camera at the barcode on the back of the book.',
  );
  String get isbnManualLabel =>
      _pick('أو اكتب الرقم بنفسك', 'Or type the ISBN yourself');
  String get isbnLookup => _pick('دوّر على الكتاب', 'Find the book');
  String get isbnInvalid => _pick(
    'الرقم ده مش رقم دولي صحيح. راجعه وحاول تاني.',
    'That is not a valid ISBN. Check it and retry.',
  );
  String get isbnNotFound => _pick(
    'ما لقيناش كتاب بالرقم ده في Google Books.',
    'No book with that ISBN was found on Google Books.',
  );
  String get isbnCameraDenied => _pick(
    'الكاميرا مقفولة. فعّلها من إعدادات الجهاز أو اكتب الرقم بنفسك تحت.',
    'Camera is off. Enable it in device settings, or type the ISBN below.',
  );
  // Insights / challenges / import.
  String get insightsTitle => _pick('تحدياتي وإحصائياتي', 'Challenges & stats');
  String get monthlyChallenge => _pick('تحدي الشهر', 'Monthly challenge');
  String get yearlyChallenge => _pick('تحدي السنة', 'Yearly challenge');
  String get badgesTitle => _pick('شاراتي', 'My badges');
  String get yearInBooks => _pick('حصاد السنة', 'Year in books');
  String get shareYear => _pick('شارك حصادك', 'Share your year');
  String get pagesReadLabel => _pick('صفحة قرأتها', 'pages read');
  String get minutesEstimate =>
      _pick('دقيقة قراءة (تقدير)', 'reading minutes (estimate)');
  String get topAuthors =>
      _pick('أكتر مؤلفين على رفّي', 'Top authors on my shelf');
  String get topCategories => _pick('أكتر تصنيفات', 'Top categories');
  String get goodreadsImport =>
      _pick('استيراد من جودريدز', 'Import from Goodreads');
  String get goodreadsHint => _pick(
    'اختار ملف التصدير من جودريدز وهنضيف كتبك لرفّك.',
    'Pick your Goodreads export file and we add your books to your shelf.',
  );
  String importReport(int added, int skipped, int unmatched) => _pick(
    'اتضاف $added كتاب، اتخطى $skipped، و$unmatched من غير رقم دولي.',
    'Added $added books, skipped $skipped, $unmatched without ISBN.',
  );
  String badgeName(String id) => switch (id) {
    'first' => _pick('أول كتاب على الرفّ', 'First book shelved'),
    'finished1' => _pick('خلّصت أول كتاب', 'First finish'),
    'finished10' => _pick('١٠ كتب مخلّصة', '10 finished'),
    'streak7' => _pick('سلسلة ٧ أيام', '7-day streak'),
    'streak30' => _pick('سلسلة ٣٠ يوم', '30-day streak'),
    'arabic5' => _pick('قارئ عربي', 'Arabic reader'),
    'explorer' => _pick('مستكشف تصنيفات', 'Category explorer'),
    'challenge' => _pick('بطل التحدي السنوي', 'Yearly challenge champion'),
    'pages1000' => _pick('١٠٠٠ صفحة', '1,000 pages'),
    _ => id,
  };
  String get quoteOfDay => _pick('اقتباس اليوم', 'Quote of the day');
  String get quoteEnable =>
      _pick('فعّل اقتباس يومي الساعة ٩ الصبح', 'Enable daily quote at 9 AM');
  String get quoteDisable =>
      _pick('اقفل الاقتباس اليومي', 'Turn off daily quote');
  String get widgetUpdate =>
      _pick('حدّث ويدجت الشاشة الرئيسية', 'Update home-screen widget');
  String get listenAloud => _pick('اسمعه صوتيًا', 'Listen aloud');
  String get stopListening => _pick('وقف الصوت', 'Stop audio');
}
