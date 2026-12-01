import 'package:material_ui/material_ui.dart';
import 'package:flutter_redux/flutter_redux.dart';

import '../../../redux/app_state.dart';
import '../../requests/screens/apply_leave_screen.dart';
import '../../requests/screens/apply_permission_screen.dart';
import '../../requests/screens/apply_regularization_screen.dart';
import '../models/attendance_models.dart';
import '../redux/attendance_actions.dart';
import '../redux/attendance_state.dart';
import 'attendance_request_form_screen.dart' show AttendanceRequestType;

/// Same colour values as the home screen and web dashboard.
class SomaflowTheme {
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
  static const Color warmSand = Color(0xFFD9B288);
  static const Color sand = Color(0xFFE3BF96);
  static const Color terracotta = Color(0xFFC85D44);
  static const Color sageSoftText = Color(0xFFB1BFA6);

  // Status & Telemetry Accents
  static const Color statusGreen = Color(0xFF495341);
  static const Color statusGreenBg = Color(0xFFF6F8F3);
  static const Color statusGreenBorder = Color(0xFFBFD0B5);

  static const Color absentCoral = Color(0xFFC85D44);
  static const Color absentBg = Color(0xFFFEF1EC);
  static const Color absentBorder = Color(0xFFF8D9CE);

  static const Color halfDayAmber = Color(0xFF9B6A38);
  static const Color halfDayBg = Color(0xFFFDF8F0);
  static const Color halfDayBorder = Color(0xFFF0E3D2);

