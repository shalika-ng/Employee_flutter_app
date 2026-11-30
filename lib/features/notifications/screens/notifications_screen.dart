
import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_client.dart';
import '../models/notification_models.dart';
import '../services/notification_service.dart';

/// Same colour palette as the Attendance screen.
class SomaflowNotificationTheme {
  // Brand Sage Greens
  static const Color sagePrimary = Color(0xFF5D6953);
  static const Color sageDeep = Color(0xFF495341);
  static const Color sageDark = Color(0xFF333B2E);
  static const Color sageMuted = Color(0xFF848F76);
  static const Color sageLight = Color(0xFFD8DEC7);
  static const Color sageWash = Color(0xFFF6F8F3);

  // Backgrounds & Surfaces
  static const Color backgroundTop = Color(0xFFFBF7F0);
  static const Color backgroundBottom = Color(0xFFFBF7F0);
  static const Color surfaceCard = Color(0xFFFFFFFF);
  static const Color surfaceContainerLow = Color(0xFFFCFAF7);
  static const Color surfaceContainer = Color(0xFFF7F4EC);
  static const Color chipBackground = Color(0xFFF7F4EC);
  static const Color borderLight = Color(0xFFEBE4D6);
  static const Color borderSubtle = Color(0xFFF7F3EB);

  // Warm accents
  static const Color warmSand = Color(0xFFD9B288);
  static const Color sand = Color(0xFFE3BF96);
  static const Color terracotta = Color(0xFFC85D44);

  // Status colours
  static const Color statusGreen = Color(0xFF495341);
  static const Color statusGreenBg = Color(0xFFF6F8F3);
  static const Color statusGreenBorder = Color(0xFFBFD0B5);

  static const Color absentCoral = Color(0xFFC85D44);
  static const Color absentBg = Color(0xFFFEF1EC);
  static const Color absentBorder = Color(0xFFF8D9CE);

  // Typography
  static const Color textCharcoal = Color(0xFF1C1917);
  static const Color textMuted = Color(0xFF78716C);
  static const Color textSubtle = Color(0xFFA8A29E);
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final NotificationService _service = NotificationService();

  final Set<String> _markingIds = <String>{};

  List<EmployeeNotification> _notifications = const [];

  bool _loading = true;
  bool _markingAll = false;

  String? _error;

  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  // ------------------------------------------------------------
  // LOAD NOTIFICATIONS
  // ------------------------------------------------------------

  Future<void> _load({bool showLoader = true}) async {
    if (showLoader) {
      setState(() {
        _loading = true;
        _error = null;
      });
    } else {
      setState(() => _error = null);
    }

    try {
      final results = await Future.wait<Object>([
        _service.getMyNotifications(),
        _service.getUnreadCount(),
      ]);

      if (!mounted) return;

      final feed = results[0] as NotificationsResponse;
      final unread = results[1] as NotificationUnreadCount;

      setState(() {
        _notifications = feed.notifications;
        _unreadCount = unread.unreadCount;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = 'Unable to load notifications right now.';
      });
    }
  }

  // ------------------------------------------------------------
  // MARK ALL AS READ
  // ------------------------------------------------------------

  Future<void> _markAllRead() async {
    if (_markingAll || _unreadCount == 0) return;

    setState(() => _markingAll = true);

    try {
      await _service.markAllAsRead();

      if (!mounted) return;

      final now = DateTime.now();

      setState(() {
        _notifications = _notifications
            .map(
              (item) => item.isRead
                  ? item
                  : item.copyWith(
                      isRead: true,
                      readAt: now,
                    ),
            )
            .toList();

        _unreadCount = 0;
      });
    } on ApiException catch (e) {
      if (!mounted) return;

      _showMessage(e.message);
    } finally {
      if (mounted) {
        setState(() => _markingAll = false);
      }
    }
  }

  // ------------------------------------------------------------
  // MARK SINGLE NOTIFICATION AS READ
  // ------------------------------------------------------------

  Future<void> _markRead(EmployeeNotification item) async {
    if (item.isRead || _markingIds.contains(item.id)) return;

    setState(() => _markingIds.add(item.id));

    try {
      final updated = await _service.markOneAsRead(item.id);

      if (!mounted) return;

      setState(() {
        _notifications = _notifications
            .map((n) => n.id == item.id ? updated : n)
            .toList();

        _unreadCount = (_unreadCount - 1).clamp(0, 1 << 30);
      });
    } on ApiException catch (e) {
      if (!mounted) return;

      _showMessage(e.message);
    } finally {
      if (mounted) {
        setState(() => _markingIds.remove(item.id));
      }
    }
  }

