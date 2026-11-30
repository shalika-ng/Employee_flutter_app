import 'package:material_ui/material_ui.dart';
import 'package:flutter_redux/flutter_redux.dart';

import '../../../core/somaflow_theme.dart';
import '../../../redux/app_state.dart';
import '../models/request_models.dart';
import '../redux/request_actions.dart';
import 'request_form_widgets.dart';

/// Flutter version of the web "Apply for leave" page.
/// Like the web page, only from_date / to_date / reason are sent to the API;
/// session type and attendance type are collected for the UI only.
///
/// Layout:
///  - Session:        3 equal tiles in one row
///  - Dates & Type:   From date | To date in one row, then the dropdown
///  - Details:        Reason, then Attachment (stacked)
class ApplyLeaveScreen extends StatefulWidget {
  /// Optional pre-selected date (web: ?date=yyyy-MM-dd).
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

  /// Single spacing value used between fields inside a section.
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

  /// Number of leave days (inclusive). A half-day on a single date = 0.5.
  double? get _totalDays {
    if (_from == null || _to == null || _to!.isBefore(_from!)) return null;
    final days = DateTime(_to!.year, _to!.month, _to!.day)
            .difference(DateTime(_from!.year, _from!.month, _from!.day))
            .inDays +
        1;
    if (days == 1 && _session != 'FULL_DAY') return 0.5;
    return days.toDouble();
  }

  String _daysLabel(double d) {
    final text = d == d.roundToDouble() ? d.toInt().toString() : d.toString();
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

    if (_from == null || _to == null) {
      return setState(() => _error = 'Please select the from and to dates.');
    }
    if (_to!.isBefore(_from!)) {
      return setState(
          () => _error = 'The end date must be on or after the start date.');
    }
    if (_attendanceType == null) {
      return setState(() => _error = 'Please select an attendance type.');
    }
    if (reason.isEmpty) {
      return setState(
          () => _error = 'Please enter a reason for your leave request.');
    }

    setState(() {
      _error = null;
      _submitting = true;
    });

    StoreProvider.of<AppState>(context, listen: false).dispatch(
      ApplyLeaveAction(
        LeaveRequestPayload(
          fromDate: fmtDate(_from!),
          toDate: fmtDate(_to!),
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
    return RequestFormPage(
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
        // 1 ─ Session: three tiles in one row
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
            }),
          ),
        ),

        // 2 ─ Dates & Type: From | To, then the dropdown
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
                      text: 'From date',
                      child: PickerField(
                        value: _from == null ? null : displayDate(_from!),
                        placeholder: 'Select date',
                        icon: Icons.calendar_today_rounded,
                        onTap: _pickFrom,
                      ),
                    ),
                  ),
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
    );
  }
}

/* ───────────────────── session tiles (one row) ───────────────────── */

class _SessionOption {
  final String value;
  final String title;
  const _SessionOption(this.value, this.title);
}

/// Three equal-width tiles in a single row, styled like [SegmentedSelector].
/// Fixed tile height keeps the layout bounded inside the page ListView.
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

  Widget _tile(_SessionOption o) {
    final isSelected = o.value == selected;
    return GestureDetector(
      onTap: () => onChanged(o.value),
      child: Container(
        height: 62,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? SomaflowTheme.sagePrimary : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? SomaflowTheme.sagePrimary
                : SomaflowTheme.borderLight,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                o.title,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                  color: isSelected ? Colors.white : SomaflowTheme.textCharcoal,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/* ───────────────────── total-days summary ───────────────────── */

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
          const Icon(Icons.timelapse_rounded,
              size: 16, color: SomaflowTheme.sagePrimary),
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