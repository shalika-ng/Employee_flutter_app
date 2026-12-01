import 'dart:typed_data';

import 'package:file_saver/file_saver.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_client.dart';
import '../../../core/somaflow_theme.dart';
import '../../requests/screens/request_form_widgets.dart' show RequestBackdrop;
import '../models/payslip.dart';
import '../services/payslip_service.dart';
import 'payslip_preview.dart';

typedef PayslipLoader = Future<PayslipCollection> Function(String token);
typedef PayslipDownloader = Future<Uint8List> Function(
  Payslip payslip,
  String token,
);
typedef PayslipSaver = Future<String?> Function(Uint8List bytes, String name);
typedef PayslipPdfBuilder = Widget Function(
  BuildContext context,
  Uint8List bytes,
);

// Colors taken from the web payslips page.
const _terracotta = Color(0xFFC87961);
const _sectionBorder = Color(0xFFE5DDCE);
const _sageBtnBg = Color(0xFFF6F8F3);
const _sageBtnBorder = Color(0xFFD9E2D2);
const _pageSize = 6;

class PayslipScreen extends StatefulWidget {
  const PayslipScreen({
    required this.token,
    this.loader,
    this.downloader,
    this.saver,
    this.previewBuilder,
    this.active = true,
    super.key,
  });

  final String? token;
  final PayslipLoader? loader;
  final PayslipDownloader? downloader;
  final PayslipSaver? saver;
  final PayslipPdfBuilder? previewBuilder;
  final bool active;

  @override
  State<PayslipScreen> createState() => _PayslipScreenState();
}

