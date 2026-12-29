import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'auth_gate.dart';
import 'screens/trip_list_screen.dart';
import 'models/trip_model.dart';
import 'viewmodels/gps_view_model.dart';
import 'viewmodels/trip_view_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const GPSApp());
}

const bg = Color(0xFF061323);
const card = Color(0xFF111F35);
const blue = Color(0xFF087BFF);
const muted = Color(0xFFA8B8D2);
const red = Color(0xFFF32D4B);
const green = Color(0xFF58E779);


bool mph = false;
String get unit => mph ? 'mph' : 'km/h';
String get dunit => mph ? 'mi' : 'km';
double conv(double kmh) => mph ? kmh * 0.621371 : kmh;
String spd(double kmh) => '${conv(kmh).round()} $unit';
String dst(double km) => '${conv(km).toStringAsFixed(2)} $dunit';
String clock(int s) =>
    '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
String dateText(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

const List<String> _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

class Trip {
  final double distance, maxSpeed;
  final int seconds;
  final DateTime date;

  Trip(this.distance, this.seconds, this.date, this.maxSpeed);

  double get averageSpeed => seconds > 0 ? distance * 3600 / seconds : 0;
  String get duration => clock(seconds);
}

Widget bigButton(String text, VoidCallback f,
    {Color color = blue, IconData? icon, bool outline = false}) {
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(15));
  return SizedBox(
    width: double.infinity,
    height: 52,
    child: outline
        ? OutlinedButton(
      onPressed: f,
      style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white, side: BorderSide(color: color), shape: shape),
      child: Text(text),
    )
        : ElevatedButton.icon(
      onPressed: f,
      icon: Icon(icon ?? Icons.circle, size: icon == null ? 0 : 22),
      label: Text(text, style: const TextStyle(fontWeight: FontWeight.bold)),
      style: ElevatedButton.styleFrom(
          backgroundColor: color, foregroundColor: Colors.white, shape: shape),
    ),
  );
}

BoxDecoration cardBox([Color? border]) => BoxDecoration(
  color: card,
  borderRadius: BorderRadius.circular(15),
  border: border == null ? null : Border.all(color: border),
);

class GPSApp extends StatelessWidget {
  const GPSApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bg,
        useMaterial3: true,
      ),
      home: AuthGate(
        authenticatedBuilder: (_) => const SplashScreen(),
      ),
    );
  }
}

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 230,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(
                  colors: [Color(0xFF123D70), Color(0xFF07182D)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.speed_rounded, size: 105, color: Color(0xFF4CA4FF)),
                  SizedBox(height: 12),
                  Text('DRIVE • TRACK • REVIEW',
                      style: TextStyle(letterSpacing: 2, color: Colors.white70, fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(height: 28),
            const Text('GPS Speedometer',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Track your speed, distance & trips', style: TextStyle(color: muted)),
            const SizedBox(height: 36),
            bigButton('GET STARTED', () {
              Navigator.pushReplacement(
                  context, MaterialPageRoute(builder: (_) => const GPSHome()));
            }, icon: Icons.arrow_forward),
          ],
        ),
      ),
    );
  }
}

class GPSHome extends StatefulWidget {
  const GPSHome({super.key});

  @override
  State<GPSHome> createState() => _GPSHomeState();
}

class _GPSHomeState extends State<GPSHome> {
  int page = 0;
  int limit = 60;
  bool saved = false;
  bool gpsOn = true;
  bool alerts = true;

  String selectedTransportMode = 'Driving';

  final GPSViewModel _gpsViewModel = GPSViewModel();
  final TripViewModel _tripViewModel = TripViewModel();

  Trip? currentTrip;
  Trip? selectedTrip;
  final List<Trip> trips = [];


  double get speed => recording ? currentSpeedKmh : 0;

  int get seconds => _gpsViewModel.seconds;
  double get distance => _gpsViewModel.distance;
  double get currentSpeedKmh => _gpsViewModel.currentSpeedKmh;
  double get maxSpeedKmh => _gpsViewModel.maxSpeedKmh;
  bool get recording => _gpsViewModel.recording;
  String get startLocationText => _gpsViewModel.startLocationText;
  List<Offset> get route => _gpsViewModel.route;

