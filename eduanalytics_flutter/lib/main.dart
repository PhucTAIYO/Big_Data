import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data/fallback_analytics.dart';
import 'models/alert_config.dart';
import 'models/course_stat.dart';
import 'models/spark_analytics.dart';
import 'models/student_record.dart';
import 'screens/courses_semesters_screen.dart';
import 'screens/spark_analytics_screen.dart';
import 'screens/student_detail_screen.dart';
import 'screens/system_screen.dart';
import 'services/api_service.dart';
import 'theme/app_theme.dart';
import 'utils/alert_calculator.dart';
import 'widgets/distribution_stacked_chart.dart';
import 'widgets/filter_controls_panel.dart';
import 'widgets/split_summary_bar.dart';
import 'widgets/student_list_panel.dart';

void main() {
  runApp(const EduAnalyticsApp());
}

class EduAnalyticsApp extends StatefulWidget {
  const EduAnalyticsApp({super.key});

  @override
  State<EduAnalyticsApp> createState() => _EduAnalyticsAppState();
}

class _EduAnalyticsAppState extends State<EduAnalyticsApp> {
  ThemeMode _themeMode = ThemeMode.system;

  void _toggleTheme() {
    setState(() {
      _themeMode =
          _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EduAnalytics – Phân tích & Cảnh báo sinh viên',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: _themeMode,
      home: AppShell(
        themeMode: _themeMode,
        onToggleTheme: _toggleTheme,
      ),
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.themeMode,
    required this.onToggleTheme,
  });

  final ThemeMode themeMode;
  final VoidCallback onToggleTheme;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final EduApiService _apiService = EduApiService();

  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _highGpaCtrl = TextEditingController(text: '4.5');
  final TextEditingController _mediumGpaCtrl =
      TextEditingController(text: '5.5');
  final TextEditingController _mediumAttCtrl =
      TextEditingController(text: '70');

  int _navIndex = 0;
  late String _apiBaseUrl;
  bool _loading = true;
  bool _fromApi = false;

  List<StudentRecord> _students = const [];
  List<CourseStat> _courses = const [];
  List<SemesterStat> _semesters = const [];
  SparkAnalytics _analytics = FallbackAnalytics.data;

  DistributionMode _mode = DistributionMode.gpa;
  int? _selectedBand;
  RiskLevel? _levelFilter;
  ContactStatus? _contactFilter;
  StudentSortBy _sortBy = StudentSortBy.gpa;
  String? _expandedStudentId;
  bool _showAll = false;

  @override
  void initState() {
    super.initState();
    _apiBaseUrl = EduApiService.defaultBaseUrl();
    _loadData();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _highGpaCtrl.dispose();
    _mediumGpaCtrl.dispose();
    _mediumAttCtrl.dispose();
    super.dispose();
  }

  AlertThresholds _currentThresholds() {
    return AlertThresholds(
      highGpa: double.tryParse(_highGpaCtrl.text.replaceAll(',', '.')) ?? 4.5,
      mediumGpa:
          double.tryParse(_mediumGpaCtrl.text.replaceAll(',', '.')) ?? 5.5,
      mediumAtt:
          double.tryParse(_mediumAttCtrl.text.replaceAll(',', '.')) ?? 70.0,
    );
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final result = await _apiService.fetchDashboardData(baseUrl: _apiBaseUrl);
    if (!mounted) return;
    setState(() {
      _students = result.students;
      _courses = result.courses;
      _semesters = result.semesters;
      _analytics = result.analytics;
      _fromApi = result.fromApi;
      _loading = false;
    });
  }

  Future<void> _openStudentDetail(StudentAssessment item) async {
    final updated = await Navigator.of(context).push<StudentRecord>(
      MaterialPageRoute(
        builder: (_) => StudentDetailScreen(
          assessment: item,
          apiBaseUrl: _apiBaseUrl,
          apiService: _apiService,
        ),
      ),
    );
    if (updated != null && mounted) {
      setState(() {
        _students = _students
            .map((s) => s.studentId == updated.studentId ? updated : s)
            .toList();
      });
    }
  }

  Future<void> _exportCsv(List<StudentAssessment> filtered) async {
    final buf = StringBuffer(
      'student_id,level,gpa,att,n_rec,n_fail,n_relearn,contact_status,contact_note\n',
    );
    for (final a in filtered) {
      final s = a.student;
      final note = s.contactNote.replaceAll('"', '""');
      buf.writeln(
        '${s.studentId},${a.level.code},${s.gpa.toStringAsFixed(2)},'
        '${s.att.toStringAsFixed(1)},${s.nRec},${s.nFail},${s.nRelearn},'
        '${s.contactStatus.code},"$note"',
      );
    }
    await Clipboard.setData(ClipboardData(text: buf.toString()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Đã sao chép ${filtered.length} dòng CSV vào clipboard (dán được trực tiếp vào Excel).',
        ),
      ),
    );
  }

