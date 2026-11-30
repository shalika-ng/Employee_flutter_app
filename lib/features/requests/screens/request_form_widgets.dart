import 'package:material_ui/material_ui.dart';

/* ------------------------------ theme colors ---------------------------- */

class RequestFormColors {
  static const background = Color(0xFFFBF7F0);
  static const card = Color(0xFFFFFFFF);
  static const section = Color(0xFFF7F4EC);

  static const primary = Color(0xFF5D6953);
  static const primaryDark = Color(0xFF495341);
  static const primaryDeep = Color(0xFF333B2E);
  static const sageMuted = Color(0xFF848F76);
  static const sageLight = Color(0xFFD8DEC7);
  static const sageWash = Color(0xFFEEF2E6);

  static const warmSand = Color(0xFFD9B288);
  static const sand = Color(0xFFE3BF96);
  static const terracotta = Color(0xFFC85D44);

  static const text = Color(0xFF1C1917);
  static const textMuted = Color(0xFF78716C);
  static const textSubtle = Color(0xFFA8A29E);

  static const border = Color(0xFFEBE4D6);
  static const borderSubtle = Color(0xFFF7F3EB);

  static const error = Color(0xFFC85D44);
  static const errorBackground = Color(0xFFFEF1EC);
  static const errorBorder = Color(0xFFF8D9CE);
}

/* ------------------------------ formatting ------------------------------ */

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String two(int n) => n.toString().padLeft(2, '0');

/// yyyy-MM-dd (API format)
String fmtDate(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';

/// HH:mm (API format)
String fmtTime(TimeOfDay t) => '${two(t.hour)}:${two(t.minute)}';

/// 23 Nov 2026 (display)
String displayDate(DateTime d) =>
    '${two(d.day)} ${_months[d.month - 1]} ${d.year}';

Future<DateTime?> pickDate(
  BuildContext context, {
  DateTime? initial,
  DateTime? first,
}) {
  final now = DateTime.now();
  final firstDate = first ?? DateTime(now.year - 1);
  var start = initial ?? now;

  if (start.isBefore(firstDate)) start = firstDate;

  return showDatePicker(
    context: context,
    initialDate: start,
    firstDate: firstDate,
    lastDate: DateTime(now.year + 1, 12, 31),
    builder: (context, child) {
      return Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: RequestFormColors.primary,
            onPrimary: Colors.white,
            surface: RequestFormColors.card,
            onSurface: RequestFormColors.text,
          ),
        ),
        child: child!,
      );
    },
  );
}

Future<TimeOfDay?> pickTime(BuildContext context, {TimeOfDay? initial}) =>
    showTimePicker(
      context: context,
      initialTime: initial ?? TimeOfDay.now(),
      initialEntryMode: TimePickerEntryMode.input,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: RequestFormColors.primary,
              onPrimary: Colors.white,
              surface: RequestFormColors.card,
              onSurface: RequestFormColors.text,
            ),
          ),
          child: child!,
        ),
      ),
    );

/* -------------------------------- backdrop ------------------------------ */

/// Cream page + the exact corner shapes used in attendance_screen.dart.
/// Wrap a screen body with this so the shapes sit behind the cards.
class RequestBackdrop extends StatelessWidget {
  final Widget child;
  const RequestBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: RequestFormColors.background,
      child: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _SomaflowBackgroundPainter()),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Copied 1:1 from attendance_screen.dart (_SomaflowBackgroundPainter).
class _SomaflowBackgroundPainter extends CustomPainter {
  const _SomaflowBackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    Paint fill(Color color) => Paint()..color = color.withValues(alpha: 0.9);

    // Sage corner, top-left
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..cubicTo(w * 0.28, h * 0.03, w * 0.2, h * 0.18, 0, h * 0.2)
        ..close(),
      fill(RequestFormColors.sageMuted),
    );

    // Sand curve, top-right
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.62, 0)
        ..quadraticBezierTo(w * 0.72, h * 0.1, w, h * 0.09)
        ..lineTo(w, 0)
        ..close(),
      fill(RequestFormColors.sand),
    );

    // Terracotta curve, bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.55, h)
        ..quadraticBezierTo(w * 0.7, h * 0.86, w, h * 0.84)
        ..lineTo(w, h)
        ..close(),
      fill(RequestFormColors.terracotta),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/* ------------------------------- shared card ---------------------------- */

