import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/network/api_client.dart';
import '../../../core/widgets/modern_curved_bottom_nav.dart';
import '../../../redux/app_state.dart';
import '../../attendance/screens/attendance_screen.dart';
import '../../auth/redux/auth_actions.dart';
import '../../calendar/screens/holiday_calendar_screen.dart';
import '../../notifications/screens/notifications_screen.dart';
import '../../notifications/services/firebase_messaging_service.dart';
import '../../notifications/services/notification_service.dart';
import '../../payslips/screens/payslip_screen.dart';
import '../models/dashboard_model.dart';
import '../services/dashboard_service.dart';
import '../../requests/screens/request_screen.dart';

/// Colour tokens copied from the web dashboard.
/// The original member names are kept so other screens still compile.
class SomaflowTheme {
  // Backgrounds
  static const Color backgroundTop = Color(0xFFFBF7F0);
  static const Color backgroundBottom = Color(0xFFFBF7F0);
  static const Color surfaceOatmeal = Color(0xFFFCFAF7);
  static const Color cardFrosted = Color(0xFFFFFFFF);
  static const Color cardTinted = Color(0xFFF7F4EC);

  // Olive greens
  static const Color sagePrimary = Color(0xFF5D6953);
  static const Color sageDeep = Color(0xFF495341);
  static const Color sageDark = Color(0xFF333B2E);
  static const Color sageMid = Color(0xFF707C65);
  static const Color sageMuted = Color(0xFF848F76);
  static const Color sageLight = Color(0xFFD8DEC7);
  static const Color sageSoftText = Color(0xFFB1BFA6);
  static const Color sageWash = Color(0xFFF6F8F3);

  // Borders and warm accents
  static const Color borderLight = Color(0xFFEBE4D6);
  static const Color borderSubtle = Color(0xFFF7F3EB);
  static const Color warmSand = Color(0xFFD9B288);
  static const Color sand = Color(0xFFE3BF96);
  static const Color cream = Color(0xFFF3EADA);

  // Terracotta
  static const Color terracotta = Color(0xFFC85D44);
  static const Color terracottaDark = Color(0xFFB24832);
  static const Color peach = Color(0xFFFAEEE5);
  static const Color peachBorder = Color(0xFFF3D7CB);
  static const Color blush = Color(0xFFFFF9F4);
  static const Color pink = Color(0xFFF2A48F);

  // Status
  static const Color statusGreen = Color(0xFF34D399);
  static const Color statusGreenBg = Color(0xFFF6F8F3);
  static const Color statusGreenBorder = Color(0xFFBFD0B5);
  static const Color lopCoral = Color(0xFFC85D44);
  static const Color lopCoralBg = Color(0xFFFEF1EC);
  static const Color holidayGold = Color(0xFF9B6A38);
  static const Color holidayGoldBg = Color(0xFFFDF8F0);

  // Text
  static const Color textCharcoal = Color(0xFF1C1917);
  static const Color textMuted = Color(0xFF78716C);
  static const Color textSubtle = Color(0xFFA8A29E);

  static BoxDecoration card({
    Color color = cardFrosted,
    Color border = borderLight,
    double radius = 24,
  }) => BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: border),
    boxShadow: [
      BoxShadow(
        color: const Color(0xFF483C2D).withValues(alpha: 0.05),
        blurRadius: 12,
        offset: const Offset(0, 4),
      ),
    ],
  );
}

// --- Quote Model ---
class Quote {
  final int id;
  final String text;
  final String author;
  final List<int> moods;

  Quote({
    required this.id,
    required this.text,
    required this.author,
    required this.moods,
  });