  // ------------------------------------------------------------
  // SNACKBAR
  // ------------------------------------------------------------

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor:
            SomaflowNotificationTheme.sageDeep,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // DATE FORMATTING
  // ------------------------------------------------------------

  String _formatDateTime(DateTime? value) {
    if (value == null) return '—';

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    final hour12 = value.hour % 12 == 0
        ? 12
        : value.hour % 12;

    final minute = value.minute.toString().padLeft(2, '0');

    final meridian = value.hour >= 12 ? 'PM' : 'AM';

    return '${months[value.month - 1]} ${value.day}, '
        '$hour12:$minute $meridian';
  }

  String _labelType(String raw) {
    return raw
        .toUpperCase()
        .split('_')
        .map(
          (word) => word.isEmpty
              ? ''
              : '${word.substring(0, 1)}'
                  '${word.substring(1).toLowerCase()}',
        )
        .join(' ');
  }

  // ------------------------------------------------------------
  // MAIN SCREEN
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          SomaflowNotificationTheme.backgroundBottom,

      appBar: AppBar(
        backgroundColor:
            SomaflowNotificationTheme.backgroundBottom,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          'Notifications',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            color: SomaflowNotificationTheme.textCharcoal,
          ),
        ),
        iconTheme: const IconThemeData(
          color: SomaflowNotificationTheme.sagePrimary,
        ),
      ),

      body: Stack(
        children: [
          // Same organic background as Attendance screen.
          Positioned.fill(
            child: CustomPaint(
              painter: _SomaflowNotificationBackgroundPainter(),
            ),
          ),

          SafeArea(
            top: false,
            child: RefreshIndicator(
              color: SomaflowNotificationTheme.sagePrimary,
              backgroundColor:
                  SomaflowNotificationTheme.surfaceCard,
              onRefresh: () => _load(showLoader: false),

              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  14,
                  8,
                  14,
                  20,
                ),
                children: [
                  _headerCard(),

                  const SizedBox(height: 12),

                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.only(top: 40),
                      child: Center(
                        child: CircularProgressIndicator(
                          color:
                              SomaflowNotificationTheme.sagePrimary,
                        ),
                      ),
                    )
                  else if (_error != null)
                    _errorCard()
                  else if (_notifications.isEmpty)
                    _emptyCard()
                  else
                    ..._notifications.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(
                          bottom: 10,
                        ),
                        child: _notificationCard(item),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // NOTIFICATION HEADER
  // ------------------------------------------------------------

  Widget _headerCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SomaflowNotificationTheme.surfaceCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: SomaflowNotificationTheme.borderLight,
        ),
        boxShadow: [
          BoxShadow(
            color: SomaflowNotificationTheme.sageDark
                .withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final narrow = constraints.maxWidth < 380;

          final controls = Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: narrow
                ? WrapAlignment.start
                : WrapAlignment.end,
            children: [
              OutlinedButton.icon(
                onPressed: _loading
                    ? null
                    : () => _load(showLoader: false),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(
                    color:
                        SomaflowNotificationTheme.statusGreenBorder,
                  ),
                  foregroundColor:
                      SomaflowNotificationTheme.sagePrimary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(
                  Icons.refresh_rounded,
                  size: 16,
                ),
                label: const Text('Refresh'),
              ),

              FilledButton.icon(
                onPressed: _markingAll || _unreadCount == 0
                    ? null
                    : _markAllRead,
                style: FilledButton.styleFrom(
                  backgroundColor:
                      SomaflowNotificationTheme.sagePrimary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor:
                      SomaflowNotificationTheme.sageLight,
                  disabledForegroundColor:
                      SomaflowNotificationTheme.sageDeep,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: _markingAll
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(
                        Icons.done_all_rounded,
                        size: 16,
                      ),
                label: const Text('Mark all read'),
              ),
            ],
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Notifications',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color:
                            SomaflowNotificationTheme.textCharcoal,
                      ),
                    ),
                  ),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color:
                          SomaflowNotificationTheme.sagePrimary,
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Text(
                      '$_unreadCount unread',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              controls,
            ],
          );
        },
      ),
    );
  }

  // ------------------------------------------------------------
  // NOTIFICATION CARD
  // ------------------------------------------------------------

  Widget _notificationCard(EmployeeNotification item) {
    final isBusy = _markingIds.contains(item.id);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SomaflowNotificationTheme.surfaceCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: item.isRead
              ? SomaflowNotificationTheme.borderLight
              : SomaflowNotificationTheme.statusGreenBorder,
          width: item.isRead ? 1 : 1.3,
        ),
        boxShadow: [
          BoxShadow(
            color: SomaflowNotificationTheme.sageDark
                .withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  item.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color:
                        SomaflowNotificationTheme.textCharcoal,
                  ),
                ),
              ),

              if (!item.isRead) ...[
                const SizedBox(width: 8),

                FilledButton(
                  onPressed:
                      isBusy ? null : () => _markRead(item),
                  style: FilledButton.styleFrom(
                    backgroundColor:
                        SomaflowNotificationTheme.sagePrimary,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor:
                        SomaflowNotificationTheme.sageLight,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    minimumSize: const Size(0, 0),
                    tapTargetSize:
                        MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                  child: isBusy
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Mark read',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
              ],
            ],
          ),

          const SizedBox(height: 10),

          // Notification message
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 11,
            ),
            decoration: BoxDecoration(
              color: SomaflowNotificationTheme.chipBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: SomaflowNotificationTheme.borderLight,
              ),
            ),
            child: Text(
              item.message,
              style: const TextStyle(
                color: SomaflowNotificationTheme.textMuted,
                fontSize: 13,
                height: 1.4,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Notification type and date
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color:
                      SomaflowNotificationTheme.statusGreenBg,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: SomaflowNotificationTheme.statusGreenBorder,
                  ),
                ),
                child: Text(
                  _labelType(item.type),
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color:
                        SomaflowNotificationTheme.sagePrimary,
                  ),
                ),
              ),

              Text(
                _formatDateTime(item.createdAt),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: SomaflowNotificationTheme.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // ERROR CARD
  // ------------------------------------------------------------

  Widget _errorCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SomaflowNotificationTheme.absentBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: SomaflowNotificationTheme.absentBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: SomaflowNotificationTheme.absentCoral,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _error!,
                  style: const TextStyle(
                    color:
                        SomaflowNotificationTheme.absentCoral,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          FilledButton(
            onPressed: _load,
            style: FilledButton.styleFrom(
              backgroundColor:
                  SomaflowNotificationTheme.sagePrimary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // EMPTY CARD
  // ------------------------------------------------------------

  Widget _emptyCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: SomaflowNotificationTheme.surfaceCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: SomaflowNotificationTheme.borderLight,
        ),
        boxShadow: [
          BoxShadow(
            color: SomaflowNotificationTheme.sageDark
                .withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: const Column(
        children: [
          Icon(
            Icons.notifications_none_rounded,
            size: 38,
            color: SomaflowNotificationTheme.sageMuted,
          ),

          SizedBox(height: 10),

          Text(
            'No notifications right now.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: SomaflowNotificationTheme.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------
// SAME ORGANIC BACKGROUND AS ATTENDANCE SCREEN
// ------------------------------------------------------------

class _SomaflowNotificationBackgroundPainter
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    Paint fill(Color color) =>
        Paint()..color = color.withValues(alpha: 0.9);

    // Top-left sage curve
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..cubicTo(
          w * 0.28,
          h * 0.03,
          w * 0.2,
          h * 0.18,
          0,
          h * 0.2,
        )
        ..close(),
      fill(SomaflowNotificationTheme.sageMuted),
    );

    // Top-right warm sand curve
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.62, 0)
        ..quadraticBezierTo(
          w * 0.72,
          h * 0.1,
          w,
          h * 0.09,
        )
        ..lineTo(w, 0)
        ..close(),
      fill(SomaflowNotificationTheme.sand),
    );

    // Bottom-right terracotta curve
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.55, h)
        ..quadraticBezierTo(
          w * 0.7,
          h * 0.86,
          w,
          h * 0.84,
        )
        ..lineTo(w, h)
        ..close(),
      fill(SomaflowNotificationTheme.terracotta),
    );
  }

  @override
  bool shouldRepaint(
    covariant CustomPainter oldDelegate,
  ) =>
      false;
}
