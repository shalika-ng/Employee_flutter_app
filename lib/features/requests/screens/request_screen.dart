import 'package:material_ui/material_ui.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:redux/redux.dart';

import '../../../redux/app_state.dart';
import '../models/request_models.dart';
import '../redux/request_actions.dart';
import '../redux/request_state.dart';
import '../services/request_page_service.dart';
import 'apply_leave_screen.dart';
import 'apply_permission_screen.dart';
import 'apply_regularization_screen.dart';

/// Earthy Warm palette, identical to the web Requests page.
class _C {
  static const olive = Color(0xFF5D6953);
  static const oliveDeep = Color(0xFF414B3A);
  static const oliveMid = Color(0xFF707C65);
  static const oliveText = Color(0xFF46513F);
  static const oliveWash = Color(0xFFF6F8F3);
  static const oliveTint = Color(0xFFEAF0E6);
  static const oliveBorder = Color(0xFFD9E2D2);

  static const terracotta = Color(0xFFC87961);
  static const terracottaDark = Color(0xFFB86A54);

  static const coral = Color(0xFFC85D44);
  static const coralBg = Color(0xFFFEF1EC);
  static const coralBorder = Color(0xFFF4C8B9);
  static const amber = Color(0xFF9B6A38);
  static const amberBg = Color(0xFFFDF8F0);
  static const amberBorder = Color(0xFFEDD7BE);

  static const page = Color(0xFFF3EFE9);
  static const surface = Color(0xFFFCFAF7);
  static const sand = Color(0xFFF7F3EB);
  static const border = Color(0xFFE5DDCE);
  static const borderSoft = Color(0xFFECE3D3);
  static const warmSand = Color(0xFFE3BF96);

  static const text = Color(0xFF1C1917);
  static const textMuted = Color(0xFF57534E);
  static const textSubtle = Color(0xFF78716C);
}

class _TypeTheme {
  const _TypeTheme({
    required this.title,
    required this.icon,
    required this.color,
    required this.panelBg,
    required this.panelBorder,
  });

  final String title;
  final IconData icon;
  final Color color;
  final Color panelBg;
  final Color panelBorder;
}

_TypeTheme _themeFor(String type) {
  switch (type) {
    case 'LEAVE':
      return const _TypeTheme(
        title: 'Leave Request',
        icon: Icons.calendar_month_rounded,
        color: _C.olive,
        panelBg: Color(0xFFF6F8F3),
        panelBorder: Color(0xFFE5ECE0),
      );
    case 'PERMISSION':
      return const _TypeTheme(
        title: 'Permission Request',
        icon: Icons.access_time_rounded,
        color: _C.amber,
        panelBg: Color(0xFFFDF9F0),
        panelBorder: Color(0xFFF2E7D3),
      );
    default:
      return const _TypeTheme(
        title: 'Regularization Request',
        icon: Icons.fingerprint_rounded,
        color: _C.coral,
        panelBg: Color(0xFFFDF2EE),
        panelBorder: Color(0xFFF7DDD4),
      );
  }
}

class RequestsScreen extends StatefulWidget {
  final bool embedded;
  const RequestsScreen({super.key, this.embedded = false});

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen> {
  String _activeCategory = 'ALL';
  String _activeStatus = 'All';
  late DateTime _month;

  static const _statusOptions = [
    'All',
    'Pending',
    'Approved',
    'Cancelled',
    'Rejected',
  ];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
  }

  RequestMonthFilter get _filter =>
      RequestMonthFilter(month: _month.month, year: _month.year);

  void _reload(Store<AppState> store) {
    store.dispatch(FetchLeaveRequestsAction(_filter));
    store.dispatch(FetchPermissionRequestsAction(_filter));
    store.dispatch(FetchRegularizationRequestsAction(_filter));
    store.dispatch(FetchPermissionBalanceAction());
  }

