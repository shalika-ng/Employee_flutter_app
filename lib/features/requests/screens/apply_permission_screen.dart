import 'package:material_ui/material_ui.dart';
import 'package:flutter_redux/flutter_redux.dart';

import '../../../core/somaflow_theme.dart';
import '../../../redux/app_state.dart';
import '../models/request_models.dart';
import '../redux/request_actions.dart';
import '../redux/request_state.dart';
import 'request_form_widgets.dart';

/// Flutter version of the web "Request permission" page.
/// Sent to the API: perm_date, start_time (HH:mm), minutes (end - start), reason.
/// Session type and permission count are UI-only, same as the web page.
///
/// Layout (same pattern as the Apply for leave screen):
///  - Session:        In / Out tiles in one row, then the count dropdown
///  - Date & Time:    Permission date, then Start | End in one row,
///                    then the total-time summary
///  - Details:        Reason, then Attachment (stacked)
class ApplyPermissionScreen extends StatefulWidget {
  final DateTime? initialDate;
  const ApplyPermissionScreen({super.key, this.initialDate});

  @override
  State<ApplyPermissionScreen> createState() => _ApplyPermissionScreenState();
}

class _ApplyPermissionScreenState extends State<ApplyPermissionScreen> {
  static const _counts = {
    1: '1 Slot',
    2: '2 Slots',
    3: '3 Slots',
    4: '4 Slots',
  };

  /// Single spacing value used between fields inside a section.
  static const double _gap = 14;

  final _reason = TextEditingController();
  DateTime? _date;
  String _session = 'IN';
  int _count = 1;
  TimeOfDay? _start;

  String? _error;
  bool _submitting = false;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    _date = widget.initialDate;
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  // ───────────────────────── helpers ─────────────────────────

  int get _minutes {
    if (_start == null) return 0;
    return _count * 30;
  }

  TimeOfDay? get _autoEndTime {
    if (_start == null) return null;
    final startMinutes = (_start!.hour * 60) + _start!.minute;
    final endMinutes = startMinutes + _minutes;
    if (endMinutes > 24 * 60) return null;
    return TimeOfDay(hour: endMinutes ~/ 60, minute: endMinutes % 60);
  }

  Future<void> _pickDate() async {
    final d = await pickDate(context, initial: _date);
    if (d == null) return;
    setState(() {
      _error = null;
      _date = d;
    });
  }

  Future<void> _pickStart() async {
    final t = await pickTime(context, initial: _start);
    if (t == null) return;
    setState(() {
      _error = null;
      _start = t;
    });
  }

  void _submit() {
    final reason = _reason.text.trim();
    final computedEnd = _autoEndTime;

    if (_date == null) {
      return setState(() => _error = 'Please select the permission date.');
    }
    if (_start == null) {
      return setState(() => _error = 'Please select the start time.');
    }
    if (computedEnd == null) {
      return setState(
        () => _error =
            'Selected start time and slot count exceed same-day time range.',
      );
    }
    if (reason.isEmpty) {
      return setState(
        () => _error = 'Please enter a reason for your permission request.',
      );
    }

    setState(() {
      _error = null;
      _submitting = true;
    });

    StoreProvider.of<AppState>(context, listen: false).dispatch(
      ApplyPermissionAction(
        PermissionRequestPayload(
          permDate: fmtDate(_date!),
          startTime: fmtTime(_start!),
          minutes: _minutes,
          reason: reason,
        ),
        onDone: (err) {
          if (!mounted) return;
          setState(() {
            _submitting = false;
            if (err == null) {
              _submitted = true;
            } else {
              _error = err;
            }
          });
        },
      ),
    );
  }

  // ───────────────────────── build ─────────────────────────

