// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'بوصلة';

  @override
  String get appTagline => 'خطط وفق واقعك';

  @override
  String get home => 'الرئيسية';

  @override
  String get planner => 'التخطيط';

  @override
  String get tasks => 'المهام';

  @override
  String get insights => 'الرؤى';

  @override
  String get more => 'المزيد';

  @override
  String get activities => 'الأنشطة';

  @override
  String get goals => 'الأهداف';

  @override
  String get focus => 'التركيز';

  @override
  String get sessions => 'الجلسات';

  @override
  String get analytics => 'التحليلات';

  @override
  String get calendar => 'التقويم';

  @override
  String get notifications => 'الإشعارات';

  @override
  String get profile => 'الملف الشخصي';

  @override
  String get settings => 'الإعدادات';

  @override
  String get continueText => 'متابعة';

  @override
  String get getStarted => 'ابدأ الآن';

  @override
  String get next => 'التالي';

  @override
  String get skip => 'تخطي';

  @override
  String get back => 'رجوع';

  @override
  String get save => 'حفظ';

  @override
  String get cancel => 'إلغاء';

  @override
  String get confirm => 'تأكيد';

  @override
  String get delete => 'حذف';

  @override
  String get edit => 'تعديل';

  @override
  String get done => 'تم';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get search => 'بحث';

  @override
  String get loading => 'جارٍ التحميل...';

  @override
  String get success => 'تم بنجاح';

  @override
  String get login => 'تسجيل الدخول';

  @override
  String get register => 'إنشاء حساب';

  @override
  String get logout => 'تسجيل الخروج';

  @override
  String get email => 'البريد الإلكتروني';

  @override
  String get password => 'كلمة المرور';

  @override
  String get confirmPassword => 'تأكيد كلمة المرور';

  @override
  String get forgotPassword => 'نسيت كلمة المرور؟';

  @override
  String get fullName => 'الاسم بالكامل';

  @override
  String get verificationCode => 'رمز التحقق';

  @override
  String get startFocus => 'ابدأ جلسة تركيز';

  @override
  String get pause => 'إيقاف مؤقت';

  @override
  String get resume => 'استئناف';

  @override
  String get stop => 'إيقاف';

  @override
  String get today => 'اليوم';

  @override
  String get thisWeek => 'هذا الأسبوع';

  @override
  String get dailyTarget => 'الهدف اليومي';

  @override
  String get trackedTime => 'الوقت المسجل';

  @override
  String get noInternet => 'لا يوجد اتصال بالإنترنت';

  @override
  String get somethingWentWrong => 'حدث خطأ ما';

  @override
  String get noData => 'لا توجد بيانات متاحة';

  @override
  String get language => 'اللغة';

  @override
  String get theme => 'المظهر';

  @override
  String get darkMode => 'الوضع الداكن';

  @override
  String get lightMode => 'الوضع الفاتح';

  @override
  String get systemMode => 'إعدادات النظام';

  @override
  String get analyticsSubtitle => 'افهم أين يذهب وقتك';

  @override
  String get lastSevenDays => 'آخر ٧ أيام';

  @override
  String get dailyAverage => 'المتوسط اليومي';

  @override
  String get weeklyActivity => 'النشاط الأسبوعي';

  @override
  String get achievements => 'إنجازاتك';

  @override
  String get tasksCompleted => 'المهام المكتملة';

  @override
  String get goalsCompleted => 'الأهداف المحققة';

  @override
  String get topActivity => 'أكثر نشاط استغراقا للوقت';

  @override
  String get timeDistribution => 'توزيع الوقت';

  @override
  String get aiInsightsTitle => 'رؤى الذكاء الاصطناعي';

  @override
  String get aiInsightsDescription => 'اكتشف أنماط استخدام وقتك وحسن تخطيطك';

  @override
  String get exploreAiInsights => 'استكشف الرؤى الذكية';

  @override
  String get completedSessionDetails => 'الجلسات المكتملة بعد خصم فترات التوقف';

  @override
  String get dailyCapacityTitle => 'القدرة الإنتاجية اليومية';

  @override
  String capacityTarget(String value) {
    return 'من أصل $value متاحة يوميا';
  }

  @override
  String get noCapacityTarget => 'لم يتم تحديد هدف يومي';

  @override
  String capacityUsed(String value) {
    return 'تم استخدام $value';
  }

  @override
  String capacityRemaining(String value) {
    return 'المتبقي $value';
  }

  @override
  String capacityExceeded(String value) {
    return 'تجاوزت الهدف بمقدار $value';
  }

  @override
  String get configureCapacity => 'حدد هدفك اليومي من إعدادات التخطيط';

  @override
  String get plannedActualTitle => 'الوقت المخطط مقابل الفعلي';

  @override
  String get activatePlanComparison => 'فعل خطة للفترة المحددة لمقارنة وقتك';

  @override
  String get selectedPlanLabel => 'الخطة المختارة';

  @override
  String get plannedTimeLabel => 'الوقت المخطط';

  @override
  String get actualTimeLabel => 'الوقت الفعلي المسجل';

  @override
  String get noTimeDifference => 'لا يوجد فرق في الوقت';

  @override
  String moreThanPlanned(String value) {
    return 'أكثر من المخطط بمقدار $value';
  }

  @override
  String lessThanPlanned(String value) {
    return 'أقل من المخطط بمقدار $value';
  }

  @override
  String get noScheduledWork => 'لا يوجد وقت عمل مجدول';

  @override
  String percentageOfPlan(String value) {
    return '$value من الوقت المخطط';
  }

  @override
  String get planningComparisonNote =>
      'مقارنة الوقت المجدول بالجلسات المسجلة خلال نفس الأيام';

  @override
  String get planningLoadError => 'تعذر تحميل بيانات التخطيط';

  @override
  String get capacityLoadError => 'تعذر تحميل القدرة الإنتاجية';

  @override
  String get totalTrackedTime => 'إجمالي الوقت المسجل';

  @override
  String get completeSessionHint => 'أكمل جلسة لعرض وقتك هنا';

  @override
  String get shareReport => 'مشاركة تقرير الإنتاجية';

  @override
  String get shareReportError => 'تعذر فتح قائمة المشاركة';

  @override
  String get productivityReport => 'تقرير الإنتاجية';

  @override
  String get completedSessionsLabel => 'الجلسات المكتملة';

  @override
  String durationHours(String value) {
    return '$value س';
  }

  @override
  String durationMinutes(String value) {
    return '$value د';
  }

  @override
  String durationSeconds(String value) {
    return '$value ث';
  }

  @override
  String metricPercent(String value) {
    return '$value٪';
  }

  @override
  String get studioTitle => 'بوصلة ستوديو';

  @override
  String get studioWorkspace => 'مساحة عملك';

  @override
  String get studioSubtitle => 'أدر مشاريعك وعملاءك وقيمة وقتك.';

  @override
  String get studioProjects => 'المشاريع';

  @override
  String get studioNewProject => 'مشروع جديد';

  @override
  String get studioEditProject => 'تعديل المشروع';

  @override
  String get studioProjectDetails => 'تفاصيل المشروع';

  @override
  String get studioProjectName => 'اسم المشروع';

  @override
  String get studioClientName => 'اسم العميل';

  @override
  String get studioLinkedActivity => 'النشاط المرتبط';

  @override
  String get studioActivityHint =>
      'يتم احتساب جميع الجلسات المكتملة لهذا النشاط.';

  @override
  String get studioHourly => 'بالساعة';

  @override
  String get studioFixed => 'سعر ثابت';

  @override
  String get studioHourlyRate => 'سعر الساعة';

  @override
  String get studioFixedPrice => 'سعر المشروع';

  @override
  String get studioBilling => 'طريقة الحساب';

  @override
  String get studioCurrency => 'العملة';

  @override
  String get studioTrackedTime => 'وقت العمل المسجل';

  @override
  String get studioProjectValue => 'قيمة المشروع';

  @override
  String get studioReceived => 'المبلغ المستلم';

  @override
  String get studioRemaining => 'المبلغ المتبقي';

  @override
  String get studioFinancialOverview => 'نظرة مالية عامة';

  @override
  String get studioEffectiveRate => 'سعر الساعة الفعلي';

  @override
  String get studioUpdatePayment => 'تحديث المبلغ المستلم';

  @override
  String get studioPaymentHint =>
      'أدخل إجمالي المبلغ المستلم من العميل حتى الآن.';

  @override
  String get studioActive => 'نشطة';

  @override
  String get studioArchived => 'مؤرشفة';

  @override
  String get studioArchive => 'أرشفة المشروع';

  @override
  String get studioRestore => 'استعادة المشروع';

  @override
  String get studioArchiveHint => 'الأرشفة لا توقف تتبع الوقت.';

  @override
  String get studioStartWork => 'ابدأ العمل';

  @override
  String get studioRequired => 'هذا الحقل مطلوب.';

  @override
  String get studioInvalidAmount => 'أدخل مبلغا صحيحا.';

  @override
  String get studioActivityConflict => 'هذا النشاط مرتبط بمشروع آخر.';

  @override
  String get studioLockedPricing =>
      'لا يمكن تغيير السعر والعملة بعد إنشاء المشروع.';

  @override
  String get studioSaveError => 'تعذر حفظ المشروع.';

  @override
  String get studioLoadError => 'تعذر تحميل المشاريع.';

  @override
  String get studioProjectNotFound => 'المشروع غير موجود.';

  @override
  String get studioNeedActivity => 'تحتاج إلى نشاط متاح';

  @override
  String get studioCreateActivityHint => 'أنشئ نشاطا مخصصا للمشروع أولا.';

  @override
  String get studioNoProjects => 'لا توجد مشاريع';

  @override
  String get studioNoArchived => 'لا توجد مشاريع مؤرشفة.';

  @override
  String get studioEmptyDescription => 'أنشئ مشروعك الأول وابدأ تتبع وقتك.';

  @override
  String get studioShareReport => 'مشاركة تقرير العمل';

  @override
  String get studioReportTitle => 'تقرير العمل';

  @override
  String get studioReportFooter => 'تم الإعداد باستخدام بوصلة ستوديو';

  @override
  String get studioShareError => 'تعذرت مشاركة التقرير.';
}
