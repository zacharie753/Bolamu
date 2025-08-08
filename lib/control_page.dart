import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';

class ControlPage extends StatefulWidget {
  @override
  _ControlPageState createState() => _ControlPageState();
}

class _ControlPageState extends State<ControlPage> {
  Map<String, String> chairMap = {};
  String? selectedChair;
  double bpm = 0, spo2 = 0, temp = 0;
  Timer? _timer;

  Future<void> sendCommand(String action) async {
    if (selectedChair == null) return;
    final ip = chairMap[selectedChair]!;
    final url = Uri.http(ip, "/toggle", {"action": action});
    try {
      await http.get(url);
    } catch (e) {
      print("Error sending command: $e");
    }
  }

  Future<void> fetchSensors() async {
    if (selectedChair == null) return;
    final ip = chairMap[selectedChair]!;
    final url = Uri.http(ip, "/sensors");
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          bpm = data['bpm'] ?? 0;
          spo2 = data['spo2'] ?? 0;
          temp = data['temp'] ?? 0;
        });
      }
    } catch (e) {
      print("Error fetching sensor data: $e");
    }
  }

  void showAddChairDialog() {
    String newName = "";
    String newIP = "";

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Add New Chair"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              decoration: InputDecoration(labelText: "Chair Name"),
              onChanged: (value) => newName = value,
            ),
            TextField(
              decoration: InputDecoration(labelText: "Chair IP (e.g., 192.168.4.5)"),
              onChanged: (value) => newIP = value,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              if (newName.isNotEmpty && newIP.isNotEmpty) {
                setState(() {
                  chairMap[newName] = newIP;
                });
              }
              Navigator.pop(context);
            },
            child: Text("Add"),
          ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(Duration(seconds: 2), (timer) => fetchSensors());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Widget buildSensor(String label, double value, String unit, double min, double max) {
  Color valueColor = (value < min || value > max) ? Colors.red : Colors.green;
  return Padding(
    padding: const EdgeInsets.all(8.0),
    child: Text(
      "$label: ${value.toStringAsFixed(1)} $unit",
      style: TextStyle(fontSize: 18, color: valueColor),
    ),
  );
}

  Widget buildButton(String label, String action) {
    return Padding(
      padding: const EdgeInsets.all(6.0),
      child: ElevatedButton(
        onPressed: () => sendCommand(action),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.purple,
          padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: Text(label, style: TextStyle(fontSize: 16, color: Colors.white)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Control BOLAMU Chair"),
        actions: [
          DropdownButton<String>(
            hint: Text("Select Chair", style: TextStyle(color: Colors.white)),
            value: selectedChair,
            dropdownColor: Colors.white,
            underline: Container(),
            onChanged: (String? newValue) {
              if (newValue == "+ Add New Chair") {
                showAddChairDialog();
              } else {
                setState(() {
                  selectedChair = newValue;
                  fetchSensors();
                });
              }
            },
            items: [
              ...chairMap.keys.map((name) => DropdownMenuItem(
                    value: name,
                    child: Text(name, style: TextStyle(color: Colors.black)),
                  )),
              DropdownMenuItem(
                value: "+ Add New Chair",
                child: Text("+ Add New Chair", style: TextStyle(color: Colors.black)),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(height: 12),
          buildSensor("Heart Rate", bpm, "BPM", 50, 120),
          buildSensor("SpO₂", spo2, "%", 95, 100),
          buildSensor("Temperature", temp, "°C", 35, 38),
          Divider(height: 30),
          Expanded(
            child: Center(
              child: Wrap(
                alignment: WrapAlignment.center,
                children: [
                  buildButton("GO UP", "act24up"),
                  buildButton("GO DOWN", "act24down"),
                  buildButton("RECLINE", "act12up"),
                  buildButton("DECLINE", "act12down"),
                  buildButton("LEG REST IN", "leg_toggle"),
                  buildButton("LEG REST OUT", "leg_reverse"),
                  buildButton("FITNESS OFF", "tread_toggle"),
                  buildButton("FITNESS ON", "tread_off"),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton(
                  onPressed: () => sendCommand("stop"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text("EMERGENCY STOP", style: TextStyle(fontSize: 16, color: Colors.white)),
                ),
                SizedBox(width: 20),
                ElevatedButton(
                  onPressed: () async {
                    if (selectedChair == null) return;
                    final ip = chairMap[selectedChair]!;
                    final url = Uri.http(ip, "/update");
                    try {
                      await http.get(url);
                    } catch (e) {
                      print("Error opening OTA: $e");
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo,
                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text("OTA UPDATE", style: TextStyle(fontSize: 16, color: Colors.white)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