class _PayslipScreenState extends State<PayslipScreen> {
  final _service = PayslipService();
  Future<PayslipCollection>? _future;
  String _query = '';
  int? _year;
  bool _latestFirst = true;
  int _page = 1;
  String? _downloadingId;
  Payslip? _preview;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(PayslipScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.token != widget.token || oldWidget.loader != widget.loader) {
      _year = null;
      _page = 1;
      _preview = null;
      _load();
    }
  }

  void _load() {
    final token = widget.token;
    _future = token == null || token.isEmpty
        ? null
        : widget.loader?.call(token) ?? _service.getMyPayslips(token: token);
  }

  Future<void> _pickYear() async {
    final now = DateTime.now();
    final initialYear = _year ?? now.year;
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(initialYear, 1, 1),
      firstDate: DateTime(now.year - 10, 1, 1),
      lastDate: DateTime(now.year + 1, 12, 31),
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
    setState(() {
      _year = picked.year;
      _page = 1;
    });
  }

  Future<void> _download(Payslip payslip) async {
    final token = widget.token;
    if (token == null || token.isEmpty || _downloadingId != null) return;
    setState(() => _downloadingId = payslip.id);
    try {
      final bytes = widget.downloader != null
          ? await widget.downloader!(payslip, token)
          : await _service.download(payslip, token: token);
      if (!mounted || widget.token != token) return;
      final name =
          'payslip-${payslip.year}-${payslip.month.toString().padLeft(2, '0')}-${payslip.id}';
      final path = widget.saver != null
          ? await widget.saver!(bytes, name)
          : await FileSaver.instance.saveAs(
              name: name,
              bytes: bytes,
              fileExtension: 'pdf',
              mimeType: MimeType.pdf,
            );
      if (!mounted || widget.token != token || path == null) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payslip saved successfully.')),
      );
    } on ApiException catch (error) {
      if (mounted && widget.token == token) {
        _showError(error.message);
      }
    } catch (error, stack) {
      debugPrint('Payslip save failed: $error\n$stack');
      if (mounted && widget.token == token) {
        _showError('Unable to save payslip. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _downloadingId = null);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: SomaflowTheme.cancelCoral,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final preview = _preview;
    if (preview != null && widget.token != null && widget.token!.isNotEmpty) {
      final token = widget.token!;
      return PopScope(
        canPop: !widget.active,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && widget.active) setState(() => _preview = null);
        },
        child: PayslipPreview(
          key: ValueKey(preview.id),
          payslip: preview,
          load: () => widget.downloader != null
              ? widget.downloader!(preview, token)
              : _service.download(preview, token: token),
          onClose: () => setState(() => _preview = null),
          viewerBuilder: widget.previewBuilder,
        ),
      );
    }
    return Scaffold(
      backgroundColor: SomaflowTheme.backgroundBottom,
      body: RequestBackdrop(
        child: SafeArea(
          bottom: false,
          child: FutureBuilder<PayslipCollection>(
            future: _future,
            builder: (context, snapshot) {
              final data = snapshot.connectionState == ConnectionState.done
                  ? snapshot.data
                  : null;
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 100),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                _buildHeaderBar(),
                const SizedBox(height: 16),
                const Divider(height: 1, color: SomaflowTheme.borderSubtle),
                const SizedBox(height: 16),
                if (_future == null)
                  _notice('Sign in to view your payslips.')
                else if (snapshot.connectionState != ConnectionState.done)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: CircularProgressIndicator(
                        color: SomaflowTheme.sageDeep,
                      ),
                    ),
                  )
                else if (snapshot.hasError)
                  _notice(
                    snapshot.error is ApiException
                        ? (snapshot.error as ApiException).message
                        : 'Unable to load payslips. Please try again.',
                    retry: () => setState(_load),
                  )
                else if (data != null)
                  _content(context, data),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: SomaflowTheme.borderLight, width: 1),
        ),
      ),
      child: Row(
        children: [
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
                  'Payslips',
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
            tooltip: 'Pick year',
            onPressed: _pickYear,
            icon: const Icon(Icons.calendar_month_outlined, size: 24),
            color: SomaflowTheme.textCharcoal,
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => setState(_load),
            icon: const Icon(Icons.refresh_rounded, size: 24),
            color: SomaflowTheme.sagePrimary,
          ),
        ],
      ),
    );
  }

  /* ----------------------------- main content ----------------------------- */

  Widget _content(BuildContext context, PayslipCollection data) {
    final loc = MaterialLocalizations.of(context);
    String periodOf(Payslip s) => loc.formatMonthYear(DateTime(s.year, s.month));

    final years = data.payslips.map((s) => s.year).toSet().toList()
      ..sort((a, b) => b.compareTo(a));

    final q = _query.toLowerCase().trim();
    final slips = data.payslips.where((s) {
      final matchesYear = _year == null || s.year == _year;
      return matchesYear &&
          (q.isEmpty ||
              periodOf(s).toLowerCase().contains(q) ||
              s.id.toLowerCase().contains(q));
    }).toList()
      ..sort((a, b) => _latestFirst
          ? b.publishedAt.compareTo(a.publishedAt)
          : a.publishedAt.compareTo(b.publishedAt));

    final totalPages =
        slips.isEmpty ? 1 : (slips.length + _pageSize - 1) ~/ _pageSize;
    final page = _page < 1 ? 1 : (_page > totalPages ? totalPages : _page);
    final start = (page - 1) * _pageSize;
    final end = start + _pageSize > slips.length ? slips.length : start + _pageSize;
    final pageItems = slips.sublist(start, end);

    Payslip? newest;
    Payslip? oldest;
    for (final s in data.payslips) {
      if (newest == null || s.publishedAt.isAfter(newest.publishedAt)) newest = s;
      if (oldest == null || s.publishedAt.isBefore(oldest.publishedAt)) oldest = s;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _summaryCards(loc, data, newest, oldest),
        const SizedBox(height: 16),
        if (data.payslips.isEmpty)
          _notice('No payslips have been published yet.')
        else ...[
          _filterCard(data, years),
          const SizedBox(height: 16),
          _listCard(
            context,
            loc: loc,
            pageItems: pageItems,
            newestId: newest?.id,
            totalShown: slips.length,
            start: start,
            end: end,
            page: page,
            totalPages: totalPages,
          ),
        ],
      ],
    );
  }

  /* ---------------------------- summary cards ----------------------------- */

  Widget _summaryCards(
    MaterialLocalizations loc,
    PayslipCollection data,
    Payslip? newest,
    Payslip? oldest,
  ) {
    return SizedBox(
      height: 158,
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF5D6953), Color(0xFF414B3A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: SomaflowTheme.sageDeep.withValues(alpha: 0.22),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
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
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'TOTAL PUBLISHED',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Color(0xFFE8EEDF),
                              fontSize: 8.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),
                      Icon(Icons.description_outlined,
                          size: 18, color: Colors.white.withValues(alpha: 0.8)),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${data.total}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                          height: 1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Statements on record',
                        style: TextStyle(
                          color: Color(0xFFDCE4D5),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (oldest != null)
                        Text(
                          'Since ${loc.formatMonthYear(oldest.publishedAt.toLocal())}',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.78),
                            fontSize: 10.5,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFFDF8), Color(0xFFF8EBD9)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFE8D4B9)),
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
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border:
                                Border.all(color: const Color(0xFFEDD7BE)),
                          ),
                          child: const Text(
                            'LATEST STATEMENT',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Color(0xFF815526),
                              fontSize: 8.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),
                      const Icon(Icons.calendar_today_outlined,
                          size: 17, color: Color(0xFF9B6A38)),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          newest == null
                              ? '—'
                              : loc.formatMonthYear(
                                  DateTime(newest.year, newest.month)),
                          style: const TextStyle(
                            color: SomaflowTheme.textCharcoal,
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        newest == null
                            ? 'Nothing published yet'
                            : 'Published ${loc.formatMediumDate(newest.publishedAt.toLocal())}',
                        style: const TextStyle(
                          color: SomaflowTheme.textMuted,
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /* ------------------------------ filter card ----------------------------- */

  Widget _filterCard(PayslipCollection data, List<int> years) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _sectionBorder),
        boxShadow: [
          BoxShadow(
            color: SomaflowTheme.sageDark.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'FISCAL YEAR',
            style: TextStyle(
              color: SomaflowTheme.sageDeep,
              fontSize: 10.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _yearChip(
                  'All Years (${data.total})',
                  _year == null,
                  () => setState(() {
                    _year = null;
                    _page = 1;
                  }),
                ),
                for (final y in years)
                  _yearChip(
                    '$y',
                    _year == y,
                    () => setState(() {
                      _year = y;
                      _page = 1;
                    }),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: (v) => setState(() {
                    _query = v;
                    _page = 1;
                  }),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: SomaflowTheme.textCharcoal,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Search month or slip ID',
                    hintStyle: const TextStyle(
                        fontSize: 13, color: SomaflowTheme.textSubtle),
                    prefixIcon: const Icon(Icons.search_rounded,
                        size: 19, color: SomaflowTheme.sagePrimary),
                    isDense: true,
                    filled: true,
                    fillColor: SomaflowTheme.surfaceOatmeal,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: _sectionBorder),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide:
                          const BorderSide(color: SomaflowTheme.sageDeep),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: _sectionBorder),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: SomaflowTheme.surfaceOatmeal,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _sectionBorder),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<bool>(
                    value: _latestFirst,
                    icon: const Icon(Icons.keyboard_arrow_down_rounded,
                        size: 18, color: SomaflowTheme.textMuted),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: SomaflowTheme.textCharcoal,
                    ),
                    items: const [
                      DropdownMenuItem(value: true, child: Text('Latest')),
                      DropdownMenuItem(value: false, child: Text('Earliest')),
                    ],
                    onChanged: (v) => setState(() {
                      _latestFirst = v ?? true;
                      _page = 1;
                    }),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /* ------------------------------ list + cards ---------------------------- */

  Widget _listCard(
    BuildContext context, {
    required MaterialLocalizations loc,
    required List<Payslip> pageItems,
    required String? newestId,
    required int totalShown,
    required int start,
    required int end,
    required int page,
    required int totalPages,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: SomaflowTheme.surfaceOatmeal,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _sectionBorder),
        boxShadow: [
          BoxShadow(
            color: SomaflowTheme.sageDark.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: pageItems.isEmpty
                ? _notice('No statements match your search.')
                : Column(
                    children: [
                      for (final p in pageItems)
                        _payslipCard(
                          loc,
                          p,
                          isLatest: p.id == newestId,
                        ),
                    ],
                  ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: const BoxDecoration(
              color: Color(0xFFFAF7F0),
              border: Border(top: BorderSide(color: _sectionBorder)),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      text: 'Showing ',
                      children: [
                        TextSpan(
                          text: totalShown == 0 ? '0' : '${start + 1}–$end',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            color: SomaflowTheme.textCharcoal,
                          ),
                        ),
                        const TextSpan(text: ' of '),
                        TextSpan(
                          text: '$totalShown',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            color: SomaflowTheme.textCharcoal,
                          ),
                        ),
                      ],
                    ),
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: SomaflowTheme.textMuted,
                    ),
                  ),
                ),
                _pagerButton('Previous', page > 1,
                    () => setState(() => _page = page - 1)),
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: SomaflowTheme.sageDeep,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$page',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                _pagerButton('Next', page < totalPages,
                    () => setState(() => _page = page + 1)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pagerButton(String label, bool enabled, VoidCallback onTap) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Opacity(
        opacity: enabled ? 1 : 0.4,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _sectionBorder),
          ),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: SomaflowTheme.textCharcoal,
            ),
          ),
        ),
      ),
    );
  }

  Widget _payslipCard(
    MaterialLocalizations loc,
    Payslip payslip, {
    required bool isLatest,
  }) {
    final period = loc.formatMonthYear(DateTime(payslip.year, payslip.month));
    final slipId =
        payslip.id.length > 10 ? payslip.id.substring(0, 10) : payslip.id;
    final downloading = _downloadingId == payslip.id;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFECE3D3), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: SomaflowTheme.sageDark.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFF5D6953),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.calendar_today_outlined,
                    size: 22, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          period,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: SomaflowTheme.textCharcoal,
                          ),
                        ),
                        if (isLatest)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE2EBD9),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'LATEST',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.6,
                                color: Color(0xFF46513F),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'SLIP-$slipId',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontFamily: 'monospace',
                        color: SomaflowTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F3EB),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _sectionBorder),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'PUBLISHED ON',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                        color: SomaflowTheme.sageDeep,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      loc.formatMediumDate(payslip.publishedAt.toLocal()),
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: SomaflowTheme.textCharcoal,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  decoration: BoxDecoration(
                    color: _sageBtnBg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _sageBtnBorder),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.circle,
                          size: 7, color: SomaflowTheme.sagePrimary),
                      SizedBox(width: 6),
                      Text(
                        'Published',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: SomaflowTheme.sageDeep,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => setState(() => _preview = payslip),
                  icon: const Icon(Icons.visibility_outlined, size: 17),
                  label: const Text('Preview'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF46513F),
                    backgroundColor: _sageBtnBg,
                    side: const BorderSide(color: _sageBtnBorder),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    textStyle: const TextStyle(
                        fontSize: 12.5, fontWeight: FontWeight.w800),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _downloadingId == null
                      ? () => _download(payslip)
                      : null,
                  icon: downloading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.download_rounded, size: 17),
                  label: Text(downloading ? 'Saving…' : 'PDF'),
                  style: FilledButton.styleFrom(
                    backgroundColor: _terracotta,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor:
                        _terracotta.withValues(alpha: 0.55),
                    disabledForegroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    textStyle: const TextStyle(
                        fontSize: 12.5, fontWeight: FontWeight.w800),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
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

Widget _yearChip(String label, bool selected, VoidCallback onTap) => Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? _terracotta : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? _terracotta : const Color(0xFFECE3D3),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: selected ? Colors.white : SomaflowTheme.textMuted,
            ),
          ),
        ),
      ),
    );

Widget _notice(String message, {VoidCallback? retry}) => Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: SomaflowTheme.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message, style: const TextStyle(color: SomaflowTheme.textMuted)),
          if (retry != null)
            TextButton(onPressed: retry, child: const Text('Retry')),
        ],
      ),
    );