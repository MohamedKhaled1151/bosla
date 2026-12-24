// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Bosla';

  @override
  String get appTagline => 'Plan Around Reality';

  @override
  String get home => 'Home';

  @override
  String get planner => 'Planner';

  @override
  String get tasks => 'Tasks';

  @override
  String get insights => 'Insights';

  @override
  String get more => 'More';

  @override
  String get activities => 'Activities';

  @override
  String get goals => 'Goals';

  @override
  String get focus => 'Focus';

  @override
  String get sessions => 'Sessions';

  @override
  String get analytics => 'Analytics';

  @override
  String get calendar => 'Calendar';

  @override
  String get notifications => 'Notifications';

  @override
  String get profile => 'Profile';

  @override
  String get settings => 'Settings';

  @override
  String get continueText => 'Continue';

  @override
  String get getStarted => 'Get Started';

  @override
  String get next => 'Next';

  @override
  String get skip => 'Skip';

  @override
  String get back => 'Back';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get confirm => 'Confirm';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get done => 'Done';

  @override
  String get retry => 'Try Again';

  @override
  String get search => 'Search';

  @override
  String get loading => 'Loading...';

  @override
  String get success => 'Success';

  @override
  String get login => 'Sign In';

  @override
  String get register => 'Create Account';

  @override
  String get logout => 'Sign Out';

  @override
  String get email => 'Email Address';

  @override
  String get password => 'Password';

  @override
  String get confirmPassword => 'Confirm Password';

  @override
  String get forgotPassword => 'Forgot Password?';

  @override
  String get fullName => 'Full Name';

  @override
  String get verificationCode => 'Verification Code';

  @override
  String get startFocus => 'Start Focus Session';

  @override
  String get pause => 'Pause';

  @override
  String get resume => 'Resume';

  @override
  String get stop => 'Stop';

  @override
  String get today => 'Today';

  @override
  String get thisWeek => 'This Week';

  @override
  String get dailyTarget => 'Daily Target';

  @override
  String get trackedTime => 'Tracked Time';

  @override
  String get noInternet => 'No Internet Connection';

  @override
  String get somethingWentWrong => 'Something went wrong';

  @override
  String get noData => 'No data available';

  @override
  String get language => 'Language';

  @override
  String get theme => 'Theme';

  @override
  String get darkMode => 'Dark Mode';

  @override
  String get lightMode => 'Light Mode';

  @override
  String get systemMode => 'System Default';

  @override
  String get analyticsSubtitle => 'Understand where your time goes.';

  @override
  String get lastSevenDays => 'Last 7 days';

  @override
  String get dailyAverage => 'Daily average';

  @override
  String get weeklyActivity => 'Weekly activity';

  @override
  String get achievements => 'Your achievements';

  @override
  String get tasksCompleted => 'Tasks completed';

  @override
  String get goalsCompleted => 'Goals completed';

  @override
  String get topActivity => 'Top activity';

  @override
  String get timeDistribution => 'Time distribution';

  @override
  String get aiInsightsTitle => 'AI Insights';

  @override
  String get aiInsightsDescription =>
      'Discover patterns and improve your planning.';

  @override
  String get exploreAiInsights => 'Explore AI Insights';

  @override
  String get completedSessionDetails => 'Completed sessions, excluding pauses.';

  @override
  String get dailyCapacityTitle => 'Daily Capacity';

  @override
  String capacityTarget(String value) {
    return 'of $value daily target';
  }

  @override
  String get noCapacityTarget => 'No daily target configured';

  @override
  String capacityUsed(String value) {
    return '$value used';
  }

  @override
  String capacityRemaining(String value) {
    return '$value remaining';
  }

  @override
  String capacityExceeded(String value) {
    return '$value above target';
  }

  @override
  String get configureCapacity =>
      'Set your daily target in Planning Preferences.';

  @override
  String get plannedActualTitle => 'Planned vs Actual';

  @override
  String get activatePlanComparison =>
      'Activate a plan for the selected period to compare your time.';

  @override
  String get selectedPlanLabel => 'Selected plan';

  @override
  String get plannedTimeLabel => 'Planned time';

  @override
  String get actualTimeLabel => 'Actual tracked time';

  @override
  String get noTimeDifference => 'No time difference';

  @override
  String moreThanPlanned(String value) {
    return '$value more than planned';
  }

  @override
  String lessThanPlanned(String value) {
    return '$value less than planned';
  }

  @override
  String get noScheduledWork => 'No scheduled work time.';

  @override
  String percentageOfPlan(String value) {
    return '$value of planned duration';
  }

  @override
  String get planningComparisonNote =>
      'Compares scheduled work with tracked sessions during matching dates.';

  @override
  String get planningLoadError => 'Unable to load planning data.';

  @override
  String get capacityLoadError => 'Unable to load daily capacity.';

  @override
  String get totalTrackedTime => 'Total tracked time';

  @override
  String get completeSessionHint => 'Complete a session to see your time here.';

  @override
  String get shareReport => 'Share productivity report';

  @override
  String get shareReportError => 'Unable to open the sharing menu.';

  @override
  String get productivityReport => 'Productivity Report';

  @override
  String get completedSessionsLabel => 'Completed sessions';

  @override
  String durationHours(String value) {
    return '${value}h';
  }

  @override
  String durationMinutes(String value) {
    return '${value}m';
  }

  @override
  String durationSeconds(String value) {
    return '${value}s';
  }

  @override
  String metricPercent(String value) {
    return '$value%';
  }

  @override
  String get studioTitle => 'Bosla Studio';

  @override
  String get studioWorkspace => 'Your workspace';

  @override
  String get studioSubtitle => 'Manage projects, clients and billable time.';

  @override
  String get studioProjects => 'Projects';

  @override
  String get studioNewProject => 'New project';

  @override
  String get studioEditProject => 'Edit project';

  @override
  String get studioProjectDetails => 'Project details';

  @override
  String get studioProjectName => 'Project name';

  @override
  String get studioClientName => 'Client name';

  @override
  String get studioLinkedActivity => 'Linked activity';

  @override
  String get studioActivityHint =>
      'All completed sessions for this activity are included.';

  @override
  String get studioHourly => 'Hourly';

  @override
  String get studioFixed => 'Fixed price';

  @override
  String get studioHourlyRate => 'Hourly rate';

  @override
  String get studioFixedPrice => 'Project price';

  @override
  String get studioBilling => 'Billing method';

  @override
  String get studioCurrency => 'Currency';

  @override
  String get studioTrackedTime => 'Tracked work time';

  @override
  String get studioProjectValue => 'Project value';

  @override
  String get studioReceived => 'Received';

  @override
  String get studioRemaining => 'Outstanding';

  @override
  String get studioFinancialOverview => 'Financial overview';

  @override
  String get studioEffectiveRate => 'Effective hourly rate';

  @override
  String get studioUpdatePayment => 'Update payment';

  @override
  String get studioPaymentHint =>
      'Enter the total amount received from the client so far.';

  @override
  String get studioActive => 'Active';

  @override
  String get studioArchived => 'Archived';

  @override
  String get studioArchive => 'Archive project';

  @override
  String get studioRestore => 'Restore project';

  @override
  String get studioArchiveHint => 'Archiving does not stop time tracking.';

  @override
  String get studioStartWork => 'Start working';

  @override
  String get studioRequired => 'This field is required.';

  @override
  String get studioInvalidAmount => 'Enter a valid amount.';

  @override
  String get studioActivityConflict => 'This activity is already linked.';

  @override
  String get studioLockedPricing =>
      'Pricing and currency are fixed after creation.';

  @override
  String get studioSaveError => 'Unable to save the project.';

  @override
  String get studioLoadError => 'Unable to load projects.';

  @override
  String get studioProjectNotFound => 'Project not found.';

  @override
  String get studioNeedActivity => 'You need an available activity';

  @override
  String get studioCreateActivityHint => 'Create a dedicated activity first.';

  @override
  String get studioNoProjects => 'No projects';

  @override
  String get studioNoArchived => 'No archived projects.';

  @override
  String get studioEmptyDescription =>
      'Create your first project and start tracking.';

  @override
  String get studioShareReport => 'Share work report';

  @override
  String get studioReportTitle => 'Work report';

  @override
  String get studioReportFooter => 'Prepared with Bosla Studio';

  @override
  String get studioShareError => 'Unable to share the report.';
}
