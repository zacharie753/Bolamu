import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';

class HealthDashboard extends StatefulWidget {
  @override
  _HealthDashboardState createState() => _HealthDashboardState();
}

class _HealthDashboardState extends State<HealthDashboard> {
  Map<String, String> chairMap = {
    "Patient 1": "192.168.4.1",
    "Patient 2": "192.168.4.2",
    "Patient 3": "192.168.4.3",
  };

  Map<String, Map<String, dynamic>> chairData = {};
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    fetchAllSensors();
    _refreshTimer = Timer.periodic(Duration(seconds: 5), (_) => fetchAllSensors());
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> fetchAllSensors() async {
    for (var entry in chairMap.entries) {
      final name = entry.key;
      final ip = entry.value;
      final url = Uri.http(ip, "/sensors");
      try {
        final response = await http.get(url).timeout(Duration(seconds: 2));
        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          setState(() {
            chairData[name] = {
              "bpm": double.tryParse(data['bpm'].toString()) ?? 0,
              "spo2": double.tryParse(data['spo2'].toString()) ?? 0,
              "temp": double.tryParse(data['temp'].toString()) ?? 0,
            };
          });
        }
      } catch (e) {
        setState(() {
          chairData[name] = {
            "bpm": 0,
            "spo2": 0,
            "temp": 0,
          };
        });
      }
    }
  }

  Color statusColor(String key, num value) {
    if (key == "bpm") return (value < 50 || value > 120) ? Colors.red : Colors.green;
    if (key == "spo2") return value < 95 ? Colors.red : Colors.green;
    if (key == "temp") return (value < 35 || value > 38) ? Colors.red : Colors.green;
    return Colors.black;
  }

  Widget buildCard(String name, Map<String, dynamic> data) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Text("HR: ", style: TextStyle(fontSize: 16)),
                Text("${data['bpm']} BPM", style: TextStyle(color: statusColor("bpm", data['bpm']))),
                Text("SpO₂: ", style: TextStyle(fontSize: 16)),
                Text("${data['spo2']}%", style: TextStyle(color: statusColor("spo2", data['spo2']))),
                Text("Temp: ", style: TextStyle(fontSize: 16)),
                Text("${data['temp']}°C", style: TextStyle(color: statusColor("temp", data['temp']))),
              ],
            )
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("All Chair Health Data")),
      body: ListView(
        children: chairMap.keys.map((name) {
          final data = chairData[name] ?? {"bpm": 0, "spo2": 0, "temp": 0};
          return buildCard(name, data);
        }).toList(),
      ),
    );
  }
}