  @override
  void initState() {
    super.initState();
    _gpsViewModel.addListener(_onGPSUpdate);
  }

  void _onGPSUpdate() {
    if (mounted) {
      setState(() {});
    }
  }


  Future<void> startTrip() async {
    if (!gpsOn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enable GPS first.')),
      );
      return;
    }

    try {
      await _gpsViewModel.startTrip();

      if (!mounted) return;

      setState(() {
        saved = false;
        currentTrip = null;
        selectedTrip = null;
        page = 1;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  void stopTrip() {
    _gpsViewModel.stopTrip();

    setState(() {
      currentTrip = Trip(
        distance,
        seconds,
        DateTime.now(),
        maxSpeedKmh,
      );

      selectedTrip = null;
      page = 2;
    });
  }

  Future<void> saveTrip() async {
    if (currentTrip == null || saved) return;

    final now = DateTime.now();

    final tripModel = TripModel(
      id: '',
      tripName: 'GPS Trip ${now.millisecondsSinceEpoch}',
      startLocation: startLocationText,
      distance: currentTrip!.distance,
      duration: currentTrip!.seconds,
      isFavorite: false,
      transportMode: selectedTransportMode,
      createdAt: now,
      updatedAt: now,
    );

    try {
      final success = await _tripViewModel.addTrip(tripModel);

      if (!mounted) return;

      if (success) {
        setState(() {
          trips.insert(0, currentTrip!);
          saved = true;
          selectedTrip = null;
          page = 3;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Trip saved successfully!')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Trip already exists.')),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save trip: $e')),
      );
    }
  }

  void openTrip(Trip trip) => setState(() {
    selectedTrip = trip;
    page = 2;
  });

  void goHome() {
    _gpsViewModel.resetTrip();

    setState(() {
      page = 0;
      saved = false;
      currentTrip = null;
      selectedTrip = null;
    });
  }

  void tabSpeed() => setState(() => page = recording ? 1 : 0);

  void goHistory() => setState(() {
    selectedTrip = null;
    page = 3;
  });

  void goPage(int p) => setState(() => page = p);

  @override
  void dispose() {
    _gpsViewModel.removeListener(_onGPSUpdate);
    _gpsViewModel.dispose();
    _tripViewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const titles = [
      'GPS Speedometer', 'Trip in Progress', 'Trip Summary', 'Trip History',
      'Settings', 'Live Route', 'Speed Alert', 'Statistics', 'Help & Support',
    ];
    const icons = [
      Icons.location_on_outlined, Icons.arrow_back, Icons.arrow_back, Icons.history,
      Icons.settings_outlined, Icons.map_outlined, Icons.arrow_back, Icons.arrow_back,
      Icons.arrow_back,
    ];
    void back() => goPage(4);
    final taps = <VoidCallback?>[
      null, goHome, selectedTrip != null ? goHistory : goHome, null,
      null, tabSpeed, back, back, back,
    ];
    final tab = page <= 1 ? 0 : page <= 3 ? 1 : page == 5 ? 2 : 3;

    return AnimatedBuilder(
    animation: _gpsViewModel,
    builder: (context, _) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Header(
                title: titles[page],
                icon: icons[page],
                gps: page == 0 || page == 1 || page == 5,
                gpsEnabled: gpsOn,
                onTap: taps[page],
              ),
              Expanded(
                child: IndexedStack(
                  index: page,
                  children: [
                    LiveScreen(
                      speed: speed,
                      distance: distance,
                      seconds: seconds,
                      limit: limit,
                      recording: recording,
                      alerts: alerts,
                      transportMode: selectedTransportMode,
                      onTransportModeChanged: (value) {
                        if (value != null) {
                          setState(() => selectedTransportMode = value);
                        }
                      },
                      onStart: startTrip,
                      onStop: stopTrip,
                    ),
                    LiveScreen(
                      speed: speed,
                      distance: distance,
                      seconds: seconds,
                      limit: limit,
                      recording: recording,
                      alerts: alerts,
                      transportMode: selectedTransportMode,
                      onTransportModeChanged: (value) {
                        if (value != null) {
                          setState(() => selectedTransportMode = value);
                        }
                      },
                      onStart: startTrip,
                      onStop: stopTrip,
                    ),
                    SummaryScreen(
                      trip: selectedTrip ?? currentTrip,
                      saved: saved,
                      viewing: selectedTrip != null,
                      onSave: saveTrip,
                      onHome: goHome,
                      onHistory: goHistory,
                    ),
                    const TripListScreen(),
                    SettingsScreen(
                      gpsOn: gpsOn,
                      alerts: alerts,
                      limit: limit,
                      onUnit: () => setState(() => mph = !mph),
                      onGps: (v) => setState(() => gpsOn = v),
                      onAlerts: (v) => setState(() => alerts = v),
                      goTo: goPage,
                    ),
                    MapScreen(route: route,
                        speed: speed,
                        distance: distance,
                        seconds: seconds),
                    AlertScreen(
                      speed: speed,
                      limit: limit,
                      onLimit: (v) => setState(() => limit = v.round()),
                    ),
                    const StatsScreen(),
                    const HelpScreen(),
                  ],
                ),
              ),
              BottomBar(
                selected: tab,
                onTap: (i) {
                  if (i == 0) tabSpeed();
                  if (i == 1) goHistory();
                  if (i == 2) goPage(5);
                  if (i == 3) goPage(4);
                },
              ),
            ],
          ),
        ),
      );
    },
    );
  }
}

