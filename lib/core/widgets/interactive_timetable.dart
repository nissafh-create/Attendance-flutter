import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/attendance_model.dart';
import '../../models/session_model.dart';
import '../../models/user_model.dart';
import '../../services/attendance_service.dart';
import '../theme/app_theme.dart';

/// Shows a bottom sheet on mobile (< 820px) or a centered detail dialog on web/desktop (>= 820px).
Future<T?> showAdaptiveSessionPanel<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  final isWide = MediaQuery.of(context).size.width >= 820;
  if (isWide) {
    return showDialog<T>(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480, maxHeight: 680),
          child: SingleChildScrollView(child: builder(ctx)),
        ),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SingleChildScrollView(child: builder(ctx)),
  );
}

enum TimetableViewMode { week, day }

enum SessionTiming { ongoing, next, past, upcoming }

/// Reusable interactive timetable widget for Student, Teacher, and Director roles.
class InteractiveTimetable extends StatefulWidget {
  final UserModel currentUser;
  final List<SessionModel> sessions;
  final bool isLoading;
  final String? errorMessage;
  final Map<String, String> teacherNames;
  final Map<String, int> classStudentCounts;
  final Widget? filterBar;
  final void Function(
    SessionModel session,
    DateTime sessionDate,
    String dateStr,
    SessionTiming timing,
    List<AttendanceModel> sessionAttendance,
  ) onSessionTap;
  final void Function(
    int dayOfWeek,
    String startTime,
    String endTime,
    DateTime date,
  )? onEmptySlotTap;

  const InteractiveTimetable({
    super.key,
    required this.currentUser,
    required this.sessions,
    this.isLoading = false,
    this.errorMessage,
    this.teacherNames = const {},
    this.classStudentCounts = const {},
    this.filterBar,
    required this.onSessionTap,
    this.onEmptySlotTap,
  });

  @override
  State<InteractiveTimetable> createState() => _InteractiveTimetableState();
}

class _InteractiveTimetableState extends State<InteractiveTimetable> {
  final AttendanceService _attService = AttendanceService();

  late DateTime _weekMonday;
  late int _selectedDayIndex; // 0..5 => Mon..Sat
  TimetableViewMode? _userSelectedMode;
  late PageController _dayPageController;

  static const List<String> _dayNames = [
    'Lundi',
    'Mardi',
    'Mercredi',
    'Jeudi',
    'Vendredi',
    'Samedi',
  ];

  static const List<String> _dayShortNames = [
    'Lun',
    'Mar',
    'Mer',
    'Jeu',
    'Ven',
    'Sam',
  ];

