import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';

import '../services/drawer_service.dart';

class EggDashboard extends StatefulWidget {
  const EggDashboard({super.key});

  @override
  State<EggDashboard> createState() => _EggDashboardState();
}

class _EggDashboardState extends State<EggDashboard> {
  final Color darkGreen = const Color(0xFFCC5500);
  final Color accentBlue = const Color(0xFFBBDEFB);
  final Color accentYellow = const Color(0xFFFFF59D);
  final Color accentRed = const Color(0xFFFFCDD2);
  final Color accentGray = const Color(0xFFECEFF1);

  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref("ovosmart-reading");

  List<Map<String, dynamic>> eggList = [];
  bool isLoading = true;

  int totalEggs = 0;
  int smallCount = 0;
  int mediumCount = 0;
  int largeCount = 0;
  double avgSmall = 0;
  double avgMedium = 0;
  double avgLarge = 0;
  String latestTimestamp = '';

  @override
  void initState() {
    super.initState();
    fetchAllEggData();
  }

  void fetchAllEggData() {
    _dbRef.orderByChild('Timestamp').onValue.listen((event) {
      final data = event.snapshot.value as Map?;
      if (data != null) {
        final entries = data.entries.map((e) {
          return Map<String, dynamic>.from(e.value as Map)..['key'] = e.key;
        }).toList();

        entries.sort((a, b) =>
            (b['Timestamp'] ?? '').toString().compareTo((a['Timestamp'] ?? '').toString()));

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
          latestTimestamp = _latestTimestamp;
          isLoading = false;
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
          latestTimestamp = '';
          isLoading = false;
        });
      }
    });
  }

  String formatTimestamp(String? timestamp) {
    if (timestamp == null) return 'N/A';
    try {
      final date = DateTime.parse(timestamp);
      return DateFormat('yyyy-MM-dd – hh:mm a').format(date);
    } catch (e) {
      return 'Invalid date';
    }
  }

  Widget buildSummaryPanel() {
    return Card(
      color: darkGreen,
      elevation: 5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      margin: const EdgeInsets.only(bottom: 18),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
        child: Column(
          children: [
            Text("Egg Dashboard Summary",
                style: GoogleFonts.poppins(
                    fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(child: _summaryCard("Total Eggs", totalEggs.toString(), Icons.countertops, accentGray)),
                SizedBox(width: 12),
                Expanded(child: _summaryCard("Small", "$smallCount (avg: ${avgSmall.toStringAsFixed(1)}g)", Icons.egg_rounded, accentBlue)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _summaryCard("Medium", "$mediumCount (avg: ${avgMedium.toStringAsFixed(1)}g)", Icons.egg_rounded, accentYellow)),
                SizedBox(width: 12),
                Expanded(child: _summaryCard("Large", "$largeCount (avg: ${avgLarge.toStringAsFixed(1)}g)", Icons.egg_rounded, accentRed)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _summaryCard("Latest Entry", formatTimestamp(latestTimestamp), Icons.update, Colors.green[50]!)),
              ],
            ),
          ],
        ),
      ),
    );
  }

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

  /// CARD LIST VIEW FOR MOBILE (FITS ALL DATA!)
  Widget buildEggListCards() {
    return ListView.builder(
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      itemCount: eggList.length,
      itemBuilder: (context, idx) {
        final egg = eggList[idx];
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
                Text('Date: ${formatTimestamp(egg['Timestamp'])}', style: GoogleFonts.poppins(fontSize: 12)),
              ],
            ),
            trailing: Text(
              '#${idx + 1}',
              style: GoogleFonts.poppins(fontSize: 13, color: darkGreen, fontWeight: FontWeight.bold),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF7F2),
      appBar: AppBar(
        title: Text(
          "OvoSmart Dashboard".toUpperCase(),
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
      body: Padding(
        padding: const EdgeInsets.all(13.0),
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : eggList.isEmpty
            ? Center(child: Text("No data found.", style: GoogleFonts.poppins()))
            : SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              buildSummaryPanel(),
              Text("All Egg Records",
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: darkGreen,
                  )),
              const SizedBox(height: 10),
              buildEggListCards(), // <<--- CARD LIST, MOBILE-FRIENDLY, NO HORIZONTAL SCROLL!
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}
