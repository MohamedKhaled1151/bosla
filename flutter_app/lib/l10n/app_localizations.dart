import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Bosla'**
  String get appName;

  /// No description provided for @appTagline.
  ///
  /// In en, this message translates to:
  /// **'Plan Around Reality'**
  String get appTagline;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @planner.
  ///
  /// In en, this message translates to:
  /// **'Planner'**
  String get planner;

  /// No description provided for @tasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get tasks;

  /// No description provided for @insights.
  ///
  /// In en, this message translates to:
  /// **'Insights'**
  String get insights;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @activities.
  ///
  /// In en, this message translates to:
  /// **'Activities'**
  String get activities;

  /// No description provided for @goals.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get goals;

  /// No description provided for @focus.
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get focus;

  /// No description provided for @sessions.
  ///
  /// In en, this message translates to:
  /// **'Sessions'**
  String get sessions;

  /// No description provided for @analytics.
  ///
  /// In en, this message translates to:
  /// **'Analytics'**
  String get analytics;

  /// No description provided for @calendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get calendar;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @continueText.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueText;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get getStarted;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try Again'**
  String get retry;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// No description provided for @success.
  ///
  /// In en, this message translates to:
  /// **'Success'**
  String get success;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get login;

  /// No description provided for @register.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get register;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get logout;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email Address'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get confirmPassword;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot Password?'**
  String get forgotPassword;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get fullName;

  /// No description provided for @verificationCode.
  ///
  /// In en, this message translates to:
  /// **'Verification Code'**
  String get verificationCode;

  /// No description provided for @startFocus.
  ///
  /// In en, this message translates to:
  /// **'Start Focus Session'**
  String get startFocus;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resume;

  /// No description provided for @stop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stop;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @thisWeek.
  ///
  /// In en, this message translates to:
  /// **'This Week'**
  String get thisWeek;

  /// No description provided for @dailyTarget.
  ///
  /// In en, this message translates to:
  /// **'Daily Target'**
  String get dailyTarget;

  /// No description provided for @trackedTime.
  ///
  /// In en, this message translates to:
  /// **'Tracked Time'**
  String get trackedTime;

  /// No description provided for @noInternet.
  ///
  /// In en, this message translates to:
  /// **'No Internet Connection'**
  String get noInternet;

  /// No description provided for @somethingWentWrong.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get somethingWentWrong;

  /// No description provided for @noData.
  ///
  /// In en, this message translates to:
  /// **'No data available'**
  String get noData;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @darkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark Mode'**
  String get darkMode;

  /// No description provided for @lightMode.
  ///
  /// In en, this message translates to:
  /// **'Light Mode'**
  String get lightMode;

  /// No description provided for @systemMode.
  ///
  /// In en, this message translates to:
  /// **'System Default'**
  String get systemMode;

  /// No description provided for @analyticsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Understand where your time goes.'**
  String get analyticsSubtitle;

  /// No description provided for @lastSevenDays.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get lastSevenDays;

  /// No description provided for @dailyAverage.
  ///
  /// In en, this message translates to:
  /// **'Daily average'**
  String get dailyAverage;

  /// No description provided for @weeklyActivity.
  ///
  /// In en, this message translates to:
  /// **'Weekly activity'**
  String get weeklyActivity;

  /// No description provided for @achievements.
  ///
  /// In en, this message translates to:
  /// **'Your achievements'**
  String get achievements;

  /// No description provided for @tasksCompleted.
  ///
  /// In en, this message translates to:
  /// **'Tasks completed'**
  String get tasksCompleted;

  /// No description provided for @goalsCompleted.
  ///
  /// In en, this message translates to:
  /// **'Goals completed'**
  String get goalsCompleted;

  /// No description provided for @topActivity.
  ///
  /// In en, this message translates to:
  /// **'Top activity'**
  String get topActivity;

  /// No description provided for @timeDistribution.
  ///
  /// In en, this message translates to:
  /// **'Time distribution'**
  String get timeDistribution;

  /// No description provided for @aiInsightsTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Insights'**
  String get aiInsightsTitle;

  /// No description provided for @aiInsightsDescription.
  ///
  /// In en, this message translates to:
  /// **'Discover patterns and improve your planning.'**
  String get aiInsightsDescription;

  /// No description provided for @exploreAiInsights.
  ///
  /// In en, this message translates to:
  /// **'Explore AI Insights'**
  String get exploreAiInsights;

  /// No description provided for @completedSessionDetails.
  ///
  /// In en, this message translates to:
  /// **'Completed sessions, excluding pauses.'**
  String get completedSessionDetails;

  /// No description provided for @dailyCapacityTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily Capacity'**
  String get dailyCapacityTitle;

  /// No description provided for @capacityTarget.
  ///
  /// In en, this message translates to:
  /// **'of {value} daily target'**
  String capacityTarget(String value);

  /// No description provided for @noCapacityTarget.
  ///
  /// In en, this message translates to:
  /// **'No daily target configured'**
  String get noCapacityTarget;

  /// No description provided for @capacityUsed.
  ///
  /// In en, this message translates to:
  /// **'{value} used'**
  String capacityUsed(String value);

  /// No description provided for @capacityRemaining.
  ///
  /// In en, this message translates to:
  /// **'{value} remaining'**
  String capacityRemaining(String value);

  /// No description provided for @capacityExceeded.
  ///
  /// In en, this message translates to:
  /// **'{value} above target'**
  String capacityExceeded(String value);

  /// No description provided for @configureCapacity.
  ///
  /// In en, this message translates to:
  /// **'Set your daily target in Planning Preferences.'**
  String get configureCapacity;

  /// No description provided for @plannedActualTitle.
  ///
  /// In en, this message translates to:
  /// **'Planned vs Actual'**
  String get plannedActualTitle;

  /// No description provided for @activatePlanComparison.
  ///
  /// In en, this message translates to:
  /// **'Activate a plan for the selected period to compare your time.'**
  String get activatePlanComparison;

  /// No description provided for @selectedPlanLabel.
  ///
  /// In en, this message translates to:
  /// **'Selected plan'**
  String get selectedPlanLabel;

  /// No description provided for @plannedTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Planned time'**
  String get plannedTimeLabel;

  /// No description provided for @actualTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Actual tracked time'**
  String get actualTimeLabel;

  /// No description provided for @noTimeDifference.
  ///
  /// In en, this message translates to:
  /// **'No time difference'**
  String get noTimeDifference;

  /// No description provided for @moreThanPlanned.
  ///
  /// In en, this message translates to:
  /// **'{value} more than planned'**
  String moreThanPlanned(String value);

  /// No description provided for @lessThanPlanned.
  ///
  /// In en, this message translates to:
  /// **'{value} less than planned'**
  String lessThanPlanned(String value);

  /// No description provided for @noScheduledWork.
  ///
  /// In en, this message translates to:
  /// **'No scheduled work time.'**
  String get noScheduledWork;

  /// No description provided for @percentageOfPlan.
  ///
  /// In en, this message translates to:
  /// **'{value} of planned duration'**
  String percentageOfPlan(String value);

  /// No description provided for @planningComparisonNote.
  ///
  /// In en, this message translates to:
  /// **'Compares scheduled work with tracked sessions during matching dates.'**
  String get planningComparisonNote;

  /// No description provided for @planningLoadError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load planning data.'**
  String get planningLoadError;

  /// No description provided for @capacityLoadError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load daily capacity.'**
  String get capacityLoadError;

  /// No description provided for @totalTrackedTime.
  ///
  /// In en, this message translates to:
  /// **'Total tracked time'**
  String get totalTrackedTime;

  /// No description provided for @completeSessionHint.
  ///
  /// In en, this message translates to:
  /// **'Complete a session to see your time here.'**
  String get completeSessionHint;

  /// No description provided for @shareReport.
  ///
  /// In en, this message translates to:
  /// **'Share productivity report'**
  String get shareReport;

  /// No description provided for @shareReportError.
  ///
  /// In en, this message translates to:
  /// **'Unable to open the sharing menu.'**
  String get shareReportError;

  /// No description provided for @productivityReport.
  ///
  /// In en, this message translates to:
  /// **'Productivity Report'**
  String get productivityReport;

  /// No description provided for @completedSessionsLabel.
  ///
  /// In en, this message translates to:
  /// **'Completed sessions'**
  String get completedSessionsLabel;

  /// No description provided for @durationHours.
  ///
  /// In en, this message translates to:
  /// **'{value}h'**
  String durationHours(String value);

  /// No description provided for @durationMinutes.
  ///
  /// In en, this message translates to:
  /// **'{value}m'**
  String durationMinutes(String value);

  /// No description provided for @durationSeconds.
  ///
  /// In en, this message translates to:
  /// **'{value}s'**
  String durationSeconds(String value);

  /// No description provided for @metricPercent.
  ///
  /// In en, this message translates to:
  /// **'{value}%'**
  String metricPercent(String value);

  /// No description provided for @studioTitle.
  ///
  /// In en, this message translates to:
  /// **'Bosla Studio'**
  String get studioTitle;

  /// No description provided for @studioWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Your workspace'**
  String get studioWorkspace;

  /// No description provided for @studioSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage projects, clients and billable time.'**
  String get studioSubtitle;

  /// No description provided for @studioProjects.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get studioProjects;

  /// No description provided for @studioNewProject.
  ///
  /// In en, this message translates to:
  /// **'New project'**
  String get studioNewProject;

  /// No description provided for @studioEditProject.
  ///
  /// In en, this message translates to:
  /// **'Edit project'**
  String get studioEditProject;

  /// No description provided for @studioProjectDetails.
  ///
  /// In en, this message translates to:
  /// **'Project details'**
  String get studioProjectDetails;

  /// No description provided for @studioProjectName.
  ///
  /// In en, this message translates to:
  /// **'Project name'**
  String get studioProjectName;

  /// No description provided for @studioClientName.
  ///
  /// In en, this message translates to:
  /// **'Client name'**
  String get studioClientName;

  /// No description provided for @studioLinkedActivity.
  ///
  /// In en, this message translates to:
  /// **'Linked activity'**
  String get studioLinkedActivity;

  /// No description provided for @studioActivityHint.
  ///
  /// In en, this message translates to:
  /// **'All completed sessions for this activity are included.'**
  String get studioActivityHint;

  /// No description provided for @studioHourly.
  ///
  /// In en, this message translates to:
  /// **'Hourly'**
  String get studioHourly;

  /// No description provided for @studioFixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed price'**
  String get studioFixed;

  /// No description provided for @studioHourlyRate.
  ///
  /// In en, this message translates to:
  /// **'Hourly rate'**
  String get studioHourlyRate;

  /// No description provided for @studioFixedPrice.
  ///
  /// In en, this message translates to:
  /// **'Project price'**
  String get studioFixedPrice;

  /// No description provided for @studioBilling.
  ///
  /// In en, this message translates to:
  /// **'Billing method'**
  String get studioBilling;

  /// No description provided for @studioCurrency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get studioCurrency;

  /// No description provided for @studioTrackedTime.
  ///
  /// In en, this message translates to:
  /// **'Tracked work time'**
  String get studioTrackedTime;

  /// No description provided for @studioProjectValue.
  ///
  /// In en, this message translates to:
  /// **'Project value'**
  String get studioProjectValue;

  /// No description provided for @studioReceived.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get studioReceived;

  /// No description provided for @studioRemaining.
  ///
  /// In en, this message translates to:
  /// **'Outstanding'**
  String get studioRemaining;

  /// No description provided for @studioFinancialOverview.
  ///
  /// In en, this message translates to:
  /// **'Financial overview'**
  String get studioFinancialOverview;

  /// No description provided for @studioEffectiveRate.
  ///
  /// In en, this message translates to:
  /// **'Effective hourly rate'**
  String get studioEffectiveRate;

  /// No description provided for @studioUpdatePayment.
  ///
  /// In en, this message translates to:
  /// **'Update payment'**
  String get studioUpdatePayment;

  /// No description provided for @studioPaymentHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the total amount received from the client so far.'**
  String get studioPaymentHint;

  /// No description provided for @studioActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get studioActive;

  /// No description provided for @studioArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get studioArchived;

  /// No description provided for @studioArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive project'**
  String get studioArchive;

  /// No description provided for @studioRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore project'**
  String get studioRestore;

  /// No description provided for @studioArchiveHint.
  ///
  /// In en, this message translates to:
  /// **'Archiving does not stop time tracking.'**
  String get studioArchiveHint;

  /// No description provided for @studioStartWork.
  ///
  /// In en, this message translates to:
  /// **'Start working'**
  String get studioStartWork;

  /// No description provided for @studioRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required.'**
  String get studioRequired;

  /// No description provided for @studioInvalidAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid amount.'**
  String get studioInvalidAmount;

  /// No description provided for @studioActivityConflict.
  ///
  /// In en, this message translates to:
  /// **'This activity is already linked.'**
  String get studioActivityConflict;

  /// No description provided for @studioLockedPricing.
  ///
  /// In en, this message translates to:
  /// **'Pricing and currency are fixed after creation.'**
  String get studioLockedPricing;

  /// No description provided for @studioSaveError.
  ///
  /// In en, this message translates to:
  /// **'Unable to save the project.'**
  String get studioSaveError;

  /// No description provided for @studioLoadError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load projects.'**
  String get studioLoadError;

  /// No description provided for @studioProjectNotFound.
  ///
  /// In en, this message translates to:
  /// **'Project not found.'**
  String get studioProjectNotFound;

  /// No description provided for @studioNeedActivity.
  ///
  /// In en, this message translates to:
  /// **'You need an available activity'**
  String get studioNeedActivity;

  /// No description provided for @studioCreateActivityHint.
  ///
  /// In en, this message translates to:
  /// **'Create a dedicated activity first.'**
  String get studioCreateActivityHint;

  /// No description provided for @studioNoProjects.
  ///
  /// In en, this message translates to:
  /// **'No projects'**
  String get studioNoProjects;

  /// No description provided for @studioNoArchived.
  ///
  /// In en, this message translates to:
  /// **'No archived projects.'**
  String get studioNoArchived;

  /// No description provided for @studioEmptyDescription.
  ///
  /// In en, this message translates to:
  /// **'Create your first project and start tracking.'**
  String get studioEmptyDescription;

  /// No description provided for @studioShareReport.
  ///
  /// In en, this message translates to:
  /// **'Share work report'**
  String get studioShareReport;

  /// No description provided for @studioReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Work report'**
  String get studioReportTitle;

  /// No description provided for @studioReportFooter.
  ///
  /// In en, this message translates to:
  /// **'Prepared with Bosla Studio'**
  String get studioReportFooter;

  /// No description provided for @studioShareError.
  ///
  /// In en, this message translates to:
  /// **'Unable to share the report.'**
  String get studioShareError;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
