import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'resident_edit_familymember.dart';

class ResidentViewFamilyMembers extends StatefulWidget {
  const ResidentViewFamilyMembers({super.key});
  @override
  State<ResidentViewFamilyMembers> createState() => _ResidentViewFamilyMembersState();
}

class _ResidentViewFamilyMembersState extends State<ResidentViewFamilyMembers>
    with SingleTickerProviderStateMixin {

  List   members = [];
  String url     = '';
  bool   _loading = true;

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
    _animCtrl  = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim  = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
    loadMembers();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  // ── Load ──────────────────────────────────────────────────────────────────
  Future<void> loadMembers() async {
    setState(() => _loading = true);
    SharedPreferences sh = await SharedPreferences.getInstance();
    url = sh.getString('url')!;
    String lid = sh.getString('lid')!;
    try {
      final res = await http.post(
        Uri.parse('$url/resident_view_familymembers/'),
        body: {'lid': lid},
      );
      var data = jsonDecode(res.body);
      if (data['status'] == 'ok') {
        List temp = data['data'];
        for (int i = 0; i < temp.length; i++) {
          if (temp[i]['photo1'] != null && !temp[i]['photo1'].toString().startsWith('http')) {
            temp[i]['photo1'] = url + temp[i]['photo1'];
          }
        }
        setState(() { members = temp; _loading = false; });
        _animCtrl.reset();
        _animCtrl.forward();
      }
    } catch (_) { setState(() => _loading = false); }
  }

  // ── Delete ────────────────────────────────────────────────────────────────
  Future<void> deleteMember(String fid, String name) async {
    final confirmed = await _showDeleteDialog(name);
    if (!confirmed) return;
    SharedPreferences sh = await SharedPreferences.getInstance();
    String u = sh.getString('url')!;
    await http.post(Uri.parse('$u/resident_delete_familymember/'), body: {'fid': fid});
    loadMembers();
  }

  Future<bool> _showDeleteDialog(String name) async {
    return await showDialog<bool>(
      context: context,
      barrierColor: Colors.black87,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(26),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(
              colors: [Color(0xFF0E1E3C), Color(0xFF071528)],
              begin: Alignment.topLeft, end: Alignment.bottomRight,
            ),
            border: Border.all(color: _red.withOpacity(0.35), width: 1.5),
            boxShadow: [BoxShadow(color: _red.withOpacity(0.18), blurRadius: 40)],
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 56, height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _red.withOpacity(0.1),
                border: Border.all(color: _red.withOpacity(0.35)),
              ),
              child: const Icon(Icons.delete_rounded, color: _red, size: 26),
            ),
            const SizedBox(height: 16),
            const Text('Remove Member', style: TextStyle(
              fontSize: 17, fontWeight: FontWeight.w900, color: _white,
            )),
            const SizedBox(height: 8),
            Text(
              'Remove $name from your family list?',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12.5, color: _muted, height: 1.5),
            ),
            const SizedBox(height: 22),
            Row(children: [
              Expanded(child: GestureDetector(
                onTap: () => Navigator.pop(context, false),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: _panel,
                    border: Border.all(color: _muted.withOpacity(0.2)),
                  ),
                  child: const Center(child: Text('Cancel', style: TextStyle(
                    color: _muted, fontWeight: FontWeight.w700, fontSize: 13,
                  ))),
                ),
              )),
              const SizedBox(width: 10),
              Expanded(child: GestureDetector(
                onTap: () => Navigator.pop(context, true),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: _red.withOpacity(0.12),
                    border: Border.all(color: _red.withOpacity(0.4)),
                  ),
                  child: const Center(child: Text('Remove', style: TextStyle(
                    color: _red, fontWeight: FontWeight.w800, fontSize: 13,
                  ))),
                ),
              )),
            ]),
          ]),
        ),
      ),
    ) ?? false;
  }

  // ── Photo popup ───────────────────────────────────────────────────────────
  void _showPhotoPopup(String photoUrl, String name, String relation) {
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          // Close
          Align(
            alignment: Alignment.topRight,
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _panel.withOpacity(0.9),
                  border: Border.all(color: _cyan.withOpacity(0.3)),
                ),
                child: const Icon(Icons.close_rounded, color: _white, size: 18),
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Photo
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: _cyan.withOpacity(0.5), width: 3),
              boxShadow: [BoxShadow(color: _cyan.withOpacity(0.3), blurRadius: 32, spreadRadius: 4)],
            ),
            child: ClipOval(
              child: photoUrl.isNotEmpty
                  ? Image.network(photoUrl, width: 240, height: 240, fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _defaultAvatarLarge())
                  : _defaultAvatarLarge(),
            ),
          ),
          const SizedBox(height: 16),
          Text(name, style: const TextStyle(
            color: _white, fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -0.3,
          )),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: _teal.withOpacity(0.08),
              borderRadius: BorderRadius.circular(100),
              border: Border.all(color: _teal.withOpacity(0.25)),
            ),
            child: Text(relation, style: const TextStyle(
              color: _teal, fontSize: 12, fontWeight: FontWeight.w700,
            )),
          ),
        ]),
      ),
    );
  }

  Widget _defaultAvatarLarge() => Container(
    width: 240, height: 240, color: _panel,
    child: const Icon(Icons.person_rounded, color: _muted, size: 80),
  );

  // ── BUILD ─────────────────────────────────────────────────────────────────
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
        Positioned(top: -50, right: -40,
            child: _GlowOrb(size: 260, color: _blue.withOpacity(0.13))),
        Positioned(bottom: 60, left: -50,
            child: _GlowOrb(size: 200, color: _teal.withOpacity(0.07))),

        SafeArea(child: Column(children: [
          _buildAppBar(context),
          Expanded(
            child: _loading
                ? Center(child: CircularProgressIndicator(color: _cyan, strokeWidth: 2))
                : members.isEmpty
                ? _buildEmptyState()
                : FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: ListView.builder(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
                  itemCount: members.length,
                  itemBuilder: (_, i) => _buildMemberCard(members[i], i),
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
        border: Border(bottom: BorderSide(color: _cyan.withOpacity(0.08))),
      ),
      child: Row(children: [
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            width: 42, height: 42,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: _cyan.withOpacity(0.07),
              border: Border.all(color: _cyan.withOpacity(0.18)),
            ),
            child: const Icon(Icons.arrow_back_ios_new_rounded, color: _cyan, size: 17),
          ),
        ),
        const SizedBox(width: 13),
        Container(
          width: 34, height: 34,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            gradient: const LinearGradient(colors: [_blue, _cyan]),
            boxShadow: [BoxShadow(color: _cyan.withOpacity(0.3), blurRadius: 10)],
          ),
          child: const Icon(Icons.people_rounded, size: 17, color: Colors.white),
        ),
        const SizedBox(width: 10),
        RichText(text: const TextSpan(children: [
          TextSpan(text: 'Family ', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: _white, letterSpacing: -0.5)),
          TextSpan(text: 'Members', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: _cyan, letterSpacing: -0.5)),
        ])),
        const Spacer(),
        // Count badge
        if (members.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: _cyan.withOpacity(0.1),
              borderRadius: BorderRadius.circular(100),
              border: Border.all(color: _cyan.withOpacity(0.25)),
            ),
            child: Text('${members.length}', style: const TextStyle(
              color: _cyan, fontSize: 12, fontWeight: FontWeight.w800,
            )),
          ),
      ]),
    );
  }

  // ── Member Card ───────────────────────────────────────────────────────────
  Widget _buildMemberCard(dynamic m, int index) {
    final photoUrl  = m['photo1']?.toString() ?? '';
    final name      = m['name']?.toString() ?? '';
    final relation  = m['relationship']?.toString() ?? '';
    final phone     = m['phone']?.toString() ?? '';
    final gender    = m['gender']?.toString() ?? '';
    final age       = m['age']?.toString() ?? '';
    final fid       = m['id']?.toString() ?? '';

    // alternate accent colors
    final colors = [_cyan, _teal, _amber, _cyan];
    final accent = colors[index % colors.length];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: _panel.withOpacity(0.85),
        border: Border.all(color: accent.withOpacity(0.15)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 16),
          BoxShadow(color: accent.withOpacity(0.04), blurRadius: 24),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          // ── Tappable avatar ──────────────────────────────────────────────
          GestureDetector(
            onTap: () => _showPhotoPopup(photoUrl, name, relation),
            child: Stack(alignment: Alignment.bottomRight, children: [
              Container(
                width: 62, height: 62,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: accent.withOpacity(0.5), width: 2),
                  boxShadow: [BoxShadow(color: accent.withOpacity(0.2), blurRadius: 12)],
                ),
                child: ClipOval(
                  child: photoUrl.isNotEmpty
                      ? Image.network(photoUrl, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _defaultAvatar(accent))
                      : _defaultAvatar(accent),
                ),
              ),
              // tap hint icon
              Container(
                width: 18, height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _navy,
                  border: Border.all(color: accent.withOpacity(0.4), width: 1.5),
                ),
                child: Icon(Icons.zoom_in_rounded, color: accent, size: 10),
              ),
            ]),
          ),
          const SizedBox(width: 14),

          // ── Info ─────────────────────────────────────────────────────────
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: const TextStyle(
              fontSize: 14.5, fontWeight: FontWeight.w800, color: _white,
            )),
            const SizedBox(height: 5),
            Row(children: [
              _InfoPill(label: relation, color: accent),
              const SizedBox(width: 6),
              if (gender.isNotEmpty) _InfoPill(label: gender, color: _muted),
              if (age.isNotEmpty) ...[
                const SizedBox(width: 6),
                _InfoPill(label: 'Age $age', color: _amber),
              ],
            ]),
            const SizedBox(height: 6),
            Row(children: [
              Icon(Icons.phone_rounded, color: _muted, size: 12),
              const SizedBox(width: 4),
              Text(phone, style: const TextStyle(
                fontSize: 12, color: _muted, fontWeight: FontWeight.w600,
              )),
            ]),
          ])),

          // ── Actions ───────────────────────────────────────────────────────
          Column(mainAxisSize: MainAxisSize.min, children: [
            _ActionBtn(
              icon: Icons.edit_rounded,
              color: _cyan,
              onTap: () {
                Navigator.push(context, MaterialPageRoute(
                  builder: (_) => ResidentEditFamilyMember(
                    fid:      fid,
                    name:     name,
                    gender:   gender,
                    age:      age,
                    relation: relation,
                    phone:    phone,
                    photo:    photoUrl,
                  ),
                )).then((_) => loadMembers());
              },
            ),
            const SizedBox(height: 8),
            _ActionBtn(
              icon: Icons.delete_rounded,
              color: _red,
              onTap: () => deleteMember(fid, name),
            ),
          ]),
        ]),
      ),
    );
  }

  Widget _defaultAvatar(Color accent) => Container(
    color: _panel,
    child: Icon(Icons.person_rounded, color: accent.withOpacity(0.4), size: 30),
  );

  // ── Empty State ───────────────────────────────────────────────────────────
  Widget _buildEmptyState() {
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 80, height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _cyan.withOpacity(0.08),
            border: Border.all(color: _cyan.withOpacity(0.2)),
          ),
          child: const Icon(Icons.people_outline_rounded, color: _cyan, size: 38),
        ),
        const SizedBox(height: 18),
        const Text('No Family Members', style: TextStyle(
          fontSize: 17, fontWeight: FontWeight.w800, color: _white,
        )),
        const SizedBox(height: 6),
        const Text('Add members to get started', style: TextStyle(
          fontSize: 13, color: _muted,
        )),
      ]),
    );
  }
}

// ── Small widgets ─────────────────────────────────────────────────────────────
class _InfoPill extends StatelessWidget {
  final String label;
  final Color  color;
  const _InfoPill({required this.label, required this.color});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withOpacity(0.08),
      borderRadius: BorderRadius.circular(100),
      border: Border.all(color: color.withOpacity(0.22)),
    ),
    child: Text(label, style: TextStyle(
      fontSize: 10, color: color, fontWeight: FontWeight.w700,
    )),
  );
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final Color    color;
  final VoidCallback onTap;
  const _ActionBtn({required this.icon, required this.color, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 34, height: 34,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: color.withOpacity(0.1),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Icon(icon, color: color, size: 16),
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
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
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