class Header extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool gps;
  final bool gpsEnabled;
  final VoidCallback? onTap;

  const Header({
    super.key,
    required this.title,
    required this.icon,
    required this.gps,
    required this.gpsEnabled,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 15, 20, 15),
      child: Row(
        children: [
          GestureDetector(onTap: onTap, child: Icon(icon, color: muted, size: 25)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(title,
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600)),
          ),
          if (gps) ...[
            Icon(Icons.circle, color: gpsEnabled ? green : red, size: 9),
            const SizedBox(width: 5),
            Text(gpsEnabled ? 'GPS ACTIVE' : 'GPS OFF',
                style: const TextStyle(color: muted, fontSize: 11)),
          ],
        ],
      ),
    );
  }
}

class LiveScreen extends StatelessWidget {
  final double speed, distance;
  final int seconds, limit;
  final bool recording, alerts;
  final String transportMode;
  final ValueChanged<String?> onTransportModeChanged;
  final VoidCallback onStart, onStop;

  const LiveScreen({
    super.key,
    required this.speed,
    required this.distance,
    required this.seconds,
    required this.limit,
    required this.recording,
    required this.alerts,
    required this.onStart,
    required this.onStop,
    required this.transportMode,
    required this.onTransportModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final over = recording && speed > limit;
    final avg = seconds > 0 ? distance * 3600 / seconds : 0.0;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
      child: Column(
        children: [
          const SizedBox(height: 14),
          Gauge(speed: conv(speed).round(), danger: over),
          const SizedBox(height: 7),
          const Text('LIVE GPS TRACKING',
              style: TextStyle(color: muted, fontSize: 10, letterSpacing: 1)),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(child: StatCard(icon: Icons.location_on, value: dst(distance), label: 'Distance')),
              const SizedBox(width: 8),
              Expanded(child: StatCard(icon: Icons.access_time, value: clock(seconds), label: 'Time')),
              const SizedBox(width: 8),
              Expanded(child: StatCard(icon: Icons.speed, value: spd(avg), label: 'Avg Speed')),
            ],
          ),
          if (over && alerts)
            Container(
              margin: const EdgeInsets.only(top: 16),
              padding: const EdgeInsets.all(12),
              width: double.infinity,
              decoration: cardBox(red),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.warning_amber_rounded, color: red),
                  SizedBox(width: 8),
                  Text('Speed Limit Exceeded!',
                      style: TextStyle(color: red, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          if (!recording) ...[
            const SizedBox(height: 25),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
              decoration: cardBox(),
              child: DropdownButtonFormField<String>(
                initialValue: transportMode,
                decoration: const InputDecoration(
                  labelText: 'Select Travel Mode',
                  border: InputBorder.none,
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'Walking',
                    child: Text('🚶 Walking'),
                  ),
                  DropdownMenuItem(
                    value: 'Cycling',
                    child: Text('🚴 Cycling'),
                  ),
                  DropdownMenuItem(
                    value: 'Driving',
                    child: Text('🚗 Driving'),
                  ),
                ],
                onChanged: onTransportModeChanged,
              ),
            ),
          ],
          const SizedBox(height: 25),
          recording
              ? bigButton('STOP TRIP', onStop, color: red, icon: Icons.stop)
              : bigButton('START TRIP', onStart, icon: Icons.play_arrow),
        ],
      ),
    );
  }
}

