import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_client.dart';
import '../../requests/screens/request_screen.dart';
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

  static const Color halfDayAmber = Color(0xFF9B6A38);
  static const Color halfDayBg = Color(0xFFFDF8F0);
  static const Color halfDayBorder = Color(0xFFF0E3D2);

  // Typography
  static const Color textCharcoal = Color(0xFF1C1917);
  static const Color textMuted = Color(0xFF78716C);
  static const Color textSubtle = Color(0xFFA8A29E);
}

typedef _T = SomaflowNotificationTheme;

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({this.onNavigate, super.key});

  final ValueChanged<int>? onNavigate;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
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

  /* ------------------------------ LOAD ------------------------------ */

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

  /* --------------------------- MARK ALL READ ------------------------ */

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
              (item) =>
                  item.isRead ? item : item.copyWith(isRead: true, readAt: now),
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

  /* ----------------------------- MARK READ -------------------------- */

  Future<void> _markRead(
    EmployeeNotification item, {
    bool showError = true,
  }) async {
    if (item.isRead || _markingIds.contains(item.id)) return;

    setState(() => _markingIds.add(item.id));

    try {
      final updated = await _service.markOneAsRead(item.id);

      if (!mounted) return;

      final currentIndex = _notifications.indexWhere((n) => n.id == item.id);
      final wasUnread = currentIndex == -1
          ? !item.isRead
          : !_notifications[currentIndex].isRead;

      setState(() {
        _notifications = _notifications
            .map((n) => n.id == item.id ? updated : n)
            .toList();

        if (wasUnread) {
          _unreadCount = (_unreadCount - 1).clamp(0, 1 << 30);
        }
      });
    } on ApiException catch (e) {
      if (!mounted) return;

      if (showError) {
        _showMessage(e.message);
      }
    } finally {
      if (mounted) {
        setState(() => _markingIds.remove(item.id));
      }
    }
  }

  Future<void> _openNotificationRequest(EmployeeNotification item) async {
    if (!item.isRead) {
      final now = DateTime.now();
      setState(() {
        _notifications = _notifications
            .map(
              (n) => n.id == item.id ? n.copyWith(isRead: true, readAt: now) : n,
            )
            .toList();
        _unreadCount = (_unreadCount - 1).clamp(0, 1 << 30);
      });
      await _markRead(item, showError: false);
      if (!mounted) return;
    }

    if (widget.onNavigate != null) {
      widget.onNavigate!(2);
      return;
    }

    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const RequestsScreen()),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        backgroundColor: _T.sageDeep,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  /* ------------------------------ BUILD ----------------------------- */

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _T.backgroundBottom,
      body: Stack(
        children: [
          // Same organic backdrop as the Attendance screen.
          const Positioned.fill(
            child: CustomPaint(painter: _SomaflowNotificationBackgroundPainter()),
          ),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: RefreshIndicator(
                    color: _T.sagePrimary,
                    backgroundColor: _T.surfaceCard,
                    onRefresh: () => _load(showLoader: false),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      children: [
                        _buildSummaryCard(),
                        const SizedBox(height: 14),
                        _buildList(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /* ------------------------------ HEADER ---------------------------- */

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: _T.backgroundBottom.withValues(alpha: 0.95),
        border: const Border(
          bottom: BorderSide(color: _T.borderLight, width: 1),
        ),
      ),
      child: Row(
        children: [
          if (Navigator.of(context).canPop())
            IconButton(
              tooltip: 'Back',
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
              color: _T.textCharcoal,
            )
          else
            const SizedBox(width: 8),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'WORKSPACE',
                  style: TextStyle(
                    color: _T.sagePrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
                Text(
                  'Notifications',
                  style: TextStyle(
                    color: _T.textCharcoal,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loading ? null : () => _load(showLoader: false),
            icon: const Icon(Icons.refresh_rounded, size: 24),
            color: _T.sagePrimary,
          ),
        ],
      ),
    );
  }

  /* --------------------------- SUMMARY CARD ------------------------- */

  Widget _buildSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: _T.chipBackground,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.notifications_none_rounded,
              size: 20,
              color: _T.sagePrimary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'INBOX',
                  style: TextStyle(
                    color: _T.sagePrimary,
                    fontSize: 10.2,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _unreadCount == 0
                      ? 'All caught up'
                      : '$_unreadCount unread',
                  style: const TextStyle(
                    color: _T.textCharcoal,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            onPressed: _markingAll || _unreadCount == 0 ? null : _markAllRead,
            style: ElevatedButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: _T.sagePrimary,
              disabledBackgroundColor: _T.sageLight,
              disabledForegroundColor: _T.sageDeep,
              elevation: 1,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              textStyle: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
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
                : const Icon(Icons.done_all_rounded, size: 16),
            label: const Text('Mark all read'),
          ),
        ],
      ),
    );
  }

  /* ------------------------------- LIST ----------------------------- */

  Widget _buildList() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: CircularProgressIndicator(color: _T.sagePrimary),
        ),
      );
    }

    if (_error != null) return _errorCard();
    if (_notifications.isEmpty) return _emptyCard();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Recent Activity',
          style: TextStyle(
            color: _T.textCharcoal,
            fontSize: 18,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 10),
        ..._notifications.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _notificationCard(item),
          ),
        ),
      ],
    );
  }

  /* --------------------- NOTIFICATION CARD (Attendance style) -------- */

    Widget _notificationCard(EmployeeNotification item) {
    final unread = !item.isRead;
    final isBusy = _markingIds.contains(item.id);
    final date = item.createdAt;

    return Container(
      decoration: BoxDecoration(
        color: _T.surfaceCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: unread ? _T.statusGreenBorder : _T.borderLight,
          width: unread ? 1.6 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: unread
                ? _T.sagePrimary.withValues(alpha: 0.16)
                : _T.sageDark.withValues(alpha: 0.04),
            blurRadius: unread ? 18 : 10,
            offset: Offset(0, unread ? 6 : 3),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Top accent bar: same sage colour for read and unread
          Positioned(
            top: 0,
            left: 10,
            right: 10,
            child: Container(
              height: 5,
              decoration: BoxDecoration(
                color: _T.sagePrimary.withValues(alpha: 0.9),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(8),
                ),
              ),
            ),
          ),
          Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: isBusy ? null : () => _openNotificationRequest(item),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (date != null) ...[
                          _dateTile(date, unread),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                style: const TextStyle(
                                  color: _T.textCharcoal,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _labelType(item.type),
                                style: const TextStyle(
                                  color: _T.textMuted,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        _statusPill(unread),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: _T.chipBackground,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.message,
                            style: TextStyle(
                              color: unread
                                  ? _T.textCharcoal
                                  : _T.textMuted,
                              fontSize: 13,
                              height: 1.4,
                              fontWeight:
                                  unread ? FontWeight.w600 : FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(
                                Icons.schedule_rounded,
                                size: 14,
                                color: _T.sageDeep,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                _formatDateTime(date),
                                style: const TextStyle(
                                  color: _T.sageDeep,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (unread)
                          ElevatedButton(
                            onPressed: isBusy ? null : () => _markRead(item),
                            style: ElevatedButton.styleFrom(
                              foregroundColor: Colors.white,
                              backgroundColor: _T.sagePrimary,
                              disabledBackgroundColor: _T.sageLight,
                              elevation: 1,
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              visualDensity: const VisualDensity(
                                horizontal: -1,
                                vertical: -1,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 7,
                              ),
                              textStyle: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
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
                                : const Text('Mark read'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dateTile(DateTime date, bool unread) {
    return ExcludeSemantics(
      child: SizedBox(
        width: 44,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 44,
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(
                color: _T.chipBackground,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Text(
                    '${date.day}',
                    style: const TextStyle(
                      color: _T.sageDeep,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    _weekdayName(date.weekday).substring(0, 3).toUpperCase(),
                    style: const TextStyle(
                      color: _T.sageDeep,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            // Unread indicator dot
            if (unread)
              Positioned(
                top: -3,
                right: -3,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: _T.terracotta,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
  Widget _statusPill(bool unread) {
    final Color fg;
    final Color bg;
    final Color bd;

    if (unread) {
      fg = _T.absentCoral;
      bg = _T.absentBg;
      bd = _T.absentBorder;
    } else {
      fg = _T.textMuted;
      bg = _T.chipBackground;
      bd = _T.borderLight;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: bd),
      ),
      child: Text(
        unread ? 'Unread' : 'Read',
        style: TextStyle(
          color: fg,
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  /* ----------------------------- ERROR / EMPTY ---------------------- */

  Widget _errorCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _T.absentBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _T.absentBorder),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline,
            color: _T.absentCoral,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _error!,
              style: const TextStyle(
                color: _T.absentCoral,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () => _load(),
            child: const Text(
              'Retry',
              style: TextStyle(
                color: _T.absentCoral,
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: _cardDecoration(),
      child: const Column(
        children: [
          Icon(
            Icons.notifications_none_rounded,
            size: 38,
            color: _T.sageMuted,
          ),
          SizedBox(height: 10),
          Text(
            'No notifications right now.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: _T.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  BoxDecoration _cardDecoration() => BoxDecoration(
    color: _T.surfaceCard,
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: _T.borderLight),
    boxShadow: [
      BoxShadow(
        color: _T.sageDark.withValues(alpha: 0.04),
        blurRadius: 10,
        offset: const Offset(0, 3),
      ),
    ],
  );

  /* ------------------------------ HELPERS --------------------------- */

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

    final hour12 = value.hour % 12 == 0 ? 12 : value.hour % 12;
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
              : '${word.substring(0, 1)}${word.substring(1).toLowerCase()}',
        )
        .join(' ');
  }

  String _weekdayName(int weekday) => const [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ][weekday - 1];
}

/* ------------------------------------------------------------------ */
/*  Same organic background as the Attendance screen                   */
/* ------------------------------------------------------------------ */

class _SomaflowNotificationBackgroundPainter extends CustomPainter {
  const _SomaflowNotificationBackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    Paint fill(Color color) => Paint()..color = color.withValues(alpha: 0.9);

    // Top-left sage curve
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..cubicTo(w * 0.28, h * 0.03, w * 0.2, h * 0.18, 0, h * 0.2)
        ..close(),
      fill(_T.sageMuted),
    );

    // Top-right sand curve
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.62, 0)
        ..quadraticBezierTo(w * 0.72, h * 0.1, w, h * 0.09)
        ..lineTo(w, 0)
        ..close(),
      fill(_T.sand),
    );

    // Bottom-right terracotta curve
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.55, h)
        ..quadraticBezierTo(w * 0.7, h * 0.86, w, h * 0.84)
        ..lineTo(w, h)
        ..close(),
      fill(_T.terracotta),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}