  factory Quote.fromJson(Map<String, dynamic> json) {
    return Quote(
      id: json['id'] ?? 0,
      text: json['text'] ?? '',
      author: json['author'] ?? 'Unknown',
      moods: json['moods'] != null ? List<int>.from(json['moods']) : [],
    );
  }
}

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Mindful Daily Dashboard',
      theme: ThemeData(
        fontFamily: HomeTheme.fontFamily,
        useMaterial3: true,
        scaffoldBackgroundColor: SomaflowTheme.backgroundBottom,
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentBottomNavIndex = 0;
  bool _hasOpenedAttendance = false;
  bool _hasOpenedCalendar = false;
  bool _hasOpenedPayslips = false;

  // --- Mood & Quote State ---
  int? _selectedMoodIndex;
  bool _isSessionLocked = false;
  List<Quote> _allQuotes = [];
  Quote? _currentQuote;
  bool _isLoadingQuotes = true;
  final DashboardService _dashboardService = DashboardService();
  final NotificationService _notificationService = NotificationService();
  String? _dashboardToken;
  Future<DashboardData>? _dashboardFuture;
  Future<BirthdayCalendarData>? _birthdayFuture;
  bool _hasShownBirthdayWish = false;
  int _notificationUnreadCount = 0;
  StreamSubscription<String>? _fcmTokenRefreshSubscription;
  StreamSubscription<RemoteMessage>? _notificationOpenedSubscription;
  StreamSubscription<void>? _localNotificationTapSubscription;
  bool _pushLaunchChecked = false;

  // Moods mapped to JSON 'moods' array IDs
  final List<Map<String, dynamic>> _moods = [
    {'emoji': '😔', 'label': 'Down', 'moodId': 1},
    {'emoji': '😕', 'label': 'Hesitant', 'moodId': 2},
    {'emoji': '😐', 'label': 'Neutral', 'moodId': 3},
    {'emoji': '🙂', 'label': 'Content', 'moodId': 4},
    {'emoji': '🤩', 'label': 'Energized', 'moodId': 5},
  ];

  @override
  void initState() {
    super.initState();
    _loadQuotesAndSession();
  }

  @override
  void dispose() {
    _fcmTokenRefreshSubscription?.cancel();
    _notificationOpenedSubscription?.cancel();
    _localNotificationTapSubscription?.cancel();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final token = StoreProvider.of<AppState>(context).state.auth.token;
    if (token != null && token.isNotEmpty && token != _dashboardToken) {
      _dashboardToken = token;
      _dashboardFuture = _dashboardService.getMyDashboard(token: token);
      _birthdayFuture = _dashboardService.getMyBirthdays(token: token);
      _hasShownBirthdayWish = false;
      _checkMyBirthday(_dashboardFuture!, _birthdayFuture!);
      _loadNotificationUnreadCount();
      _configurePushNotifications();
    }
  }

  Future<void> _configurePushNotifications() async {
    final pushService = FirebaseMessagingService.instance;
    if (!pushService.isInitialized) return;

    try {
      _fcmTokenRefreshSubscription ??= pushService.onTokenRefresh.listen(
        _registerFcmToken,
        onError: (Object error) {
          debugPrint('FCM token refresh listener failed: $error');
        },
      );
      _notificationOpenedSubscription ??= pushService.onNotificationOpened
          .listen(
            (_) {
              if (mounted) unawaited(_openNotifications());
            },
            onError: (Object error) {
              debugPrint('Push notification tap listener failed: $error');
            },
          );
      _localNotificationTapSubscription ??= pushService.onLocalNotificationTap
          .listen((_) {
            if (mounted) unawaited(_openNotifications());
          });

      if (!_pushLaunchChecked) {
        _pushLaunchChecked = true;
        try {
          final initialMessage = await pushService.getInitialMessage();
          final localNotificationLaunch = await pushService
              .didLocalNotificationLaunchApp();
          if ((initialMessage != null || localNotificationLaunch) && mounted) {
            unawaited(_openNotifications());
          }
        } on FirebaseException catch (error) {
          debugPrint('Checking notification launch failed: $error');
        } on PlatformException catch (error) {
          debugPrint('Checking notification launch failed: $error');
        }
      }

      final fcmToken = await pushService.requestPermissionAndGetToken();
      if (mounted && fcmToken != null) _registerFcmToken(fcmToken);
    } on FirebaseException catch (error) {
      debugPrint('Configuring push notifications failed: $error');
    } on PlatformException catch (error) {
      debugPrint('Configuring push notifications failed: $error');
    }
  }

  void _registerFcmToken(String token) {
    if (!mounted) return;
    StoreProvider.of<AppState>(
      context,
      listen: false,
    ).dispatch(RegisterFcmTokenAction(token: token));
  }

  Future<void> _loadNotificationUnreadCount() async {
    try {
      final token = StoreProvider.of<AppState>(
        context,
        listen: false,
      ).state.auth.token;
      final count = await _notificationService.getUnreadCount(token: token);
      if (!mounted) return;
      setState(() => _notificationUnreadCount = count.unreadCount);
    } on ApiException catch (error) {
      debugPrint('Notification unread count failed: $error');
    }
  }

  Future<void> _openNotifications() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            NotificationsScreen(onNavigate: _navigateFromNestedPage),
      ),
    );
    await _loadNotificationUnreadCount();
  }

  // Same rule as the web: show a wish if today is the employee's birthday.
  Future<void> _checkMyBirthday(
    Future<DashboardData> dashboardFuture,
    Future<BirthdayCalendarData> birthdayFuture,
  ) async {
    try {
      final results = await Future.wait<Object>([
        dashboardFuture,
        birthdayFuture,
      ]);
      if (!mounted || _hasShownBirthdayWish) return;
      final dashboard = results[0] as DashboardData;
      final calendar = results[1] as BirthdayCalendarData;
      final now = DateTime.now();
      final code = dashboard.employee.empCode.trim().toLowerCase();
      if (code.isEmpty) return;
      final isMine = calendar.birthdays.any(
        (b) =>
            b.month == now.month &&
            b.day == now.day &&
            b.empCode.trim().toLowerCase() == code,
      );
      if (!isMine) return;
      _hasShownBirthdayWish = true;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: SomaflowTheme.blush,
          icon: const Text('🎂', style: TextStyle(fontSize: 40)),
          title: const Text(
            'Happy Birthday!',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: SomaflowTheme.terracottaDark,
              fontWeight: FontWeight.w900,
            ),
          ),
          content: Text(
            'Happy Birthday, ${dashboard.employee.name}! '
            'Wishing you a wonderful day.',
            textAlign: TextAlign.center,
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: SomaflowTheme.terracotta,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (error) {
      // Load errors are already shown by the dashboard and birthday cards.
      debugPrint('Birthday wish check skipped: $error');
    }
  }

  void _retryDashboard() {
    final token = StoreProvider.of<AppState>(context).state.auth.token;
    if (token == null || token.isEmpty) return;
    setState(() {
      _dashboardToken = token;
      _dashboardFuture = _dashboardService.getMyDashboard(token: token);
      _birthdayFuture = _dashboardService.getMyBirthdays(token: token);
    });
  }

  void _retryBirthdays() {
    final token = StoreProvider.of<AppState>(context).state.auth.token;
    if (token == null || token.isEmpty) return;
    setState(() {
      _birthdayFuture = _dashboardService.getMyBirthdays(token: token);
    });
  }

  // Load JSON, check SharedPreferences, and lock session if it exists
  Future<void> _loadQuotesAndSession() async {
    try {
      final String response = await rootBundle.loadString(
        'assets/data/quote.json',
      );
      final List<dynamic> data = json.decode(response);

      final prefs = await SharedPreferences.getInstance();
      final int? savedRating = prefs.getInt('saved_rating');
      final int? savedQuoteId = prefs.getInt('saved_quote_id');

      if (!mounted) return;

      setState(() {
        _allQuotes = data.map((json) => Quote.fromJson(json)).toList();

        if (savedRating != null && savedQuoteId != null) {
          _selectedMoodIndex = savedRating - 1;
          _currentQuote = _allQuotes.firstWhere(
            (q) => q.id == savedQuoteId,
            orElse: () => _allQuotes.first,
          );
          _isSessionLocked = true;
        }
        _isLoadingQuotes = false;
      });
    } catch (e) {
      debugPrint('Error loading quotes: $e');
      if (mounted) setState(() => _isLoadingQuotes = false);
    }
  }

  // Handle emoji click (locks the quote)
  Future<void> _handleRatingClick(int index) async {
    if (_isSessionLocked) return;

    final int moodId = _moods[index]['moodId'];
    final matchingQuotes = _allQuotes
        .where((q) => q.moods.contains(moodId))
        .toList();

    if (matchingQuotes.isNotEmpty) {
      matchingQuotes.shuffle();
      final newQuote = matchingQuotes.first;

      setState(() {
        _selectedMoodIndex = index;
        _currentQuote = newQuote;
        _isSessionLocked = true;
      });

      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('saved_rating', index + 1);
      await prefs.setInt('saved_quote_id', newQuote.id);
    }
  }

  // Dev testing reset button
  Future<void> _handleResetSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('saved_rating');
    await prefs.remove('saved_quote_id');
    if (!mounted) return;

    setState(() {
      _selectedMoodIndex = null;
      _currentQuote = null;
      _isSessionLocked = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SomaflowTheme.backgroundBottom,
      body: Stack(
        children: [
          // Same corner shapes as the web background
          Positioned.fill(
            child: CustomPaint(painter: _SomaflowBackgroundPainter()),
          ),

          IndexedStack(
            index: _currentBottomNavIndex,
            children: [
              // 0. Dashboard
              _buildDashboardPage(),

              // 1. Attendance
              _hasOpenedAttendance
                  ? AttendanceScreen(onNavigate: _navigateFromNestedPage)
                  : const SizedBox.shrink(),

              // 2. Requests
              const RequestsScreen(),

              // 3. Calendar
              _hasOpenedCalendar
                  ? StoreConnector<AppState, String?>(
                      distinct: true,
                      converter: (store) => store.state.auth.token,
                      builder: (context, token) =>
                          HolidayCalendarScreen(token: token),
                    )
                  : const SizedBox.shrink(),

              // 4. Payslip
              _hasOpenedPayslips
                  ? StoreConnector<AppState, String?>(
                      distinct: true,
                      converter: (store) => store.state.auth.token,
                      builder: (context, token) => PayslipScreen(
                        token: token,
                        active: _currentBottomNavIndex == 4,
                      ),
                    )
                  : const SizedBox.shrink(),
            ],
          ),
        ],
      ),

      // Bottom Navigation
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  void _selectNavigationItem(int index) {
    setState(() {
      _currentBottomNavIndex = index;
      if (index == 1) _hasOpenedAttendance = true;
      if (index == 3) _hasOpenedCalendar = true;
      if (index == 4) _hasOpenedPayslips = true;
    });
  }

  void _navigateFromNestedPage(int index) {
    Navigator.of(context).popUntil((route) => route.isFirst);
    _selectNavigationItem(index);
  }

  Widget _buildDashboardPage() {
    return SafeArea(
      bottom: false,
      child: FutureBuilder<DashboardData>(
        future: _dashboardFuture,
        builder: (context, snapshot) {
          final data = snapshot.data;
          final error = snapshot.error;
          return Column(
            children: [
              _buildTopAppBar(data),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (snapshot.connectionState == ConnectionState.waiting &&
                          _dashboardFuture != null)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 10),
                          child: LinearProgressIndicator(
                            color: SomaflowTheme.sagePrimary,
                            backgroundColor: SomaflowTheme.sageWash,
                          ),
                        ),
                      if (error != null) _buildDashboardError(error),
                      _buildThoughtsBanner(),
                      const SizedBox(height: 14),
                      _buildGreetingShiftCard(data),
                      const SizedBox(height: 14),
                      _buildMoodCheckInCard(),
                      const SizedBox(height: 14),
                      _buildSummaryCards(data),
                      const SizedBox(height: 14),
                      const MindfulnessBreak(),
                      const SizedBox(height: 14),
                      FutureBuilder<BirthdayCalendarData>(
                        future: _birthdayFuture,
                        builder: (context, birthdaySnapshot) {
                          return BirthdayCalendar(
                            birthdays:
                                birthdaySnapshot.data?.birthdays ??
                                const <EmployeeBirthday>[],
                            hasError: birthdaySnapshot.hasError,
                            isLoading:
                                birthdaySnapshot.connectionState ==
                                    ConnectionState.waiting &&
                                birthdaySnapshot.data == null,
                            onRetry: _retryBirthdays,
                          );
                        },
                      ),
                      if (data != null) _buildUpcomingEvents(data),
                      const SizedBox(height: 96),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDashboardError(Object error) {
    final message = error is ApiException
        ? error.message
        : 'Unable to load dashboard. Please try again.';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: SomaflowTheme.lopCoralBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF3D2CC)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: SomaflowTheme.lopCoral,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: SomaflowTheme.lopCoral,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: _retryDashboard,
            style: TextButton.styleFrom(
              foregroundColor: SomaflowTheme.lopCoral,
            ),
            child: const Text(
              'Retry',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  // --- Top App Bar ---
  Widget _buildTopAppBar(DashboardData? data) {
    final user = StoreProvider.of<AppState>(context).state.auth.user;
    final name = data?.employee.name ?? user?.name ?? 'Employee';
    final employeeDetails = [
      data?.employee.empCode ?? user?.empCode,
      data?.employee.designation ?? user?.designation,
    ].whereType<String>().where((value) => value.isNotEmpty).join(' · ');
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 12, 10),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [SomaflowTheme.sagePrimary, SomaflowTheme.sageDeep],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: SomaflowTheme.sageDeep.withValues(alpha: 0.22),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Center(
              child: Text(
                'NG',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Text(
                      'Nandgate',
                      style: TextStyle(
                        color: SomaflowTheme.textCharcoal,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: SomaflowTheme.statusGreen,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
                Text(
                  employeeDetails.isEmpty
                      ? 'Mindful Presence & Focus'
                      : employeeDetails,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: SomaflowTheme.textMuted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.8),
              shape: BoxShape.circle,
              border: Border.all(color: SomaflowTheme.borderLight),
              boxShadow: [
                BoxShadow(
                  color: SomaflowTheme.sageDark.withValues(alpha: 0.05),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Notifications',
                  onPressed: _openNotifications,
                  icon: const Icon(
                    Icons.notifications_none_rounded,
                    size: 20,
                    color: SomaflowTheme.sagePrimary,
                  ),
                ),
                if (_notificationUnreadCount > 0)
                  Positioned(
                    top: 5,
                    right: 5,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: SomaflowTheme.terracotta,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      constraints: const BoxConstraints(minWidth: 14),
                      child: Text(
                        _notificationUnreadCount > 99
                            ? '99+'
                            : '$_notificationUnreadCount',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Stack(
            clipBehavior: Clip.none,
            children: [
              CircleAvatar(
                radius: 19,
                backgroundColor: SomaflowTheme.sagePrimary,
                child: Text(
                  initials.isEmpty ? 'E' : initials,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: SomaflowTheme.statusGreen,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
            ],
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'Log out',
            onPressed: () {
              StoreProvider.of<AppState>(context).dispatch(LogoutAction());
            },
            icon: const Icon(
              Icons.logout_rounded,
              size: 21,
              color: SomaflowTheme.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  // --- Daily Thoughts Banner ---
  Widget _buildThoughtsBanner() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SomaflowTheme.sagePrimary,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: SomaflowTheme.sageMid,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text('🪷', style: TextStyle(fontSize: 19)),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Daily Thoughts & Tranquil Quotes',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'A peaceful space to pause, reflect, and cultivate calm '
                  'perspective throughout your workday.',
                  style: TextStyle(
                    color: SomaflowTheme.sageLight,
                    fontSize: 11.5,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- Greeting and Shift Tracker ---
  Widget _buildGreetingShiftCard(DashboardData? data) {
    const targetMinutes = 8 * 60;
    final userName =
        data?.employee.name ??
        StoreProvider.of<AppState>(context).state.auth.user?.name ??
        'there';
    final worked = _todayWorkMinutes(data);
    final progress = ((worked ?? 0) / targetMinutes).clamp(0.0, 1.0).toDouble();
    final punchIn = data?.today.punchInTime;
    final todayDate =
        DateTime.tryParse(data?.today.date ?? '') ?? DateTime.now();
    final dateLabel = MaterialLocalizations.of(context)
        .formatMediumDate(todayDate)
        .toUpperCase();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: SomaflowTheme.sageDark,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'TODAY · $dateLabel',
                  style: const TextStyle(
                    color: SomaflowTheme.sageSoftText,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'STATUS: ${data?.today.status ?? '—'}',
                  style: const TextStyle(color: Colors.white, fontSize: 10.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'Good ${_timeGreeting()}, $userName',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              height: 1.2,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'You’re having a smooth and steady day. Keep your momentum going!',
            style: TextStyle(color: Color(0xFFD4DECB), fontSize: 12.5),
          ),
          const SizedBox(height: 16),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildShiftStatItem(
                  'CHECK IN',
                  _formatTime(context, punchIn),
                  punchIn == null ? 'Not started' : 'Today',
                ),
                const SizedBox(width: 6),
                _buildShiftStatItem(
                  'WORKED',
                  _formatDuration(worked),
                  'Target: 8h',
                ),
                const SizedBox(width: 6),
                _buildShiftStatItem(
                  'EXPECTED OUT',
                  _formatTime(context, punchIn?.add(const Duration(hours: 8))),
                  'Check in + 8h',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Daily work target',
                style: TextStyle(color: Color(0xFFD4DECB), fontSize: 12),
              ),
              Text(
                '${(progress * 100).round()}%',
                style: const TextStyle(
                  color: Color(0xFFE8907B),
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              color: SomaflowTheme.terracotta,
              backgroundColor: Colors.white.withValues(alpha: 0.2),
            ),
          ),
        ],
      ),
    );
  }

  String _timeGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'morning';
    if (hour < 17) return 'afternoon';
    return 'evening';
  }

  int? _todayWorkMinutes(DashboardData? data) {
    if (data == null) return null;
    for (final day in data.days) {
      if (day.date == data.today.date) return day.attendance?.workMinutes ?? 0;
    }
    return null;
  }

  String _formatDuration(int? minutes) {
    if (minutes == null) return '—';
    return '${minutes ~/ 60}h ${(minutes % 60).toString().padLeft(2, '0')}m';
  }

  String _formatTime(BuildContext context, DateTime? value) {
    if (value == null) return '—';
    return TimeOfDay.fromDateTime(value).format(context);
  }

  Widget _buildShiftStatItem(String label, String value, String subtitle) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: SomaflowTheme.sageSoftText,
                fontSize: 9,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: const TextStyle(color: Color(0xFFD4DECB), fontSize: 9.5),
            ),
          ],
        ),
      ),
    );
  }

  // --- Daily Mood and Reflection ---
  Widget _buildMoodCheckInCard() {
    final quote = _currentQuote;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: SomaflowTheme.card(radius: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.circle,
                size: 8,
                color: SomaflowTheme.terracotta,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'DAILY MOOD & REFLECTION',
                  style: TextStyle(
                    color: Color(0xFF6E685F),
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _isSessionLocked ? _handleResetSession : null,
                style: TextButton.styleFrom(
                  foregroundColor: SomaflowTheme.textMuted,
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.refresh_rounded, size: 15),
                label: const Text('reset', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
          const Divider(color: SomaflowTheme.borderSubtle),
          const SizedBox(height: 8),
          const Text(
            'HOW IS YOUR DAY GOING?',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: SomaflowTheme.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 10),
          if (_isLoadingQuotes)
            const Center(
              child: CircularProgressIndicator(
                color: SomaflowTheme.sagePrimary,
                strokeWidth: 2,
              ),
            )
          else if (_selectedMoodIndex == null)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (var index = 0; index < _moods.length; index++)
                  IconButton(
                    tooltip: _moods[index]['label'] as String,
                    onPressed: () => _handleRatingClick(index),
                    icon: Text(
                      _moods[index]['emoji'] as String,
                      style: const TextStyle(fontSize: 27),
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 12),
          Text(
            quote == null
                ? 'Select your current energy to reveal today’s curated '
                      'inspirational quote.'
                : '“${quote.text}”',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: SomaflowTheme.textMuted,
              fontSize: 13,
              height: 1.5,
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 12),
          const Divider(color: SomaflowTheme.borderSubtle),
          Row(
            children: [
              Expanded(
                child: Text(
                  quote == null ? 'Inner Harmony' : '— ${quote.author}',
                  style: const TextStyle(
                    color: SomaflowTheme.textCharcoal,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: SomaflowTheme.cream,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'MINDFULNESS',
                  style: TextStyle(
                    color: SomaflowTheme.sageMid,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- Summary Cards (2 x 2 on mobile, 4 across on web) ---
  Widget _buildSummaryCards(DashboardData? data) {
    final holiday = _nextHoliday(data);
    final holidayDate = DateTime.tryParse(holiday?.startDate ?? '');
    return Column(
      children: [
        _cardRow(
          _buildSummaryCard(
            label: 'DAYS PRESENT',
            icon: Icons.calendar_today_outlined,
            value: data == null
                ? '—'
                : '${data.presentDays} / ${data.days.length}',
            footer: data == null
                ? 'This month'
                : 'This month · LOP ${data.lopDays}',
            background: SomaflowTheme.sagePrimary,
            border: SomaflowTheme.sagePrimary,
            accent: SomaflowTheme.sagePrimary,
            valueColor: Colors.white,
            footerColor: SomaflowTheme.sageLight,
          ),
          _buildSummaryCard(
            label: 'HOURS WORKED',
            icon: Icons.schedule_rounded,
            value: data == null
                ? '—'
                : '${data.workMinutes ~/ 60}h ${data.workMinutes % 60}m',
            footer: data == null
                ? 'This month'
                : 'Across ${data.presentDays} present days',
            background: SomaflowTheme.holidayGoldBg,
            border: const Color(0xFFF0E3D2),
            accent: SomaflowTheme.holidayGold,
          ),
        ),
        const SizedBox(height: 10),
        _cardRow(
          _buildSummaryCard(
            label: 'LEAVE BALANCE',
            icon: Icons.send_outlined,
            value: data == null ? '—' : '${data.leaveBalance.available} days',
            footer: data == null
                ? 'Available leave'
                : '${data.leaveBalance.pendingDays} pending approval',
            background: SomaflowTheme.lopCoralBg,
            border: const Color(0xFFF8D9CE),
            accent: SomaflowTheme.terracotta,
            valueColor: SomaflowTheme.terracotta,
          ),
          _buildSummaryCard(
            label: 'NEXT HOLIDAY',
            icon: Icons.celebration_outlined,
            value: holidayDate == null
                ? '—'
                : MaterialLocalizations.of(context)
                      .formatShortMonthDay(holidayDate),
            footer: holiday?.name ?? 'None scheduled',
            background: Colors.white,
            border: SomaflowTheme.borderLight,
            accent: SomaflowTheme.sagePrimary,
          ),
        ),
      ],
    );
  }

  Widget _cardRow(Widget left, Widget right) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: left),
          const SizedBox(width: 10),
          Expanded(child: right),
        ],
      ),
    );
  }

  Widget _buildSummaryCard({
    required String label,
    required IconData icon,
    required String value,
    required String footer,
    required Color background,
    required Color border,
    required Color accent,
    Color valueColor = SomaflowTheme.textCharcoal,
    Color footerColor = SomaflowTheme.textMuted,
  }) {
    final onDark = background == SomaflowTheme.sagePrimary;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: SomaflowTheme.card(
        color: background,
        border: border,
        radius: 18,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: onDark ? SomaflowTheme.sageLight : accent,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Icon(icon, size: 15, color: onDark ? Colors.white70 : accent),
            ],
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                color: valueColor,
                fontSize: 23,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            footer,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: footerColor, fontSize: 11),
          ),
        ],
      ),
    );
  }

  DashboardEvent? _nextHoliday(DashboardData? data) {
    if (data == null) return null;
    final today = DateTime.tryParse(data.today.date);
    final holidays = data.events.where((event) {
      if (!event.type.contains('HOLIDAY')) return false;
      final date = DateTime.tryParse(event.startDate);
      return date != null && (today == null || !date.isBefore(today));
    }).toList()..sort((a, b) => a.startDate.compareTo(b.startDate));
    return holidays.isEmpty ? null : holidays.first;
  }

  // --- Upcoming Events ---
  Widget _buildUpcomingEvents(DashboardData data) {
    final today = DateTime.tryParse(data.today.date);
    final events = data.events.where((event) {
      final date = DateTime.tryParse(event.startDate);
      return date != null && (today == null || !date.isBefore(today));
    }).toList()..sort((a, b) => a.startDate.compareTo(b.startDate));
    if (events.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Row(
              children: [
                const Text(
                  'Upcoming Events',
                  style: TextStyle(
                    color: SomaflowTheme.textCharcoal,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: SomaflowTheme.sagePrimary,
                    shape: BoxShape.circle,
                  ),
                ),
                const Spacer(),
                Text(
                  '${events.length} Events',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: SomaflowTheme.textMuted,
                  ),
                ),
              ],
            ),
          ),
          ...events.take(3).map((event) {
            final date = DateTime.tryParse(event.startDate);
            final dateLabel = date == null
                ? event.startDate
                : MaterialLocalizations.of(context).formatShortDate(date);
            final icon = event.type.contains('HOLIDAY')
                ? Icons.calendar_month_outlined
                : Icons.event_note_outlined;
            return Container(
              margin: const EdgeInsets.only(bottom: 9),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: _cardDecoration(),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: SomaflowTheme.sageWash,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      icon,
                      size: 19,
                      color: SomaflowTheme.sagePrimary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          event.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: SomaflowTheme.textCharcoal,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          event.type.replaceAll('_', ' '),
                          style: const TextStyle(
                            color: SomaflowTheme.textMuted,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    dateLabel,
                    style: const TextStyle(
                      color: SomaflowTheme.sageDeep,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // --- Card Decoration Helper ---
  BoxDecoration _cardDecoration() => SomaflowTheme.card(radius: 20);

  // --- Floating Bottom Navigation Bar ---
  Widget _buildBottomNav() {
    return ModernCurvedBottomNavBar(
      currentIndex: _currentBottomNavIndex,
      onTap: _selectNavigationItem,
      items: employeeBottomNavItems,
    );
  }
}

// --- Web-style corner shapes ---
class _SomaflowBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    Paint fill(Color color) => Paint()..color = color.withValues(alpha: 0.9);

    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..cubicTo(w * 0.28, h * 0.03, w * 0.2, h * 0.18, 0, h * 0.2)
        ..close(),
      fill(SomaflowTheme.sageMuted),
    );
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.62, 0)
        ..quadraticBezierTo(w * 0.72, h * 0.1, w, h * 0.09)
        ..lineTo(w, 0)
        ..close(),
      fill(SomaflowTheme.sand),
    );
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.55, h)
        ..quadraticBezierTo(w * 0.7, h * 0.86, w, h * 0.84)
        ..lineTo(w, h)
        ..close(),
      fill(SomaflowTheme.terracotta),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ==================== BIRTHDAY CALENDAR ====================

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
const _weekdays = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

String initialsFor(String name) {
  final letters = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .take(2)
      .map((part) => part[0].toUpperCase())
      .join();
  return letters.isEmpty ? 'E' : letters;
}

String _ordinal(int day) {
  if (day >= 11 && day <= 13) return '${day}th';
  switch (day % 10) {
    case 1:
      return '${day}st';
    case 2:
      return '${day}nd';
    case 3:
      return '${day}rd';
    default:
      return '${day}th';
  }
}

/// Mobile layout of the web birthday section:
/// celebration header, swipeable month grid, then the green celebration list.
class BirthdayCalendar extends StatefulWidget {
  const BirthdayCalendar({
    super.key,
    required this.birthdays,
    required this.isLoading,
    required this.hasError,
    required this.onRetry,
  });

  final List<EmployeeBirthday> birthdays;
  final bool isLoading;
  final bool hasError;
  final VoidCallback onRetry;

  @override
  State<BirthdayCalendar> createState() => _BirthdayCalendarState();
}

class _BirthdayCalendarState extends State<BirthdayCalendar> {
  late int _month = DateTime.now().month;
  int? _selectedDay;

  void _changeMonth(int step) {
    setState(() {
      _month = (_month - 1 + step + 12) % 12 + 1;
      _selectedDay = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final monthList = widget.birthdays.where((b) => b.month == _month).toList()
      ..sort((a, b) {
        final byDay = a.day.compareTo(b.day);
        return byDay != 0 ? byDay : a.name.compareTo(b.name);
      });
    final activeDay =
        _selectedDay ??
        (_month == now.month
            ? now.day
            : (monthList.isEmpty ? 1 : monthList.first.day));
    final active = monthList.where((b) => b.day == activeDay).toList();

    return Container(
      decoration: SomaflowTheme.card(
        color: SomaflowTheme.blush,
        border: SomaflowTheme.peachBorder,
        radius: 28,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              const Positioned.fill(child: _CelebrationDecor()),
              Padding(
                padding: const EdgeInsets.all(14),
                child: _header(monthList.length),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: _calendar(now, monthList, activeDay),
          ),
          const SizedBox(height: 10),
          _celebrationPanel(monthList, active, activeDay),
        ],
      ),
    );
  }

  Widget _header(int count) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: SomaflowTheme.peach,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text('🎂', style: TextStyle(fontSize: 23)),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Birthday Celebrations',
                  style: TextStyle(
                    color: SomaflowTheme.textCharcoal,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Celebrate your teammates and send your wishes.',
                  style: TextStyle(
                    color: SomaflowTheme.textMuted,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            children: [
              Text(
                widget.isLoading || widget.hasError ? '—' : '$count',
                style: const TextStyle(
                  color: SomaflowTheme.sagePrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Text(
                'IN MONTH',
                style: TextStyle(
                  color: SomaflowTheme.textMuted,
                  fontSize: 8.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _calendar(DateTime now, List<EmployeeBirthday> list, int activeDay) {
    final daysInMonth = DateTime(now.year, _month + 1, 0).day;
    // Dart: Monday = 1 ... Sunday = 7. The grid starts on Sunday.
    final leading = DateTime(now.year, _month, 1).weekday % 7;
    final cells = ((leading + daysInMonth) / 7).ceil() * 7;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0;
        if (velocity.abs() > 150) _changeMonth(velocity < 0 ? 1 : -1);
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
        decoration: SomaflowTheme.card(radius: 20),
        child: Column(
          children: [
            Container(
              decoration: BoxDecoration(
                color: SomaflowTheme.cardTinted,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Previous month',
                    onPressed: () => _changeMonth(-1),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Expanded(
                    child: Text(
                      _months[_month - 1],
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: SomaflowTheme.textCharcoal,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Next month',
                    onPressed: () => _changeMonth(1),
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                for (final label in _weekdays)
                  Expanded(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: SomaflowTheme.textSubtle,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            for (var start = 0; start < cells; start += 7)
              Row(
                children: [
                  for (var cell = start; cell < start + 7; cell++)
                    Expanded(
                      child: cell < leading || cell >= leading + daysInMonth
                          ? const SizedBox(height: 46)
                          : _dayCell(
                              day: cell - leading + 1,
                              count: list
                                  .where((b) => b.day == cell - leading + 1)
                                  .length,
                              selected: activeDay == cell - leading + 1,
                              isToday:
                                  _month == now.month &&
                                  now.day == cell - leading + 1,
                            ),
                    ),
                ],
              ),
            const SizedBox(height: 8),
            const Text(
              'Swipe to change month · Tap a date to celebrate',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFFB66A4F), fontSize: 10.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dayCell({
    required int day,
    required int count,
    required bool selected,
    required bool isToday,
  }) {
    final hasBirthday = count > 0;
    final textColor = selected
        ? Colors.white
        : hasBirthday
        ? const Color(0xFF70483D)
        : const Color(0xFF57534E);
    return Semantics(
      button: true,
      selected: selected,
      label:
          '${_months[_month - 1]} $day'
          '${hasBirthday ? ', birthdays: $count' : ''}',
      excludeSemantics: true,
      onTap: () => setState(() => _selectedDay = day),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _selectedDay = day),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 42,
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: selected
                ? SomaflowTheme.terracotta
                : hasBirthday
                ? const Color(0xFFFFF5F0)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: !selected && isToday
                  ? SomaflowTheme.sagePrimary
                  : !selected && hasBirthday
                  ? const Color(0xFFF2D8CE)
                  : Colors.transparent,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$day',
                style: TextStyle(
                  color: textColor,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (hasBirthday)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < math.min(count, 3); i++)
                      Container(
                        width: 4,
                        height: 4,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(
                          color: selected
                              ? Colors.white
                              : SomaflowTheme.terracotta,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _celebrationPanel(
    List<EmployeeBirthday> monthList,
    List<EmployeeBirthday> active,
    int activeDay,
  ) {
    final Widget body;
    if (widget.isLoading) {
      body = _message('Gathering the birthday wishes…');
    } else if (widget.hasError) {
      body = Column(
        children: [
          _message('Unable to load birthdays.'),
          TextButton(
            onPressed: widget.onRetry,
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            child: const Text('Try again'),
          ),
        ],
      );
    } else if (active.isNotEmpty) {
      body = Column(children: [for (final b in active) _personTile(b)]);
    } else if (monthList.isNotEmpty) {
      body = _message('No birthdays on this day');
    } else {
      body = _message('No birthdays this month');
    }

    return Container(
      width: double.infinity,
      color: SomaflowTheme.sagePrimary,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            '🎁  ON THE CELEBRATION LIST',
            style: TextStyle(
              color: SomaflowTheme.sageLight,
              fontSize: 10.5,
              letterSpacing: 1.4,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${_months[_month - 1]} birthdays',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          if (!widget.isLoading &&
              !widget.hasError &&
              monthList.isNotEmpty) ...[
            const SizedBox(height: 10),
            // Quick jump: one tap to any birthday, without hunting in the grid.
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final b in monthList)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        onPressed: () => setState(() => _selectedDay = b.day),
                        backgroundColor: b.day == activeDay
                            ? SomaflowTheme.sand
                            : SomaflowTheme.peach,
                        side: BorderSide.none,
                        label: Text(
                          '${b.day} · ${b.name.trim().split(' ').first}',
                          style: const TextStyle(
                            color: Color(0xFF8D4C3A),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          if (active.isNotEmpty && !widget.isLoading && !widget.hasError) ...[
            const SizedBox(height: 8),
            Text(
              'Celebrating on the ${_ordinal(activeDay)}',
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
          const SizedBox(height: 10),
          body,
        ],
      ),
    );
  }

  Widget _message(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white24),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.white, fontSize: 12.5),
      ),
    );
  }

  Widget _personTile(EmployeeBirthday birthday) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 21,
            backgroundColor: const Color(0xFFF4D6C8),
            child: Text(
              initialsFor(birthday.name),
              style: const TextStyle(
                color: Color(0xFF8D4C3A),
                fontSize: 13,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  birthday.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  birthday.empCode,
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Copy birthday wish',
            icon: const Icon(Icons.copy_rounded, color: Color(0xFFF8D8C8)),
            onPressed: () async {
              await Clipboard.setData(
                ClipboardData(
                  text:
                      'Happy Birthday, ${birthday.name}! '
                      'Wishing you a wonderful day. 🎉',
                ),
              );
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Birthday wish copied')),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CelebrationDecor extends StatefulWidget {
  const _CelebrationDecor();

  @override
  State<_CelebrationDecor> createState() => _CelebrationDecorState();
}

class _CelebrationDecorState extends State<_CelebrationDecor>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Respect the phone's "reduce motion" setting.
    if (MediaQuery.of(context).disableAnimations) {
      _controller.stop();
      _controller.value = 0.4;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(painter: _ConfettiPainter(_controller)),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.animation) : super(repaint: animation);

  final Animation<double> animation;

  static const _colors = [
    SomaflowTheme.terracotta,
    SomaflowTheme.sand,
    SomaflowTheme.sageMuted,
    SomaflowTheme.warmSand,
    SomaflowTheme.pink,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 10; i++) {
      final progress = (animation.value + i * 0.137) % 1.0;
      canvas.save();
      canvas.translate(size.width * (0.05 + i * 0.1), size.height * progress);
      canvas.rotate(progress * math.pi * 4);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-3, -5, 6, 10),
          const Radius.circular(2),
        ),
        Paint()..color = _colors[i % _colors.length],
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) => false;
}

// ==================== MINDFULNESS BREAK GAMES ====================

class _Question {
  const _Question(this.q, this.options, this.answer, this.why);
  final String q;
  final List<String> options;
  final int answer;
  final String why;
}

const _brain = [
  _Question(
    'What comes next? 2, 6, 12, 20, 30, ?',
    ['38', '40', '42', '44'],
    2,
    'The gaps grow by 2 each time (4, 6, 8, 10, 12), so 30 + 12 = 42.',
  ),
  _Question(
    'A bat and a ball cost \$1.10 together. The bat costs \$1.00 more than the ball. How much is the ball?',
    ['10 cents', '5 cents', '15 cents', '1 cent'],
    1,
    'Ball = 5c, bat = \$1.05. The difference is \$1.00 and the total is \$1.10.',
  ),
  _Question(
    '5 machines make 5 widgets in 5 minutes. How long do 100 machines take to make 100 widgets?',
    ['100 minutes', '20 minutes', '5 minutes', '1 minute'],
    2,
    'Each machine makes one widget in 5 minutes, so 100 machines make 100 in 5 minutes.',
  ),
  _Question(
    'Which number is the odd one out? 3, 5, 11, 15, 17',
    ['3', '11', '15', '17'],
    2,
    '15 is the only number that is not prime.',
  ),
  _Question(
    'A lily patch doubles in size every day and covers the lake on day 48. When did it cover half?',
    ['Day 24', 'Day 47', 'Day 40', 'Day 12'],
    1,
    'It doubles daily, so it was half the size one day before the lake was full.',
  ),
  _Question(
    'Mary’s father has 5 daughters: Nana, Nene, Nini, Nono and ...?',
    ['Nunu', 'Nina', 'Mary', 'Nene'],
    2,
    'The question already says the daughter is Mary’s father’s — so the fifth is Mary.',
  ),
];

const _js = [
  _Question(
    'What does typeof null return in JavaScript?',
    ['"null"', '"object"', '"undefined"', '"number"'],
    1,
    'It is a long-standing quirk of the language: typeof null is "object".',
  ),
  _Question(
    'What is the result of 0.1 + 0.2 === 0.3?',
    ['true', 'false', 'NaN', 'undefined'],
    1,
    'Floating-point rounding makes 0.1 + 0.2 equal 0.30000000000000004.',
  ),
  _Question(
    'Which array method adds an item to the end?',
    ['unshift()', 'push()', 'shift()', 'concat()'],
    1,
    'push() appends to the end and returns the new length.',
  ),
  _Question(
    'What does "5" + 3 evaluate to?',
    ['8', '"53"', 'NaN', 'Error'],
    1,
    'The + operator concatenates when either side is a string.',
  ),
  _Question(
    'What does declaring a variable with const prevent?',
    [
      'Changing object properties',
      'Reassigning the variable',
      'Using it before declaration',
      'Both 1 and 2',
    ],
    1,
    'const blocks reassignment, but object contents can still be mutated.',
  ),
  _Question(
    'What does [1, 2, 3].map(n => n * 2) return?',
    ['[1, 2, 3]', '6', '[2, 4, 6]', 'undefined'],
    2,
    'map() returns a new array with each item transformed.',
  ),
];

const _java = [
  _Question(
    'Which keyword is used to inherit from a class in Java?',
    ['implements', 'extends', 'inherits', 'super'],
    1,
    'A class uses extends to inherit from another class.',
  ),
  _Question(
    'What is the default value of an int instance variable?',
    ['null', '1', '0', 'Undefined'],
    2,
    'Numeric fields default to 0; object references default to null.',
  ),
  _Question(
    'Which of these is NOT a primitive type in Java?',
    ['int', 'boolean', 'double', 'String'],
    3,
    'String is a class, not a primitive.',
  ),
  _Question(
    'Which collection does not allow duplicate elements?',
    ['ArrayList', 'LinkedList', 'HashSet', 'Vector'],
    2,
    'A Set stores unique elements only.',
  ),
  _Question(
    'What does marking a class final do?',
    [
      'It cannot be instantiated',
      'It cannot be subclassed',
      'It cannot have methods',
      'It becomes static',
    ],
    1,
    'A final class cannot be extended, like String.',
  ),
  _Question(
    'Which is the correct entry point of a Java program?',
    [
      'public void main(String[] a)',
      'static void main()',
      'public static void main(String[] args)',
      'void start(String[] args)',
    ],
    2,
    'The JVM looks for public static void main(String[] args).',
  ),
];

class _Game {
  const _Game(this.emoji, this.label, this.builder);
  final String emoji;
  final String label;
  final Widget Function() builder;
}

final _games = [
  _Game('🔢', 'Number Puzzle', () => const _NumberPuzzle()),
  _Game('🎯', 'Pattern Match', () => const _PatternMatch()),
  _Game('🧠', 'Brain Storm Quiz', () => const _Quiz(_brain)),
  _Game('🟨', 'JavaScript', () => const _Quiz(_js)),
  _Game('☕', 'Java', () => const _Quiz(_java)),
];

ButtonStyle get _oliveButton => FilledButton.styleFrom(
  backgroundColor: SomaflowTheme.sagePrimary,
  foregroundColor: Colors.white,
);

/// Dark icon bar like the web. On mobile each game opens in a bottom sheet.
class MindfulnessBreak extends StatelessWidget {
  const MindfulnessBreak({super.key});

  void _open(BuildContext context, _Game game) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      enableDrag: false,
      backgroundColor: Colors.white,
      builder: (sheetContext) => FractionallySizedBox(
        heightFactor: 0.9,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${game.emoji}  ${game.label}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: SomaflowTheme.textCharcoal,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: game.builder(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SomaflowTheme.sageDark,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            '🪷  Mindfulness Break',
            style: TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 3),
          const Text(
            'Pick a quick game to reset your focus.',
            style: TextStyle(color: SomaflowTheme.sageSoftText, fontSize: 12),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final game in _games)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Tooltip(
                      message: game.label,
                      child: Material(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => _open(context, game),
                          child: SizedBox(
                            height: 50,
                            child: Center(
                              child: Text(
                                game.emoji,
                                style: const TextStyle(fontSize: 22),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NumberPuzzle extends StatefulWidget {
  const _NumberPuzzle();

  @override
  State<_NumberPuzzle> createState() => _NumberPuzzleState();
}

class _NumberPuzzleState extends State<_NumberPuzzle> {
  static const _goal = [1, 2, 3, 4, 5, 6, 7, 8, 0];
  final _random = math.Random();
  List<int> _tiles = List.of(_goal);
  int _moves = 0;

  @override
  void initState() {
    super.initState();
    _shuffle();
  }

  List<int> _neighbors(int i) => [
    if (i ~/ 3 > 0) i - 3,
    if (i ~/ 3 < 2) i + 3,
    if (i % 3 > 0) i - 1,
    if (i % 3 < 2) i + 1,
  ];

  void _swap(int a, int b) {
    final temp = _tiles[a];
    _tiles[a] = _tiles[b];
    _tiles[b] = temp;
  }

  // Random legal moves keep the puzzle solvable.
  void _shuffle() {
    _tiles = List.of(_goal);
    var blank = 8;
    var previous = -1;
    for (var i = 0; i < 80; i++) {
      final options = _neighbors(blank).where((n) => n != previous).toList();
      final next = options[_random.nextInt(options.length)];
      _swap(blank, next);
      previous = blank;
      blank = next;
    }
    _moves = 0;
  }

  bool get _solved =>
      _moves > 0 &&
      List.generate(9, (i) => _tiles[i] == _goal[i]).every((v) => v);

  void _move(int i) {
    final blank = _tiles.indexOf(0);
    if (_solved || !_neighbors(blank).contains(i)) return;
    setState(() {
      _swap(blank, i);
      _moves++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Text(
          'Slide the tiles into order from 1 to 8.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 300),
          child: GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            padding: EdgeInsets.zero,
            children: [
              for (var i = 0; i < 9; i++)
                _tiles[i] == 0
                    ? const SizedBox.shrink()
                    : Material(
                        color: _tiles[i] == _goal[i]
                            ? SomaflowTheme.sagePrimary
                            : SomaflowTheme.cream,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          onTap: () => _move(i),
                          child: Center(
                            child: Text(
                              '${_tiles[i]}',
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                                color: _tiles[i] == _goal[i]
                                    ? Colors.white
                                    : SomaflowTheme.textCharcoal,
                              ),
                            ),
                          ),
                        ),
                      ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          _solved ? 'Solved in $_moves moves. Nicely done!' : 'Moves: $_moves',
        ),
        TextButton(
          onPressed: () => setState(_shuffle),
          child: const Text('New puzzle'),
        ),
      ],
    );
  }
}

class _Quiz extends StatefulWidget {
  const _Quiz(this.questions);
  final List<_Question> questions;

  @override
  State<_Quiz> createState() => _QuizState();
}

class _QuizState extends State<_Quiz> {
  int _index = 0;
  int _score = 0;
  int? _picked;
  bool _finished = false;

  @override
  Widget build(BuildContext context) {
    final total = widget.questions.length;
    if (_finished) {
      return Column(
        children: [
          Text(
            '$_score / $total',
            style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          FilledButton(
            style: _oliveButton,
            onPressed: () => setState(() {
              _index = 0;
              _score = 0;
              _picked = null;
              _finished = false;
            }),
            child: const Text('Play again'),
          ),
        ],
      );
    }

    final question = widget.questions[_index];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Question ${_index + 1} of $total  ·  Score: $_score'),
        const SizedBox(height: 10),
        Text(
          question.q,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < question.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: OutlinedButton(
              onPressed: () {
                if (_picked != null) return;
                setState(() {
                  _picked = i;
                  if (i == question.answer) _score++;
                });
              },
              style: OutlinedButton.styleFrom(
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.all(14),
                foregroundColor: SomaflowTheme.textCharcoal,
                backgroundColor: _picked != null && i == question.answer
                    ? SomaflowTheme.statusGreenBorder
                    : _picked == i
                    ? SomaflowTheme.lopCoralBg
                    : Colors.white,
                side: const BorderSide(color: SomaflowTheme.borderLight),
              ),
              child: Text(question.options[i]),
            ),
          ),
        if (_picked != null) ...[
          Text(
            '${_picked == question.answer ? 'Correct.' : 'Not quite.'} '
            '${question.why}',
          ),
          const SizedBox(height: 10),
          FilledButton(
            style: _oliveButton,
            onPressed: () => setState(() {
              if (_index + 1 >= total) {
                _finished = true;
              } else {
                _index++;
                _picked = null;
              }
            }),
            child: Text(_index + 1 >= total ? 'See score' : 'Next question'),
          ),
        ],
      ],
    );
  }
}

class _PatternMatch extends StatefulWidget {
  const _PatternMatch();

  @override
  State<_PatternMatch> createState() => _PatternMatchState();
}

class _PatternMatchState extends State<_PatternMatch> {
  static const _base = [
    Color(0xFF848F76),
    Color(0xFFC85D44),
    Color(0xFFD9B288),
    Color(0xFF333B2E),
  ];
  static const _bright = [
    Color(0xFFC8D8B8),
    Color(0xFFF2A48F),
    Color(0xFFF5DDB8),
    Color(0xFF7D8C70),
  ];
  static const _names = ['Sage', 'Terracotta', 'Sand', 'Olive'];

  final _random = math.Random();
  final List<int> _sequence = [];
  int _position = 0;
  int _best = 0;
  int? _lit;
  bool _canPress = false;
  String _status = 'Press start, then watch the pattern.';
  bool _showStart = true;

  Future<bool> _wait(int ms) async {
    await Future<void>.delayed(Duration(milliseconds: ms));
    return mounted;
  }

  Future<void> _nextRound() async {
    setState(() {
      _sequence.add(_random.nextInt(4));
      _position = 0;
      _canPress = false;
      _showStart = false;
      _status = 'Watch carefully...';
    });
    for (final pad in _sequence) {
      if (!await _wait(350)) return;
      setState(() => _lit = pad);
      if (!await _wait(450)) return;
      setState(() => _lit = null);
    }
    setState(() {
      _canPress = true;
      _status = 'Your turn. Repeat the pattern.';
    });
  }

  Future<void> _press(int pad) async {
    if (!_canPress) return;
    final correct = _sequence[_position] == pad;
    setState(() {
      _lit = pad;
      if (!correct) {
        _canPress = false;
        _showStart = true;
        _best = math.max(_best, _sequence.length - 1);
        _status = 'Pattern broken at round ${_sequence.length}.';
      } else {
        _position++;
        if (_position == _sequence.length) _canPress = false;
      }
    });
    final roundDone = correct && _position == _sequence.length;
    if (!await _wait(200)) return;
    setState(() => _lit = null);
    if (roundDone) {
      if (!await _wait(500)) return;
      unawaited(_nextRound());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 280),
          child: GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            padding: EdgeInsets.zero,
            children: [
              for (var i = 0; i < 4; i++)
                Semantics(
                  button: true,
                  label: '${_names[i]} pad',
                  onTap: () => _press(i),
                  child: GestureDetector(
                    onTap: () => _press(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 100),
                      decoration: BoxDecoration(
                        color: _lit == i ? _bright[i] : _base[i],
                        borderRadius: BorderRadius.circular(22),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(_status, style: const TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text('Round: ${_sequence.length}   Best: $_best'),
        const SizedBox(height: 10),
        if (_showStart)
          FilledButton(
            style: _oliveButton,
            onPressed: () {
              _sequence.clear();
              _nextRound();
            },
            child: const Text('Start'),
          ),
      ],
    );
  }
}
