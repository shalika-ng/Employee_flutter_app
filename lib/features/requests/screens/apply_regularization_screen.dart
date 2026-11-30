import 'package:material_ui/material_ui.dart';
import 'package:flutter_redux/flutter_redux.dart';

import '../../../redux/app_state.dart';
import '../models/request_models.dart';
import '../redux/request_actions.dart';
import 'request_form_widgets.dart';

/// Flutter version of the web "Regularize a punch" page.
/// Timestamps are sent exactly like the web app:
///   claimed_in / claimed_out = `<work_date>T<HH:mm>:00+05:30` (IST).
class ApplyRegularizationScreen extends StatefulWidget {
  final DateTime? initialDate;

  /// MISSED_IN | MISSED_OUT | BOTH (web: ?type=...)
  final String initialType;

  const ApplyRegularizationScreen({
    super.key,
    this.initialDate,
    this.initialType = 'MISSED_IN',
  });

  @override
  State<ApplyRegularizationScreen> createState() =>
      _ApplyRegularizationScreenState();
}

class _ApplyRegularizationScreenState extends State<ApplyRegularizationScreen> {
  static const double _gap = 14;

  final _reason = TextEditingController();
  DateTime? _workDate;
  late String _type;
  TimeOfDay? _claimedIn;
  TimeOfDay? _claimedOut;

  String? _error;
  bool _submitting = false;
  bool _submitted = false;

  bool get _needsIn => _type == 'MISSED_IN' || _type == 'BOTH';
  bool get _needsOut => _type == 'MISSED_OUT' || _type == 'BOTH';

  @override
  void initState() {
    super.initState();
    _workDate = widget.initialDate;
    _type = regularizationTypes.contains(widget.initialType)
        ? widget.initialType
        : 'MISSED_IN';
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  // ───────────────────────── helpers ─────────────────────────

  String _istStamp(DateTime date, TimeOfDay t) =>
      '${fmtDate(date)}T${fmtTime(t)}:00+05:30';

  int _mins(TimeOfDay t) => t.hour * 60 + t.minute;

  /// Worked minutes, only when both punches are selected and valid.
  int? get _workedMinutes {
    if (_type != 'BOTH' || _claimedIn == null || _claimedOut == null) {
      return null;
    }
    final m = _mins(_claimedOut!) - _mins(_claimedIn!);
    return m > 0 ? m : null;
  }

  String _durationLabel(int m) {
    final h = m ~/ 60;
    final r = m % 60;
    if (h == 0) return '${r}m';
    if (r == 0) return '${h}h';
    return '${h}h ${r}m';
  }

  void _submit() {
    final reason = _reason.text.trim();

    if (_workDate == null ||
        reason.isEmpty ||
        (_needsIn && _claimedIn == null) ||
        (_needsOut && _claimedOut == null)) {
      return setState(
        () => _error =
            'Please complete the work date, required punch times, and reason.',
      );
    }

    if (_type == 'BOTH' && _mins(_claimedOut!) <= _mins(_claimedIn!)) {
      return setState(
        () => _error = 'Check-out time must be later than check-in time.',
      );
    }

    setState(() {
      _error = null;
      _submitting = true;
    });

    StoreProvider.of<AppState>(context, listen: false).dispatch(
      ApplyRegularizationAction(
        RegularizationRequestPayload(
          workDate: fmtDate(_workDate!),
          type: _type,
          claimedIn: _needsIn ? _istStamp(_workDate!, _claimedIn!) : null,
          claimedOut: _needsOut ? _istStamp(_workDate!, _claimedOut!) : null,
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
    final worked = _workedMinutes;

    return RequestFormPage(
      badge: 'Attendance Regularization',
      title: 'Regularize a punch',
      subtitle: 'Select the work date and the missing punches.',
      stepLabel: 'Step 1 of 1 · Attendance Correction',
      successTag: 'CORRECTION RECORD SUBMITTED',
      successMessage:
          'Your regularization request has been submitted for approval. You can return to your request history.',
      headerIcon: Icons.fingerprint_rounded,
      submitted: _submitted,
      submitting: _submitting,
      error: _error,
      onSubmit: _submit,
      fields: [
        // 1 ─ Missing punch type: three tiles in ONE row
        FormSection(
          title: 'Missing punch type',
          child: _PunchTypeRow(
            selected: _type,
            options: const [
              _PunchOption(
                'MISSED_IN',
                'Check-in',
                'Missed IN',
                Icons.login_rounded,
              ),
              _PunchOption(
                'MISSED_OUT',
                'Check-out',
                'Missed OUT',
                Icons.logout_rounded,
              ),
              _PunchOption(
                'BOTH',
                'Both',
                'IN & OUT',
                Icons.swap_horiz_rounded,
              ),
            ],
            onChanged: (v) => setState(() {
              _error = null;
              _type = v;
            }),
          ),
        ),

        // 2 ─ Date & punch times
        FormSection(
          title: 'Date & Punch times',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FormLabel(
                text: 'Work date',
                child: PickerField(
                  value: _workDate == null ? null : displayDate(_workDate!),
                  placeholder: 'Select date',
                  icon: Icons.calendar_today_rounded,
                  onTap: () async {
                    final d = await pickDate(context, initial: _workDate);
                    if (d != null) {
                      setState(() {
                        _error = null;
                        _workDate = d;
                      });
                    }
                  },
                ),
              ),
              const SizedBox(height: _gap),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_needsIn)
                    Expanded(
                      child: FormLabel(
                        text: 'Check-in time',
                        child: PickerField(
                          value: _claimedIn?.format(context),
                          placeholder: 'Select time',
                          icon: Icons.login_rounded,
                          onTap: () async {
                            final t = await pickTime(
                              context,
                              initial: _claimedIn,
                            );
                            if (t != null) {
                              setState(() {
                                _error = null;
                                _claimedIn = t;
                              });
                            }
                          },
                        ),
                      ),
                    ),
                  if (_needsIn && _needsOut) const SizedBox(width: 10),
                  if (_needsOut)
                    Expanded(
                      child: FormLabel(
                        text: 'Check-out time',
                        child: PickerField(
                          value: _claimedOut?.format(context),
                          placeholder: 'Select time',
                          icon: Icons.logout_rounded,
                          onTap: () async {
                            final t = await pickTime(
                              context,
                              initial: _claimedOut ?? _claimedIn,
                            );
                            if (t != null) {
                              setState(() {
                                _error = null;
                                _claimedOut = t;
                              });
                            }
                          },
                        ),
                      ),
                    ),
                ],
              ),
              if (worked != null) ...[
                const SizedBox(height: 10),
                _InfoChip(
                  icon: Icons.timelapse_rounded,
                  label: 'Worked: ${_durationLabel(worked)}',
                ),
              ],
              const SizedBox(height: 10),
              const _InfoChip(
                icon: Icons.public_rounded,
                label: 'Times are recorded in IST (UTC+05:30)',
                subtle: true,
              ),
            ],
          ),
        ),

        // 3 ─ Details
        FormSection(
          title: 'Details',
          child: FormLabel(
            text: 'Reason for correction',
            child: ReasonField(
              controller: _reason,
              lines: 5,
              hint:
                  'Explain why the punch was missed (e.g. biometric reader failure, client location visit, badge lost)...',
            ),
          ),
        ),
      ],
    );
  }
}