  @override
  Widget build(BuildContext context) {
    final m = _minutes;
    final autoEnd = _autoEndTime;
    return StoreConnector<AppState, RequestState>(
      converter: (store) => store.state.request,
      onInit: (store) {
        if (store.state.request.permissionBalance == null &&
            !store.state.request.permissionBalanceLoading) {
          store.dispatch(FetchPermissionBalanceAction());
        }
      },
      builder: (context, rs) => RequestFormPage(
        badge: 'Short L Permission',
        title: 'Request permission',
        subtitle: '',
        stepLabel: '',
        successTag: 'PERMISSION REQUEST PROCESSED',
        successMessage:
            'Your short time permission request has been submitted successfully. Your reporting manager will review it shortly.',
        headerIcon: Icons.access_time_rounded,
        submitted: _submitted,
        submitting: _submitting,
        error: _error,
        onSubmit: _submit,
        fields: [
          FormSection(
            title: 'Permission balance',
            child: _PermissionBalanceSummary(
              balance: rs.permissionBalance,
              loading: rs.permissionBalanceLoading,
            ),
          ),

          // 1 ─ Session: In / Out tiles in one row, then the count dropdown
          FormSection(
            title: 'Session',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SessionRow(
                  selected: _session,
                  options: const [
                    _SessionOption('IN', 'In', Icons.login_rounded),
                    _SessionOption('OUT', 'Out', Icons.logout_rounded),
                  ],
                  onChanged: (v) => setState(() {
                    _error = null;
                    _session = v;
                  }),
                ),
                const SizedBox(height: _gap),
                FormLabel(
                  text: 'Permission count',
                  child: AppDropdown<int>(
                    value: _count,
                    items: _counts,
                    onChanged: (v) => setState(() {
                      _count = v ?? _count;
                    }),
                  ),
                ),
              ],
            ),
          ),

          // 2 ─ Date & Time: date, then Start | End, then total time
          FormSection(
            title: 'Date & Time',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FormLabel(
                  text: 'Permission date',
                  child: PickerField(
                    value: _date == null ? null : displayDate(_date!),
                    placeholder: 'Select date',
                    icon: Icons.calendar_today_rounded,
                    onTap: _pickDate,
                  ),
                ),
                const SizedBox(height: _gap),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: FormLabel(
                        text: 'Start time',
                        child: PickerField(
                          value: _start?.format(context),
                          placeholder: 'Select time',
                          icon: Icons.access_time_rounded,
                          onTap: _pickStart,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FormLabel(
                        text: 'End time',
                        child: PickerField(
                          value: autoEnd?.format(context),
                          placeholder: 'Auto-calculated',
                          icon: Icons.access_time_filled_rounded,
                          onTap: () {},
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'End time is calculated automatically: 1 slot = 30 mins.',
                  style: TextStyle(
                    fontSize: 12,
                    color: SomaflowTheme.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (m > 0) ...[
                  const SizedBox(height: 10),
                  _DurationChip(
                    label:
                        'Total: $m mins (${(m / 60).toStringAsFixed(1)} hrs)',
                  ),
                ],
              ],
            ),
          ),

          // 3 ─ Details: Reason, then Attachment
          FormSection(
            title: 'Details',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FormLabel(
                  text: 'Reason',
                  child: ReasonField(
                    controller: _reason,
                    lines: 5,
                    hint:
                        'Enter the specific reason for requesting this permission slot...',
                  ),
                ),
                const SizedBox(height: _gap),
                const FormLabel(
                  text: 'Attachment (optional)',
                  required: false,
                  child: AttachmentPlaceholder(
                    helper: 'No file chosen (PDF, PNG, JPG up to 10MB)',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/* ───────────────────── session tiles (one row) ───────────────────── */

class _SessionOption {
  final String value;
  final String title;
  final IconData? icon;
  const _SessionOption(this.value, this.title, [this.icon]);
}

/// Equal-width tiles in a single row. Height (48) and corner radius (16)
/// match the dropdown / date fields so every control lines up.
class _SessionRow extends StatelessWidget {
  final String selected;
  final List<_SessionOption> options;
  final ValueChanged<String> onChanged;

  const _SessionRow({
    required this.selected,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < options.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(child: _tile(options[i])),
        ],
      ],
    );
  }

  Widget _tile(_SessionOption o) {
    final isSelected = o.value == selected;
    final fg = isSelected ? Colors.white : SomaflowTheme.textCharcoal;
    return GestureDetector(
      onTap: () => onChanged(o.value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? SomaflowTheme.sagePrimary : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? SomaflowTheme.sagePrimary
                : SomaflowTheme.borderLight,
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (o.icon != null) ...[
                Icon(o.icon, size: 17, color: fg),
                const SizedBox(width: 8),
              ],
              Text(
                o.title,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w900,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/* ───────────────────── total-time summary ───────────────────── */

class _DurationChip extends StatelessWidget {
  final String label;
  const _DurationChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: SomaflowTheme.sageLight),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.timelapse_rounded,
            size: 16,
            color: SomaflowTheme.sagePrimary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: SomaflowTheme.sageDeep,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionBalanceSummary extends StatelessWidget {
  const _PermissionBalanceSummary({
    required this.balance,
    required this.loading,
  });

  final PermissionBalance? balance;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final remaining = balance?.remainingMinutes;
    final used = balance?.usedMinutes;

    return Row(
      children: [
        Expanded(
          child: _PermissionStatTile(
            label: 'Available',
            value: loading ? '...' : (remaining?.toString() ?? '--'),
            icon: Icons.check_circle_outline_rounded,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _PermissionStatTile(
            label: 'Taken',
            value: loading ? '...' : (used?.toString() ?? '--'),
            icon: Icons.trending_down_rounded,
          ),
        ),
      ],
    );
  }
}

class _PermissionStatTile extends StatelessWidget {
  const _PermissionStatTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: SomaflowTheme.borderLight),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: SomaflowTheme.sagePrimary),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: SomaflowTheme.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$value mins',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: SomaflowTheme.textCharcoal,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}