import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../data/models/user.dart';
import '../data/models/mood_entry.dart';
import '../data/dao/mood_entry_dao.dart';

class MoodTimelineScreen extends StatefulWidget {
  const MoodTimelineScreen({super.key});

  @override
  State<MoodTimelineScreen> createState() => _MoodTimelineScreenState();
}

class _MoodTimelineScreenState extends State<MoodTimelineScreen> {
  late User currentUser;
  String _view = 'Daily'; // 'Daily', 'Weekly', or 'Monthly'
  List<MoodEntry> _all = [];

  final List<String> _monthlyMoods = ['Happy', 'Neutral', 'Sad'];
  final Map<String, Color> _moodColor = {
    'Happy': Colors.green,
    'Neutral': Colors.amber,
    'Sad': Colors.red,
  };

  int? _touchedMonth;
  int? _selectedMonth;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)!.settings.arguments;
    if (args is Map<String, dynamic> && args['user'] is User) {
      currentUser = args['user'] as User;
    } else if (args is User) {
      currentUser = args;
    } else {
      throw Exception('User not passed to MoodTimelineScreen');
    }
    _load();
  }

  Future<void> _load() async {
    final entries = await MoodEntryDao.fetchAll(userId: currentUser.id!);
    entries.sort((a, b) {
      final da = _parseDate(a.date);
      final db = _parseDate(b.date);
      if (da == null && db == null) return 0;
      if (da == null) return 1;
      if (db == null) return -1;
      return db!.compareTo(da!);
    });
    setState(() => _all = entries);
  }

  DateTime? _parseDate(dynamic d) {
    if (d == null) return null;
    if (d is DateTime) return d;
    try {
      final s = d.toString();
      return DateTime.tryParse(s);
    } catch (_) {
      return null;
    }
  }

  String _detectMoodFromText(String? text) {
    if (text == null || text.isEmpty) return 'Neutral';
    final t = text.toLowerCase();
    final happy = ['happy', 'joy', 'excited', 'good', 'great', 'love', 'smile'];
    final sad = ['sad', 'angry', 'upset', 'bad', 'hate', 'tired', 'cry'];
    for (var w in happy) if (t.contains(w)) return 'Happy';
    for (var w in sad) if (t.contains(w)) return 'Sad';
    return 'Neutral';
  }

  String _getMoodForEntry(MoodEntry e) {
    try {
      final note = (e.note == null) ? '' : e.note.toString();
      if (e.mood != null && e.mood!.toString().isNotEmpty) {
        final m = e.mood!.toString();
        if (_moodColor.containsKey(m)) return m;
      }
      return _detectMoodFromText(note);
    } catch (_) {
      return 'Neutral';
    }
  }

  @override
  Widget build(BuildContext context) {
    // تحديد الشهر الحالي كافتراضي عند فتح الصفحة
    _selectedMonth ??= DateTime.now().month;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.blue,
        centerTitle: true,
        title: Text('Mood Timeline',
            style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w600)),
      ),
      body: Column(
        children: [
          const SizedBox(height: 12),
          ToggleButtons(
            borderRadius: BorderRadius.circular(30),
            selectedColor: Colors.white,
            color: Colors.blue,
            fillColor: Colors.blue,
            isSelected: [
              _view == 'Daily',
              _view == 'Weekly',
              _view == 'Monthly'
            ],
            onPressed: (index) {
              setState(() {
                if (index == 0) _view = 'Daily';
                if (index == 1) _view = 'Weekly';
                if (index == 2) _view = 'Monthly';
              });
            },
            children: [
              Padding(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                  child: Text('Daily', style: GoogleFonts.poppins())),
              Padding(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                  child: Text('Weekly', style: GoogleFonts.poppins())),
              Padding(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                  child: Text('Monthly', style: GoogleFonts.poppins())),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _all.isEmpty
                ? Center(
                child: Text('No mood data yet.',
                    style: GoogleFonts.poppins()))
                : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: _view == 'Daily'
                  ? _dailyView()
                  : _view == 'Weekly'
                  ? _weeklyView()
                  : _monthlyView(),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- DAILY VIEW ----------------
  Widget _dailyView() {
    final Map<String, List<MoodEntry>> grouped = {};
    for (var e in _all) {
      final dt = _parseDate(e.date) ?? DateTime.now();
      final key = DateFormat('yyyy-MM-dd').format(dt);
      grouped.putIfAbsent(key, () => []).add(e);
    }

    final List<Map<String, dynamic>> summaries = grouped.entries.map((entry) {
      final dateKey = entry.key;
      final counts = <String, int>{};
      for (var e in entry.value) {
        final mood = _getMoodForEntry(e);
        counts[mood] = (counts[mood] ?? 0) + 1;
      }
      String topMood = 'Neutral';
      int topCount = 0;
      if (counts.isNotEmpty) {
        final sorted =
        counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
        topMood = sorted.first.key;
        topCount = sorted.first.value;
      }
      return {'date': dateKey, 'mood': topMood, 'count': topCount};
    }).toList();

    summaries.sort(
            (a, b) => b['date'].toString().compareTo(a['date'].toString()));

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 18),
      itemCount: summaries.length,
      itemBuilder: (context, idx) {
        final s = summaries[idx];
        final date = DateTime.tryParse(s['date']) ?? DateTime.now();
        final moodLabel = (s['mood'] as String?) ?? 'Neutral';
        final moodColor = _moodColor[moodLabel] ?? Colors.grey;
        return Card(
          color: Colors.white,
          elevation: 2,
          margin: const EdgeInsets.symmetric(vertical: 8),
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: moodColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child:
                  Icon(_iconForMood(moodLabel), color: moodColor, size: 36),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(moodLabel,
                          style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Colors.black87)),
                      const SizedBox(height: 4),
                      Text(DateFormat('EEEE, dd MMM yyyy').format(date),
                          style: GoogleFonts.poppins(
                              fontSize: 13, color: Colors.grey[700])),
                    ],
                  ),
                ),
                Text('${s['count']}',
                    style: GoogleFonts.poppins(
                        fontSize: 18, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        );
      },
    );
  }

  // ---------------- WEEKLY VIEW ----------------
  Widget _weeklyView() {
    final allDates = _all.map((e) => _parseDate(e.date)).whereType<DateTime>().toList();
    if (allDates.isEmpty) {
      return Center(child: Text('No mood data yet.', style: GoogleFonts.poppins(fontSize: 14)));
    }

    final months = List<int>.generate(12, (i) => i + 1);
    int selectedMonth = _selectedMonth ?? DateTime.now().month;
    _selectedMonth = selectedMonth;

    final monthEntries = _all.where((e) {
      final dt = _parseDate(e.date);
      return dt != null && dt.month == selectedMonth;
    }).toList();

    if (monthEntries.isEmpty) {
      return Column(
        children: [
          _monthDropdown(months, selectedMonth),
          const SizedBox(height: 20),
          Text('No data for this month.', style: GoogleFonts.poppins(color: Colors.grey)),
        ],
      );
    }

    final Map<int, List<MoodEntry>> groupedWeeks = {};
    for (var e in monthEntries) {
      final dt = _parseDate(e.date);
      if (dt == null) continue;
      int weekOfMonth = ((dt.day - 1) / 7).floor() + 1;
      if (weekOfMonth > 4) weekOfMonth = 4;
      groupedWeeks.putIfAbsent(weekOfMonth, () => []).add(e);
    }

    final Map<int, String> topMood = {};
    final Map<int, double> topPercent = {};
    for (int i = 1; i <= 4; i++) {
      final weekEntries = groupedWeeks[i] ?? [];
      if (weekEntries.isEmpty) {
        topMood[i] = 'Neutral';
        topPercent[i] = 0;
        continue;
      }

      final counts = <String, int>{'Happy': 0, 'Neutral': 0, 'Sad': 0};
      for (var e in weekEntries) {
        final mood = _getMoodForEntry(e);
        counts[mood] = (counts[mood] ?? 0) + 1;
      }

      final total = counts.values.fold<int>(0, (a, b) => a + b);
      final sorted = counts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      topMood[i] = sorted.first.key;
      topPercent[i] = total == 0 ? 0 : (sorted.first.value / total) * 100;
    }

    final barGroups = <BarChartGroupData>[];
    for (int i = 1; i <= 4; i++) {
      final mood = topMood[i] ?? 'Neutral';
      final percent = topPercent[i] ?? 0;
      barGroups.add(BarChartGroupData(
        x: i,
        barRods: [
          BarChartRodData(
            toY: percent,
            color: _moodColor[mood] ?? Colors.grey,
            width: 30,
            borderRadius: BorderRadius.circular(8),
          ),
        ],
      ));
    }

    return Column(
      children: [
        _monthDropdown(months, selectedMonth),
        const SizedBox(height: 14),
        Text('Weekly Mood Summary',
            style: GoogleFonts.poppins(
                fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black87)),
        const SizedBox(height: 8),
        SizedBox(
          height: 320,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: BarChart(
              BarChartData(
                maxY: 100,
                minY: 0,
                gridData: FlGridData(show: true, horizontalInterval: 20),
                borderData: FlBorderData(
                    show: true, border: Border.all(color: Colors.grey.shade300)),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 20,
                      reservedSize: 44,
                      getTitlesWidget: (val, _) => Text(
                        '${val.toInt()}%',
                        style: GoogleFonts.poppins(fontSize: 11),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (val, _) {
                        final idx = val.toInt();
                        if (idx >= 1 && idx <= 4) {
                          return Text('$idx', style: GoogleFonts.poppins(fontSize: 12));
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                barGroups: barGroups,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 14,
          children: _moodColor.entries.map((e) {
            return Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 12, height: 12, color: e.value),
              const SizedBox(width: 6),
              Text(e.key, style: GoogleFonts.poppins(fontSize: 12)),
            ]);
          }).toList(),
        ),
      ],
    );
  }

  Widget _monthDropdown(List<int> months, int selectedMonth) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('Select month: ',
              style: GoogleFonts.poppins(
                  fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(width: 8),
          DropdownButton<int>(
            value: selectedMonth,
            items: months
                .map((m) => DropdownMenuItem(
              value: m,
              child: Text(DateFormat.MMMM().format(DateTime(2020, m)),
                  style: GoogleFonts.poppins(fontSize: 13)),
            ))
                .toList(),
            onChanged: (m) {
              if (m == null) return;
              setState(() => _selectedMonth = m);
            },
          ),
        ],
      ),
    );
  }

  // ---------------- MONTHLY VIEW ----------------
  Widget _monthlyView() {
    final Map<int, Map<String, int>> countsPerMonth = {};
    for (var e in _all) {
      final dt = _parseDate(e.date);
      if (dt == null) continue;
      final m = dt.month;
      countsPerMonth.putIfAbsent(m, () => {'Happy': 0, 'Neutral': 0, 'Sad': 0});
      final mood = _getMoodForEntry(e);
      countsPerMonth[m]![mood] = (countsPerMonth[m]![mood] ?? 0) + 1;
    }
    for (int i = 1; i <= 12; i++) {
      countsPerMonth.putIfAbsent(i, () => {'Happy': 0, 'Neutral': 0, 'Sad': 0});
    }

    final Map<int, String> topMoodPerMonth = {};
    final Map<int, double> topPercentPerMonth = {};
    for (int i = 1; i <= 12; i++) {
      final map = countsPerMonth[i]!;
      final total = map.values.fold<int>(0, (a, b) => a + b);
      if (total == 0) {
        topMoodPerMonth[i] = 'Neutral';
        topPercentPerMonth[i] = 0.0;
      } else {
        final sorted = map.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        topMoodPerMonth[i] = sorted.first.key;
        topPercentPerMonth[i] =
            (sorted.first.value / total) * 100.0;
      }
    }

    final List<BarChartGroupData> barGroups = [];
    for (int i = 1; i <= 12; i++) {
      final mood = topMoodPerMonth[i] ?? 'Neutral';
      final percent = topPercentPerMonth[i] ?? 0.0;
      barGroups.add(BarChartGroupData(
        x: i,
        barRods: [
          BarChartRodData(
              toY: percent,
              color: _moodColor[mood] ?? Colors.grey,
              width: 18,
              borderRadius: BorderRadius.circular(6)),
        ],
        showingTooltipIndicators: _touchedMonth == i ? [0] : [],
      ));
    }

    return Column(
      children: [
        const SizedBox(height: 8),
        SizedBox(
          height: 360,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 6),
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: 100,
                minY: 0,
                gridData: FlGridData(show: true, horizontalInterval: 20),
                borderData: FlBorderData(
                    show: true,
                    border: Border(
                        bottom: BorderSide(color: Colors.grey.shade300),
                        left: BorderSide(color: Colors.grey.shade300))),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                        showTitles: true,
                        interval: 20,
                        reservedSize: 44,
                        getTitlesWidget: (val, meta) {
                          if (val % 20 == 0) {
                            return Text('${val.toInt()}%',
                                style: GoogleFonts.poppins(fontSize: 11));
                          }
                          return const SizedBox.shrink();
                        }),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 36,
                        interval: 1,
                        getTitlesWidget: (val, meta) {
                          final idx = val.toInt();
                          if (idx >= 1 && idx <= 12) {
                            return Text('$idx',
                                style: GoogleFonts.poppins(fontSize: 12));
                          }
                          return const SizedBox.shrink();
                        }),
                  ),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                barGroups: barGroups,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 14,
          children: _monthlyMoods.map((m) {
            return Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 12, height: 12, color: _moodColor[m]),
              const SizedBox(width: 6),
              Text(m, style: GoogleFonts.poppins(fontSize: 12)),
            ]);
          }).toList(),
        ),
        const SizedBox(height: 6),
        Text(
          'Numbers below represent months, and the left side shows the mood percentage.',
          style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  IconData _iconForMood(String m) {
    switch (m) {
      case 'Happy':
        return Icons.sentiment_satisfied;
      case 'Sad':
        return Icons.sentiment_dissatisfied;
      default:
        return Icons.sentiment_neutral;
    }
  }
}

