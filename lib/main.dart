import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:google_fonts/google_fonts.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Air Quality (AQI)',
      theme: ThemeData(useMaterial3: true),
      home: const AirQualityPage(),
    );
  }
}

class AirQualityPage extends StatefulWidget {
  const AirQualityPage({super.key});
  @override
  State<AirQualityPage> createState() => _AirQualityPageState();
}

class _AirQualityPageState extends State<AirQualityPage> {
  final Map<String, String> _cities = {
    'Bangkok': 'bangkok',
    'Chiang Mai': 'chiangmai',
    'Phuket': 'phuket',
  };

  String _selectedCityLabel = 'Bangkok';
  int? _aqi;
  double? _temp;
  bool _loading = true;
  String? _error;
  DateTime? _lastUpdated;

  static const String _token = '2871a6483fb6b64884efe5d94150a71738ee62d6';

  @override
  void initState() {
    super.initState();
    _fetchAQI();
  }

  Future<void> _fetchAQI() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final cityKey = _cities[_selectedCityLabel]!;
    final url = Uri.parse('https://api.waqi.info/feed/$cityKey/?token=$_token');

    try {
      final res = await http.get(url);
      if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
      final jsonMap = json.decode(res.body);
      if (jsonMap['status'] != 'ok') {
        throw Exception('API status: ${jsonMap['status']}');
      }
      final data = jsonMap['data'];

      setState(() {
        _aqi = (data['aqi'] as num?)?.toInt();
        _temp = (data['iaqi']?['t']?['v'] as num?)?.toDouble();
        _lastUpdated = DateTime.now();
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      setState(() => _loading = false);
    }
  }

  String _aqiLevel(int? aqi) {
    if (aqi == null) return '-';
    if (aqi <= 50) return 'Good';
    if (aqi <= 100) return 'Moderate';
    if (aqi <= 150) return 'Unhealthy for Sensitive Groups';
    if (aqi <= 200) return 'Unhealthy';
    if (aqi <= 300) return 'Very Unhealthy';
    return 'Hazardous';
  }

  Color _aqiBaseColor(int? aqi) {
    if (aqi == null) return Colors.grey;
    if (aqi <= 50) return Colors.green;
    if (aqi <= 100) return Colors.yellow.shade700;
    if (aqi <= 150) return Colors.orange;
    if (aqi <= 200) return Colors.red;
    if (aqi <= 300) return Colors.purple;
    return Colors.brown;
  }

  List<Color> _aqiGradient(int? aqi) {
    final c = _aqiBaseColor(aqi);
    return [c.withOpacity(.95), c.withOpacity(.75), c.withOpacity(.55)];
  }

  String _formatTime(DateTime dt) {
    const days = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    final day = days[dt.weekday % 7];
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return "$day, $hh:$mm";
  }

  @override
  Widget build(BuildContext context) {
    final grad = _aqiGradient(_aqi);

    final titleStyle = GoogleFonts.poppins(
      fontSize: 28,
      fontWeight: FontWeight.w700,
      color: Colors.white,
    );
    final bigNumberStyle = GoogleFonts.poppins(
      fontSize: 96,
      fontWeight: FontWeight.w800,
      color: Colors.white,
      height: 0.9,
    );
    final labelStyle = GoogleFonts.poppins(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      color: Colors.white70,
    );
    final valueStyle = GoogleFonts.poppins(
      fontSize: 20,
      fontWeight: FontWeight.w700,
      color: Colors.white,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Air Quality Index (AQI)',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: _fetchAQI,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Container(
            height:
                MediaQuery.of(context).size.height -
                kToolbarHeight -
                MediaQuery.of(context).padding.top,
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: grad,
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Center(
              child: _loading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : _error != null
                  ? Text(
                      'เกิดข้อผิดพลาด\n$_error',
                      textAlign: TextAlign.center,
                      style: valueStyle.copyWith(color: Colors.white),
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.location_on,
                              color: Colors.white,
                              size: 24,
                            ),
                            const SizedBox(width: 8),
                            DropdownButton<String>(
                              dropdownColor: Colors.black87,
                              value: _selectedCityLabel,
                              underline: const SizedBox(),
                              style: valueStyle,
                              iconEnabledColor: Colors.white,
                              items: _cities.keys
                                  .map(
                                    (e) => DropdownMenuItem(
                                      value: e,
                                      child: Text(
                                        e,
                                        style: valueStyle.copyWith(
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v == null) return;
                                setState(() => _selectedCityLabel = v);
                                _fetchAQI();
                              },
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              onPressed: _fetchAQI,
                              icon: const Icon(
                                Icons.refresh,
                                color: Colors.white,
                              ),
                              tooltip: 'Refresh',
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        Text(_aqi?.toString() ?? '-', style: bigNumberStyle),
                        Text('µg/m³', style: labelStyle),
                        const SizedBox(height: 16),

                        Text(
                          'Temperature : ${_temp?.toStringAsFixed(1) ?? '-'} °C',
                          style: valueStyle,
                        ),
                        const SizedBox(height: 16),

                        Text('Air Quality', style: labelStyle),
                        Text(_aqiLevel(_aqi), style: titleStyle),

                        const SizedBox(height: 20),

                        if (_lastUpdated != null)
                          Text(
                            "Updated: ${_formatTime(_lastUpdated!)}",
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              color: Colors.white70,
                            ),
                          ),

                        const SizedBox(height: 30),

                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: _aqiBaseColor(_aqi),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 28,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(32),
                            ),
                          ),
                          onPressed: _fetchAQI,
                          icon: const Icon(Icons.refresh_rounded),
                          label: Text(
                            'Refresh',
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
