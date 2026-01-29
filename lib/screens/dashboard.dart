import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/drawer_service.dart';

class OvoSmartDashboard extends StatefulWidget {
  const OvoSmartDashboard({super.key});
  @override
  State<OvoSmartDashboard> createState() => _OvoSmartDashboardState();
}

class _OvoSmartDashboardState extends State<OvoSmartDashboard> {
  // Colors
  final Color darkGreen = const Color(0xFFCC5500);
  final Color accentBlue = const Color(0xFFBBDEFB);
  final Color accentYellow = const Color(0xFFFFF59D);
  final Color accentRed = const Color(0xFFFFCDD2);
  final Color accentGray = const Color(0xFFECEFF1);
  final _readingDb = FirebaseDatabase.instance.ref('ovosmart-reading');
  final _predDb = FirebaseDatabase.instance.ref('egg_predictions');

  // ovosmart-reading state
  List<Map<String, dynamic>> eggList = [];
  int totalEggs = 0, smallCount = 0, mediumCount = 0, largeCount = 0;
  double avgSmall = 0, avgMedium = 0, avgLarge = 0;
  String latestEggTimestamp = '';

  // egg_predictions state
  int freshCount = 0, midCount = 0, staleCount = 0, oldCount = 0, noneCount = 0, totalScanned = 0;
  List<Map<String, dynamic>> logs = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchEggData();
    fetchAllEggReadings();
  }

  // -------- ovosmart-reading data analytics --------
  void fetchAllEggReadings() {
    _readingDb.orderByChild('Timestamp').onValue.listen((event) {
      final data = event.snapshot.value as Map?;
      if (data != null) {
        final entries = data.entries.map((e) {
          return Map<String, dynamic>.from(e.value as Map)..['key'] = e.key;
        }).toList();
        entries.sort((a, b) => (b['Timestamp'] ?? '').toString().compareTo((a['Timestamp'] ?? '').toString()));

        int _small = 0, _medium = 0, _large = 0;
        double _wSmall = 0, _wMedium = 0, _wLarge = 0;
        String _latestTimestamp = '';
        for (var egg in entries) {
          String size = (egg['egg_size'] ?? '').toString().toLowerCase();
          double w = double.tryParse(egg['weight']?.toString() ?? '0') ?? 0;
          String ts = egg['Timestamp'] ?? '';
          if (size == 'small') {
            _small++;
            _wSmall += w;
          } else if (size == 'medium') {
            _medium++;
            _wMedium += w;
          } else if (size == 'large') {
            _large++;
            _wLarge += w;
          }
          if (_latestTimestamp.isEmpty || ts.compareTo(_latestTimestamp) > 0) {
            _latestTimestamp = ts;
          }
        }

        setState(() {
          eggList = entries;
          totalEggs = entries.length;
          smallCount = _small;
          mediumCount = _medium;
          largeCount = _large;
          avgSmall = _small > 0 ? _wSmall / _small : 0;
          avgMedium = _medium > 0 ? _wMedium / _medium : 0;
          avgLarge = _large > 0 ? _wLarge / _large : 0;
          latestEggTimestamp = _latestTimestamp;
        });
      } else {
        setState(() {
          eggList = [];
          totalEggs = 0;
          smallCount = 0;
          mediumCount = 0;
          largeCount = 0;
          avgSmall = 0;
          avgMedium = 0;
          avgLarge = 0;
          latestEggTimestamp = '';
        });
      }
    });
  }

  // -------- egg_predictions analytics/chart/log --------
  Future<void> fetchEggData() async {
    final snapshot = await _predDb.get();
    int fresh = 0, mid = 0, old = 0, stale = 0, none = 0;
    List<Map<String, dynamic>> tempLogs = [];

    if (snapshot.exists) {
      final data = snapshot.value as Map;
      data.forEach((key, value) {
        final map = Map<String, dynamic>.from(value);
        final dynamic rawTimestamp = map['timestamp'];
        DateTime convertedTimestamp;
        if (rawTimestamp is int) {
          if (rawTimestamp.toString().length == 10) {
            convertedTimestamp = DateTime.fromMillisecondsSinceEpoch(rawTimestamp * 1000);
          } else {
            convertedTimestamp = DateTime.fromMillisecondsSinceEpoch(rawTimestamp);
          }
        } else if (rawTimestamp is double) {
          convertedTimestamp = DateTime.fromMillisecondsSinceEpoch(rawTimestamp.toInt());
        } else if (rawTimestamp is String) {
          try {
            convertedTimestamp = DateTime.parse(rawTimestamp.replaceAll(' ', 'T'));
          } catch (_) {
            convertedTimestamp = DateTime.now();
          }
        } else {
          convertedTimestamp = DateTime.now();
        }
        final formattedTimestamp = DateFormat('yyyy-MM-dd HH:mm:ss').format(convertedTimestamp);

        final zones = Map<String, dynamic>.from(map['zones'] ?? {});
        zones.forEach((box, result) {
          if (result is Map && result.containsKey('label')) result = result['label'];
          if (result.toString().contains("Fresh")) fresh++;
          else if (result.toString().contains("Mid")) mid++;
          else if (result.toString().contains("Stale")) stale++;
          else if (result.toString().contains("Old")) old++;
          else none++;
        });

        tempLogs.add({'timestamp': formattedTimestamp, 'zones': zones});
      });
    }

    setState(() {
      freshCount = fresh;
      midCount = mid;
      staleCount = stale;
      oldCount = old;
      noneCount = none;
      totalScanned = fresh + mid + stale + old + none;
      logs = tempLogs.reversed.take(10).toList();
      isLoading = false;
    });
  }

  // --------- Utility: robust timestamp formatting ---------
  String _formatTimestamp(dynamic timestamp) {
    if (timestamp == null || timestamp.toString().isEmpty) return 'No Date';

    // 1. Check if it's an int or double (epoch time)
    if (timestamp is int) {
      if (timestamp.toString().length == 10) {
        return DateFormat('yyyy-MM-dd – hh:mm a').format(DateTime.fromMillisecondsSinceEpoch(timestamp * 1000));
      }
      return DateFormat('yyyy-MM-dd – hh:mm a').format(DateTime.fromMillisecondsSinceEpoch(timestamp));
    } else if (timestamp is double) {
      return DateFormat('yyyy-MM-dd – hh:mm a').format(DateTime.fromMillisecondsSinceEpoch(timestamp.toInt()));
    }

    // 2. If it's a string, try to parse directly
    try {
      String safeTimestamp = timestamp.toString().replaceAll(' ', 'T');
      return DateFormat('yyyy-MM-dd – hh:mm a').format(DateTime.parse(safeTimestamp));
    } catch (e) {
      return 'No Date';
    }
  }

  // --------- Pie Chart Legends ---------
  Widget _pieLegendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 16, height: 16, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: GoogleFonts.poppins(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
      ],
    );
  }

  // --------- Egg Dashboard Summary Panel with Pie Charts ---------
  Widget buildSummaryPanel() {
    double sumAvg = avgSmall + avgMedium + avgLarge;
    return Card(
      color: darkGreen,
      elevation: 5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      margin: const EdgeInsets.only(bottom: 18),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Egg Dashboard Summary",
                style: GoogleFonts.poppins(
                    fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _summaryCard("Total Eggs", totalEggs.toString(), Icons.countertops, accentGray)),
                SizedBox(width: 12),
                Expanded(child: _summaryCard("Small", "$smallCount (avg: ${avgSmall.toStringAsFixed(1)}g)", Icons.egg_rounded, accentBlue)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _summaryCard("Medium", "$mediumCount (avg: ${avgMedium.toStringAsFixed(1)}g)", Icons.egg_rounded, accentYellow)),
                SizedBox(width: 12),
                Expanded(child: _summaryCard("Large", "$largeCount (avg: ${avgLarge.toStringAsFixed(1)}g)", Icons.egg_rounded, accentRed)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _summaryCard("Latest Entry", _formatTimestamp(latestEggTimestamp), Icons.update, Colors.green[50]!)),
              ],
            ),
            const SizedBox(height: 30),

            // Pie chart for Egg Count
            Text("Egg Count per Size", style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
            SizedBox(
              height: 210,
              child: PieChart(
                PieChartData(
                  centerSpaceRadius: 40,
                  sections: [
                    PieChartSectionData(
                      value: smallCount.toDouble(),
                      title: smallCount > 0 ? '${((smallCount / (totalEggs == 0 ? 1 : totalEggs)) * 100).toStringAsFixed(1)}%' : '0%',
                      color: accentBlue,
                      titleStyle: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                      radius: 54,
                    ),
                    PieChartSectionData(
                      value: mediumCount.toDouble(),
                      title: mediumCount > 0 ? '${((mediumCount / (totalEggs == 0 ? 1 : totalEggs)) * 100).toStringAsFixed(1)}%' : '0%',
                      color: accentYellow,
                      titleStyle: GoogleFonts.poppins(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 14),
                      radius: 54,
                    ),
                    PieChartSectionData(
                      value: largeCount.toDouble(),
                      title: largeCount > 0 ? '${((largeCount / (totalEggs == 0 ? 1 : totalEggs)) * 100).toStringAsFixed(1)}%' : '0%',
                      color: accentRed,
                      titleStyle: GoogleFonts.poppins(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 14),
                      radius: 54,
                    ),
                  ],
                  sectionsSpace: 3,
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _pieLegendDot(accentBlue, "Small"),
                _pieLegendDot(accentYellow, "Medium"),
                _pieLegendDot(accentRed, "Large"),
              ],
            ),
            const SizedBox(height: 28),

            // Pie chart for Avg Weight Share
            Text("Average Weight Share per Size", style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
            SizedBox(
              height: 210,
              child: PieChart(
                PieChartData(
                  centerSpaceRadius: 40,
                  sections: [
                    PieChartSectionData(
                      value: avgSmall > 0 ? avgSmall : 0,
                      title: avgSmall > 0 && sumAvg > 0 ? '${((avgSmall / sumAvg) * 100).toStringAsFixed(1)}%' : '0%',
                      color: accentBlue,
                      titleStyle: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                      radius: 54,
                    ),
                    PieChartSectionData(
                      value: avgMedium > 0 ? avgMedium : 0,
                      title: avgMedium > 0 && sumAvg > 0 ? '${((avgMedium / sumAvg) * 100).toStringAsFixed(1)}%' : '0%',
                      color: accentYellow,
                      titleStyle: GoogleFonts.poppins(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 14),
                      radius: 54,
                    ),
                    PieChartSectionData(
                      value: avgLarge > 0 ? avgLarge : 0,
                      title: avgLarge > 0 && sumAvg > 0 ? '${((avgLarge / sumAvg) * 100).toStringAsFixed(1)}%' : '0%',
                      color: accentRed,
                      titleStyle: GoogleFonts.poppins(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 14),
                      radius: 54,
                    ),
                  ],
                  sectionsSpace: 3,
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _pieLegendDot(accentBlue, "Small"),
                _pieLegendDot(accentYellow, "Medium"),
                _pieLegendDot(accentRed, "Large"),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // --------- Stat Card Widget ---------
  Widget _summaryCard(String label, String value, IconData icon, Color bgColor) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 4,
            offset: Offset(1, 2),
          )
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: Colors.white,
            child: Icon(icon, color: darkGreen),
            radius: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600, fontSize: 14, color: Colors.black87)),
                const SizedBox(height: 4),
                Text(value,
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w500, fontSize: 13, color: darkGreen)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --------- Egg List (latest 20 only, newest first) ---------
  Widget buildEggListCards() {
    final List<Map<String, dynamic>> latestEggs = eggList.take(20).toList(); // already sorted newest first
    return ListView.builder(
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      itemCount: latestEggs.length,
      itemBuilder: (context, idx) {
        final egg = latestEggs[idx];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 4,
                offset: Offset(1, 2),
              ),
            ],
          ),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: const Color(0xFFF5E1C3),
              child: Icon(Icons.egg_rounded, color: darkGreen),
            ),
            title: Text(
              'Egg Size: ${egg['egg_size'] ?? 'N/A'}',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 15),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Weight: ${egg['weight'] ?? 'N/A'} g', style: GoogleFonts.poppins(fontSize: 13)),
                Text('Date: ${_formatTimestamp(egg['Timestamp'])}', style: GoogleFonts.poppins(fontSize: 12)),
              ],
            ),
            // trailing: Text(
            //   '#${egg['key'] ?? idx + 1}',
            //   style: GoogleFonts.poppins(fontSize: 13, color: darkGreen, fontWeight: FontWeight.bold),
            // ),
          ),
        );
      },
    );
  }

  // --------- Pie chart for Egg Quality (egg_predictions) ---------
  Widget buildPieChart() {
    final total = freshCount + midCount + oldCount + staleCount + noneCount;
    return PieChart(
      PieChartData(
        sectionsSpace: 2,
        centerSpaceRadius: 40,
        sections: [
          PieChartSectionData(value: freshCount.toDouble(), title: total > 0 ? '${((freshCount / total) * 100).toStringAsFixed(1)}%' : '', color: Colors.green, radius: 50),
          PieChartSectionData(value: midCount.toDouble(), title: total > 0 ? '${((midCount / total) * 100).toStringAsFixed(1)}%' : '', color: Colors.yellow, radius: 50),
          PieChartSectionData(value: oldCount.toDouble(), title: total > 0 ? '${((oldCount / total) * 100).toStringAsFixed(1)}%' : '', color: Colors.orange, radius: 50),
          PieChartSectionData(value: staleCount.toDouble(), title: total > 0 ? '${((staleCount / total) * 100).toStringAsFixed(1)}%' : '', color: Colors.red, radius: 50),
          PieChartSectionData(value: noneCount.toDouble(), title: '', color: Colors.grey, radius: 50),
        ],
      ),
    );
  }

  // --------- Main Scaffold ---------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF7F2),
      appBar: AppBar(
        title: Text(
          "Combined Dashboard".toUpperCase(),
          style: GoogleFonts.poppins(
              fontSize: 15,
              color: Colors.white,
              fontWeight: FontWeight.bold,
              letterSpacing: 5
          ),
        ),
        backgroundColor: darkGreen,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      drawer: DrawerService(),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: () async {
          await fetchEggData();
          fetchAllEggReadings();
        },
        child: SingleChildScrollView(
          physics: AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(13.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // PIE CHART + STAT CARDS (egg quality)
              Text("Egg Quality Overview", style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16, color: darkGreen)),
              const SizedBox(height: 8),
              Row(
                children: [
                  buildStatCard("Fresh", freshCount, Colors.green),
                  SizedBox(width: 10),
                  buildStatCard("Mid", midCount, Colors.yellow),
                ],
              ),
              SizedBox(height: 10),
              Row(
                children: [
                  buildStatCard("Old", oldCount, Colors.orange),
                  SizedBox(width: 10),
                  buildStatCard("Stale", staleCount, Colors.red),
                ],
              ),
              const SizedBox(height: 16),
              Text("Total Scanned: $totalScanned", style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
              SizedBox(height: 200, child: buildPieChart()),
              const Divider(height: 30),
              // SIZE/WEIGHT SUMMARY & FULL LIST (egg size/weight)
              buildSummaryPanel(),
              Text("All Egg Records",
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: darkGreen,
                  )),
              const SizedBox(height: 10),
              buildEggListCards(),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  // --------- Stat Card (Egg Quality) ---------
  Widget buildStatCard(String label, int value, Color color) {
    return Expanded(
      child: Card(
        color: color.withOpacity(0.9),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text(label.toUpperCase(), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              Text("$value", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white)),
            ],
          ),
        ),
      ),
    );
  }
}