  // Typography (Charcoal & Muted Sage)
  static const Color textCharcoal = Color(0xFF1C1917);
  static const Color textMuted = Color(0xFF78716C);
  static const Color textSubtle = Color(0xFFA8A29E);
}

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({this.onNavigate, super.key});

  final ValueChanged<int>? onNavigate;

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  late DateTime _month;
  bool _requestedInitialData = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_requestedInitialData) return;
    _requestedInitialData = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadMonth();
    });
  }

  void _loadMonth() {
    StoreProvider.of<AppState>(context).dispatch(
      FetchAttendanceMonthAction(month: _month.month, year: _month.year),
    );
  }

  void _loadDay(DateTime date) {
    StoreProvider.of<AppState>(context)
        .dispatch(FetchAttendanceDayAction(date: _dateKey(date)));
  }

  void _changeMonth(int offset) {
    setState(() {
      _month = DateTime(_month.year, _month.month + offset);
    });
    _loadMonth();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(_month.year, _month.month, DateTime.now().day),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(
            primary: SomaflowTheme.sagePrimary,
            onPrimary: Colors.white,
            surface: SomaflowTheme.surfaceCard,
          ),
        ),
        child: child!,
      ),
    );
    if (picked == null) return;
    if (picked.month != _month.month || picked.year != _month.year) {
      setState(() => _month = DateTime(picked.year, picked.month));
      _loadMonth();
    }
    _loadDay(picked);
  }

  void _openRequest(AttendanceRequestType type, DateTime? date) {
    if (date == null) return;
    final Widget page;
    switch (type) {
      case AttendanceRequestType.leave:
        page = ApplyLeaveScreen(initialDate: date);
        break;
      case AttendanceRequestType.permission:
        page = ApplyPermissionScreen(initialDate: date);
        break;
      case AttendanceRequestType.regularization:
        page = ApplyRegularizationScreen(initialDate: date);
        break;
    }
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StoreConnector<AppState, AttendanceState>(
      converter: (store) => store.state.attendance,
      onWillChange: (previous, current) {
        if (previous?.dayStatus == AttendanceLoadStatus.loading &&
            current.dayStatus == AttendanceLoadStatus.success &&
            current.dayData != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _showDayPopup(current.dayData!);
          });
        } else if (previous?.dayStatus == AttendanceLoadStatus.loading &&
            current.dayStatus == AttendanceLoadStatus.failure) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  current.dayError ?? 'Unable to load day details.',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                backgroundColor: SomaflowTheme.absentCoral,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            );
          });
        }
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: SomaflowTheme.backgroundBottom,
          body: Stack(
            children: [
              // Somaflow Organic Ripples Ambient Backdrop
              Positioned.fill(
                child: CustomPaint(painter: _SomaflowBackgroundPainter()),
              ),
              SafeArea(
                child: Column(
                  children: [
                    _buildHeader(),
                    Expanded(
                      child: RefreshIndicator(
                        color: SomaflowTheme.sagePrimary,
                        backgroundColor: SomaflowTheme.surfaceCard,
                        onRefresh: () async {
                          _loadMonth();
                          await Future<void>.delayed(
                            const Duration(milliseconds: 350),
                          );
                        },
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                          children: [
                            _buildMonthSelector(),
                            if (state.monthData != null) ...[
                              const SizedBox(height: 10),
                              _buildTodayCard(state.monthData!.today),
                              const SizedBox(height: 12),
                              _buildSummary(
                                state.monthData!.totals,
                                state.monthData!.days.length,
                              ),
                            ],
                            const SizedBox(height: 14),
                            _buildAttendanceList(state),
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
      },
    );
  }

  /* ------------------------------ HEADER ----------------------------- */

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: SomaflowTheme.backgroundBottom.withValues(alpha: 0.95),
        border: const Border(
          bottom: BorderSide(color: SomaflowTheme.borderLight, width: 1),
        ),
      ),
      child: Row(
        children: [
          if (Navigator.of(context).canPop())
            IconButton(
              tooltip: 'Back',
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
              color: SomaflowTheme.textCharcoal,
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
                    color: SomaflowTheme.sagePrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
                Text(
                  'Attendance',
                  style: TextStyle(
                    color: SomaflowTheme.textCharcoal,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Pick a date',
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_month_outlined, size: 24),
            color: SomaflowTheme.textCharcoal,
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loadMonth,
            icon: const Icon(Icons.refresh_rounded, size: 24),
            color: SomaflowTheme.sagePrimary,
          ),
        ],
      ),
    );
  }

  /* --------------------------- MONTH SELECTOR ------------------------ */

  Widget _buildMonthSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: _cardDecoration(),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            tooltip: 'Previous month',
            onPressed: () => _changeMonth(-1),
            icon: const Icon(Icons.chevron_left_rounded, size: 24),
            color: SomaflowTheme.sagePrimary,
            visualDensity: const VisualDensity(horizontal: -2, vertical: -2),
            constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
          ),
          Row(
            children: [
              const Icon(
                Icons.calendar_month_rounded,
                size: 16,
                color: SomaflowTheme.sagePrimary,
              ),
              const SizedBox(width: 4),
              Text(
                '${_monthName(_month.month)} ${_month.year}',
                style: const TextStyle(
                  color: SomaflowTheme.textCharcoal,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          IconButton(
            tooltip: 'Next month',
            onPressed: () => _changeMonth(1),
            icon: const Icon(Icons.chevron_right_rounded, size: 24),
            color: SomaflowTheme.sagePrimary,
            visualDensity: const VisualDensity(horizontal: -2, vertical: -2),
            constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
          ),
        ],
      ),
    );
  }

  /* ----------------------------- TODAY CARD -------------------------- */

  Widget _buildTodayCard(AttendanceToday today) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "TODAY'S PRESENCE",
                style: TextStyle(
                  color: SomaflowTheme.sagePrimary,
                  fontSize: 10.2,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                ),
              ),
              _statusPill(today.status),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            _dateLabel(DateTime.now()),
            style: const TextStyle(
              color: SomaflowTheme.textCharcoal,
              fontSize: 15.5,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: SomaflowTheme.chipBackground,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: SomaflowTheme.borderLight),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: SomaflowTheme.sageDark.withValues(alpha: 0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.fingerprint_rounded,
                    color: SomaflowTheme.sagePrimary,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Last punch',
                        style: TextStyle(
                          color: SomaflowTheme.textCharcoal,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Latest activity today',
                        style: TextStyle(
                          color: SomaflowTheme.textMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  _formatTime(today.lastPunch),
                  style: const TextStyle(
                    color: SomaflowTheme.sageDeep,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /* ------------------------------ SUMMARY ---------------------------- */

  Widget _buildSummary(AttendanceTotals totals, int totalDays) {
    final pct = totalDays == 0
        ? 0
        : ((totals.present / totalDays) * 100).round().clamp(0, 100);

    final items = <_Metric>[
      _Metric(
        'Present Days',
        '${totals.present}',
        '/$totalDays',
        Icons.check_circle_outline_rounded,
        '$pct%',
        Colors.white,
        SomaflowTheme.sagePrimary,
      ),
      _Metric(
        'Productive Hours',
        '${totals.workMinutes ~/ 60}h',
        ' ${totals.workMinutes % 60}m',
        Icons.schedule_rounded,
        null,
        SomaflowTheme.halfDayAmber,
        SomaflowTheme.halfDayBg,
      ),
      _Metric(
        'Leaves Taken',
        totals.leave.toString().padLeft(2, '0'),
        '',
        Icons.event_busy_outlined,
        null,
        SomaflowTheme.absentCoral,
        SomaflowTheme.absentBg,
      ),
      _Metric(
        'Half Days',
        totals.half.toString().padLeft(2, '0'),
        '',
        Icons.hourglass_empty_rounded,
        null,
        SomaflowTheme.sagePrimary,
        Colors.white,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Monthly Summary',
          style: TextStyle(
            color: SomaflowTheme.textCharcoal,
            fontSize: 18,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            mainAxisExtent: 104,
          ),
          itemBuilder: (context, index) {
            final m = items[index];
            final onDark = m.bg == SomaflowTheme.sagePrimary;
            final valueColor = onDark
                ? Colors.white
                : SomaflowTheme.textCharcoal;
            final softColor = onDark
                ? SomaflowTheme.sageLight
                : SomaflowTheme.textMuted;
            return Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: m.bg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: onDark ? m.bg : SomaflowTheme.borderLight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          m.label.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: onDark ? SomaflowTheme.sageLight : m.color,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      Icon(m.icon, color: m.color, size: 15),
                    ],
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: m.value,
                            style: TextStyle(
                              color: valueColor,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          if (m.suffix.isNotEmpty)
                            TextSpan(
                              text: m.suffix,
                              style: TextStyle(
                                color: softColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Text(
                    m.badge == null ? 'This month' : 'This month · ${m.badge}',
                    style: TextStyle(color: softColor, fontSize: 10.5),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  /* ----------------------------- DAY LIST ---------------------------- */

  Widget _buildAttendanceList(AttendanceState state) {
    if (state.monthStatus == AttendanceLoadStatus.loading &&
        state.monthData == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: CircularProgressIndicator(color: SomaflowTheme.sagePrimary),
        ),
      );
    }

    if (state.monthStatus == AttendanceLoadStatus.failure &&
        state.monthData == null) {
      return _errorCard(
        state.monthError ?? 'Unable to load attendance.',
        onRetry: _loadMonth,
      );
    }

    final days = state.monthData?.days ?? const <AttendanceDaySummary>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Daily Logs',
                style: TextStyle(
                  color: SomaflowTheme.textCharcoal,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            if (state.monthStatus == AttendanceLoadStatus.loading)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: SomaflowTheme.sagePrimary,
                ),
              ),
          ],
        ),
        if (state.monthError != null) ...[
          const SizedBox(height: 8),
          _errorCard(state.monthError!, onRetry: _loadMonth),
        ],
        const SizedBox(height: 10),
        if (days.isEmpty && state.monthStatus == AttendanceLoadStatus.success)
          _emptyCard('No attendance records found for this month.'),
        ...days.map(
          (day) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _dayCard(day, state),
          ),
        ),
      ],
    );
  }

  Widget _dayCard(AttendanceDaySummary day, AttendanceState state) {
    final date = day.workDate;
    final dateKey = date == null ? '' : _dateKey(date);
    final selected = dateKey.isNotEmpty && state.selectedDate == dateKey;
    final absent = _isAbsent(day);
    final showRegularization = _shouldShowRegularization(day);
    final showLopActions = _hasLop(day);

    final String subtitle;
    final Color subtitleColor;
    if (absent) {
      subtitle = 'No punches recorded';
      subtitleColor = SomaflowTheme.absentCoral;
    } else if (day.needsRegularization) {
      subtitle = 'Needs regularization';
      subtitleColor = SomaflowTheme.halfDayAmber;
    } else if (day.isLate) {
      subtitle = 'Late check-in';
      subtitleColor = SomaflowTheme.absentCoral;
    } else {
      subtitle = 'Regular shift';
      subtitleColor = SomaflowTheme.textMuted;
    }

    return Container(
      decoration: BoxDecoration(
        color: SomaflowTheme.surfaceCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: selected
              ? SomaflowTheme.sagePrimary
              : SomaflowTheme.borderLight,
          width: selected ? 1.6 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: SomaflowTheme.sageDark.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: 0,
            left: 10,
            right: 10,
            child: Container(
              height: 5,
              decoration: BoxDecoration(
                color: selected
                    ? SomaflowTheme.terracotta.withValues(alpha: 0.9)
                    : SomaflowTheme.sagePrimary.withValues(alpha: 0.9),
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
              onTap: date == null ? null : () => _loadDay(date),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (date != null) ...[
                          _dateTile(date, selected),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _dateLabel(date),
                                style: const TextStyle(
                                  color: SomaflowTheme.textCharcoal,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                subtitle,
                                style: TextStyle(
                                  color: subtitleColor,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        _statusPill(day.status),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: SomaflowTheme.chipBackground,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _metricTile(
                              'IN',
                              _formatTime(day.firstIn),
                              SomaflowTheme.sageDeep,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _metricTile(
                              'OUT',
                              _formatTime(day.lastOut),
                              SomaflowTheme.textMuted,
                            ),
                          ),
                          const SizedBox(width: 8),
                          // HRS + eye icon -> duration breakdown dialog
                          Expanded(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Flexible(
                                  child: _metricTile(
                                    'HRS',
                                    _formatDuration(day.workMinutes),
                                    SomaflowTheme.sageDeep,
                                    textAlign: TextAlign.right,
                                  ),
                                ),
                                const SizedBox(width: 2),
                                InkWell(
                                  onTap: () => _showDurationDialog(day),
                                  borderRadius: BorderRadius.circular(16),
                                  child: const Padding(
                                    padding: EdgeInsets.all(4),
                                    child: Icon(
                                      Icons.visibility_outlined,
                                      size: 18,
                                      color: SomaflowTheme.sageDeep,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (day.isLate || showLopActions) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (day.isLate) _flagChip('Late'),
                          if (showLopActions) _lopChip(day.lopValue),
                        ],
                      ),
                    ],
                    if (showRegularization || showLopActions) ...[
                      const SizedBox(height: 8),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            if (showRegularization)
                              _requestAction(
                                'Regularize',
                                AttendanceRequestType.regularization,
                                date,
                                isSolid: true,
                              ),
                            if (showRegularization && showLopActions)
                              const SizedBox(width: 6),
                            if (showLopActions) ...[
                              _requestAction(
                                'Leave',
                                AttendanceRequestType.leave,
                                date,
                              ),
                              const SizedBox(width: 6),
                              _requestAction(
                                'Permission',
                                AttendanceRequestType.permission,
                                date,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dateTile(DateTime date, bool selected) {
    final color = selected ? Colors.white : SomaflowTheme.sageDeep;
    return ExcludeSemantics(
      child: Container(
        width: 44,
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? SomaflowTheme.terracotta
              : SomaflowTheme.chipBackground,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              '${date.day}',
              style: TextStyle(
                color: color,
                fontSize: 17,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              _weekdayName(date.weekday).substring(0, 3).toUpperCase(),
              style: TextStyle(
                color: color,
                fontSize: 9,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /* ------------------------ DURATION BREAKDOWN ----------------------- */

  String _hm(int minutes) => '${minutes ~/ 60}h ${minutes % 60}m';

  void _showDurationDialog(AttendanceDaySummary day) {
    final date = day.workDate;
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: SomaflowTheme.surfaceContainerLow,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: SomaflowTheme.borderLight),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'BREAKDOWN',
                          style: TextStyle(
                            color: SomaflowTheme.sagePrimary,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Duration breakdown',
                          style: TextStyle(
                            color: SomaflowTheme.textCharcoal,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          date == null ? '' : _dateKey(date),
                          style: const TextStyle(
                            color: SomaflowTheme.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close_rounded, size: 20),
                    color: SomaflowTheme.textMuted,
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: SomaflowTheme.borderLight),
                ),
                child: Column(
                  children: [
                    _durationRow(
                      'Work',
                      _hm(day.workMinutes),
                      SomaflowTheme.textCharcoal,
                    ),
                    const Divider(height: 1, color: SomaflowTheme.borderSubtle),
                    _durationRow(
                      'Break',
                      _hm(day.breakMinutes),
                      SomaflowTheme.halfDayAmber,
                    ),
                    const Divider(height: 1, color: SomaflowTheme.borderSubtle),
                    _durationRow(
                      'Permission',
                      _hm(day.permissionMinutes),
                      SomaflowTheme.sagePrimary,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: FilledButton.styleFrom(
                    backgroundColor: SomaflowTheme.sagePrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'CLOSE',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _durationRow(String label, String value, Color valueColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: SomaflowTheme.textMuted,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  /* --------------------------- DAY DETAIL SHEET ---------------------- */

  void _showDayPopup(AttendanceDayData data) {
    final date = DateTime.tryParse(data.date);
    final dayState = AttendanceState(
      dayStatus: AttendanceLoadStatus.success,
      selectedDate: data.date,
      dayData: data,
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => FractionallySizedBox(
        heightFactor: 0.86,
        child: Container(
          decoration: const BoxDecoration(
            color: SomaflowTheme.backgroundBottom,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(
              top: BorderSide(color: SomaflowTheme.borderLight, width: 1.5),
            ),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 10),
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: SomaflowTheme.borderLight,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'SHIFT AUDIT LOG',
                            style: TextStyle(
                              color: SomaflowTheme.sagePrimary,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.1,
                            ),
                          ),
                          Text(
                            date == null
                                ? 'Attendance Details'
                                : '${_weekdayName(date.weekday)}, ${data.date}',
                            style: const TextStyle(
                              color: SomaflowTheme.textCharcoal,
                              fontSize: 21,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                      style: IconButton.styleFrom(
                        backgroundColor: SomaflowTheme.chipBackground,
                        foregroundColor: SomaflowTheme.textCharcoal,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: SomaflowTheme.borderLight),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                  child: _buildDayDetails(dayState),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
                decoration: const BoxDecoration(
                  border: Border(
                    top: BorderSide(color: SomaflowTheme.borderLight),
                  ),
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context),
                    style: FilledButton.styleFrom(
                      backgroundColor: SomaflowTheme.sagePrimary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Close',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDayDetails(AttendanceState state) {
    if (state.dayStatus == AttendanceLoadStatus.loading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: CircularProgressIndicator(color: SomaflowTheme.sagePrimary),
        ),
      );
    }
    if (state.dayStatus == AttendanceLoadStatus.failure) {
      return _errorCard(
        state.dayError ?? 'Unable to load day details.',
        onRetry: () {
          final selectedDate = state.selectedDate;
          if (selectedDate != null) {
            StoreProvider.of<AppState>(context)
                .dispatch(FetchAttendanceDayAction(date: selectedDate));
          }
        },
      );
    }

    final data = state.dayData;
    if (data == null) return const SizedBox.shrink();
    final summary = data.summary;

    Widget title(String t) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        t,
        style: const TextStyle(
          color: SomaflowTheme.textCharcoal,
          fontSize: 15,
          fontWeight: FontWeight.w800,
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Daily Metric Summary',
                  style: TextStyle(
                    color: SomaflowTheme.textCharcoal,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                data.date,
                style: const TextStyle(
                  color: SomaflowTheme.textMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (summary == null)
            const Text(
              'No day summary is available.',
              style: TextStyle(color: SomaflowTheme.textMuted, fontSize: 14),
            )
          else ...[
            Row(
              children: [
                _statusPill(summary.status),
                if (summary.lopValue != '0.00' && summary.lopValue != '0') ...[
                  const SizedBox(width: 8),
                  _lopChip(summary.lopValue),
                ],
              ],
            ),
            const SizedBox(height: 10),
            _detailPair('First in', _formatTime(summary.firstIn)),
            _detailPair('Last out', _formatTime(summary.lastOut)),
            _detailPair('Break time', _formatDuration(summary.breakMinutes)),
            _detailPair(
              'Permission duration',
              _formatDuration(summary.permissionMinutes),
            ),
          ],
          if (data.sessions.isNotEmpty) ...[
            const Divider(height: 28, color: SomaflowTheme.borderLight),
            title('Recorded Sessions'),
            ...data.sessions.map(
              (session) => _detailPair(
                session.flag ?? 'Session',
                '${_formatTime(session.inAt)} – ${_formatTime(session.outAt)}'
                '${session.durationMinutes == null ? '' : ' · ${_formatDuration(session.durationMinutes!)}'}',
              ),
            ),
          ],
          if (data.punches.isNotEmpty) ...[
            const Divider(height: 28, color: SomaflowTheme.borderLight),
            title('Biometric Punch Log'),
            ...data.punches.map(
              (punch) => _detailPair(
                '${punch.direction}${punch.isCorrection ? ' · Correction' : ''}',
                '${_formatTime(punch.punchedAt)}'
                    '${punch.sourceType.isEmpty ? '' : ' · ${punch.sourceType}'}',
              ),
            ),
          ],
          if (data.breakGaps.isNotEmpty) ...[
            const Divider(height: 28, color: SomaflowTheme.borderLight),
            title('Break Gaps'),
            ...data.breakGaps.indexed.map(
              (e) => _detailPair('Break ${e.$1 + 1}', _formatAttributes(e.$2)),
            ),
          ],
          if (data.permissions.isNotEmpty) ...[
            const Divider(height: 28, color: SomaflowTheme.borderLight),
            title('Permissions'),
            ...data.permissions.indexed.map(
              (e) => _detailPair(
                'Permission ${e.$1 + 1}',
                _formatAttributes(e.$2),
              ),
            ),
          ],
          if (data.flags.needsRegularization ||
              data.flags.isLate ||
              data.flags.excessBreak ||
              data.flags.isLocked) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (data.flags.needsRegularization)
                  _flagChip('Needs regularization'),
                if (data.flags.isLate) _flagChip('Late punch'),
                if (data.flags.excessBreak) _flagChip('Excess break'),
                if (data.flags.isLocked) _flagChip('Record locked'),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _detailPair(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: SomaflowTheme.textMuted,
                fontSize: 14,
              ),
            ),
          ),
          Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: SomaflowTheme.textCharcoal,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  /* ----------------------------- SMALL PIECES ------------------------ */

  Widget _statusPill(String status) {
    final upper = status.toUpperCase();
    final Color fg;
    final Color bg;
    final Color bd;

    if (upper.contains('PRESENT') || upper == 'IN') {
      fg = SomaflowTheme.statusGreen;
      bg = SomaflowTheme.statusGreenBg;
      bd = SomaflowTheme.statusGreenBorder;
    } else if (upper.contains('HALF')) {
      fg = SomaflowTheme.halfDayAmber;
      bg = SomaflowTheme.halfDayBg;
      bd = SomaflowTheme.halfDayBorder;
    } else if (upper == 'LEAVE' ||
        upper == 'ABSENT' ||
        upper == 'OUT' ||
        upper == 'INSUFFICIENT') {
      fg = SomaflowTheme.absentCoral;
      bg = SomaflowTheme.absentBg;
      bd = SomaflowTheme.absentBorder;
    } else if (upper == 'HOLIDAY') {
      fg = SomaflowTheme.sagePrimary;
      bg = SomaflowTheme.sageWash;
      bd = SomaflowTheme.statusGreenBorder;
    } else {
      fg = SomaflowTheme.textMuted;
      bg = SomaflowTheme.chipBackground;
      bd = SomaflowTheme.borderLight;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: bd),
      ),
      child: Text(
        _statusLabel(status),
        style: TextStyle(
          color: fg,
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _metricTile(
    String label,
    String value,
    Color valueColor, {
    TextAlign textAlign = TextAlign.left,
  }) {
    return RichText(
      textAlign: textAlign,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      text: TextSpan(
        children: [
          TextSpan(
            text: '$label ',
            style: const TextStyle(
              color: SomaflowTheme.textMuted,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          TextSpan(
            text: value,
            style: TextStyle(
              color: valueColor,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _requestAction(
    String label,
    AttendanceRequestType type,
    DateTime? date, {
    bool isSolid = false,
  }) {
    return ElevatedButton(
      onPressed: date == null ? null : () => _openRequest(type, date),
      style: ElevatedButton.styleFrom(
        foregroundColor: isSolid ? Colors.white : SomaflowTheme.sageDeep,
        backgroundColor: isSolid
            ? SomaflowTheme.sagePrimary
            : SomaflowTheme.chipBackground,
        elevation: isSolid ? 1 : 0,
        side: isSolid
            ? BorderSide.none
            : const BorderSide(color: SomaflowTheme.borderLight),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: const VisualDensity(horizontal: -1, vertical: -1),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(label),
    );
  }

  Widget _flagChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: SomaflowTheme.halfDayBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: SomaflowTheme.halfDayBorder),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: SomaflowTheme.halfDayAmber,
          fontSize: 12.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _lopChip(String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: SomaflowTheme.absentBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: SomaflowTheme.absentBorder),
      ),
      child: Text(
        'LOP $value',
        style: const TextStyle(
          color: SomaflowTheme.absentCoral,
          fontSize: 12.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _errorCard(String message, {required VoidCallback onRetry}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SomaflowTheme.absentBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: SomaflowTheme.absentBorder),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline,
            color: SomaflowTheme.absentCoral,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: SomaflowTheme.absentCoral,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text(
              'Retry',
              style: TextStyle(
                color: SomaflowTheme.absentCoral,
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyCard(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: _cardDecoration(),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: SomaflowTheme.textMuted,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration() => BoxDecoration(
    color: SomaflowTheme.surfaceCard,
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: SomaflowTheme.borderLight),
    boxShadow: [
      BoxShadow(
        color: SomaflowTheme.sageDark.withValues(alpha: 0.04),
        blurRadius: 10,
        offset: const Offset(0, 3),
      ),
    ],
  );
}

class _Metric {
  const _Metric(
    this.label,
    this.value,
    this.suffix,
    this.icon,
    this.badge,
    this.color,
    this.bg,
  );

  final String label, value, suffix;
  final IconData icon;
  final String? badge;
  final Color color, bg;
}

/// Same corner shapes as the home screen.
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

/* ------------------------------------------------------------------ */
/*  Helpers                                                            */
/* ------------------------------------------------------------------ */

bool _isAbsent(AttendanceDaySummary day) {
  final s = day.status.toUpperCase();
  if (s == 'ABSENT') return true;
  const nonWorking = {'WEEKLY_OFF', 'HOLIDAY', 'LEAVE', 'HALF_DAY'};
  return !nonWorking.contains(s) && day.firstIn == null && day.lastOut == null;
}

bool _shouldShowRegularization(AttendanceDaySummary day) {
  final s = day.status.toUpperCase();
  if (s == 'WEEKLY_OFF' || s == 'HOLIDAY' || s == 'LEAVE') {
    return day.needsRegularization;
  }
  return day.needsRegularization || day.firstIn == null || day.lastOut == null;
}

bool _hasLop(AttendanceDaySummary day) =>
    (double.tryParse(day.lopValue) ?? 0) > 0;

String _dateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

String _dateLabel(DateTime? date) {
  if (date == null) return 'Date unavailable';
  return '${_weekdayName(date.weekday)}, ${_monthName(date.month)} ${date.day}';
}

String _statusLabel(String status) => status
    .toLowerCase()
    .split('_')
    .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
    .join(' ');

String _formatTime(DateTime? date) {
  if (date == null) return '—';
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  final period = date.hour < 12 ? 'AM' : 'PM';
  return '$hour:$minute $period';
}

String _formatDuration(int minutes) {
  if (minutes <= 0) return '0m';
  final hours = minutes ~/ 60;
  final remaining = minutes % 60;
  if (hours == 0) return '${remaining}m';
  if (remaining == 0) return '${hours}h';
  return '${hours}h ${remaining}m';
}

String _formatAttributes(Map<String, dynamic> attributes) {
  final values = attributes.entries
      .where((e) => e.value != null)
      .map((e) => '${e.key.replaceAll('_', ' ')}: ${e.value}')
      .take(3)
      .toList();
  return values.isEmpty ? '—' : values.join(' · ');
}

String _monthName(int month) => const [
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
][month - 1];

String _weekdayName(int weekday) => const [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
][weekday - 1];