  @override
  Widget build(BuildContext context) {
    return StoreConnector<AppState, RequestState>(
      onInit: _reload,
      converter: (store) => store.state.request,
      builder: (context, rs) {
        final all = RequestPageService.buildItems(rs);
        final filtered = all.where((r) {
          if (_activeCategory != 'ALL' && r.type != _activeCategory) {
            return false;
          }
          if (_activeStatus != 'All' &&
              r.status.toUpperCase() != _activeStatus.toUpperCase()) {
            return false;
          }
          return true;
        }).toList();

        final content = RefreshIndicator(
          color: _C.terracotta,
          onRefresh: () async =>
              _reload(StoreProvider.of<AppState>(context, listen: false)),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: EdgeInsets.fromLTRB(16, widget.embedded ? 4 : 16, 16, 24),
            children: [
              _buildTitleRow(),
              const SizedBox(height: 18),
              _buildQuickActionTriggers(),
              const SizedBox(height: 18),
              _buildBalanceCards(rs),
              const SizedBox(height: 18),
              _buildFilters(all),
              const SizedBox(height: 16),
              _buildHistoryHeader(),
              const SizedBox(height: 14),
              if (rs.isLoading && all.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: CircularProgressIndicator(color: _C.terracotta),
                  ),
                )
              else if (rs.firstListError != null && all.isEmpty)
                _buildErrorState(rs.firstListError!)
              else if (filtered.isEmpty)
                _buildEmptyState()
              else
                ...filtered.map(
                  (req) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildRequestCard(req),
                  ),
                ),
              if (filtered.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Center(
                    child: Text(
                      'Showing ${filtered.length} of ${all.length} '
                      '${all.length == 1 ? 'request' : 'requests'}',
                      style: const TextStyle(
                        color: _C.textMuted,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );

        if (widget.embedded) return content;

        return Scaffold(
          backgroundColor: _C.page,
          body: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(painter: _EarthyBackgroundPainter()),
              ),
              SafeArea(child: content),
            ],
          ),
        );
      },
    );
  }

  /* -------------------------- 1. TITLE & MONTH ROW ------------------------ */