class SummaryScreen extends StatelessWidget {
  final Trip? trip;
  final bool saved, viewing;
  final VoidCallback onSave, onHome, onHistory;

  const SummaryScreen({
    super.key,
    required this.trip,
    required this.saved,
    required this.viewing,
    required this.onSave,
    required this.onHome,
    required this.onHistory,
  });

  @override
  Widget build(BuildContext context) {
    final t = trip;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 5, 18, 20),
      child: Column(
        children: [
          const Icon(Icons.check_circle, color: green, size: 43),
          const SizedBox(height: 10),
          const Text('Trip Completed',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
          const SizedBox(height: 22),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(17),
            decoration: cardBox(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('TRIP SUMMARY', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 22),
                SummaryRow(icon: Icons.location_on, label: 'Distance', value: dst(t?.distance ?? 0)),
                SummaryRow(icon: Icons.access_time, label: 'Duration', value: t?.duration ?? '00:00'),
                SummaryRow(icon: Icons.speed, label: 'Average Speed', value: spd(t?.averageSpeed ?? 0)),
                SummaryRow(icon: Icons.bolt, label: 'Max Speed', value: spd(t?.maxSpeed ?? 0)),
                const Divider(color: Color(0xFF293950)),
                SummaryRow(
                    icon: Icons.calendar_month,
                    label: 'Date',
                    value: dateText(t?.date ?? DateTime.now())),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (viewing)
            bigButton('BACK TO HISTORY', onHistory, icon: Icons.history)
          else if (saved)
            bigButton('SAVED - VIEW HISTORY', onHistory, icon: Icons.save_outlined)
          else
            bigButton('SAVE TRIP', onSave, icon: Icons.save_outlined),
          const SizedBox(height: 12),
          bigButton('BACK TO HOME', onHome, outline: true),
        ],
      ),
    );
  }
}

class HistoryScreen extends StatelessWidget {
  final List<Trip> trips;
  final ValueChanged<Trip> onTripTap;

  const HistoryScreen({super.key, required this.trips, required this.onTripTap});

  @override
  Widget build(BuildContext context) {
    if (trips.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(25),
          child: Text(
            'No saved trips yet.\nComplete a trip and press SAVE TRIP.',
            textAlign: TextAlign.center,
            style: TextStyle(color: muted, height: 1.8),
          ),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(18),
      itemCount: trips.length,
      itemBuilder: (context, i) {
        final t = trips[i];
        return InkWell(
          onTap: () => onTripTap(t),
          borderRadius: BorderRadius.circular(15),
          child: Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(16),
            decoration: cardBox(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.calendar_month, color: muted),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Text(dateText(t.date),
                          style: const TextStyle(fontWeight: FontWeight.w600))),
                  const Icon(Icons.chevron_right, color: muted),
                ]),
                const SizedBox(height: 17),
                Row(children: [
                  const Icon(Icons.location_on, color: muted, size: 19),
                  const SizedBox(width: 7),
                  Text(dst(t.distance)),
                  const Spacer(),
                  const Icon(Icons.access_time, color: muted, size: 19),
                  const SizedBox(width: 7),
                  Text(t.duration),
                ]),
                const SizedBox(height: 14),
                Text('Avg: ${spd(t.averageSpeed)}', style: const TextStyle(color: muted)),
              ],
            ),
          ),
        );
      },
    );
  }
}

class SettingsScreen extends StatelessWidget {
  final bool gpsOn, alerts;
  final int limit;
  final VoidCallback onUnit;
  final ValueChanged<bool> onGps, onAlerts;
  final void Function(int) goTo;

  const SettingsScreen({
    super.key,
    required this.gpsOn,
    required this.alerts,
    required this.limit,
    required this.onUnit,
    required this.onGps,
    required this.onAlerts,
    required this.goTo,
  });

