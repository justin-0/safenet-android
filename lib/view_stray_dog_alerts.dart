import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class ViewStrayDogAlerts extends StatefulWidget {
  const ViewStrayDogAlerts({super.key});

  @override
  State<ViewStrayDogAlerts> createState() => _ViewStrayDogAlertsState();
}

class _ViewStrayDogAlertsState extends State<ViewStrayDogAlerts>
    with SingleTickerProviderStateMixin {

  List alerts  = [];
  bool _loading = true;

  // ── Palette ───────────────────────────────────────────────────────────────
  static const Color _navy  = Color(0xFF040D1C);
  static const Color _deep  = Color(0xFF071528);
  static const Color _panel = Color(0xFF0A1A34);
  static const Color _blue  = Color(0xFF1166FF);
  static const Color _cyan  = Color(0xFF18DAFF);
  static const Color _teal  = Color(0xFF00F0C8);
  static const Color _white = Color(0xFFEEF4FF);
  static const Color _muted = Color(0xFF7A96BC);
  static const Color _amber = Color(0xFFFFB800);
  static const Color _red   = Color(0xFFFF4D6A);

  late AnimationController _animCtrl;
  late Animation<double>   _fadeAnim;
  late Animation<Offset>   _slideAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
    _fadeAnim  = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.05), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
    loadAlerts();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  Future<void> loadAlerts() async {
    setState(() => _loading = true);
    try {
      SharedPreferences sh = await SharedPreferences.getInstance();
      String url = sh.getString("url")!;
      var response = await http.get(Uri.parse("$url/view_stray_dog_alerts/"));
      var data = jsonDecode(response.body);
      if (data['status'] == "ok") {
        setState(() {
          alerts   = data['data'];
          _loading = false;
        });
        _animCtrl.forward(from: 0);
      } else {
        setState(() => _loading = false);
      }
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> deleteAlert(String aid) async {
    try {
      SharedPreferences sh = await SharedPreferences.getInstance();
      String url = sh.getString("url")!;
      var response = await http.post(
        Uri.parse("$url/delete_stray_dog_alert/"),
        body: {"aid": aid},
      );
      var data = jsonDecode(response.body);
      if (data['status'] == "ok") loadAlerts();
    } catch (_) {}
  }

  void _confirmDelete(String aid) {
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(26),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              colors: [Color(0xFF0E1E3C), Color(0xFF071528)],
              begin: Alignment.topLeft, end: Alignment.bottomRight,
            ),
            border: Border.all(color: _red.withOpacity(0.4), width: 1.5),
            boxShadow: [
              BoxShadow(color: _red.withOpacity(0.2), blurRadius: 40, spreadRadius: 2),
            ],
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 60, height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _red.withOpacity(0.1),
                border: Border.all(color: _red.withOpacity(0.35), width: 1.5),
              ),
              child: const Icon(Icons.delete_outline_rounded, color: _red, size: 28),
            ),
            const SizedBox(height: 16),
            const Text('Delete Alert?', style: TextStyle(
              fontSize: 18, fontWeight: FontWeight.w900, color: _white,
            )),
            const SizedBox(height: 8),
            Text(
              'This alert will be permanently removed from the community feed.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: _muted.withOpacity(0.8), height: 1.5),
            ),
            const SizedBox(height: 22),
            Row(children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: _panel,
                      border: Border.all(color: _muted.withOpacity(0.2)),
                    ),
                    child: const Center(child: Text('Cancel', style: TextStyle(
                      color: _muted, fontWeight: FontWeight.w700, fontSize: 13.5,
                    ))),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: () { Navigator.pop(context); deleteAlert(aid); },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: _red.withOpacity(0.12),
                      border: Border.all(color: _red.withOpacity(0.45)),
                    ),
                    child: const Center(child: Text('Delete', style: TextStyle(
                      color: _red, fontWeight: FontWeight.w800, fontSize: 13.5,
                    ))),
                  ),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _navy,
      body: Stack(children: [
        Positioned.fill(child: const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF040D1C), Color(0xFF061428), Color(0xFF071830)],
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
            ),
          ),
        )),
        Positioned.fill(child: CustomPaint(painter: _GridPainter())),
        Positioned(top: -60, right: -50,
            child: _GlowOrb(size: 280, color: _amber.withOpacity(0.10))),
        Positioned(bottom: 80, left: -60,
            child: _GlowOrb(size: 220, color: _red.withOpacity(0.07))),

        SafeArea(child: Column(children: [
          _buildAppBar(context),
          Expanded(
            child: _loading
                ? Center(child: CircularProgressIndicator(color: _amber, strokeWidth: 2))
                : alerts.isEmpty
                ? _buildEmptyState()
                : FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: ListView.builder(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
                  itemCount: alerts.length,
                  itemBuilder: (context, index) =>
                      _buildAlertCard(alerts[index]),
                ),
              ),
            ),
          ),
        ])),
      ]),
    );
  }

  // ── App Bar ───────────────────────────────────────────────────────────────
  Widget _buildAppBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: _deep.withOpacity(0.7),
        border: Border(bottom: BorderSide(color: _amber.withOpacity(0.12))),
      ),
      child: Row(children: [
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            width: 42, height: 42,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: _amber.withOpacity(0.07),
              border: Border.all(color: _amber.withOpacity(0.2)),
            ),
            child: const Icon(Icons.arrow_back_ios_new_rounded, color: _amber, size: 17),
          ),
        ),
        const SizedBox(width: 13),
        Container(
          width: 34, height: 34,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            gradient: const LinearGradient(
                colors: [Color(0xFFFF8800), _amber]),
            boxShadow: [BoxShadow(color: _amber.withOpacity(0.35), blurRadius: 10)],
          ),
          child: const Icon(Icons.pets_rounded, size: 17, color: Colors.white),
        ),
        const SizedBox(width: 10),
        RichText(text: const TextSpan(children: [
          TextSpan(text: 'Stray Dog ', style: TextStyle(
              fontSize: 17, fontWeight: FontWeight.w900, color: _white, letterSpacing: -0.5)),
          TextSpan(text: 'Alerts', style: TextStyle(
              fontSize: 17, fontWeight: FontWeight.w900, color: _amber, letterSpacing: -0.5)),
        ])),
        const Spacer(),
        if (!_loading && alerts.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
            decoration: BoxDecoration(
              color: _amber.withOpacity(0.1),
              borderRadius: BorderRadius.circular(100),
              border: Border.all(color: _amber.withOpacity(0.3)),
            ),
            child: Text('${alerts.length}', style: const TextStyle(
              color: _amber, fontSize: 12, fontWeight: FontWeight.w800,
            )),
          ),
      ]),
    );
  }

  // ── Alert Card ────────────────────────────────────────────────────────────
  Widget _buildAlertCard(Map item) {
    final hasPhoto = item['photo'] != null && item['photo'] != '';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: _panel.withOpacity(0.9),
        border: Border.all(color: _amber.withOpacity(0.12)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.25), blurRadius: 20),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

        // ── Photo ─────────────────────────────────────────────────────────
        if (hasPhoto)
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            child: Stack(children: [
              Image.network(
                item['photo'],
                height: 180, width: double.infinity, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox(),
              ),
              // Gradient
              Positioned(
                bottom: 0, left: 0, right: 0,
                child: Container(
                  height: 70,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.transparent, _panel.withOpacity(0.95)],
                      begin: Alignment.topCenter, end: Alignment.bottomCenter,
                    ),
                  ),
                ),
              ),
              // Alert badge
              Positioned(
                top: 12, left: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.55),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(color: _amber.withOpacity(0.5)),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: const [
                    Icon(Icons.pets_rounded, color: _amber, size: 11),
                    SizedBox(width: 5),
                    Text('Stray Dog', style: TextStyle(
                      color: _amber, fontSize: 10.5, fontWeight: FontWeight.w700,
                    )),
                  ]),
                ),
              ),
            ]),
          )
        else
        // Top divider bar when no photo
          Container(
            height: 4,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
              gradient: LinearGradient(
                colors: [_amber.withOpacity(0.6), _amber.withOpacity(0.1)],
              ),
            ),
          ),

        // ── Details ───────────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

            // Description
            if (item['description'] != null && item['description'] != '')
              Text(
                item['description'],
                style: const TextStyle(
                  fontSize: 14.5, fontWeight: FontWeight.w700,
                  color: _white, height: 1.4,
                ),
              ),
            const SizedBox(height: 12),

            // Location + date info
            _infoRow(Icons.my_location_rounded, _teal,
                'Lat: ${item['latitude']}'),
            const SizedBox(height: 7),
            _infoRow(Icons.location_on_rounded, _teal,
                'Lng: ${item['longitude']}'),
            const SizedBox(height: 7),
            _infoRow(Icons.calendar_today_rounded, _muted,
                item['date'] ?? ''),

            const SizedBox(height: 14),

            // Divider
            Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [
                  Colors.transparent,
                  _amber.withOpacity(0.15),
                  Colors.transparent,
                ]),
              ),
            ),
            const SizedBox(height: 12),

            // Delete button
            GestureDetector(
              onTap: () => _confirmDelete(item['id'].toString()),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 13),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: _red.withOpacity(0.07),
                  border: Border.all(color: _red.withOpacity(0.3)),
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Container(
                    width: 26, height: 26,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _red.withOpacity(0.12),
                    ),
                    child: const Icon(Icons.delete_outline_rounded,
                        color: _red, size: 14),
                  ),
                  const SizedBox(width: 8),
                  const Text('Delete Alert', style: TextStyle(
                    color: _red, fontSize: 13,
                    fontWeight: FontWeight.w700, letterSpacing: 0.2,
                  )),
                ]),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _infoRow(IconData icon, Color color, String value) {
    return Row(children: [
      Container(
        width: 28, height: 28,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: color.withOpacity(0.1),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Icon(icon, color: color, size: 13),
      ),
      const SizedBox(width: 10),
      Expanded(child: Text(value, style: TextStyle(
        fontSize: 12, color: _white.withOpacity(0.75), fontWeight: FontWeight.w500,
      ))),
    ]);
  }

  // ── Empty State ───────────────────────────────────────────────────────────
  Widget _buildEmptyState() {
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 80, height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _amber.withOpacity(0.07),
            border: Border.all(color: _amber.withOpacity(0.2)),
          ),
          child: const Icon(Icons.pets_rounded, color: _amber, size: 36),
        ),
        const SizedBox(height: 18),
        const Text('No Alerts Found', style: TextStyle(
          fontSize: 17, fontWeight: FontWeight.w800, color: _white,
        )),
        const SizedBox(height: 8),
        Text(
          'No stray dog alerts have been\nreported in your community yet.',
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 13, color: _muted.withOpacity(0.7), height: 1.5),
        ),
      ]),
    );
  }
}

// ── Background helpers ────────────────────────────────────────────────────────
class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFF18DAFF).withOpacity(0.028)
      ..strokeWidth = 1;
    const step = 55.0;
    for (double x = 0; x < size.width; x += step)
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    for (double y = 0; y < size.height; y += step)
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
  }
  @override
  bool shouldRepaint(_) => false;
}

class _GlowOrb extends StatelessWidget {
  final double size;
  final Color color;
  const _GlowOrb({required this.size, required this.color});
  @override
  Widget build(BuildContext context) => Container(
    width: size, height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(
        colors: [color, Colors.transparent],
        stops: const [0.0, 0.65],
      ),
    ),
  );
}