
import 'package:material_ui/material_ui.dart';
import 'package:flutter_redux/flutter_redux.dart';

import '../../../redux/app_state.dart';
import '../models/request_models.dart';
import '../redux/request_actions.dart';
import '../redux/request_state.dart';
import 'request_form_widgets.dart';

/// Flutter version of the web "Apply for leave" page.
/// Like the web page, only from_date / to_date / reason are sent to the API;
/// session type and attendance type are collected for the UI only.
class ApplyLeaveScreen extends StatefulWidget {
  final DateTime? initialDate;

  const ApplyLeaveScreen({super.key, this.initialDate});

  @override
  State<ApplyLeaveScreen> createState() => _ApplyLeaveScreenState();
}

class _ApplyLeaveScreenState extends State<ApplyLeaveScreen> {
  static const _attendanceTypes = {
    'CASUAL_LEAVE': 'Casual leave',
    'SICK_LEAVE': 'Sick leave',
    'EARNED_LEAVE': 'Earned leave',
    'OTHER': 'Other',
  };

  static const double _gap = 14;

  final _reason = TextEditingController();
  String _session = 'FULL_DAY';
  String? _attendanceType;
  DateTime? _from;
  DateTime? _to;

  String? _error;
  bool _submitting = false;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    _from = widget.initialDate;
    _to = widget.initialDate;
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  // ───────────────────────── helpers ─────────────────────────

  double? get _totalDays {
    if (_from == null || _to == null || _to!.isBefore(_from!)) {
      return null;
    }

    final days = DateTime(_to!.year, _to!.month, _to!.day)
            .difference(DateTime(_from!.year, _from!.month, _from!.day))
            .inDays +
        1;

    if (days == 1 && _session != 'FULL_DAY') return 0.5;
    return days.toDouble();
  }

  String _daysLabel(double d) {
    final text =
        d == d.roundToDouble() ? d.toInt().toString() : d.toString();
    return '$text ${d == 1 ? 'day' : 'days'}';
  }

  Future<void> _pickFrom() async {
    final d = await pickDate(context, initial: _from);
    if (d == null) return;

    setState(() {
      _error = null;
      _from = d;
      if (_to == null || _to!.isBefore(d)) _to = d;
    });
  }

  Future<void> _pickTo() async {
    final d = await pickDate(context, initial: _to ?? _from, first: _from);
    if (d == null) return;

    setState(() {
      _error = null;
      _to = d;
    });
  }

