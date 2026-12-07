import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../logic/khatma.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const String storageKey = 'khatma.plan.v1';

  Khatma? _plan;
  bool _loading = true;
  final TextEditingController _pages = TextEditingController();
  final TextEditingController _totalPages = TextEditingController(text: '604');
  DateTime _start = dateOnly(DateTime.now());
  DateTime _end = dateOnly(DateTime.now()).add(const Duration(days: 29));
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _pages.dispose();
    _totalPages.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString(storageKey);
    Khatma? loaded;
    if (raw != null && raw.isNotEmpty) {
      try {
        loaded = Khatma.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        loaded = null;
      }
    }
    if (!mounted) return;
    setState(() {
      _plan = loaded;
      _loading = false;
    });
  }

  Future<void> _save(Khatma plan) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(storageKey, jsonEncode(plan.toJson()));
    if (!mounted) return;
    setState(() {
      _plan = plan;
      _error = null;
    });
  }

  Future<void> _pickDate({required bool isStart}) async {
    final DateTime now = dateOnly(DateTime.now());
    final DateTime first = isStart ? DateTime(now.year - 1) : _start;
    final DateTime initial = isStart ? _start : _end;
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(first) ? first : initial,
      firstDate: first,
      lastDate: DateTime(now.year + 3),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _start = dateOnly(picked);
        if (_end.isBefore(_start)) {
          _end = _start.add(const Duration(days: 29));
        }
      } else {
        _end = dateOnly(picked);
      }
    });
  }

  Future<void> _createPlan() async {
    final int? total = int.tryParse(_totalPages.text.trim());
    if (total == null || total <= 0) {
      setState(() => _error = 'اكتبي عدد الصفحات.');
      return;
    }
    if (_end.isBefore(_start)) {
      setState(() => _error = 'تاريخ النهاية لازم يكون بعد البداية.');
      return;
    }
    await _save(Khatma(totalPages: total, startDate: _start, endDate: _end));
  }

  Future<void> _logToday() async {
    final Khatma? plan = _plan;
    if (plan == null) return;
    final int? pages = int.tryParse(_pages.text.trim());
    if (pages == null || pages <= 0) {
      setState(() => _error = 'اكتبي عدد الصفحات اللي قرأتيها.');
      return;
    }
    _pages.clear();
    await _save(plan.logPages(DateTime.now(), pages));
  }

  Future<void> _reset() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(storageKey);
    if (!mounted) return;
    setState(() {
      _plan = null;
      _error = null;
    });
  }

  String _label(KhatmaStatus status) {
    switch (status) {
      case KhatmaStatus.finished:
        return 'خلصتي الختمة';
      case KhatmaStatus.ahead:
        return 'متقدمة عن الخطة';
      case KhatmaStatus.onTrack:
        return 'ماشية في الموعد';
      case KhatmaStatus.behind:
        return 'متأخرة عن الخطة';
      case KhatmaStatus.missed:
        return 'فات الميعاد';
    }
  }

  Color _tone(KhatmaStatus status, ColorScheme scheme) {
    switch (status) {
      case KhatmaStatus.finished:
      case KhatmaStatus.ahead:
        return scheme.primary;
      case KhatmaStatus.onTrack:
        return scheme.tertiary;
      case KhatmaStatus.behind:
        return scheme.error;
      case KhatmaStatus.missed:
        return scheme.error;
    }
  }

  String _day(DateTime date) =>
      '${date.day}/${date.month}/${date.year}';

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Khatma? plan = _plan;
    return Scaffold(
      appBar: AppBar(
        title: const Text('ختمة'),
        actions: <Widget>[
          if (plan != null)
            IconButton(
              tooltip: 'خطة جديدة',
              onPressed: _reset,
              icon: const Icon(Icons.restart_alt),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : plan == null
              ? _setup(theme)
              : _dashboard(theme, plan),
    );
  }

  Widget _setup(ThemeData theme) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        Text('خطة ختمة جديدة', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(
          'حددي عدد الصفحات وتاريخ البداية والنهاية، والختمة تحسب لك الهدف اليومي وتقولك أول بأول لو بقيتي متأخرة.',
          style: theme.textTheme.bodyMedium
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _totalPages,
          keyboardType: TextInputType.number,
          inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(
            labelText: 'عدد الصفحات',
            border: OutlineInputBorder(),
            isDense: true,
          ),
        ),
        const SizedBox(height: 14),
        Card(
          elevation: 0,
          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
          child: Column(
            children: <Widget>[
              ListTile(
                title: const Text('البداية'),
                trailing: Text(_day(_start)),
                onTap: () => _pickDate(isStart: true),
              ),
              const Divider(height: 1),
              ListTile(
                title: const Text('النهاية'),
                trailing: Text(_day(_end)),
                onTap: () => _pickDate(isStart: false),
              ),
            ],
          ),
        ),
        if (_error != null) ...<Widget>[
          const SizedBox(height: 12),
          Text(_error!,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.error)),
        ],
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _createPlan,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          child: const Text('ابدأي الخطة'),
        ),
      ],
    );
  }

  Widget _dashboard(ThemeData theme, Khatma plan) {
    final DateTime today = DateTime.now();
    final KhatmaStatus status = plan.status(today);
    final Color tone = _tone(status, theme.colorScheme);
    final List<MapEntry<DateTime, int>> days = plan.pagesRead.entries.toList()
      ..sort((MapEntry<DateTime, int> a, MapEntry<DateTime, int> b) =>
          b.key.compareTo(a.key));

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      children: <Widget>[
        Card(
          elevation: 0,
          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(Icons.menu_book, color: tone),
                    const SizedBox(width: 8),
                    Text(
                      _label(status),
                      style: theme.textTheme.titleMedium?.copyWith(color: tone),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                LinearProgressIndicator(
                  value: plan.totalPages == 0
                      ? 0
                      : (plan.pagesReadTotal / plan.totalPages).clamp(0.0, 1.0),
                  minHeight: 8,
                ),
                const SizedBox(height: 10),
                Text(
                  'قرأتي ${plan.pagesReadTotal} من ${plan.totalPages} صفحة · فاضل ${plan.pagesLeft}',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  'من ${_day(plan.startDate)} لـ ${_day(plan.endDate)} · ${plan.daysTotal} يوم · الهدف اليومي ${plan.pagesPerDayTarget.toStringAsFixed(1)} صفحة',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 6),
                Text(
                  plan.isFinished
                      ? 'الختمة خلصت، تقبل الله.'
                      : plan.daysLeft(today) == 0
                          ? 'الميعاد فات وفاضل ${plan.pagesLeft} صفحة.'
                          : 'محتاجة ${plan.pagesPerDayNeeded(today).toStringAsFixed(1)} صفحة كل يوم عشان تخلصي في الميعاد.',
                  style: theme.textTheme.bodySmall?.copyWith(color: tone),
                ),
                if (!plan.isFinished && plan.catchUpPages(today) > 0) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    'متأخرة بحوالي ${plan.catchUpPages(today)} صفحة عن الخطة.',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.error),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text('سجلي قراءة النهاردة', style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Expanded(
              child: TextField(
                controller: _pages,
                keyboardType: TextInputType.number,
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.digitsOnly
                ],
                decoration: const InputDecoration(
                  labelText: 'عدد الصفحات',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onSubmitted: (_) => _logToday(),
              ),
            ),
            const SizedBox(width: 10),
            FilledButton(
              onPressed: _logToday,
              style: FilledButton.styleFrom(minimumSize: const Size(96, 48)),
              child: const Text('سجلي'),
            ),
          ],
        ),
        if (_error != null) ...<Widget>[
          const SizedBox(height: 10),
          Text(_error!,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.error)),
        ],
        const SizedBox(height: 24),
        Text('الأيام', style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        if (days.isEmpty)
          Text(
            'لسه مفيش أيام مسجلة.',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          )
        else
          ...days.map(
            (MapEntry<DateTime, int> day) => Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                dense: true,
                title: Text(_day(day.key)),
                trailing: Text('${day.value} صفحة'),
              ),
            ),
          ),
      ],
    );
  }
}