  Widget tile(IconData icon, String title, String sub,{Widget? trailing, VoidCallback? onTap}) =>
      ListTile(

        leading: Icon(icon, color: blue),
        title: Text(title, style: const TextStyle(fontSize: 15)),
        subtitle: Text(sub, style: const TextStyle(color: muted, fontSize: 12)),
        trailing: trailing ?? const Icon(Icons.chevron_right, color: muted),
        onTap: onTap,
      );

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Container(
          decoration: cardBox(),
          child: Column(children: [
            tile(Icons.speed, 'Speed Unit', unit, onTap: onUnit),
            tile(Icons.gps_fixed, 'GPS', gpsOn ? 'Enabled • Live GPS tracking' : 'Disabled • Trips cannot start',
                trailing: Switch(value: gpsOn, onChanged: onGps, activeThumbColor: blue)),
            tile(Icons.notifications_active_outlined, 'Speed Alerts', alerts ? 'On' : 'Off',
                trailing: Switch(value: alerts, onChanged: onAlerts, activeThumbColor: blue)),
            tile(Icons.flag_outlined, 'Speed Limit', '${conv(limit.toDouble()).round()} $unit',
                onTap: () => goTo(6)),
          ]),
        ),
        const SizedBox(height: 16),
        Container(
          decoration: cardBox(),
          child: Column(children: [
            tile(Icons.bar_chart, 'Statistics', 'Weekly overview', onTap: () => goTo(7)),
            tile(Icons.help_outline, 'Help & Support', 'FAQ and about', onTap: () => goTo(8)),
          ]),
        ),
      ],
    );
  }
}

class RoutePainter extends CustomPainter {
  final List<Offset> pts;

  RoutePainter(this.pts);

  @override
  void paint(Canvas canvas, Size s) {
    final grid = Paint()
      ..color = Colors.white10
      ..strokeWidth = 1;

    for (double x = 0; x < s.width; x += 40) {
      canvas.drawLine(Offset(x, 0), Offset(x, s.height), grid);
    }

    for (double y = 0; y < s.height; y += 40) {
      canvas.drawLine(Offset(0, y), Offset(s.width, y), grid);
    }

    if (pts.length < 2) return;

    double minX = pts.first.dx;
    double maxX = minX;
    double minY = pts.first.dy;
    double maxY = minY;

    for (final p in pts) {
      minX = min(minX, p.dx);
      maxX = max(maxX, p.dx);
      minY = min(minY, p.dy);
      maxY = max(maxY, p.dy);
    }

    const pad = 50.0;

    final w = max(maxX - minX, 0.000001);
    final h = max(maxY - minY, 0.000001);

    final availableW = max(s.width - pad * 2, 1.0);
    final availableH = max(s.height - pad * 2 - 90, 1.0);

    final scale = min(availableW / w, availableH / h);

    final drawingW = w * scale;
    final drawingH = h * scale;

    final offsetX = (s.width - drawingW) / 2;
    final offsetY = (s.height - drawingH) / 2;

    Offset mapPoint(Offset p) {
      return Offset(
        offsetX + (p.dx - minX) * scale,
        offsetY + (maxY - p.dy) * scale,
      );
    }

    final path = Path()
      ..moveTo(mapPoint(pts.first).dx, mapPoint(pts.first).dy);

    for (final p in pts.skip(1)) {
      path.lineTo(mapPoint(p).dx, mapPoint(p).dy);
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = blue
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    canvas.drawCircle(mapPoint(pts.first), 8, Paint()..color = green);
    canvas.drawCircle(mapPoint(pts.last), 9, Paint()..color = Colors.white);
    canvas.drawCircle(mapPoint(pts.last), 6, Paint()..color = blue);
  }

  @override
  bool shouldRepaint(RoutePainter old) => true;
}

class MapScreen extends StatelessWidget {
  final List<Offset> route;
  final double speed, distance;
  final int seconds;

