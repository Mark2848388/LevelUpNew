import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/user_service.dart';
import '../widgets/rank_badge.dart';

class ProfileScreen extends StatefulWidget {
  final UserModel user;
  const ProfileScreen({super.key, required this.user});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _service = UserService();
  List<Map<String, dynamic>> _history = [];
  List<Map<String, dynamic>> _achievements = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final history = await _service.xpHistory(widget.user.uid, days: 30);
      final achievements = await _service.achievements(widget.user.uid);
      if (mounted) {
        setState(() {
          _history = history;
          _achievements = achievements;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Map<DateTime, int> get _dailyXp {
    final result = <DateTime, int>{};
    for (final row in _history) {
      final date = DateTime.parse(row['created_at'].toString()).toLocal();
      final day = DateTime(date.year, date.month, date.day);
      result[day] = (result[day] ?? 0) + (row['amount'] as num).toInt();
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final ordered = _dailyXp.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final spots = <FlSpot>[
      for (var i = 0; i < ordered.length; i++)
        FlSpot(i.toDouble(), ordered[i].value.toDouble()),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF0F0F13),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Профиль'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white54),
            onPressed: () async => AuthService().signOut(),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const SizedBox(height: 8),
            RankBadge(rank: widget.user.rank, level: widget.user.level),
            const SizedBox(height: 12),
            Center(
              child: Text(
                widget.user.displayName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Center(
              child: Text(
                'Всего XP: ${widget.user.totalXp}',
                style: const TextStyle(color: Colors.white54),
              ),
            ),
            const SizedBox(height: 18),
            _levelProgress(),
            const SizedBox(height: 22),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'История XP',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  '30 дней',
                  style: TextStyle(
                    color: Colors.white.withOpacity(.4),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _xpChart(ordered, spots),
            const SizedBox(height: 22),
            const Text(
              'Достижения',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else
              ..._achievements.map(_achievementTile),
            const SizedBox(height: 20),
            Row(
              children: [
                _stat('🔥', 'Стрик', '${widget.user.currentStreak} дн.'),
                const SizedBox(width: 10),
                _stat('🏆', 'Рекорд', '${widget.user.bestStreak} дн.'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _levelProgress() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A22),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('До Level ${widget.user.level + 1}',
                  style: const TextStyle(color: Colors.white70)),
              Text(
                '${widget.user.xp} / ${widget.user.xpToNextLevel} XP',
                style: const TextStyle(color: Colors.white70),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: widget.user.levelProgress.clamp(0.0, 1.0),
              minHeight: 10,
              backgroundColor: Colors.white12,
              valueColor:
                  const AlwaysStoppedAnimation(Color(0xFF6C5CE7)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _xpChart(List<MapEntry<DateTime, int>> ordered, List<FlSpot> spots) {
    return Container(
      height: 220,
      padding: const EdgeInsets.fromLTRB(12, 18, 18, 10),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A22),
        borderRadius: BorderRadius.circular(18),
      ),
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : spots.isEmpty
              ? const Center(
                  child: Text(
                    'Пока нет начислений XP',
                    style: TextStyle(color: Colors.white54),
                  ),
                )
              : LineChart(
                  LineChartData(
                    minY: 0,
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      getDrawingHorizontalLine: (value) => FlLine(
                        color: Colors.white10,
                        strokeWidth: 1,
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      leftTitles: const AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 34,
                        ),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 28,
                          interval: spots.length > 6
                              ? (spots.length / 5).ceilToDouble()
                              : 1,
                          getTitlesWidget: (value, meta) {
                            final index = value.toInt();
                            if (index < 0 || index >= ordered.length) {
                              return const SizedBox.shrink();
                            }
                            final date = ordered[index].key;
                            return Padding(
                              padding: const EdgeInsets.only(top: 7),
                              child: Text(
                                '${date.day}.${date.month}',
                                style: const TextStyle(
                                  color: Colors.white38,
                                  fontSize: 9,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    lineBarsData: [
                      LineChartBarData(
                        spots: spots,
                        isCurved: true,
                        barWidth: 3,
                        color: const Color(0xFF00CEC9),
                        dotData: const FlDotData(show: true),
                        belowBarData: BarAreaData(
                          show: true,
                          color: const Color(0xFF00CEC9).withOpacity(.12),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _achievementTile(Map<String, dynamic> item) {
    final unlocked = item['unlocked'] == true;
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A22),
        borderRadius: BorderRadius.circular(14),
        border: unlocked
            ? Border.all(color: const Color(0xFFFFD166).withOpacity(.45))
            : null,
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: unlocked
                  ? const Color(0xFFFFD166).withOpacity(.15)
                  : Colors.white10,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                item['icon'].toString(),
                style: TextStyle(
                  fontSize: 24,
                  color: unlocked ? null : Colors.white24,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['title'].toString(),
                  style: TextStyle(
                    color: unlocked ? Colors.white : Colors.white54,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  item['description'].toString(),
                  style: const TextStyle(
                    color: Colors.white38,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Text(
            unlocked ? 'ОТКРЫТО' : 'ЗАКРЫТО',
            style: TextStyle(
              color: unlocked ? const Color(0xFFFFD166) : Colors.white24,
              fontSize: 9,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String icon, String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1A22),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          children: [
            Text(icon, style: const TextStyle(fontSize: 26)),
            Text(label,
                style: const TextStyle(color: Colors.white54, fontSize: 12)),
            Text(value,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}