Widget requestCard({required Widget child, Color tint = Colors.white}) =>
    Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: RequestFormColors.border),
        boxShadow: [
          BoxShadow(
            color: RequestFormColors.primaryDeep.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Material(color: Colors.transparent, child: child),
    );

/* ------------------------------- page shell ----------------------------- */

/// Shared page layout for Leave / Permission / Regularization forms.
class RequestFormPage extends StatelessWidget {
  final String badge;
  final String title;
  final String subtitle;
  final String stepLabel;
  final String successTag;
  final String successMessage;
  final IconData headerIcon;
  final bool submitted;
  final bool submitting;
  final String? error;
  final VoidCallback onSubmit;
  final List<Widget> fields;

  const RequestFormPage({
    super.key,
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.stepLabel,
    required this.successTag,
    required this.successMessage,
    required this.headerIcon,
    required this.submitted,
    required this.submitting,
    required this.error,
    required this.onSubmit,
    required this.fields,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RequestFormColors.background,
      body: RequestBackdrop(
        child: SafeArea(
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(18, 22, 18, 32),
            children: [
              _backRow(context),
              const SizedBox(height: 20),
              if (!submitted) ...[
                _header(),
                const SizedBox(height: 20),
              ],
              requestCard(
                child: submitted ? _success(context) : _form(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _backRow(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        GestureDetector(
          onTap: () => Navigator.of(context).maybePop(),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: RequestFormColors.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: RequestFormColors.border),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.arrow_back_rounded,
                  size: 14,
                  color: RequestFormColors.text,
                ),
                SizedBox(width: 6),
                Text(
                  'Back to requests',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: RequestFormColors.text,
                  ),
                ),
              ],
            ),
          ),
        ),
        Text(
          stepLabel,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: RequestFormColors.textSubtle,
          ),
        ),
      ],
    );
  }

  Widget _header() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: RequestFormColors.primary,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(headerIcon, size: 22, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                badge.toUpperCase(),
                style: const TextStyle(
                  color: RequestFormColors.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.6,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                title,
                style: const TextStyle(
                  color: RequestFormColors.text,
                  fontSize: 29,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                subtitle,
                style: const TextStyle(
                  color: RequestFormColors.textMuted,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _form(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...fields.expand((w) => [w, const SizedBox(height: 14)]),
        if (error != null)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: RequestFormColors.errorBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: RequestFormColors.errorBorder),
            ),
            child: Text(
              error!,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: RequestFormColors.error,
              ),
            ),
          ),
        const Divider(height: 1, color: RequestFormColors.borderSubtle),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed:
                    submitting ? null : () => Navigator.of(context).maybePop(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: RequestFormColors.textMuted,
                  side: const BorderSide(color: RequestFormColors.border),
                  backgroundColor: RequestFormColors.card,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Cancel',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                onPressed: submitting ? null : onSubmit,
                style: FilledButton.styleFrom(
                  backgroundColor: RequestFormColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: submitting
                    ? const SizedBox(
                        height: 16,
                        width: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'SUBMIT REQUEST',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _success(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: RequestFormColors.section,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: RequestFormColors.sageLight),
            ),
            child: const Icon(
              Icons.check_rounded,
              size: 32,
              color: RequestFormColors.primary,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            successTag,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.6,
              color: RequestFormColors.primary,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Request submitted',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: RequestFormColors.text,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            successMessage,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              height: 1.5,
              color: RequestFormColors.textMuted,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () => Navigator.of(context).maybePop(),
            style: FilledButton.styleFrom(
              backgroundColor: RequestFormColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text(
              'RETURN TO REQUESTS',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/* ------------------------------ form widgets ---------------------------- */

class FormLabel extends StatelessWidget {
  final String text;
  final bool required;
  final Widget child;

  const FormLabel({
    super.key,
    required this.text,
    this.required = true,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            text: text,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: RequestFormColors.text,
            ),
            children: [
              if (required)
                const TextSpan(
                  text: ' *',
                  style: TextStyle(color: RequestFormColors.error),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

class FormSection extends StatelessWidget {
  final String title;
  final Widget child;

  const FormSection({super.key, required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F7F0),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: RequestFormColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
              color: RequestFormColors.primary,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class SegmentedOption<T> {
  final T value;
  final String title;
  final String subtitle;

  const SegmentedOption(this.value, this.title, this.subtitle);
}

class SegmentedSelector<T> extends StatelessWidget {
  final T selected;
  final List<SegmentedOption<T>> options;
  final ValueChanged<T> onChanged;

  const SegmentedSelector({
    super.key,
    required this.selected,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 480;

        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: options
                .map(
                  (o) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _tile(o),
                  ),
                )
                .toList(),
          );
        }

        return Row(
          children: options
              .map(
                (o) => Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: o == options.last ? 0 : 8),
                    child: _tile(o),
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }

  Widget _tile(SegmentedOption<T> option) {
    final isSelected = option.value == selected;

    return GestureDetector(
      onTap: () => onChanged(option.value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? RequestFormColors.primary : RequestFormColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? RequestFormColors.primary
                : RequestFormColors.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              option.title,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w900,
                color: isSelected ? Colors.white : RequestFormColors.text,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              option.subtitle,
              style: TextStyle(
                fontSize: 11.5,
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.92)
                    : RequestFormColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AttachmentPlaceholder extends StatelessWidget {
  final String helper;

  const AttachmentPlaceholder({super.key, required this.helper});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(
        color: RequestFormColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: RequestFormColors.border),
      ),
      child: Column(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: RequestFormColors.sageWash,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.attach_file_rounded,
              color: RequestFormColors.primary,
              size: 18,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Choose a file to attach',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: RequestFormColors.text,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            helper,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11.5,
              color: RequestFormColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

BoxDecoration _fieldBox() => BoxDecoration(
      color: RequestFormColors.card,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: RequestFormColors.border),
    );

/// Tappable field used for dates and times.
class PickerField extends StatelessWidget {
  final String? value;
  final String placeholder;
  final IconData icon;
  final VoidCallback onTap;

  const PickerField({
    super.key,
    required this.value,
    required this.placeholder,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: _fieldBox(),
        child: Row(
          children: [
            Expanded(
              child: Text(
                value ?? placeholder,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight:
                      value == null ? FontWeight.w500 : FontWeight.w800,
                  color: value == null
                      ? RequestFormColors.textSubtle
                      : RequestFormColors.text,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Icon(icon, size: 16, color: RequestFormColors.primary),
          ],
        ),
      ),
    );
  }
}

class AppDropdown<T> extends StatelessWidget {
  final T? value;
  final String? hint;
  final Map<T, String> items;
  final ValueChanged<T?> onChanged;

  const AppDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.hint,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: _fieldBox(),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          hint: Text(
            hint ?? 'Select',
            style: const TextStyle(
              fontSize: 12.5,
              color: RequestFormColors.textSubtle,
            ),
          ),
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: RequestFormColors.textMuted,
          ),
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: RequestFormColors.text,
          ),
          dropdownColor: RequestFormColors.card,
          items: items.entries
              .map(
                (e) => DropdownMenuItem<T>(
                  value: e.key,
                  child: Text(e.value),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class ReasonField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final int lines;

  const ReasonField({
    super.key,
    required this.controller,
    required this.hint,
    this.lines = 4,
  });

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: color),
        );

    return TextField(
      controller: controller,
      maxLines: lines,
      minLines: lines,
      maxLength: 1000,
      style: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: RequestFormColors.text,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          fontSize: 12.5,
          color: RequestFormColors.textSubtle,
        ),
        filled: true,
        fillColor: RequestFormColors.card,
        contentPadding: const EdgeInsets.all(14),
        enabledBorder: border(RequestFormColors.border),
        focusedBorder: border(RequestFormColors.primary),
        border: border(RequestFormColors.border),
      ),
    );
  }
}