  const MapScreen({
    super.key,
    required this.route,
    required this.speed,
    required this.distance,
    required this.seconds,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(child: CustomPaint(painter: RoutePainter(List.of(route)))),
        if (route.length < 2)
          const Center(child: Text('Start a trip to see your demo route', style: TextStyle(color: muted))),
        Positioned(
          left: 18,
          right: 18,
          bottom: 14,
          child: Row(
            children: [
              Expanded(child: StatCard(icon: Icons.speed, value: spd(speed), label: 'Speed')),
              const SizedBox(width: 8),
              Expanded(child: StatCard(icon: Icons.location_on, value: dst(distance), label: 'Distance')),
              const SizedBox(width: 8),
              Expanded(child: StatCard(icon: Icons.access_time, value: clock(seconds), label: 'Time')),
            ],
          ),
        ),
      ],
    );
  }
}

class AlertScreen extends StatelessWidget {
  final double speed;
  final int limit;
  final ValueChanged<double> onLimit;

  const AlertScreen({super.key, required this.speed, required this.limit, required this.onLimit});

  @override
  Widget build(BuildContext context) {
    final over = speed > limit;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Gauge(speed: conv(speed).round(), danger: over),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 22),
            decoration: cardBox(over ? red : green),
            child: Text(
              over ? 'Speed Limit Exceeded!' : 'Within Limit',
              style: TextStyle(color: over ? red : green, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 26),
          Row(
            children: [
              Expanded(child: StatCard(icon: Icons.speed, value: spd(speed), label: 'Current Speed')),
              const SizedBox(width: 8),
              Expanded(child: StatCard(icon: Icons.flag, value: spd(limit.toDouble()), label: 'Limit')),
            ],
          ),
          const SizedBox(height: 26),
          const Text('Set Speed Limit', style: TextStyle(color: muted)),
          Slider(
            value: limit.toDouble(),
            min: 5,
            max: 160,
            divisions: 31,
            label: '${conv(limit.toDouble()).round()} $unit',
            activeColor: blue,
            onChanged: onLimit,
          ),
        ],
      ),
    );
  }
}

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return StreamBuilder<List<TripModel>>(
      stream: TripViewModel().getTrips(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Unable to load statistics: ${snapshot.error}'),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final trips = snapshot.data ?? [];

        final now = DateTime.now();

        final dates = List<DateTime>.generate(
          7,
              (index) => DateTime(
            now.year,
            now.month,
            now.day,
          ).subtract(Duration(days: 6 - index)),
        );

        final days = dates
            .map((date) => weekdays[date.weekday - 1])
            .toList();

        final week = List<double>.generate(7, (index) {
          final day = dates[index];

          return trips
              .where((trip) =>
          trip.createdAt.year == day.year &&
              trip.createdAt.month == day.month &&
              trip.createdAt.day == day.day)
              .fold(0.0, (sum, trip) => sum + trip.distance);
        });

        final total = trips.fold<double>(
          0,
              (sum, trip) => sum + trip.distance,
        );

        final maxDistance = week.fold<double>(
          0,
              (maxValue, value) =>
          value > maxValue ? value : maxValue,
        );

        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: card,
                  child: Icon(Icons.person, color: blue, size: 30),
                ),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Driver Statistics',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Your saved trip summary',
                        style: TextStyle(color: muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 22),

            Row(
              children: [
                Expanded(
                  child: StatCard(
                    icon: Icons.location_on,
                    value: dst(total),
                    label: 'Total',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: StatCard(
                    icon: Icons.route,
                    value: '${trips.length}',
                    label: 'Trips',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: StatCard(
                    icon: Icons.calendar_today,
                    value: '${trips.length}',
                    label: 'Saved',
                  ),
                ),
              ],
            ),

            const SizedBox(height: 22),

            Container(
              height: 240,
              padding: const EdgeInsets.all(16),
              decoration: cardBox(),
              child: trips.isEmpty
                  ? const Center(
                child: Text(
                  'No trip data available yet.',
                  style: TextStyle(color: muted),
                ),
              )
                  : Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  for (int i = 0; i < 7; i++)
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            week[i].toStringAsFixed(2),
                            style: const TextStyle(
                              fontSize: 10,
                              color: muted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            width: 22,
                            height: week[i] == 0
                                ? 3
                                : (week[i] / maxDistance * 120)
                                .clamp(3, 120)
                                .toDouble(),
                            decoration: BoxDecoration(
                              color: blue,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            days[i],
                            style: const TextStyle(
                              fontSize: 11,
                              color: muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 10),

            const Center(
              child: Text(
                'Daily Distance (KM) - Last 7 Days',
                style: TextStyle(color: muted),
              ),
            ),
          ],
        );
      },
    );
  }
}

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  Widget faq(String q, String a) => ExpansionTile(
    title: Text(q, style: const TextStyle(fontSize: 14)),
    iconColor: blue,
    collapsedIconColor: muted,
    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
    expandedCrossAxisAlignment: CrossAxisAlignment.start,
    children: [Text(a, style: const TextStyle(color: muted, height: 1.5))],
  );

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Container(
          height: 145,
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              colors: [Color(0xFF102D50), Color(0xFF0A192B)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: const Center(
            child: Icon(Icons.support_agent, size: 82, color: Color(0xFF4CA4FF)),
          ),
        ),
        const SizedBox(height: 18),
        Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: Container(
            decoration: cardBox(),
            child: Column(children: [
              faq('How do I start a trip?',
                  'Open the Speed tab and press START TRIP. The timer starts immediately.'),
              faq('How do I save a trip?',
                  'After pressing STOP TRIP, press SAVE TRIP on the summary screen.'),
              faq('How do I change the speed limit?',
                  'Go to Settings, tap Speed Limit and move the slider.'),
            ]),
          ),
        ),
        const SizedBox(height: 22),
        const Center(child: Text('GPS Speedometer  •  Version 1.0', style: TextStyle(color: muted))),
      ],
    );
  }
}