  void _submit() {
    final reason = _reason.text.trim();
    final isHalfDay = _session != 'FULL_DAY';

    if (_from == null || (!isHalfDay && _to == null)) {
      return setState(
        () => _error = isHalfDay
            ? 'Please select the date.'
            : 'Please select the from and to dates.',
      );
    }

    if (!isHalfDay && _to!.isBefore(_from!)) {
      return setState(
        () => _error = 'The end date must be on or after the start date.',
      );
    }

    if (_attendanceType == null) {
      return setState(
        () => _error = 'Please select an attendance type.',
      );
    }

    if (reason.isEmpty) {
      return setState(
        () => _error = 'Please enter a reason for your leave request.',
      );
    }

    setState(() {
      _error = null;
      _submitting = true;
    });

    StoreProvider.of<AppState>(context, listen: false).dispatch(
      ApplyLeaveAction(
        LeaveRequestPayload(
          fromDate: fmtDate(_from!),
          toDate: fmtDate(isHalfDay ? _from! : _to!),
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
    return StoreConnector<AppState, RequestState>(
      converter: (store) => store.state.request,
      onInit: (store) {
        if (store.state.request.leaveBalance == null &&
            !store.state.request.leaveBalanceLoading) {
          store.dispatch(FetchLeaveBalanceAction());
        }
      },
      builder: (context, rs) => RequestFormPage(
        badge: 'Leave Application',
        title: 'Apply for leave',
        subtitle: '',
        stepLabel: '',
        successTag: 'APPLICATION PROCESSED',
        successMessage:
            'Your leave request has been submitted successfully to your manager for approval. You can track its live status in your request history.',
        headerIcon: Icons.calendar_month_rounded,
        submitted: _submitted,
        submitting: _submitting,
        error: _error,
        onSubmit: _submit,
        fields: [
          FormSection(
            title: 'Leave balance',
            child: _LeaveBalanceSummary(
              balance: rs.leaveBalance,
              loading: rs.leaveBalanceLoading,
            ),
          ),

          FormSection(
            title: 'Session',
            child: _SessionRow(
              selected: _session,
              options: const [
                _SessionOption('FULL_DAY', 'Full day'),
                _SessionOption('FIRST_HALF', 'First half'),
                _SessionOption('SECOND_HALF', 'Second half'),
              ],
              onChanged: (v) => setState(() {
                _error = null;
                _session = v;
                if (_session != 'FULL_DAY' && _from != null) {
                  _to = _from;
                }
              }),
            ),
          ),

          FormSection(
            title: 'Dates & Type',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: FormLabel(
                        text: _session == 'FULL_DAY' ? 'From date' : 'Date',
                        child: PickerField(
                          value: _from == null ? null : displayDate(_from!),
                          placeholder: 'Select date',
                          icon: Icons.calendar_today_rounded,
                          onTap: _pickFrom,
                        ),
                      ),
                    ),
                    if (_session == 'FULL_DAY') ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: FormLabel(
                          text: 'To date',
                          child: PickerField(
                            value: _to == null ? null : displayDate(_to!),
                            placeholder: 'Select date',
                            icon: Icons.event_rounded,
                            onTap: _pickTo,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (_totalDays != null) ...[
                  const SizedBox(height: 10),
                  _DurationChip(label: 'Total: ${_daysLabel(_totalDays!)}'),
                ],
                const SizedBox(height: _gap),
                FormLabel(
                  text: 'Attendance type',
                  child: AppDropdown<String>(
                    value: _attendanceType,
                    hint: 'Select an attendance type',
                    items: _attendanceTypes,
                    onChanged: (v) => setState(() {
                      _error = null;
                      _attendanceType = v;
                    }),
                  ),
                ),
              ],
            ),
          ),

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
                    hint: 'Enter the reason for your leave request...',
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

// ───────────────────── session tiles ─────────────────────

class _SessionOption {
  final String value;
  final String title;

  const _SessionOption(this.value, this.title);
}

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
          if (i > 0) const SizedBox(width: 8),
          Expanded(child: _tile(options[i])),
        ],
      ],
    );
  }

  Widget _tile(_SessionOption option) {
    final isSelected = option.value == selected;

    return GestureDetector(
      onTap: () => onChanged(option.value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 62,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF5D6953)
              : const Color(0xFFFFFFFF),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF5D6953)
                : const Color(0xFFEBE4D6),
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            option.title,
            maxLines: 1,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w900,
              color: isSelected
                  ? Colors.white
                  : const Color(0xFF1C1917),
            ),
          ),
        ),
      ),
    );
  }
}

// ───────────────────── total-days summary ─────────────────────

class _DurationChip extends StatelessWidget {
  final String label;

  const _DurationChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: const Color(0xFFD8DEC7),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFEBE4D6),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.timelapse_rounded,
            size: 16,
            color: Color(0xFF495341),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF495341),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LeaveBalanceSummary extends StatelessWidget {
  const _LeaveBalanceSummary({required this.balance, required this.loading});

  final LeaveBalance? balance;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final available = balance?.availableBalance;
    final taken = balance?.consumedThisMonth;

    return Row(
      children: [
        Expanded(
          child: _BalanceStatTile(
            label: 'Available',
            value: loading ? '...' : (available?.toString() ?? '--'),
            icon: Icons.check_circle_outline_rounded,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _BalanceStatTile(
            label: 'Taken',
            value: loading ? '...' : (taken?.toString() ?? '--'),
            icon: Icons.trending_down_rounded,
          ),
        ),
      ],
    );
  }
}

class _BalanceStatTile extends StatelessWidget {
  const _BalanceStatTile({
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
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFEBE4D6)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: const Color(0xFF5D6953)),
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
                    color: Color(0xFF78716C),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$value day(s)',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF1C1917),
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