  void _resetThresholds() {
    setState(() {
      _highGpaCtrl.text = '4.5';
      _mediumGpaCtrl.text = '5.5';
      _mediumAttCtrl.text = '70';
      _selectedBand = null;
      _levelFilter = null;
      _contactFilter = null;
      _searchCtrl.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    final mute = isDark ? EduColors.darkMute : EduColors.lightMute;

    final thresholds = _currentThresholds();
    final assessed = _students
        .map((s) => AlertCalculator.evaluate(s, thresholds))
        .toList();

    var caoCount = 0;
    var tbCount = 0;
    var thapCount = 0;
    var contactedCount = 0;
    var gpaSum = 0.0;
    for (final a in assessed) {
      gpaSum += a.student.gpa;
      if (a.student.contactStatus == ContactStatus.daLienHe) contactedCount++;
      switch (a.level) {
        case RiskLevel.cao:
          caoCount++;
        case RiskLevel.tb:
          tbCount++;
        case RiskLevel.thap:
          thapCount++;
      }
    }
    final avgGpa = assessed.isEmpty ? 0.0 : gpaSum / assessed.length;

    final bands = AlertCalculator.buildBands(assessed, _mode);
    final filtered = AlertCalculator.filterAndSort(
      assessed: assessed,
      query: _searchCtrl.text,
      levelFilter: _levelFilter,
      contactFilter: _contactFilter,
      mode: _mode,
      selectedBand: _selectedBand,
      sortBy: _sortBy,
    );

    const titles = [
      'Cảnh báo sinh viên',
      'Xử lý dữ liệu',
      'Thống kê Học phần & Học kỳ',
      'Cấu hình & Kiến trúc hệ thống',
    ];

    Widget buildBodyContent() {
      switch (_navIndex) {
        case 1:
          return SparkAnalyticsScreen(
            analytics: _analytics,
            fromApi: _fromApi,
          );
        case 2:
          return CoursesSemestersScreen(
            courses: _courses,
            semesters: _semesters,
            fromApi: _fromApi,
          );
        case 3:
          return SystemScreen(
            apiBaseUrl: _apiBaseUrl,
            fromApi: _fromApi,
            studentCount: _students.length,
            courseCount: _courses.length,
            isDark: isDark,
            onUpdateApiUrl: (url) {
              if (url.isNotEmpty) {
                setState(() => _apiBaseUrl = url);
                _loadData();
              }
            },
            onToggleTheme: widget.onToggleTheme,
            onRefresh: _loadData,
          );
        default:
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _KpiRow(
                totalStudents: _students.length,
                caoCount: caoCount,
                avgGpa: avgGpa,
                contactedCount: contactedCount,
              ),
              const SizedBox(height: 16),
              SplitSummaryBar(
                caoCount: caoCount,
                tbCount: tbCount,
                thapCount: thapCount,
              ),
              const SizedBox(height: 18),
              DistributionStackedChart(
                mode: _mode,
                bands: bands,
                selectedBand: _selectedBand,
                onModeChanged: (m) => setState(() {
                  _mode = m;
                  _selectedBand = null;
                }),
                onBandToggled: (idx) => setState(() {
                  _selectedBand = _selectedBand == idx ? null : idx;
                }),
              ),
              const SizedBox(height: 16),
              FilterControlsPanel(
                searchController: _searchCtrl,
                highGpaController: _highGpaCtrl,
                mediumGpaController: _mediumGpaCtrl,
                mediumAttController: _mediumAttCtrl,
                levelFilter: _levelFilter,
                contactFilter: _contactFilter,
                sortBy: _sortBy,
                filteredCount: filtered.length,
                onSearchChanged: (_) => setState(() {}),
                onLevelFilterChanged: (lv) => setState(() => _levelFilter = lv),
                onContactFilterChanged: (c) =>
                    setState(() => _contactFilter = c),
                onSortByChanged: (s) => setState(() => _sortBy = s),
                onThresholdsChanged: () => setState(() {}),
                onResetThresholds: _resetThresholds,
                onExportCsv: () => _exportCsv(filtered),
              ),
              const SizedBox(height: 16),
              StudentListPanel(
                items: filtered,
                expandedStudentId: _expandedStudentId,
                showAll: _showAll,
                onToggleExpand: (id) => setState(() {
                  _expandedStudentId = _expandedStudentId == id ? null : id;
                }),
                onOpenDetail: _openStudentDetail,
                onToggleShowAll: () => setState(() => _showAll = !_showAll),
              ),
            ],
          );
      }
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 780;
        return Scaffold(
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
                  selectedIndex: _navIndex,
                  onDestinationSelected: (i) => setState(() => _navIndex = i),
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.warning_amber_outlined),
                      selectedIcon: Icon(Icons.warning_amber_rounded),
                      label: 'Cảnh báo',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.analytics_outlined),
                      selectedIcon: Icon(Icons.analytics),
                      label: 'Xử lý dữ liệu',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.school_outlined),
                      selectedIcon: Icon(Icons.school),
                      label: 'Học phần',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.settings_outlined),
                      selectedIcon: Icon(Icons.settings),
                      label: 'Hệ thống',
                    ),
                  ],
                ),
          body: SafeArea(
            child: Row(
              children: [
                if (wide)
                  NavigationRail(
                    selectedIndex: _navIndex,
                    extended: constraints.maxWidth >= 1100,
                    onDestinationSelected: (i) =>
                        setState(() => _navIndex = i),
                    leading: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      child: Icon(Icons.insights_rounded, size: 30),
                    ),
                    destinations: const [
                      NavigationRailDestination(
                        icon: Icon(Icons.warning_amber_outlined),
                        selectedIcon: Icon(Icons.warning_amber_rounded),
                        label: Text('Cảnh báo SV'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.analytics_outlined),
                        selectedIcon: Icon(Icons.analytics),
                        label: Text('Xử lý dữ liệu'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.school_outlined),
                        selectedIcon: Icon(Icons.school),
                        label: Text('Học phần & Kỳ'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.settings_outlined),
                        selectedIcon: Icon(Icons.settings),
                        label: Text('Hệ thống'),
                      ),
                    ],
                  ),
                if (wide) const VerticalDivider(width: 1),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _loadData,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(18, 20, 18, 40),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 980),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'EduAnalytics · ${titles[_navIndex]}',
                                          style: const TextStyle(
                                            fontSize: 22,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          _loading
                                              ? 'Đang đồng bộ từ $_apiBaseUrl...'
                                              : _fromApi
                                                  ? 'MongoDB trực tiếp ($_apiBaseUrl)'
                                                  : 'Chế độ offline dự phòng (223 SV, 600 bản ghi)',
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: mute,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Giao diện Sáng / Tối',
                                    onPressed: widget.onToggleTheme,
                                    icon: Icon(
                                      isDark
                                          ? Icons.light_mode
                                          : Icons.dark_mode,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Tải lại dữ liệu',
                                    onPressed: _loading ? null : _loadData,
                                    icon: const Icon(Icons.refresh),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              buildBodyContent(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _KpiRow extends StatelessWidget {
  const _KpiRow({
    required this.totalStudents,
    required this.caoCount,
    required this.avgGpa,
    required this.contactedCount,
  });

  final int totalStudents;
  final int caoCount;
  final double avgGpa;
  final int contactedCount;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final items = [
      ('Tổng sinh viên', '$totalStudents', Icons.people_outline, null),
      (
        'Nguy cơ Cao',
        '$caoCount',
        Icons.priority_high_rounded,
        EduColors.riskColor('CAO', brightness),
      ),
      ('GPA TB toàn khóa', avgGpa.toStringAsFixed(2), Icons.grade_outlined, null),
      (
        'Cố vấn đã liên hệ',
        '$contactedCount / $totalStudents',
        Icons.check_circle_outline,
        EduColors.riskColor('THAP', brightness),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 680 ? 4 : 2;
        final cardWidth = (constraints.maxWidth - (cols - 1) * 12) / cols;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: items.map((it) {
            return SizedBox(
              width: cardWidth,
              child: EduCard(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Icon(it.$3, color: it.$4),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              it.$1,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: brightness == Brightness.dark
                                    ? EduColors.darkMute
                                    : EduColors.lightMute,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              it.$2,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: it.$4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}
