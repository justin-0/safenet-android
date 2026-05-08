import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ResidentComplaintPage extends StatefulWidget {
  const ResidentComplaintPage({super.key});

  @override
  State<ResidentComplaintPage> createState() => _ResidentComplaintPageState();
}

class _ResidentComplaintPageState extends State<ResidentComplaintPage>
    with SingleTickerProviderStateMixin {

  final TextEditingController _complaintCtrl = TextEditingController();

  List   authorities = [];
  List   complaints  = [];
  String? authorityId;
  bool   _sending    = false;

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
    loadAuthorities();
    loadComplaints();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _complaintCtrl.dispose();
    super.dispose();
  }

  // ── Data ──────────────────────────────────────────────────────────────────
  Future<void> loadAuthorities() async {
    try {
      SharedPreferences sh = await SharedPreferences.getInstance();
      String url = sh.getString("url")!;
      var res = await http.get(Uri.parse("$url/resident_send_complaint/"));
      var data = json.decode(res.body);
      if (data['status'] == "ok") {
        setState(() => authorities = data['authorities']);
        _animCtrl.forward();
      }
    } catch (_) {}
  }

  Future<void> loadComplaints() async {
    try {
      SharedPreferences sh = await SharedPreferences.getInstance();
      String url = sh.getString("url")!;
      String lid = sh.getString("lid")!;
      var res = await http.post(
        Uri.parse("$url/resident_view_complaints/"),
        body: {"lid": lid},
      );
      var data = json.decode(res.body);
      if (data['status'] == "ok") setState(() => complaints = data['data']);
    } catch (_) {}
  }

  Future<void> sendComplaint() async {
    if (authorityId == null) {
      Fluttertoast.showToast(msg: "Select an authority"); return;
    }
    if (_complaintCtrl.text.trim().isEmpty) {
      Fluttertoast.showToast(msg: "Enter your complaint"); return;
    }
    setState(() => _sending = true);
    try {
      SharedPreferences sh = await SharedPreferences.getInstance();
      String url = sh.getString("url")!;
      String lid = sh.getString("lid")!;
      var res = await http.post(
        Uri.parse("$url/resident_send_complaint/"),
        body: {
          "lid":          lid,
          "authority_id": authorityId,
          "complaint":    _complaintCtrl.text,
        },
      );
      var data = json.decode(res.body);
      if (data['status'] == "ok") {
        Fluttertoast.showToast(msg: "Complaint Sent");
        _complaintCtrl.clear();
        setState(() => authorityId = null);
        loadComplaints();
      }
    } catch (_) { Fluttertoast.showToast(msg: 'Network error'); }
    setState(() => _sending = false);
  }

  // ── Status helpers ────────────────────────────────────────────────────────
  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'resolved':  return _teal;
      case 'rejected':  return _red;
      case 'pending':   return _amber;
      default:          return _muted;
    }
  }

  IconData _statusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'resolved':  return Icons.check_circle_rounded;
      case 'rejected':  return Icons.cancel_rounded;
      case 'pending':   return Icons.hourglass_top_rounded;
      default:          return Icons.circle_outlined;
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
        Positioned(top: -60, right: -50,
            child: _GlowOrb(size: 280, color: _blue.withOpacity(0.13))),
        Positioned(bottom: 80, left: -60,
            child: _GlowOrb(size: 220, color: _teal.withOpacity(0.08))),

        SafeArea(child: Column(children: [
          _buildAppBar(context),
          Expanded(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

                    // ── Submit Form ───────────────────────────────────────
                    _buildSectionHeader('Submit Complaint', Icons.report_outlined, _red),
                    const SizedBox(height: 12),
                    _buildFormCard(),
                    const SizedBox(height: 10),
                    _buildSendButton(),
                    const SizedBox(height: 28),

                    // ── My Complaints ─────────────────────────────────────
                    _buildSectionHeader('My Complaints', Icons.list_alt_rounded, _cyan),
                    const SizedBox(height: 14),

                    complaints.isEmpty
                        ? _buildEmptyComplaints()
                        : ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: complaints.length,
                      itemBuilder: (_, i) => _buildComplaintCard(complaints[i]),
                    ),
                  ]),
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
          child: const Icon(Icons.report_rounded, size: 17, color: Colors.white),
        ),
        const SizedBox(width: 10),
        RichText(text: const TextSpan(children: [
          TextSpan(text: 'My ', style: TextStyle(
              fontSize: 17, fontWeight: FontWeight.w900, color: _white, letterSpacing: -0.5)),
          TextSpan(text: 'Complaints', style: TextStyle(
              fontSize: 17, fontWeight: FontWeight.w900, color: _cyan, letterSpacing: -0.5)),
        ])),
        const Spacer(),
        if (complaints.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
            decoration: BoxDecoration(
              color: _cyan.withOpacity(0.1),
              borderRadius: BorderRadius.circular(100),
              border: Border.all(color: _cyan.withOpacity(0.25)),
            ),
            child: Text('${complaints.length}', style: const TextStyle(
              color: _cyan, fontSize: 12, fontWeight: FontWeight.w800,
            )),
          ),
      ]),
    );
  }

  // ── Section Header ────────────────────────────────────────────────────────
  Widget _buildSectionHeader(String label, IconData icon, Color color) {
    return Row(children: [
      Container(
        width: 26, height: 26,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: color.withOpacity(0.1),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Icon(icon, size: 13, color: color),
      ),
      const SizedBox(width: 9),
      Text(label, style: TextStyle(
          fontSize: 13, fontWeight: FontWeight.w800, color: color)),
      const SizedBox(width: 10),
      Expanded(child: Container(
        height: 1,
        decoration: BoxDecoration(
          gradient: LinearGradient(
              colors: [color.withOpacity(0.25), Colors.transparent]),
        ),
      )),
    ]);
  }

  // ── Form Card ─────────────────────────────────────────────────────────────
  Widget _buildFormCard() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: _panel.withOpacity(0.85),
        border: Border.all(color: _cyan.withOpacity(0.1)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 16)],
      ),
      child: Column(children: [

        // ── Authority Dropdown ────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
          child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Container(
              width: 34, height: 34,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(9),
                color: _red.withOpacity(0.1),
                border: Border.all(color: _red.withOpacity(0.22)),
              ),
              child: const Icon(Icons.account_balance_rounded, color: _red, size: 16),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: authorityId,
                  hint: Text('Select Authority',
                      style: TextStyle(color: _muted.withOpacity(0.7), fontSize: 13)),
                  dropdownColor: const Color(0xFF0D1F3C),
                  icon: Icon(Icons.expand_more_rounded,
                      color: _red.withOpacity(0.6), size: 20),
                  isExpanded: true,
                  style: const TextStyle(
                      color: _white, fontSize: 13.5, fontWeight: FontWeight.w600),
                  items: authorities.map<DropdownMenuItem<String>>((e) {
                    return DropdownMenuItem<String>(
                      value: e['id'].toString(),
                      child: Text(e['name']),
                    );
                  }).toList(),
                  onChanged: (v) => setState(() => authorityId = v),
                ),
              ),
            ),
          ]),
        ),

        Divider(height: 1, indent: 60, endIndent: 14,
            color: _cyan.withOpacity(0.07)),

        // ── Complaint Field ───────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Container(
                width: 34, height: 34,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(9),
                  color: _cyan.withOpacity(0.1),
                  border: Border.all(color: _cyan.withOpacity(0.22)),
                ),
                child: const Icon(Icons.edit_note_rounded, color: _cyan, size: 16),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _complaintCtrl,
                maxLines: 4,
                style: const TextStyle(
                    color: _white, fontSize: 13.5, fontWeight: FontWeight.w500),
                decoration: InputDecoration(
                  labelText: 'Describe your complaint',
                  labelStyle: TextStyle(
                      color: _muted.withOpacity(0.8), fontSize: 12),
                  hintText: 'Provide as much detail as possible...',
                  hintStyle: TextStyle(
                      color: _muted.withOpacity(0.3), fontSize: 12.5),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                ),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  // ── Send Button ───────────────────────────────────────────────────────────
  Widget _buildSendButton() {
    return GestureDetector(
      onTap: _sending ? null : sendComplaint,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 17),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            colors: _sending
                ? [_muted.withOpacity(0.3), _muted.withOpacity(0.2)]
                : [_blue, _cyan],
            begin: Alignment.centerLeft, end: Alignment.centerRight,
          ),
          boxShadow: _sending ? [] : [
            BoxShadow(color: _cyan.withOpacity(0.35),
                blurRadius: 24, offset: const Offset(0, 8)),
            BoxShadow(color: _blue.withOpacity(0.2),
                blurRadius: 40, spreadRadius: 2),
          ],
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          if (_sending)
            const SizedBox(width: 20, height: 20,
                child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 2))
          else ...[
            Container(
              width: 32, height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.18),
              ),
              child: const Icon(Icons.send_rounded, color: Colors.white, size: 15),
            ),
            const SizedBox(width: 12),
            const Text('Send Complaint', style: TextStyle(
              color: Colors.white, fontSize: 15,
              fontWeight: FontWeight.w800, letterSpacing: 0.3,
            )),
          ],
        ]),
      ),
    );
  }

  // ── Complaint Card ────────────────────────────────────────────────────────
  Widget _buildComplaintCard(Map item) {
    final status    = item['status'] ?? 'pending';
    final statusClr = _statusColor(status);
    final hasReply  = item['reply'] != null && item['reply'].toString().trim().isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: _panel.withOpacity(0.88),
        border: Border.all(color: statusClr.withOpacity(0.15)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 16),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

        // Top accent bar
        Container(
          height: 3,
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            gradient: LinearGradient(
              colors: [statusClr.withOpacity(0.7), statusClr.withOpacity(0.1)],
            ),
          ),
        ),

        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

            // Status + date row
            Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: statusClr.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(color: statusClr.withOpacity(0.3)),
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
              const Spacer(),
              Row(children: [
                Icon(Icons.calendar_today_rounded,
                    color: _muted.withOpacity(0.5), size: 11),
                const SizedBox(width: 5),
                Text(item['date'] ?? '', style: TextStyle(
                  fontSize: 11, color: _muted.withOpacity(0.6),
                  fontWeight: FontWeight.w500,
                )),
              ]),
            ]),

            const SizedBox(height: 12),

            // Complaint text
            Text(
              item['complaint'] ?? '',
              style: const TextStyle(
                fontSize: 13.5, fontWeight: FontWeight.w600,
                color: _white, height: 1.45,
              ),
            ),

            const SizedBox(height: 12),

            // Authority row
            _infoRow(
              Icons.account_balance_rounded, _red,
              item['authority'] ?? '',
              label: 'Authority',
            ),

            // Reply section
            if (hasReply) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: _teal.withOpacity(0.05),
                  border: Border.all(color: _teal.withOpacity(0.2)),
                ),
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 28, height: 28,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: _teal.withOpacity(0.1),
                          border: Border.all(color: _teal.withOpacity(0.25)),
                        ),
                        child: const Icon(Icons.reply_rounded,
                            color: _teal, size: 14),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Authority Reply', style: TextStyle(
                            fontSize: 10.5, color: _teal,
                            fontWeight: FontWeight.w700, letterSpacing: 0.2,
                          )),
                          const SizedBox(height: 4),
                          Text(item['reply'], style: TextStyle(
                            fontSize: 12.5,
                            color: _white.withOpacity(0.8),
                            height: 1.4,
                          )),
                        ],
                      )),
                    ]),
              ),
            ] else ...[
              const SizedBox(height: 10),
              Row(children: [
                Icon(Icons.hourglass_top_rounded,
                    color: _muted.withOpacity(0.4), size: 13),
                const SizedBox(width: 6),
                Text('No reply yet', style: TextStyle(
                  fontSize: 12, color: _muted.withOpacity(0.5),
                  fontStyle: FontStyle.italic,
                )),
              ]),
            ],

          ]),
        ),
      ]),
    );
  }

  Widget _infoRow(IconData icon, Color color, String value,
      {String? label}) {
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
      if (label != null) ...[
        Text('$label: ', style: TextStyle(
          fontSize: 12, color: _muted.withOpacity(0.65),
          fontWeight: FontWeight.w600,
        )),
      ],
      Expanded(child: Text(value, style: const TextStyle(
        fontSize: 12.5, color: _white, fontWeight: FontWeight.w600,
      ), overflow: TextOverflow.ellipsis)),
    ]);
  }

  // ── Empty State ───────────────────────────────────────────────────────────
  Widget _buildEmptyComplaints() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: _panel.withOpacity(0.5),
        border: Border.all(color: _cyan.withOpacity(0.08)),
      ),
      child: Column(children: [
        Container(
          width: 60, height: 60,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _cyan.withOpacity(0.07),
            border: Border.all(color: _cyan.withOpacity(0.15)),
          ),
          child: const Icon(Icons.inbox_rounded, color: _cyan, size: 28),
        ),
        const SizedBox(height: 14),
        const Text('No Complaints Yet', style: TextStyle(
          fontSize: 15, fontWeight: FontWeight.w800, color: _white,
        )),
        const SizedBox(height: 6),
        Text(
          'Your submitted complaints will appear here.',
          style: TextStyle(
              fontSize: 12.5, color: _muted.withOpacity(0.6)),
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