class Gauge extends StatelessWidget {
  final int speed;
  final bool danger;

  const Gauge({super.key, required this.speed, this.danger = false});

  @override
  Widget build(BuildContext context) {
    final c1 = danger ? const Color(0xFFFF5A6E) : const Color(0xFF2495FF);
    final c2 = danger ? const Color(0xFFC81E38) : const Color(0xFF1765D8);
    return SizedBox(
      width: 228,
      height: 228,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 210,
            height: 210,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: SweepGradient(colors: [c1, c2, c1]),
              border: Border.all(color: c2, width: 3),
            ),
          ),
          Container(
            width: 197,
            height: 197,
            decoration: const BoxDecoration(color: bg, shape: BoxShape.circle),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('$speed', style: const TextStyle(fontSize: 54, fontWeight: FontWeight.bold)),
              Text(unit, style: const TextStyle(color: muted, fontSize: 19)),
            ],
          ),
        ],
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  final IconData icon;
  final String value, label;

  const StatCard({super.key, required this.icon, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 104,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
      decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(13)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: const Color(0xFF4CA4FF), size: 23),
          const SizedBox(height: 8),
          FittedBox(
            child: Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          ),
          const SizedBox(height: 5),
          Text(label, style: const TextStyle(color: muted, fontSize: 11)),
        ],
      ),
    );
  }
}

class SummaryRow extends StatelessWidget {
  final IconData icon;
  final String label, value;

  const SummaryRow({super.key, required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 21),
      child: Row(
        children: [
          Icon(icon, color: muted, size: 21),
          const SizedBox(width: 12),
          Expanded(
            child: Text(label, style: const TextStyle(fontSize: 13, color: Color(0xFFD0DAEB))),
          ),
          Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class BottomBar extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onTap;

  const BottomBar({super.key, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    const items = [
      [Icons.speed, 'Speed'],
      [Icons.route, 'Trips'],
      [Icons.map_outlined, 'Map'],
      [Icons.settings_outlined, 'Settings'],
    ];
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF07101F),
        border: Border(top: BorderSide(color: Color(0xFF1B2B41))),
      ),
      padding: const EdgeInsets.only(top: 10, bottom: 8),
      child: Row(
        children: [
          for (int i = 0; i < items.length; i++)
            Expanded(
              child: InkWell(
                onTap: () => onTap(i),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(items[i][0] as IconData, size: 23,
                        color: selected == i ? blue : muted),
                    const SizedBox(height: 4),
                    Text(items[i][1] as String,
                        style: TextStyle(
                            fontSize: 11, color: selected == i ? blue : muted)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}