  // Grid bounds: 08:00 to 18:30
  static const int _startHour = 8;
  static const int _endHour = 19;
  static const double _hourHeight = 74.0;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _weekMonday = _mondayOf(now);
    _selectedDayIndex = (now.weekday >= 1 && now.weekday <= 6) ? now.weekday - 1 : 0;
    _dayPageController = PageController(initialPage: _selectedDayIndex);
  }

  @override
  void dispose() {
    _dayPageController.dispose();
    super.dispose();
  }

  DateTime _mondayOf(DateTime date) {
    final clean = DateTime(date.year, date.month, date.day);
    return clean.subtract(Duration(days: clean.weekday - 1));
  }

  void _goToWeekOffset(int weeks) {
    setState(() {
      _weekMonday = _weekMonday.add(Duration(days: 7 * weeks));
    });
  }

  void _goToToday() {
    final now = DateTime.now();
    final targetDay = (now.weekday >= 1 && now.weekday <= 6) ? now.weekday - 1 : 0;
    setState(() {
      _weekMonday = _mondayOf(now);
      _selectedDayIndex = targetDay;
    });
    if (_dayPageController.hasClients) {
      _dayPageController.animateToPage(
        targetDay,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _weekMonday.add(Duration(days: _selectedDayIndex)),
      firstDate: DateTime(2024, 1, 1),
      lastDate: DateTime(2030, 12, 31),
    );
    if (picked != null) {
      final targetDay = (picked.weekday >= 1 && picked.weekday <= 6) ? picked.weekday - 1 : 0;
      setState(() {
        _weekMonday = _mondayOf(picked);
        _selectedDayIndex = targetDay;
      });
      if (_dayPageController.hasClients) {
        _dayPageController.jumpToPage(targetDay);
      }
    }
  }

  int _parseMinutes(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length < 2) return 8 * 60;
    final h = int.tryParse(parts[0]) ?? 8;
    final m = int.tryParse(parts[1]) ?? 0;
    return h * 60 + m;
  }

  Map<String, SessionTiming> _computeDayTimings(
      List<SessionModel> daySessions, DateTime dayDate) {
    final now = DateTime.now();
    final todayStr = DateFormat('yyyy-MM-dd').format(now);
    final dayStr = DateFormat('yyyy-MM-dd').format(dayDate);

    final result = <String, SessionTiming>{};
    if (dayStr.compareTo(todayStr) < 0) {
      for (final s in daySessions) {
        result[s.id] = SessionTiming.past;
      }
      return result;
    }
    if (dayStr.compareTo(todayStr) > 0) {
      for (final s in daySessions) {
        result[s.id] = SessionTiming.upcoming;
      }
      return result;
    }

    // Today
    final nowMin = now.hour * 60 + now.minute;
    final sorted = [...daySessions]
      ..sort((a, b) => _parseMinutes(a.startTime).compareTo(_parseMinutes(b.startTime)));

    bool assignedNext = false;
    for (final s in sorted) {
      final start = _parseMinutes(s.startTime);
      final end = _parseMinutes(s.endTime);
      if (nowMin >= start && nowMin < end) {
        result[s.id] = SessionTiming.ongoing;
      } else if (nowMin >= end) {
        result[s.id] = SessionTiming.past;
      } else if (!assignedNext) {
        result[s.id] = SessionTiming.next;
        assignedNext = true;
      } else {
        result[s.id] = SessionTiming.upcoming;
      }
    }
    return result;
  }

  List<SessionModel> _sessionsForDay(int dayOfWeek, DateTime date) {
    final dateStr = DateFormat('yyyy-MM-dd').format(date);
    return widget.sessions.where((s) {
      if (s.recurring) return s.dayOfWeek == dayOfWeek;
      return s.date == dateStr;
    }).toList()
      ..sort((a, b) => _parseMinutes(a.startTime).compareTo(_parseMinutes(b.startTime)));
  }

  static const List<String> _frMonths = [
    'janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin',
    'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.',
  ];

  String _formatWeekRange(DateTime mon, DateTime sat) {
    final m1 = _frMonths[mon.month - 1];
    final m2 = _frMonths[sat.month - 1];
    if (mon.month == sat.month) {
      return '${mon.day} – ${sat.day} $m2 ${sat.year}';
    }
    return '${mon.day} $m1 – ${sat.day} $m2 ${sat.year}';
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 820;
    final mode = _userSelectedMode ?? (isWide ? TimetableViewMode.week : TimetableViewMode.day);
    final roleColor = AppTheme.getSeedForRole(widget.currentUser.role);

    final monStr = DateFormat('yyyy-MM-dd').format(_weekMonday);
    final satDate = _weekMonday.add(const Duration(days: 5));
    final satStr = DateFormat('yyyy-MM-dd').format(satDate);
    final weekLabel = _formatWeekRange(_weekMonday, satDate);

    final now = DateTime.now();
    final isCurrentWeek = _mondayOf(now) == _weekMonday;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Optional Role Filter Bar ──
        if (widget.filterBar != null) ...[
          widget.filterBar!,
          const SizedBox(height: 10),
        ],

        // ── Toolbar: Prev/Next Week, Today, DatePicker, Week/Day toggle ──
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Semaine précédente',
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: () => _goToWeekOffset(-1),
                  visualDensity: VisualDensity.compact,
                ),
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.calendar_today_rounded, size: 15),
                        const SizedBox(width: 6),
                        Text(
                          weekLabel,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Semaine suivante',
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: () => _goToWeekOffset(1),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),

            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                OutlinedButton(
                  onPressed: _goToToday,
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    side: BorderSide(
                      color: isCurrentWeek ? roleColor : Colors.grey.shade300,
                    ),
                    backgroundColor: isCurrentWeek ? roleColor.withOpacity(0.18) : null,
                  ),
                  child: const Text('Aujourd\'hui', style: TextStyle(fontSize: 12)),
                ),
                const SizedBox(width: 8),
                SegmentedButton<TimetableViewMode>(
                  segments: const [
                    ButtonSegment(
                      value: TimetableViewMode.week,
                      icon: Icon(Icons.view_week_rounded, size: 16),
                      label: Text('Semaine', style: TextStyle(fontSize: 12)),
                    ),
                    ButtonSegment(
                      value: TimetableViewMode.day,
                      icon: Icon(Icons.view_day_rounded, size: 16),
                      label: Text('Jour', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                  selected: {mode},
                  showSelectedIcon: false,
                  style: ButtonStyle(
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onSelectionChanged: (set) {
                    setState(() => _userSelectedMode = set.first);
                  },
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),

        // ── Main Content (Loading / Error / Streamed Attendance + Grid or Day View) ──
        Expanded(
          child: widget.errorMessage != null
              ? Center(
                  child: Text(
                    widget.errorMessage!,
                    style: const TextStyle(color: AppTheme.statusAbsentText),
                  ),
                )
              : widget.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : StreamBuilder<List<AttendanceModel>>(
                      stream: _attService.getAttendanceForDateRangeStream(monStr, satStr),
                      builder: (context, attSnap) {
                        final weekAtt = attSnap.data ?? [];
                        return mode == TimetableViewMode.week
                            ? _buildWeeklyGrid(context, weekAtt, roleColor)
                            : _buildDailyView(context, weekAtt, roleColor);
                      },
                    ),
        ),
      ],
    );
  }

  // ════════════════════════════════════════════════════════════════
  // WEEKLY GRID VIEW (6 Days x Hours)
  // ════════════════════════════════════════════════════════════════
  Widget _buildWeeklyGrid(
      BuildContext context, List<AttendanceModel> weekAtt, Color roleColor) {
    final now = DateTime.now();
    final todayStr = DateFormat('yyyy-MM-dd').format(now);
    final totalHeight = (_endHour - _startHour) * _hourHeight;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // Header Row: Time corner + 6 day columns
          Container(
            color: const Color(0xFFF8FAFC),
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                const SizedBox(width: 54),
                ...List.generate(6, (idx) {
                  final date = _weekMonday.add(Duration(days: idx));
                  final dateStr = DateFormat('yyyy-MM-dd').format(date);
                  final isToday = dateStr == todayStr;

                  return Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: isToday ? roleColor.withOpacity(0.35) : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        children: [
                          Text(
                            _dayShortNames[idx],
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: isToday ? AppTheme.textCharcoal : AppTheme.textMuted,
                            ),
                          ),
                          Text(
                            DateFormat('dd/MM').format(date),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                              color: isToday ? AppTheme.textCharcoal : AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
          const Divider(height: 1),

          // Scrollable Time Grid
          Expanded(
            child: SingleChildScrollView(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final gridWidth = (constraints.maxWidth - 54).clamp(500.0, 3000.0);
                  final colWidth = gridWidth / 6;

                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: constraints.maxWidth < 600
                        ? const AlwaysScrollableScrollPhysics()
                        : const NeverScrollableScrollPhysics(),
                    child: SizedBox(
                      width: 54 + gridWidth,
                      height: totalHeight,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Hour labels column
                          SizedBox(
                            width: 54,
                            height: totalHeight,
                            child: Stack(
                              children: List.generate(_endHour - _startHour, (i) {
                                final hour = _startHour + i;
                                return Positioned(
                                  top: i * _hourHeight - 7,
                                  left: 6,
                                  child: Text(
                                    '${hour.toString().padLeft(2, '0')}:00',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppTheme.textMuted,
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ),

                          // 6 Day columns
                          ...List.generate(6, (dayIdx) {
                            final dayOfWeek = dayIdx + 1;
                            final date = _weekMonday.add(Duration(days: dayIdx));
                            final dateStr = DateFormat('yyyy-MM-dd').format(date);
                            final isToday = dateStr == todayStr;
                            final daySessions = _sessionsForDay(dayOfWeek, date);
                            final timings = _computeDayTimings(daySessions, date);

                            return _buildWeekDayColumn(
                              colWidth: colWidth,
                              totalHeight: totalHeight,
                              dayOfWeek: dayOfWeek,
                              date: date,
                              dateStr: dateStr,
                              isToday: isToday,
                              daySessions: daySessions,
                              timings: timings,
                              weekAtt: weekAtt,
                            );
                          }),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeekDayColumn({
    required double colWidth,
    required double totalHeight,
    required int dayOfWeek,
    required DateTime date,
    required String dateStr,
    required bool isToday,
    required List<SessionModel> daySessions,
    required Map<String, SessionTiming> timings,
    required List<AttendanceModel> weekAtt,
  }) {
    final now = DateTime.now();
    final nowMinutes = now.hour * 60 + now.minute;
    final showCurrentLine = isToday &&
        nowMinutes >= _startHour * 60 &&
        nowMinutes <= _endHour * 60;
    final currentLineTop =
        ((nowMinutes - _startHour * 60) / 60.0) * _hourHeight;

    // Group overlapping sessions for clean side-by-side layout
    final columns = _assignOverlapColumns(daySessions);

    return Container(
      width: colWidth,
      height: totalHeight,
      decoration: BoxDecoration(
        color: isToday ? const Color(0xFFFAFDFD) : Colors.white,
        border: const Border(
          left: BorderSide(color: Color(0xFFEEF0F4)),
        ),
      ),
      child: Stack(
        children: [
          // Horizontal hour grid lines + clickable empty slots for Director
          ...List.generate(_endHour - _startHour, (i) {
            final slotHour = _startHour + i;
            final startStr = '${slotHour.toString().padLeft(2, '0')}:00';
            final endStr = '${(slotHour + 2).clamp(9, 19).toString().padLeft(2, '0')}:00';

            return Positioned(
              top: i * _hourHeight,
              left: 0,
              right: 0,
              height: _hourHeight,
              child: InkWell(
                onTap: widget.onEmptySlotTap != null
                    ? () => widget.onEmptySlotTap!(dayOfWeek, startStr, endStr, date)
                    : null,
                child: Container(
                  decoration: const BoxDecoration(
                    border: Border(
                      top: BorderSide(color: Color(0xFFF1F5F9)),
                    ),
                  ),
                ),
              ),
            );
          }),

          // Session blocks
          ...daySessions.map((session) {
            final startMin = _parseMinutes(session.startTime);
            final endMin = _parseMinutes(session.endTime);
            final top = ((startMin - _startHour * 60) / 60.0) * _hourHeight;
            final height = (((endMin - startMin) / 60.0) * _hourHeight).clamp(54.0, totalHeight);

            final colInfo = columns[session.id] ?? (0, 1);
            final subColIdx = colInfo.$1;
            final totalSubCols = colInfo.$2;
            final slotWidth = (colWidth - 6) / totalSubCols;
            final left = 3.0 + subColIdx * slotWidth;

            final sessAtt = weekAtt
                .where((a) => a.sessionId == session.id && a.date == dateStr)
                .toList();

            return Positioned(
              top: top.clamp(0.0, totalHeight - 54),
              left: left,
              width: slotWidth - 2,
              height: height,
              child: _SessionTile(
                session: session,
                dateStr: dateStr,
                timing: timings[session.id] ?? SessionTiming.upcoming,
                currentUser: widget.currentUser,
                teacherName: widget.teacherNames[session.teacherId] ?? 'Enseignant',
                totalClassStudents: widget.classStudentCounts[session.classId] ?? 0,
                sessionAttendance: sessAtt,
                compact: true,
                onTap: () => widget.onSessionTap(
                  session,
                  date,
                  dateStr,
                  timings[session.id] ?? SessionTiming.upcoming,
                  sessAtt,
                ),
              ),
            );
          }),

          // Current time indicator line
          if (showCurrentLine)
            Positioned(
              top: currentLineTop,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFFEF4444),
                        shape: BoxShape.circle,
                      ),
                    ),
                    Expanded(
                      child: Container(
                        height: 2,
                        color: const Color(0xFFEF4444),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Assigns (columnIndex, totalColumns) to overlapping sessions in a single day.
  Map<String, (int, int)> _assignOverlapColumns(List<SessionModel> sessions) {
    final res = <String, (int, int)>{};
    if (sessions.isEmpty) return res;

    // Simple sweep: find clusters of overlapping sessions
    final sorted = [...sessions]
      ..sort((a, b) => _parseMinutes(a.startTime).compareTo(_parseMinutes(b.startTime)));

    List<SessionModel> cluster = [];
    int clusterEnd = -1;

    void flushCluster() {
      if (cluster.isEmpty) return;
      final n = cluster.length;
      for (int i = 0; i < n; i++) {
        res[cluster[i].id] = (i, n);
      }
      cluster = [];
    }

    for (final s in sorted) {
      final st = _parseMinutes(s.startTime);
      final en = _parseMinutes(s.endTime);
      if (cluster.isEmpty || st < clusterEnd) {
        cluster.add(s);
        if (en > clusterEnd) clusterEnd = en;
      } else {
        flushCluster();
        cluster = [s];
        clusterEnd = en;
      }
    }
    flushCluster();
    return res;
  }

  // ════════════════════════════════════════════════════════════════
  // DAILY VIEW (Swipeable PageView + Day Tabs)
  // ════════════════════════════════════════════════════════════════
  Widget _buildDailyView(
      BuildContext context, List<AttendanceModel> weekAtt, Color roleColor) {
    final now = DateTime.now();
    final todayStr = DateFormat('yyyy-MM-dd').format(now);

    return Column(
      children: [
        // Day tabs Mon..Sat
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(6, (idx) {
              final date = _weekMonday.add(Duration(days: idx));
              final dateStr = DateFormat('yyyy-MM-dd').format(date);
              final isSelected = _selectedDayIndex == idx;
              final isToday = dateStr == todayStr;

              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${_dayShortNames[idx]} ${DateFormat('dd/MM').format(date)}',
                        style: TextStyle(
                          fontWeight: isSelected || isToday ? FontWeight.bold : FontWeight.normal,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  selected: isSelected,
                  selectedColor: roleColor,
                  backgroundColor: Colors.white,
                  side: BorderSide(
                    color: isToday && !isSelected ? roleColor : const Color(0xFFDCE0E8),
                    width: isToday && !isSelected ? 1.5 : 1.0,
                  ),
                  onSelected: (val) {
                    if (val) {
                      setState(() => _selectedDayIndex = idx);
                      if (_dayPageController.hasClients) {
                        _dayPageController.animateToPage(
                          idx,
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeInOut,
                        );
                      }
                    }
                  },
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 12),

        // Swipeable pages
        Expanded(
          child: PageView.builder(
            controller: _dayPageController,
            itemCount: 6,
            onPageChanged: (idx) => setState(() => _selectedDayIndex = idx),
            itemBuilder: (context, idx) {
              final dayOfWeek = idx + 1;
              final date = _weekMonday.add(Duration(days: idx));
              final dateStr = DateFormat('yyyy-MM-dd').format(date);
              final isToday = dateStr == todayStr;
              final daySessions = _sessionsForDay(dayOfWeek, date);
              final timings = _computeDayTimings(daySessions, date);

              if (daySessions.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.event_available_rounded,
                          size: 48, color: Colors.grey.shade400),
                      const SizedBox(height: 10),
                      Text(
                        'Aucun cours prévu le ${_dayNames[idx]} ${DateFormat('dd/MM').format(date)}.',
                        style: const TextStyle(color: AppTheme.textMuted),
                      ),
                      if (widget.onEmptySlotTap != null) ...[
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Ajouter une séance ce jour'),
                          onPressed: () => widget.onEmptySlotTap!(
                            dayOfWeek,
                            '08:30',
                            '10:00',
                            date,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }

              return ListView.builder(
                itemCount: daySessions.length + (widget.onEmptySlotTap != null ? 1 : 0),
                itemBuilder: (context, i) {
                  if (i == daySessions.length) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 4, bottom: 16),
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Ajouter une séance ce jour'),
                        onPressed: () => widget.onEmptySlotTap!(
                          dayOfWeek,
                          '14:00',
                          '15:30',
                          date,
                        ),
                      ),
                    );
                  }

                  final session = daySessions[i];
                  final sessAtt = weekAtt
                      .where((a) => a.sessionId == session.id && a.date == dateStr)
                      .toList();

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (isToday && timings[session.id] == SessionTiming.ongoing)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFEF4444),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Maintenant • ${DateFormat('HH:mm').format(now)}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFFEF4444),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        _SessionTile(
                          session: session,
                          dateStr: dateStr,
                          timing: timings[session.id] ?? SessionTiming.upcoming,
                          currentUser: widget.currentUser,
                          teacherName: widget.teacherNames[session.teacherId] ?? 'Enseignant',
                          totalClassStudents: widget.classStudentCounts[session.classId] ?? 0,
                          sessionAttendance: sessAtt,
                          compact: false,
                          onTap: () => widget.onSessionTap(
                            session,
                            date,
                            dateStr,
                            timings[session.id] ?? SessionTiming.upcoming,
                            sessAtt,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════
// SESSION BLOCK TILE (with Web Hover + Tooltip + Context Chip)
// ════════════════════════════════════════════════════════════════
class _SessionTile extends StatefulWidget {
  final SessionModel session;
  final String dateStr;
  final SessionTiming timing;
  final UserModel currentUser;
  final String teacherName;
  final int totalClassStudents;
  final List<AttendanceModel> sessionAttendance;
  final bool compact;
  final VoidCallback onTap;

  const _SessionTile({
    required this.session,
    required this.dateStr,
    required this.timing,
    required this.currentUser,
    required this.teacherName,
    required this.totalClassStudents,
    required this.sessionAttendance,
    required this.compact,
    required this.onTap,
  });

  @override
  State<_SessionTile> createState() => _SessionTileState();
}

class _SessionTileState extends State<_SessionTile> {
  bool _hovered = false;

  Color get _bgColor {
    switch (widget.timing) {
      case SessionTiming.ongoing:
        return const Color(0xFFECFDF5);
      case SessionTiming.next:
        return const Color(0xFFEFF6FF);
      case SessionTiming.past:
        return const Color(0xFFF8FAFC);
      case SessionTiming.upcoming:
        return Colors.white;
    }
  }

  Color get _borderColor {
    if (_hovered) return AppTheme.textCharcoal;
    switch (widget.timing) {
      case SessionTiming.ongoing:
        return const Color(0xFF10B981);
      case SessionTiming.next:
        return const Color(0xFF3B82F6);
      case SessionTiming.past:
        return const Color(0xFFE2E8F0);
      case SessionTiming.upcoming:
        return const Color(0xFFCBD5E1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = widget.currentUser.role;
    final subLabel = role == UserRole.student
        ? widget.teacherName
        : role == UserRole.teacher
            ? 'Classe ${widget.session.classId.toUpperCase()}'
            : '${widget.session.classId.toUpperCase()} • ${widget.teacherName}';

    final statusChip = _buildStatusChip();

    final tooltipMsg =
        '${widget.session.courseId}\n'
        '${widget.session.startTime} - ${widget.session.endTime} • Salle ${widget.session.room}\n'
        '$subLabel\n'
        '${_tooltipAttendanceText()}';

    final cardContent = AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      padding: EdgeInsets.all(widget.compact ? 7 : 14),
      decoration: BoxDecoration(
        color: _bgColor,
        borderRadius: BorderRadius.circular(widget.compact ? 10 : 14),
        border: Border.all(
          color: _borderColor,
          width: widget.timing == SessionTiming.ongoing || _hovered ? 1.6 : 1.0,
        ),
        boxShadow: _hovered
            ? [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: widget.compact
          ? _buildCompactBody(subLabel, statusChip)
          : _buildExpandedBody(subLabel, statusChip),
    );

    final interactive = InkWell(
      onTap: widget.onTap,
      onLongPress: kIsWeb
          ? null
          : () {
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(tooltipMsg),
                  duration: const Duration(seconds: 2),
                ),
              );
            },
      borderRadius: BorderRadius.circular(widget.compact ? 10 : 14),
      child: cardContent,
    );

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Tooltip(
        message: tooltipMsg,
        waitDuration: const Duration(milliseconds: 350),
        child: interactive,
      ),
    );
  }

  Widget _buildCompactBody(String subLabel, Widget statusChip) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.session.courseId,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 11.5,
                  color: widget.timing == SessionTiming.past
                      ? AppTheme.textMuted
                      : AppTheme.textCharcoal,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (widget.timing == SessionTiming.ongoing)
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: Color(0xFF10B981),
                  shape: BoxShape.circle,
                ),
              )
            else if (widget.timing == SessionTiming.next)
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: Color(0xFF3B82F6),
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          '${widget.session.startTime}-${widget.session.endTime} • ${widget.session.room}',
          style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          subLabel,
          style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const Spacer(),
        statusChip,
      ],
    );
  }

  Widget _buildExpandedBody(String subLabel, Widget statusChip) {
    return Row(
      children: [
        // Leading time box
        Container(
          width: 60,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: widget.timing == SessionTiming.ongoing
                ? const Color(0xFFD1FAE5)
                : widget.timing == SessionTiming.next
                    ? const Color(0xFFDBEAFE)
                    : AppTheme.getSeedForRole(widget.currentUser.role).withOpacity(0.28),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            children: [
              Text(
                widget.session.startTime,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
              Text(
                widget.session.endTime,
                style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),

        // Info column
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.session.courseId,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: widget.timing == SessionTiming.past
                            ? AppTheme.textMuted
                            : AppTheme.textCharcoal,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (widget.timing == SessionTiming.ongoing)
                    _timingBadge('En cours', const Color(0xFFD1FAE5), const Color(0xFF065F46))
                  else if (widget.timing == SessionTiming.next)
                    _timingBadge('Prochain', const Color(0xFFDBEAFE), const Color(0xFF1E40AF)),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '$subLabel  •  Salle ${widget.session.room}',
                style: const TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              statusChip,
            ],
          ),
        ),
      ],
    );
  }

  Widget _timingBadge(String text, Color bg, Color fg) {
    return Container(
      margin: const EdgeInsets.only(left: 6),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Text(
        text,
        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: fg),
      ),
    );
  }

  String _tooltipAttendanceText() {
    if (widget.currentUser.role == UserRole.student) {
      final mine = widget.sessionAttendance
          .where((a) => a.studentId == widget.currentUser.uid)
          .toList();
      if (mine.isEmpty) return 'Statut : Non enregistré';
      return 'Statut : ${mine.first.status}';
    }
    final total = widget.totalClassStudents;
    final recorded = widget.sessionAttendance.length;
    return total > 0 ? 'Présences : $recorded/$total enregistrés' : 'Enregistrés : $recorded';
  }

  Widget _buildStatusChip() {
    final role = widget.currentUser.role;

    if (role == UserRole.student) {
      final mine = widget.sessionAttendance
          .where((a) => a.studentId == widget.currentUser.uid)
          .toList();
      if (mine.isEmpty) {
        return _chip('Non enregistré', AppTheme.statusPendingBg, AppTheme.statusPendingText);
      }
      final st = mine.first.status;
      switch (st) {
        case 'present':
          return _chip('Présent', AppTheme.statusPresentBg, AppTheme.statusPresentText);
        case 'absent':
          return _chip('Absent', AppTheme.statusAbsentBg, AppTheme.statusAbsentText);
        case 'late':
          return _chip('Retard', AppTheme.statusLateBg, AppTheme.statusLateText);
        case 'excused':
          return _chip('Excusé', AppTheme.statusExcusedBg, AppTheme.statusExcusedText);
        default:
          return _chip('En attente', AppTheme.statusPendingBg, AppTheme.statusPendingText);
      }
    }

    // Teacher or Director context
    final records = widget.sessionAttendance;
    final validatedCount = records.where((a) => a.validated).length;
    final pendingCount = records.where((a) => !a.validated && a.declaredBy == 'student').length;
    final total = widget.totalClassStudents;

    if (records.isEmpty) {
      return _chip(
        total > 0 ? '0/$total à faire' : 'À faire',
        AppTheme.statusPendingBg,
        AppTheme.statusPendingText,
      );
    }

    if (pendingCount > 0) {
      return _chip(
        '$pendingCount non validé(s)',
        AppTheme.statusLateBg,
        AppTheme.statusLateText,
        icon: Icons.warning_amber_rounded,
      );
    }

    final denom = total > 0 ? '/$total' : '';
    return _chip(
      '$validatedCount$denom validés',
      AppTheme.statusPresentBg,
      AppTheme.statusPresentText,
      icon: Icons.check_circle_outline,
    );
  }

  Widget _chip(String label, Color bg, Color fg, {IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: fg),
            const SizedBox(width: 3),
          ],
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.bold,
                color: fg,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
