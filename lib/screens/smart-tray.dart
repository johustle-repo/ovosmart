import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';

import '../services/drawer_service.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  final Color darkGreen = const Color(0xFFCC5500);
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref("egg_predictions");

  Map<String, dynamic>? latestZones;
  String? latestTimestamp;

  @override
  void initState() {
    super.initState();
    fetchEggPredictions();
  }

  void fetchEggPredictions() {
    _dbRef.limitToLast(1).onValue.listen((DatabaseEvent event) {
      final data = event.snapshot.value as Map?;
      if (data != null) {
        final latestEntry = data.entries.first.value as Map;
        setState(() {
          latestTimestamp = latestEntry['timestamp'];
          latestZones = Map<String, dynamic>.from(latestEntry['zones']);
        });
      }
    });
  }

  Color getEggColor(String prediction) {
    if (prediction.contains('Fresh')) {
      return Colors.green;
    } else if (prediction.contains('Mid')) {
      return Colors.amber;
    } else if (prediction.contains('Old')) {
      return darkGreen;
    } else if (prediction.contains('Stale')) {
      return Colors.red;
    } else {
      return Colors.grey.shade200;
    }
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          "Egg Scanning".toUpperCase(),
          style: GoogleFonts.poppins(
              fontSize: 14,
              color: Colors.white,
              fontWeight: FontWeight.bold,
              letterSpacing: 5
          ),
        ),
        backgroundColor: darkGreen,
        centerTitle: true,
        iconTheme: IconThemeData(color: Colors.white),
      ),
      drawer: DrawerService(),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: latestZones == null
            ? const Center(child: CircularProgressIndicator())
            : Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Latest Prediction",
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: darkGreen,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              "Date: ${formatTimestamp(latestTimestamp)}",
              style: GoogleFonts.poppins(fontSize: 14),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: GridView.count(
                crossAxisCount: 3,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                children: List.generate(6, (index) {
                  String boxKey = '''
Box_${index + 1}''';
                  String prediction = latestZones?[boxKey] ?? 'None';
                  Color eggColor = getEggColor(prediction);

                  return Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: eggColor, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 4,
                          offset: const Offset(2, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.egg, size: 36, color: eggColor),
                        const SizedBox(height: 8),
                        Text(
                          'Egg ${index + 1}',
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          prediction,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            fontSize: 6,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
