import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'worker_edit_profile.dart';

class WorkerViewProfilePage extends StatefulWidget {
  const WorkerViewProfilePage({super.key});
  @override
  State<WorkerViewProfilePage> createState() => _WorkerViewProfilePageState();
}

class _WorkerViewProfilePageState extends State<WorkerViewProfilePage>
    with SingleTickerProviderStateMixin {

  String name     = '';
  String email    = '';
  String phone    = '';
  String category = '';
  String address  = '';
  String photo    = '';
  String idProof  = '';
  String status   = '';
  bool   _loading = true;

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
  static const Color _accent = Color(0xFFFF8C00); // worker orange

  late AnimationController _animCtrl;
  late Animation<double>   _fadeAnim;
  late Animation<Offset>   _slideAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
    _fadeAnim  = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
    loadProfile();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  Future<void> loadProfile() async {
    setState(() => _loading = true);
    try {
      SharedPreferences sh = await SharedPreferences.getInstance();
      String url = sh.getString('url')!;
      String lid = sh.getString('lid')!;
      final res = await http.post(
        Uri.parse('$url/worker_profile/'),
        body: {'lid': lid},
      );
      var data = jsonDecode(res.body);
      if (data['status'] == 'ok') {
        setState(() {
          name     = data['name']         ?? '';
          email    = data['email']        ?? '';
          phone    = data['phone']        ?? '';
          category = data['category']     ?? '';
          address  = data['address']      ?? '';
          status   = data['status_value'] ?? '';
          photo    = data['photo1']       ?? '';
          idProof  = data['id_proof']     ?? '';
          if (photo.isNotEmpty && !photo.startsWith('http'))   photo   = url + photo;
          if (idProof.isNotEmpty && !idProof.startsWith('http')) idProof = url + idProof;
          _loading = false;
        });
        _animCtrl.forward();
      }
    } catch (_) { setState(() => _loading = false); }
  }

  // ── Status helpers ────────────────────────────────────────────────────────
  Color _statusColor(String s) {
    switch (s.toLowerCase()) {
      case 'approved': return _teal;
      case 'rejected': return _red;
      case 'pending':  return _amber;
      default:         return _muted;
    }
  }
  IconData _statusIcon(String s) {
    switch (s.toLowerCase()) {
      case 'approved': return Icons.verified_rounded;
      case 'rejected': return Icons.cancel_rounded;
      case 'pending':  return Icons.hourglass_top_rounded;
      default:         return Icons.circle_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _navy,
      body: Stack(children: [
        // Background
        Positioned.fill(child: const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF040D1C), Color(0xFF061428), Color(0xFF071830)],
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
            ),
          ),
        )),
        Positioned.fill(child: CustomPaint(painter: _GridPainter())),
        Positioned(bottom: 60, left: -50,
            child: _GlowOrb(size: 220, color: _accent.withOpacity(0.08))),
        Positioned(top: -40, right: -40,
            child: _GlowOrb(size: 200, color: _amber.withOpacity(0.07))),

        Column(children: [
          // ── Banner ──────────────────────────────────────────────────────
          _buildBanner(context),
          // ── Scrollable content ───────────────────────────────────────────
          Expanded(
            child: _loading
                ? Center(child: CircularProgressIndicator(
                color: _accent, strokeWidth: 2))
                : FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
                  child: Column(children: [
                    _buildInfoCard(),
                    const SizedBox(height: 16),
                    _buildIdProofCard(),
                    const SizedBox(height: 24),
                    _buildEditButton(context),
                  ]),
                ),
              ),
            ),
          ),
        ]),

        // ── Floating back button ─────────────────────────────────────────
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 42, height: 42,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.black.withOpacity(0.35),
                  border: Border.all(color: _accent.withOpacity(0.4)),
                ),
                child: Icon(Icons.arrow_back_ios_new_rounded,
                    color: _accent, size: 17),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  // ── Banner ────────────────────────────────────────────────────────────────
  Widget _buildBanner(BuildContext context) {
    final bannerH = MediaQuery.of(context).size.height * 2 / 5;
    return SizedBox(
      width: double.infinity,
      height: bannerH,
      child: Stack(fit: StackFit.expand, children: [
        // Photo
        photo.isNotEmpty
            ? Image.network(photo, fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _defaultBanner())
            : _defaultBanner(),

        // Bottom gradient
        Positioned(
          bottom: 0, left: 0, right: 0,
          child: Container(
            height: 170,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.transparent, _navy.withOpacity(0.97)],
                begin: Alignment.topCenter, end: Alignment.bottomCenter,
              ),
            ),
          ),
        ),

        // Accent separator line
        Positioned(
          bottom: 0, left: 0, right: 0,
          child: Container(height: 1.5, color: _accent.withOpacity(0.25)),
        ),

        // Name + badges
        Positioned(
          bottom: 20, left: 20, right: 20,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              name.isNotEmpty ? name : 'Worker',
              style: const TextStyle(
                fontSize: 24, fontWeight: FontWeight.w900,
                color: _white, letterSpacing: -0.5,
                shadows: [Shadow(color: Colors.black, blurRadius: 12)],
              ),
            ),
            const SizedBox(height: 8),
            Row(children: [
              // Worker badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.4),
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(color: _accent.withOpacity(0.5)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    width: 6, height: 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle, color: _accent,
                      boxShadow: [BoxShadow(
                          color: _accent.withOpacity(0.8), blurRadius: 6)],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text('Worker', style: TextStyle(
                    color: _accent, fontSize: 11.5, fontWeight: FontWeight.w700,
                  )),
                ]),
              ),
              // Category badge
              if (category.isNotEmpty) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(color: _amber.withOpacity(0.45)),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.construction_rounded,
                        color: _amber, size: 12),
                    const SizedBox(width: 5),
                    Text(category, style: const TextStyle(
                      color: _amber, fontSize: 11.5, fontWeight: FontWeight.w700,
                    )),
                  ]),
                ),
              ],
              // Status badge
              if (status.isNotEmpty) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(
                        color: _statusColor(status).withOpacity(0.5)),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(_statusIcon(status),
                        color: _statusColor(status), size: 11),
                    const SizedBox(width: 5),
                    Text(
                      status[0].toUpperCase() + status.substring(1),
                      style: TextStyle(
                        color: _statusColor(status),
                        fontSize: 11.5, fontWeight: FontWeight.w700,
                      ),
                    ),
                  ]),
                ),
              ],
            ]),
          ]),
        ),
      ]),
    );
  }

  // ── Info Card ─────────────────────────────────────────────────────────────
  Widget _buildInfoCard() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: _panel.withOpacity(0.85),
        border: Border.all(color: _accent.withOpacity(0.12)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 20)
        ],
      ),
      child: Column(children: [
        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 4),
          child: Row(children: [
            Container(
              width: 26, height: 26,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: _accent.withOpacity(0.1),
                border: Border.all(color: _accent.withOpacity(0.22)),
              ),
              child: Icon(Icons.person_outline_rounded,
                  size: 13, color: _accent),
            ),
            const SizedBox(width: 9),
            Text('Worker Information', style: TextStyle(
              fontSize: 12.5, fontWeight: FontWeight.w800, color: _accent,
            )),
          ]),
        ),
        Container(
          height: 1, margin: const EdgeInsets.fromLTRB(18, 12, 18, 4),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [
              Colors.transparent, _accent.withOpacity(0.35), Colors.transparent,
            ]),
          ),
        ),
        _InfoRow(icon: Icons.badge_rounded,         label: 'Full Name',  value: name,     color: _accent),
        _InfoRow(icon: Icons.email_rounded,          label: 'Email',      value: email,    color: _cyan),
        _InfoRow(icon: Icons.phone_rounded,          label: 'Phone',      value: phone,    color: _teal),
        _InfoRow(icon: Icons.construction_rounded,  label: 'Category',  value: category, color: _amber),
        _InfoRow(icon: Icons.location_on_rounded,   label: 'Address',   value: address,  color: _muted,  isLast: true),
      ]),
    );
  }

  // ── ID Proof Card ─────────────────────────────────────────────────────────
  Widget _buildIdProofCard() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: _panel.withOpacity(0.85),
        border: Border.all(color: _cyan.withOpacity(0.1)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 20)
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 4),
          child: Row(children: [
            Container(
              width: 26, height: 26,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: _cyan.withOpacity(0.1),
                border: Border.all(color: _cyan.withOpacity(0.2)),
              ),
              child: const Icon(Icons.badge_outlined, size: 13, color: _cyan),
            ),
            const SizedBox(width: 9),
            const Text('ID Proof', style: TextStyle(
              fontSize: 12.5, fontWeight: FontWeight.w800, color: _cyan,
            )),
          ]),
        ),
        Container(
          height: 1, margin: const EdgeInsets.fromLTRB(18, 12, 18, 12),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [
              Colors.transparent, _cyan.withOpacity(0.35), Colors.transparent,
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: idProof.isNotEmpty
              ? ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Stack(children: [
              Image.network(
                idProof,
                width: double.infinity, height: 160,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _idProofPlaceholder(),
              ),
              // Overlay badge
              Positioned(
                top: 10, right: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.55),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(
                        color: _teal.withOpacity(0.45)),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: const [
                    Icon(Icons.verified_rounded,
                        color: _teal, size: 11),
                    SizedBox(width: 4),
                    Text('ID Document', style: TextStyle(
                      color: _teal, fontSize: 10,
                      fontWeight: FontWeight.w700,
                    )),
                  ]),
                ),
              ),
            ]),
          )
              : _idProofPlaceholder(),
        ),
      ]),
    );
  }

  Widget _idProofPlaceholder() => Container(
    width: double.infinity, height: 120,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(14),
      color: _deep,
      border: Border.all(color: _muted.withOpacity(0.15)),
    ),
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(Icons.image_not_supported_rounded,
          color: _muted.withOpacity(0.3), size: 36),
      const SizedBox(height: 8),
      Text('No ID Proof Uploaded',
          style: TextStyle(
              fontSize: 12, color: _muted.withOpacity(0.5))),
    ]),
  );

  // ── Edit Button ───────────────────────────────────────────────────────────
  Widget _buildEditButton(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const WorkerEditProfilePage()),
      ).then((_) => loadProfile()),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 17),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            colors: [_accent, _amber],
            begin: Alignment.centerLeft, end: Alignment.centerRight,
          ),
          boxShadow: [
            BoxShadow(color: _accent.withOpacity(0.4),
                blurRadius: 24, offset: const Offset(0, 8)),
            BoxShadow(color: _accent.withOpacity(0.15),
                blurRadius: 40, spreadRadius: 2),
          ],
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: 32, height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.18),
            ),
            child: const Icon(Icons.edit_rounded,
                color: Colors.white, size: 16),
          ),
          const SizedBox(width: 12),
          const Text('Edit Profile', style: TextStyle(
            color: Colors.white, fontSize: 15,
            fontWeight: FontWeight.w800, letterSpacing: 0.3,
          )),
        ]),
      ),
    );
  }

  Widget _defaultBanner() => Container(
    color: _panel,
    child: Center(
      child: Icon(Icons.person_rounded,
          color: _muted.withOpacity(0.25), size: 100),
    ),
  );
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

// ── Info Row ──────────────────────────────────────────────────────────────────
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String   label, value;
  final Color    color;
  final bool     isLast;
  const _InfoRow({
    required this.icon, required this.label,
    required this.value, required this.color,
    this.isLast = false,
  });

  static const Color _white = Color(0xFFEEF4FF);
  static const Color _muted = Color(0xFF7A96BC);
  static const Color _cyan  = Color(0xFF18DAFF);

  @override
  Widget build(BuildContext context) => Column(children: [
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
      child: Row(children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: color.withOpacity(0.1),
            border: Border.all(color: color.withOpacity(0.22)),
          ),
          child: Icon(icon, color: color, size: 17),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(
            fontSize: 10.5, color: _muted,
            fontWeight: FontWeight.w600, letterSpacing: 0.3,
          )),
          const SizedBox(height: 3),
          Text(
            value.isNotEmpty ? value : '—',
            style: TextStyle(
              fontSize: 13.5, fontWeight: FontWeight.w700,
              color: value.isNotEmpty ? _white : _muted,
            ),
          ),
        ])),
      ]),
    ),
    if (!isLast)
      Divider(height: 1, indent: 68, endIndent: 18,
          color: _cyan.withOpacity(0.07)),
  ]);
}