  Widget _buildTitleRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'WORKFLOW & APPROVALS',
                style: TextStyle(
                  color: _C.olive,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Requests Hub',
                style: TextStyle(
                  color: _C.text,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                ),
              ),
            ],
          ),
        ),
        GestureDetector(
          onTap: _pickMonth,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: _C.sand,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _C.border),
              boxShadow: [
                BoxShadow(
                  color: _C.oliveDeep.withValues(alpha: 0.04),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 13,
                  color: _C.oliveMid,
                ),
                const SizedBox(width: 7),
                Text(
                  RequestPageService.monthLabel(_month),
                  style: const TextStyle(
                    color: _C.oliveText,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 17,
                  color: _C.textMuted,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _pickMonth() {
    final store = StoreProvider.of<AppState>(context, listen: false);
    final monthNames = List.generate(
      12,
      (i) =>
          RequestPageService.monthLabel(DateTime(2000, i + 1)).split(' ').first,
    );
    final minYear = DateTime.now().year - 5;
    final maxYear = DateTime.now().year + 5;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _C.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        var selectedYear = _month.year.clamp(minYear, maxYear);
        var selectedMonth = _month.month;
        return StatefulBuilder(
          builder: (context, setBottomSheetState) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Text(
                        'Filter Month & Year',
                        style: TextStyle(
                          color: _C.text,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: selectedYear > minYear
                            ? () => setBottomSheetState(() => selectedYear--)
                            : null,
                        icon: const Icon(Icons.chevron_left_rounded),
                        color: _C.olive,
                      ),
                      Text(
                        '$selectedYear',
                        style: const TextStyle(
                          color: _C.oliveText,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      IconButton(
                        onPressed: selectedYear < maxYear
                            ? () => setBottomSheetState(() => selectedYear++)
                            : null,
                        icon: const Icon(Icons.chevron_right_rounded),
                        color: _C.olive,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: 12,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: 2.4,
                        ),
                    itemBuilder: (_, index) {
                      final month = index + 1;
                      final selected = month == selectedMonth;
                      return GestureDetector(
                        onTap: () =>
                            setBottomSheetState(() => selectedMonth = month),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          decoration: BoxDecoration(
                            color: selected ? _C.olive : _C.sand,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: selected ? _C.oliveDeep : _C.borderSoft,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            monthNames[index],
                            style: TextStyle(
                              color: selected ? Colors.white : _C.textMuted,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        setState(
                          () => _month = DateTime(selectedYear, selectedMonth),
                        );
                        _reload(store);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _C.terracotta,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Apply Filter',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /* ----------------------- 2. QUICK ACTION BUTTONS ---------------------- */

  Widget _buildQuickActionTriggers() {
    return Row(
      children: [
        Expanded(
          child: _actionButton(
            label: 'Leave',
            icon: Icons.calendar_month_rounded,
            isPrimary: true,
            onTap: () => _openForm('LEAVE'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _actionButton(
            label: 'Permission',
            icon: Icons.access_time_rounded,
            isPrimary: false,
            onTap: () => _openForm('PERMISSION'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _actionButton(
            label: 'Regularize',
            icon: Icons.fingerprint_rounded,
            isPrimary: false,
            onTap: () => _openForm('REGULARIZE'),
          ),
        ),
      ],
    );
  }

  Widget _actionButton({
    required String label,
    required IconData icon,
    required bool isPrimary,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: isPrimary ? _C.terracotta : _C.oliveWash,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isPrimary ? _C.terracottaDark : _C.oliveBorder,
          ),
          boxShadow: [
            BoxShadow(
              color: isPrimary
                  ? _C.terracotta.withValues(alpha: 0.35)
                  : _C.oliveDeep.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: isPrimary ? Colors.white : _C.oliveMid,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: isPrimary ? Colors.white : _C.oliveText,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openForm(String type) {
    final Widget page;
    switch (type.toUpperCase()) {
      case 'LEAVE':
        page = const ApplyLeaveScreen();
        break;
      case 'PERMISSION':
        page = const ApplyPermissionScreen();
        break;
      default:
        page = const ApplyRegularizationScreen();
    }
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  /* ------------------------- 3. BALANCE TRACKER CARDS ----------------------- */

  String _num(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  Widget _buildBalanceCards(RequestState rs) {
    final leave = rs.leaveBalance;
    final perm = rs.permissionBalance;
    final pendingReg = rs.regularizationRequests
        .where((r) => r.status.toUpperCase() == 'PENDING')
        .length;
    final totalReg = rs.regularizationRequests.length;

    return SizedBox(
      height: 118,
      child: ListView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        children: [
          _balanceCard(
            title: 'LEAVE BALANCE',
            value: leave != null ? _num(leave.availableAfterReservation) : '--',
            sub: leave != null ? 'Days left' : 'Apply to view',
            progress: (leave != null && leave.current > 0)
                ? (leave.availableAfterReservation / leave.current).clamp(
                    0.0,
                    1.0,
                  )
                : 0,
            icon: Icons.calendar_month_rounded,
            gradient: const [_C.olive, _C.oliveDeep],
            border: _C.oliveDeep,
            labelBg: Colors.white24,
            labelFg: const Color(0xFFE8EEDF),
            valueColor: Colors.white,
            subColor: const Color(0xFFD8DEC7),
            iconColor: Colors.white70,
            barColor: _C.warmSand,
            trackColor: Colors.white24,
          ),
          const SizedBox(width: 12),
          _balanceCard(
            title: 'SHORT PERMISSION',
            value: perm != null ? '${perm.remainingMinutes}' : '--',
            sub: 'Mins left',
            progress: (perm != null && perm.monthlyLimit > 0)
                ? (perm.remainingMinutes / perm.monthlyLimit).clamp(0.0, 1.0)
                : 0,
            icon: Icons.access_time_rounded,
            gradient: const [Color(0xFFFFFDF8), Color(0xFFF8EBD9)],
            border: const Color(0xFFE8D4B9),
            labelBg: Colors.white,
            labelFg: const Color(0xFF815526),
            valueColor: _C.text,
            subColor: _C.amber,
            iconColor: _C.amber,
            barColor: _C.amber,
            trackColor: const Color(0xFFEDD7BE),
          ),
          const SizedBox(width: 12),
          _balanceCard(
            title: 'BIOMETRIC LOG',
            value: pendingReg.toString().padLeft(2, '0'),
            sub: 'Pending',
            progress: totalReg > 0 ? pendingReg / totalReg : 0,
            icon: Icons.fingerprint_rounded,
            gradient: const [Color(0xFFFFF8F5), Color(0xFFFCE5DC)],
            border: const Color(0xFFF3C9BB),
            labelBg: Colors.white,
            labelFg: const Color(0xFFB24832),
            valueColor: const Color(0xFFB24832),
            subColor: _C.coral,
            iconColor: _C.coral,
            barColor: _C.coral,
            trackColor: _C.coralBorder,
          ),
        ],
      ),
    );
  }

  Widget _balanceCard({
    required String title,
    required String value,
    required String sub,
    required double progress,
    required IconData icon,
    required List<Color> gradient,
    required Color border,
    required Color labelBg,
    required Color labelFg,
    required Color valueColor,
    required Color subColor,
    required Color iconColor,
    required Color barColor,
    required Color trackColor,
  }) {
    return Container(
      width: 170,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradient,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: _C.oliveDeep.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: labelBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 8.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                      color: labelFg,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(icon, size: 16, color: iconColor),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: valueColor,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  sub,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: subColor,
                  ),
                ),
              ),
            ],
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: trackColor,
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
        ],
      ),
    );
  }

  /* --------------------------- 4. FILTERS (TYPE + STATUS) ------------------- */

  Widget _buildFilters(List<RequestItemData> all) {
    int count(String t) => all.where((r) => r.type == t).length;
    final types = [
      {'key': 'ALL', 'label': 'All Requests', 'count': all.length},
      {'key': 'LEAVE', 'label': 'Leave', 'count': count('LEAVE')},
      {
        'key': 'PERMISSION',
        'label': 'Permissions',
        'count': count('PERMISSION'),
      },
      {
        'key': 'REGULARIZE',
        'label': 'Regularizations',
        'count': count('REGULARIZE'),
      },
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _C.border),
        boxShadow: [
          BoxShadow(
            color: _C.oliveDeep.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _filterLabel('TYPE'),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: types.map((f) {
                final selected = _activeCategory == f['key'];
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () =>
                        setState(() => _activeCategory = f['key'] as String),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? _C.olive : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected ? _C.olive : _C.borderSoft,
                        ),
                        boxShadow: selected
                            ? [
                                BoxShadow(
                                  color: _C.olive.withValues(alpha: 0.2),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ]
                            : null,
                      ),
                      child: Row(
                        children: [
                          Text(
                            f['label'] as String,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: selected ? Colors.white : _C.textMuted,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? Colors.white24
                                  : const Color(0xFFF3EEE4),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${f['count']}',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                color: selected ? Colors.white : _C.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: _C.borderSoft),
          const SizedBox(height: 14),
          _filterLabel('STATUS'),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: _statusOptions.map((s) {
                final selected = _activeStatus == s;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _activeStatus = s),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? _C.terracotta : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected ? _C.terracotta : _C.borderSoft,
                        ),
                        boxShadow: selected
                            ? [
                                BoxShadow(
                                  color: _C.terracotta.withValues(alpha: 0.25),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ]
                            : null,
                      ),
                      child: Text(
                        s,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: selected ? Colors.white : _C.textMuted,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterLabel(String text) => Text(
    text,
    style: const TextStyle(
      color: _C.olive,
      fontSize: 10.5,
      fontWeight: FontWeight.w900,
      letterSpacing: 1,
    ),
  );

  /* --------------------------- 5. REQUEST HISTORY --------------------------- */

  Widget _buildHistoryHeader() {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: _C.olive,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: _C.olive.withValues(alpha: 0.2),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: const Icon(
            Icons.assignment_turned_in_outlined,
            color: Colors.white,
            size: 22,
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Request history',
                style: TextStyle(
                  color: _C.text,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.3,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Leave, permission and regularization requests',
                style: TextStyle(
                  color: _C.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  (Color, Color, Color) _statusColors(String status) {
    switch (status.toUpperCase()) {
      case 'APPROVED':
        return (_C.olive, _C.oliveWash, _C.oliveBorder);
      case 'REJECTED':
        return (_C.coral, _C.coralBg, _C.coralBorder);
      case 'PENDING':
        return (_C.amber, _C.amberBg, _C.amberBorder);
      default:
        return (_C.textSubtle, _C.sand, const Color(0xFFE8E1D5));
    }
  }

  Widget _statusBadge(String status) {
    final (fg, bg, bd) = _statusColors(status);
    final label = status.isEmpty
        ? '-'
        : status[0].toUpperCase() + status.substring(1).toLowerCase();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: bd),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }

  /// REFINED COMPACT REQUEST CARD
  Widget _buildRequestCard(RequestItemData req) {
    final theme = _themeFor(req.type);
    final isApproved = req.status.toUpperCase() == 'APPROVED';
    final isPending = req.status.toUpperCase() == 'PENDING';

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _C.borderSoft, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: _C.oliveDeep.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Type accent stripe
          Container(height: 4, width: double.infinity, color: theme.color),

          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: theme.color,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: theme.color.withValues(alpha: 0.25),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Icon(theme.icon, color: Colors.white, size: 19),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            theme.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: _C.text,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            req.id,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: _C.textSubtle,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _statusBadge(req.status),
                  ],
                ),
                const SizedBox(height: 10),

                // Summary panel
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  decoration: BoxDecoration(
                    color: theme.panelBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: theme.panelBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(
                                color: Colors.black.withValues(alpha: 0.06),
                              ),
                            ),
                            child: const Icon(
                              Icons.calendar_today_outlined,
                              size: 15,
                              color: _C.oliveMid,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  req.dateRange,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                    color: _C.text,
                                  ),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  req.subInfo,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                    color: _C.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Reason block
                Container(
                  padding: const EdgeInsets.only(left: 10),
                  decoration: const BoxDecoration(
                    border: Border(
                      left: BorderSide(color: _C.oliveMid, width: 2.5),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'REASON',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                          color: _C.olive,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        req.reason,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF292524),
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Footer
                Container(
                  padding: const EdgeInsets.only(top: 8),
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: _C.borderSoft)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Icon(
                              isApproved
                                  ? Icons.verified_outlined
                                  : Icons.schedule_rounded,
                              size: 13,
                              color: isApproved ? _C.olive : _C.textSubtle,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                req.appliedOn,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: _C.textSubtle,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (req.isCancelable)
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => _confirmCancellation(req),
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: _C.coralBorder),
                              ),
                              child: Text(
                                req.actionLabel,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: _C.coral,
                                ),
                              ),
                            ),
                          ),
                        )
                      else if (isApproved)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: _C.oliveWash,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: _C.oliveBorder),
                          ),
                          child: Text(
                            req.actionLabel,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: _C.oliveText,
                            ),
                          ),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: isPending
                                ? _C.amberBg
                                : const Color(0xFFF5F5F4),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            req.actionLabel,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: isPending
                                  ? _C.amber
                                  : const Color(0xFFA8A29E),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() => _messageCard(
    'No requests found matching your selected filters.',
    _C.textMuted,
  );

  Widget _buildErrorState(String message) {
    return Column(
      children: [
        _messageCard(message, _C.coral),
        const SizedBox(height: 12),
        TextButton.icon(
          onPressed: () =>
              _reload(StoreProvider.of<AppState>(context, listen: false)),
          icon: const Icon(Icons.refresh_rounded, size: 16),
          label: const Text('Retry'),
          style: TextButton.styleFrom(foregroundColor: _C.terracotta),
        ),
      ],
    );
  }

  Widget _messageCard(String text, Color color) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(32),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: _C.border),
    ),
    child: Center(
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: color,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );

  /* -------------------------- 6. CANCEL HANDLER ------------------------- */

  void _confirmCancellation(RequestItemData req) {
    final store = StoreProvider.of<AppState>(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: _C.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: _C.borderSoft, width: 1.5)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'CANCELLATION',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                  color: _C.coral,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Cancel Request ${req.id}?',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: _C.text,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Are you sure you want to cancel this ${req.type.toLowerCase()} request? This action cannot be reversed.',
                style: const TextStyle(
                  fontSize: 13.5,
                  color: _C.textMuted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF44403C),
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: _C.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text(
                        'Keep request',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        void done(String? error) {
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                error ??
                                    'Request ${req.id} cancelled successfully.',
                              ),
                              backgroundColor: error == null
                                  ? _C.olive
                                  : _C.coral,
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          );
                        }

                        if (req.type == 'LEAVE') {
                          store.dispatch(
                            CancelLeaveAction(req.rawId, onDone: done),
                          );
                        } else if (req.type == 'PERMISSION') {
                          store.dispatch(
                            CancelPermissionAction(req.rawId, onDone: done),
                          );
                        }
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: _C.terracotta,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text(
                        'Confirm Cancel',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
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
}

/// Soft organic shapes in the web palette (olive + sand).
class _EarthyBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paintOlive = Paint()
      ..color = _C.oliveMid.withValues(alpha: 0.18)
      ..style = PaintingStyle.fill;

    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..cubicTo(
          size.width * 0.45,
          0,
          size.width * 0.55,
          size.height * 0.18,
          0,
          size.height * 0.28,
        )
        ..close(),
      paintOlive,
    );
    // Removed warm sand wave to avoid the orange patch in the top header area.
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}