/* ───────────────────── punch type tiles (one row) ───────────────────── */

class _PunchOption {
  final String value;
  final String title;
  final String subtitle;
  final IconData icon;

  const _PunchOption(this.value, this.title, this.subtitle, this.icon);
}

/// Three equal-width tiles in a single row: icon, short title, small subtitle.
class _PunchTypeRow extends StatelessWidget {
  final String selected;
  final List<_PunchOption> options;
  final ValueChanged<String> onChanged;

  const _PunchTypeRow({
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

  Widget _tile(_PunchOption o) {
    final isSelected = o.value == selected;
    final titleColor = isSelected ? Colors.white : RequestFormColors.text;
    final subColor = isSelected
        ? Colors.white.withValues(alpha: 0.85)
        : RequestFormColors.textMuted;

    return Semantics(
      button: true,
      selected: isSelected,
      label: '${o.title}, ${o.subtitle}',
      child: GestureDetector(
        onTap: () => onChanged(o.value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 96,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected
                ? RequestFormColors.primary
                : RequestFormColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected
                  ? RequestFormColors.primary
                  : RequestFormColors.border,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: RequestFormColors.primary.withValues(alpha: 0.22),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: isSelected
                      ? Colors.white.withValues(alpha: 0.18)
                      : RequestFormColors.sageWash,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  o.icon,
                  size: 16,
                  color: isSelected ? Colors.white : RequestFormColors.primary,
                ),
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  o.title,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: titleColor,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  o.subtitle,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: subColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/* ───────────────────────── info chips ───────────────────────── */

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;

  /// Subtle = white chip (note). Otherwise sage-tinted (result).
  final bool subtle;

  const _InfoChip({
    required this.icon,
    required this.label,
    this.subtle = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: subtle ? RequestFormColors.card : RequestFormColors.sageLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: subtle ? RequestFormColors.border : RequestFormColors.sageLight,
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 15,
            color: subtle
                ? RequestFormColors.sageMuted
                : RequestFormColors.primaryDark,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: subtle ? 11.5 : 12.5,
                fontWeight: subtle ? FontWeight.w600 : FontWeight.w800,
                color: subtle
                    ? RequestFormColors.textMuted
                    : RequestFormColors.primaryDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}