import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:location/location.dart';
import 'package:url_launcher/url_launcher.dart';

class WorkerViewRequests extends StatefulWidget {
  const WorkerViewRequests({super.key});
  @override
  State<WorkerViewRequests> createState() => _WorkerViewRequestsState();
}

class _WorkerViewRequestsState extends State<WorkerViewRequests>
    with SingleTickerProviderStateMixin {

  List     requests        = [];
  bool     _loading        = true;
  Location location        = Location();
  LocationData? currentPosition;

  // ── Palette ───────────────────────────────────────────────────────────────
  static const Color _navy   = Color(0xFF040D1C);
  static const Color _deep   = Color(0xFF071528);
  static const Color _panel  = Color(0xFF0A1A34);
  static const Color _blue   = Color(0xFF1166FF);
  static const Color _cyan   = Color(0xFF18DAFF);
  static const Color _teal   = Color(0xFF00F0C8);
  static const Color _white  = Color(0xFFEEF4FF);
  static const Color _muted  = Color(0xFF7A96BC);
  static const Color _amber  = Color(0xFFFFB800);
  static const Color _red    = Color(0xFFFF4D6A);
  static const Color _accent = Color(0xFFFF8C00);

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
    getCurrentLocation();
    loadRequests();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  // ── Data ──────────────────────────────────────────────────────────────────
  Future<void> getCurrentLocation() async {
    try {
      bool svc = await location.serviceEnabled();
      if (!svc) { svc = await location.requestService(); if (!svc) return; }
      var perm = await location.hasPermission();
      if (perm == PermissionStatus.denied) {
        perm = await location.requestPermission();
        if (perm != PermissionStatus.granted) return;
      }
      currentPosition = await location.getLocation();
    } catch (_) {}
  }

  Future<void> loadRequests() async {
    setState(() => _loading = true);
    try {
      SharedPreferences sh = await SharedPreferences.getInstance();
      String url = sh.getString('url')!;
      String lid = sh.getString('lid')!;
      var response = await http.post(
        Uri.parse('$url/worker_view_requests/'),
        body: {'lid': lid},
      );
      var data = jsonDecode(response.body);
      if (data['status'] == 'ok') {
        setState(() { requests = data['data']; _loading = false; });
        _animCtrl.forward(from: 0);
      } else {
        setState(() => _loading = false);
      }
    } catch (_) { setState(() => _loading = false); }
  }

  Future<void> acceptRequest(String rid) async {
    try {
      SharedPreferences sh = await SharedPreferences.getInstance();
      String url = sh.getString('url')!;
      var response = await http.post(
        Uri.parse('$url/worker_accept_request/'),
        body: {'rid': rid},
      );
      var data = jsonDecode(response.body);
      if (data['status'] == 'ok') loadRequests();
    } catch (_) {}
  }

  Future<void> rejectRequest(String rid) async {
    try {
      SharedPreferences sh = await SharedPreferences.getInstance();
      String url = sh.getString('url')!;
      var response = await http.post(
        Uri.parse('$url/worker_reject_request/'),
        body: {'rid': rid},
      );
      var data = jsonDecode(response.body);
      if (data['status'] == 'ok') loadRequests();
    } catch (_) {}
  }

  Future<void> openMap(String lat, String lon) async {
    if (currentPosition == null) return;
    final Uri uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1'
          '&origin=${currentPosition!.latitude},${currentPosition!.longitude}'
          '&destination=$lat,$lon&travelmode=driving',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  // ── Confirm dialogs ───────────────────────────────────────────────────────
  void _confirmAccept(String rid) => _showConfirmDialog(
    title:       'Accept Request?',
    body:        'The resident will be notified that you have accepted their service request.',
    confirmLabel: 'Accept',
    confirmColor: _teal,
    confirmIcon:  Icons.check_circle_rounded,
    onConfirm:   () => acceptRequest(rid),
  );

  void _confirmReject(String rid) => _showConfirmDialog(
    title:       'Reject Request?',
    body:        'This request will be marked as rejected and the resident will be notified.',
    confirmLabel: 'Reject',
    confirmColor: _red,
    confirmIcon:  Icons.cancel_rounded,
    onConfirm:   () => rejectRequest(rid),
  );

  void _showConfirmDialog({
    required String    title,
    required String    body,
    required String    confirmLabel,
    required Color     confirmColor,
    required IconData  confirmIcon,
    required VoidCallback onConfirm,
  }) {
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
            border: Border.all(color: confirmColor.withOpacity(0.4), width: 1.5),
            boxShadow: [
              BoxShadow(color: confirmColor.withOpacity(0.18),
                  blurRadius: 40, spreadRadius: 2),
            ],
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 60, height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: confirmColor.withOpacity(0.1),
                border: Border.all(color: confirmColor.withOpacity(0.35), width: 1.5),
              ),
              child: Icon(confirmIcon, color: confirmColor, size: 28),
            ),
            const SizedBox(height: 16),
            Text(title, style: const TextStyle(
              fontSize: 17, fontWeight: FontWeight.w900, color: _white,
            )),
            const SizedBox(height: 8),
            Text(body,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 12.5, color: _muted.withOpacity(0.8), height: 1.5),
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
                  onTap: () { Navigator.pop(context); onConfirm(); },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: confirmColor.withOpacity(0.12),
                      border: Border.all(color: confirmColor.withOpacity(0.45)),
                    ),
                    child: Center(child: Text(confirmLabel, style: TextStyle(
                      color: confirmColor, fontWeight: FontWeight.w800,
                      fontSize: 13.5,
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

  // ── Status helpers ────────────────────────────────────────────────────────
  Color    _statusColor(String s) {
    switch (s.toLowerCase()) {
      case 'accepted': return _teal;
      case 'rejected': return _red;
      case 'pending':  return _amber;
      default:         return _muted;
    }
  }
  IconData _statusIcon(String s) {
    switch (s.toLowerCase()) {
      case 'accepted': return Icons.check_circle_rounded;
      case 'rejected': return Icons.cancel_rounded;
      case 'pending':  return Icons.hourglass_top_rounded;
      default:         return Icons.circle_outlined;
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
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
            child: _GlowOrb(size: 280, color: _accent.withOpacity(0.11))),
        Positioned(bottom: 80, left: -60,
            child: _GlowOrb(size: 220, color: _amber.withOpacity(0.07))),

        SafeArea(child: Column(children: [
          _buildAppBar(context),
          Expanded(
            child: _loading
                ? Center(child: CircularProgressIndicator(
                color: _accent, strokeWidth: 2))
                : requests.isEmpty
                ? _buildEmptyState()
                : FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: ListView.builder(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
                  itemCount: requests.length,
                  itemBuilder: (_, i) =>
                      _buildRequestCard(requests[i]),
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
        border: Border(bottom: BorderSide(color: _accent.withOpacity(0.1))),
      ),
      child: Row(children: [
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            width: 42, height: 42,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: _accent.withOpacity(0.07),
              border: Border.all(color: _accent.withOpacity(0.2)),
            ),
            child: Icon(Icons.arrow_back_ios_new_rounded,
                color: _accent, size: 17),
          ),
        ),
        const SizedBox(width: 13),
        Container(
          width: 34, height: 34,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            gradient: LinearGradient(colors: [_accent, _amber]),
            boxShadow: [BoxShadow(
                color: _accent.withOpacity(0.35), blurRadius: 10)],
          ),
          child: const Icon(Icons.assignment_rounded,
              size: 17, color: Colors.white),
        ),
        const SizedBox(width: 10),
        RichText(text: TextSpan(children: [
          const TextSpan(text: 'My ', style: TextStyle(
            fontSize: 17, fontWeight: FontWeight.w900,
            color: _white, letterSpacing: -0.5,
          )),
          TextSpan(text: 'Requests', style: TextStyle(
            fontSize: 17, fontWeight: FontWeight.w900,
            color: _accent, letterSpacing: -0.5,
          )),
        ])),
        const Spacer(),
        if (!_loading && requests.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
            decoration: BoxDecoration(
              color: _accent.withOpacity(0.1),
              borderRadius: BorderRadius.circular(100),
              border: Border.all(color: _accent.withOpacity(0.3)),
            ),
            child: Text('${requests.length}', style: TextStyle(
              color: _accent, fontSize: 12, fontWeight: FontWeight.w800,
            )),
          ),
      ]),
    );
  }

  // ── Request Card ──────────────────────────────────────────────────────────
  Widget _buildRequestCard(Map item) {
    final status    = item['status'] ?? 'pending';
    final statusClr = _statusColor(status);
    final isPending = status.toLowerCase() == 'pending';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: _panel.withOpacity(0.9),
        border: Border.all(color: statusClr.withOpacity(0.15)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.25), blurRadius: 20),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

        // Top accent bar
        Container(
          height: 3,
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            gradient: LinearGradient(
              colors: [statusClr.withOpacity(0.7), statusClr.withOpacity(0.1)],
            ),
          ),
        ),

        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

            // ── Header row: name + status chip ──────────────────────────
            Row(children: [
              // Avatar circle with initial
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _accent.withOpacity(0.1),
                  border: Border.all(color: _accent.withOpacity(0.3), width: 1.5),
                ),
                child: Center(
                  child: Text(
                    (item['resident_name'] ?? 'R').substring(0, 1).toUpperCase(),
                    style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w900, color: _accent,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  item['resident_name'] ?? '',
                  style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w800,
                    color: _white, letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 3),
                Text(item['date'] ?? '',
                    style: TextStyle(
                        fontSize: 11, color: _muted.withOpacity(0.7))),
              ])),
              // Status chip
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: statusClr.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(color: statusClr.withOpacity(0.35)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(_statusIcon(status), color: statusClr, size: 11),
                  const SizedBox(width: 5),
                  Text(
                    status[0].toUpperCase() + status.substring(1),
                    style: TextStyle(
                      color: statusClr, fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ]),
              ),
            ]),

            const SizedBox(height: 14),

            // ── Info rows ────────────────────────────────────────────────
            _infoRow(Icons.phone_rounded,      _cyan,  item['resident_phone'] ?? ''),
            const SizedBox(height: 8),
            _infoRow(Icons.home_rounded,        _teal,  'House ${item['house_number'] ?? ''}'),
            const SizedBox(height: 8),
            _infoRow(Icons.calendar_today_rounded, _muted, item['date'] ?? ''),

            const SizedBox(height: 14),

            // Divider
            Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [
                  Colors.transparent,
                  _accent.withOpacity(0.15),
                  Colors.transparent,
                ]),
              ),
            ),
            const SizedBox(height: 14),

            // ── Action buttons ───────────────────────────────────────────
            Row(children: [
              // Location button — always visible
              Expanded(
                child: GestureDetector(
                  onTap: () => openMap(
                    item['latitude'].toString(),
                    item['longitude'].toString(),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: _cyan.withOpacity(0.07),
                      border: Border.all(color: _cyan.withOpacity(0.25)),
                    ),
                    child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.directions_rounded, color: _cyan, size: 15),
                          SizedBox(width: 6),
                          Text('Navigate', style: TextStyle(
                            color: _cyan, fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          )),
                        ]),
                  ),
                ),
              ),

              // Accept + Reject only if pending
              if (isPending) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: GestureDetector(
                    onTap: () => _confirmAccept(item['id'].toString()),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: _teal.withOpacity(0.1),
                        border: Border.all(color: _teal.withOpacity(0.4)),
                      ),
                      child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.check_rounded, color: _teal, size: 15),
                            SizedBox(width: 6),
                            Text('Accept', style: TextStyle(
                              color: _teal, fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            )),
                          ]),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: GestureDetector(
                    onTap: () => _confirmReject(item['id'].toString()),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: _red.withOpacity(0.08),
                        border: Border.all(color: _red.withOpacity(0.35)),
                      ),
                      child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.close_rounded, color: _red, size: 15),
                            SizedBox(width: 6),
                            Text('Reject', style: TextStyle(
                              color: _red, fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            )),
                          ]),
                    ),
                  ),
                ),
              ],
            ]),
          ]),
        ),
      ]),
    );
  }

  Widget _infoRow(IconData icon, Color color, String value) {
    return Row(children: [
      Container(
        width: 30, height: 30,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: color.withOpacity(0.1),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Icon(icon, color: color, size: 14),
      ),
      const SizedBox(width: 10),
      Expanded(child: Text(
        value.isNotEmpty ? value : '—',
        style: TextStyle(
          fontSize: 12.5,
          color: value.isNotEmpty ? _white.withOpacity(0.85) : _muted,
          fontWeight: FontWeight.w500,
        ),
        overflow: TextOverflow.ellipsis,
      )),
    ]);
  }

  // ── Empty state ───────────────────────────────────────────────────────────
  Widget _buildEmptyState() {
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 80, height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _accent.withOpacity(0.07),
            border: Border.all(color: _accent.withOpacity(0.2)),
          ),
          child: Icon(Icons.assignment_outlined, color: _accent, size: 36),
        ),
        const SizedBox(height: 18),
        const Text('No Requests Yet', style: TextStyle(
          fontSize: 17, fontWeight: FontWeight.w800, color: _white,
        )),
        const SizedBox(height: 8),
        Text(
          'Incoming service requests from\nresidents will appear here.',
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
  final Color  color;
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