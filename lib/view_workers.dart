import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ResidentWorkersPage extends StatefulWidget {
  const ResidentWorkersPage({super.key});

  @override
  State<ResidentWorkersPage> createState() => _ResidentWorkersPageState();
}

class _ResidentWorkersPageState extends State<ResidentWorkersPage>
    with SingleTickerProviderStateMixin {

  List   workers      = [];
  List   _filtered    = [];
  String url          = '';
  bool   _loading     = true;

  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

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
    loadWorkers();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> loadWorkers() async {
    setState(() => _loading = true);
    try {
      SharedPreferences sh = await SharedPreferences.getInstance();
      url = sh.getString("url")!;
      String lid = sh.getString("lid")!;

      var res = await http.post(
        Uri.parse("$url/resident_view_workers/"),
        body: {"lid": lid},
      );

      var jsondata = json.decode(res.body);

      if (jsondata['status'] == "ok") {
        List temp = jsondata['data'];
        for (int i = 0; i < temp.length; i++) {
          if (temp[i]['photo'] != null &&
              temp[i]['photo'] != "" &&
              !temp[i]['photo'].startsWith("http")) {
            temp[i]['photo'] = url + temp[i]['photo'];
          }
        }
        setState(() {
          workers   = temp;
          _filtered = temp;
          _loading  = false;
        });
        _animCtrl.forward();
      } else {
        setState(() => _loading = false);
      }
    } catch (_) {
      setState(() => _loading = false);
      Fluttertoast.showToast(msg: 'Failed to load workers');
    }
  }

  Future<void> sendRequest(String workerId) async {
    try {
      SharedPreferences sh = await SharedPreferences.getInstance();
      String url = sh.getString("url")!;
      String lid = sh.getString("lid")!;

      var res = await http.post(
        Uri.parse("$url/resident_send_worker_request/"),
        body: {"lid": lid, "worker_id": workerId},
      );

      var jsondata = json.decode(res.body);

      if (jsondata['status'] == "ok") {
        Fluttertoast.showToast(msg: "Request Sent");
        loadWorkers();
      } else if (jsondata['status'] == "already_requested") {
        Fluttertoast.showToast(msg: "Request Already Pending");
      }
    } catch (_) {
      Fluttertoast.showToast(msg: 'Network error');
    }
  }

  // ── Search ────────────────────────────────────────────────────────────────
  void _onSearch(String query) {
    setState(() {
      _searchQuery = query.trim().toLowerCase();
      if (_searchQuery.isEmpty) {
        _filtered = workers;
      } else {
        _filtered = workers.where((w) {
          final name     = (w['name']     ?? '').toLowerCase();
          final category = (w['category'] ?? '').toLowerCase();
          final phone    = (w['phone']    ?? '').toLowerCase();
          final address  = (w['address']  ?? '').toLowerCase();
          return name.contains(_searchQuery)     ||
              category.contains(_searchQuery) ||
              phone.contains(_searchQuery)    ||
              address.contains(_searchQuery);
        }).toList();
      }
    });
  }

  void _clearSearch() {
    _searchCtrl.clear();
    _onSearch('');
  }

  // ── Status helpers ────────────────────────────────────────────────────────
  Color _statusColor(String status) {
    switch (status) {
      case 'accepted':    return _teal;
      case 'rejected':    return _red;
      case 'pending':     return _amber;
      default:            return _muted;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'not_requested': return 'Available';
      case 'pending':       return 'Pending';
      case 'accepted':      return 'Accepted';
      case 'rejected':      return 'Rejected';
      default:              return status;
    }
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'accepted':    return Icons.check_circle_rounded;
      case 'rejected':    return Icons.cancel_rounded;
      case 'pending':     return Icons.hourglass_top_rounded;
      default:            return Icons.circle_outlined;
    }
  }

  bool _canRequest(String status) =>
      status == 'not_requested' || status == 'accepted' || status == 'rejected';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _navy,
      body: Stack(children: [
        // Background gradient
        Positioned.fill(
          child: const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF040D1C), Color(0xFF061428), Color(0xFF071830)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ),
        // Grid
        Positioned.fill(child: CustomPaint(painter: _GridPainter())),
        // Glow orbs
        Positioned(top: -60, right: -50,
            child: _GlowOrb(size: 300, color: _blue.withOpacity(0.14))),
        Positioned(bottom: 80, left: -60,
            child: _GlowOrb(size: 240, color: _teal.withOpacity(0.08))),

        SafeArea(
          child: Column(children: [
            _buildAppBar(context),
            if (!_loading) _buildSearchBar(),
            if (!_loading && _searchQuery.isNotEmpty) _buildResultSummary(),
            Expanded(
              child: _loading
                  ? Center(
                  child: CircularProgressIndicator(
                      color: _cyan, strokeWidth: 2))
                  : _filtered.isEmpty
                  ? _buildEmptyState()
                  : FadeTransition(
                opacity: _fadeAnim,
                child: SlideTransition(
                  position: _slideAnim,
                  child: ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
                    itemCount: _filtered.length,
                    itemBuilder: (context, index) =>
                        _buildWorkerCard(_filtered[index]),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  // ── Search Bar ────────────────────────────────────────────────────────────
  Widget _buildSearchBar() {
    final hasText = _searchQuery.isNotEmpty;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: _panel.withOpacity(0.9),
        border: Border.all(
          color: hasText ? _cyan.withOpacity(0.4) : _cyan.withOpacity(0.1),
          width: hasText ? 1.5 : 1,
        ),
        boxShadow: hasText
            ? [BoxShadow(color: _cyan.withOpacity(0.08), blurRadius: 16)]
            : [],
      ),
      child: Row(children: [
        const SizedBox(width: 14),
        Container(
          width: 32, height: 32,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            color: _cyan.withOpacity(0.1),
            border: Border.all(color: _cyan.withOpacity(0.2)),
          ),
          child: const Icon(Icons.search_rounded, color: _cyan, size: 16),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: TextField(
            controller: _searchCtrl,
            onChanged: _onSearch,
            style: const TextStyle(
                color: _white, fontSize: 13.5, fontWeight: FontWeight.w500),
            decoration: InputDecoration(
              hintText: 'Search by category, name, address...',
              hintStyle: TextStyle(
                  color: _muted.withOpacity(0.45), fontSize: 13),
              border: InputBorder.none,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
        if (hasText)
          GestureDetector(
            onTap: _clearSearch,
            child: Container(
              width: 30, height: 30,
              margin: const EdgeInsets.only(right: 10),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _muted.withOpacity(0.12),
              ),
              child: Icon(Icons.close_rounded,
                  color: _muted.withOpacity(0.7), size: 15),
            ),
          )
        else
          const SizedBox(width: 14),
      ]),
    );
  }

  // ── Result Summary ────────────────────────────────────────────────────────
  Widget _buildResultSummary() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 16, 0),
      child: Row(children: [
        Container(
          width: 22, height: 22,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            color: _cyan.withOpacity(0.1),
          ),
          child: const Icon(Icons.filter_list_rounded,
              color: _cyan, size: 12),
        ),
        const SizedBox(width: 8),
        RichText(text: TextSpan(children: [
          TextSpan(
            text: '${_filtered.length} ',
            style: const TextStyle(
                fontSize: 12, fontWeight: FontWeight.w800, color: _cyan),
          ),
          TextSpan(
            text: _filtered.length == 1 ? 'result' : 'results',
            style: TextStyle(fontSize: 12, color: _muted.withOpacity(0.7)),
          ),
          TextSpan(
            text: ' for  "',
            style: TextStyle(fontSize: 12, color: _muted.withOpacity(0.7)),
          ),
          TextSpan(
            text: _searchQuery,
            style: const TextStyle(
                fontSize: 12, fontWeight: FontWeight.w700, color: _amber),
          ),
          TextSpan(
            text: '"',
            style: TextStyle(fontSize: 12, color: _muted.withOpacity(0.7)),
          ),
        ])),
      ]),
    );
  }

  // ── Highlight helper ──────────────────────────────────────────────────────
  Widget _highlightText(
      String text,
      String query, {
        required Color baseColor,
        required Color highlightColor,
        double fontSize = 13,
        FontWeight fontWeight = FontWeight.w500,
      }) {
    if (query.isEmpty || !text.toLowerCase().contains(query)) {
      return Text(
        text,
        style: TextStyle(
          fontSize: fontSize, color: baseColor, fontWeight: fontWeight,
          letterSpacing: fontSize >= 16 ? -0.4 : 0,
        ),
        overflow: TextOverflow.ellipsis,
      );
    }
    final lowerText = text.toLowerCase();
    final List<TextSpan> spans = [];
    int start = 0;
    while (start < text.length) {
      final idx = lowerText.indexOf(query, start);
      if (idx == -1) {
        spans.add(TextSpan(
          text: text.substring(start),
          style: TextStyle(color: baseColor, fontWeight: fontWeight),
        ));
        break;
      }
      if (idx > start) {
        spans.add(TextSpan(
          text: text.substring(start, idx),
          style: TextStyle(color: baseColor, fontWeight: fontWeight),
        ));
      }
      spans.add(TextSpan(
        text: text.substring(idx, idx + query.length),
        style: TextStyle(
          color: highlightColor,
          fontWeight: FontWeight.w900,
          backgroundColor: highlightColor.withOpacity(0.12),
        ),
      ));
      start = idx + query.length;
    }
    return RichText(
      overflow: TextOverflow.ellipsis,
      text: TextSpan(
        style: TextStyle(
            fontSize: fontSize,
            letterSpacing: fontSize >= 16 ? -0.4 : 0),
        children: spans,
      ),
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
            child: const Icon(Icons.arrow_back_ios_new_rounded,
                color: _cyan, size: 17),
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
          child: const Icon(Icons.construction_rounded,
              size: 17, color: Colors.white),
        ),
        const SizedBox(width: 10),
        RichText(
          text: const TextSpan(children: [
            TextSpan(
              text: 'Service ',
              style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: _white,
                  letterSpacing: -0.5),
            ),
            TextSpan(
              text: 'Workers',
              style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: _cyan,
                  letterSpacing: -0.5),
            ),
          ]),
        ),
        const Spacer(),
        // Worker count badge
        if (!_loading && workers.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
            decoration: BoxDecoration(
              color: _cyan.withOpacity(0.1),
              borderRadius: BorderRadius.circular(100),
              border: Border.all(color: _cyan.withOpacity(0.25)),
            ),
            child: Text(
              '${workers.length}',
              style: const TextStyle(
                  color: _cyan, fontSize: 12, fontWeight: FontWeight.w800),
            ),
          ),
      ]),
    );
  }

  // ── Worker Card ───────────────────────────────────────────────────────────
  Widget _buildWorkerCard(Map w) {
    final status     = w['status'] ?? 'not_requested';
    final statusClr  = _statusColor(status);
    final hasPhoto   = w['photo'] != null && w['photo'] != '';
    final category   = w['category'] ?? '';
    final catMatches = _searchQuery.isNotEmpty &&
        category.toLowerCase().contains(_searchQuery);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: _panel.withOpacity(0.9),
        border: Border.all(color: _cyan.withOpacity(0.1)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.25), blurRadius: 20),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Photo / header ───────────────────────────────────────────────
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            child: Stack(children: [
              // Photo or placeholder
              SizedBox(
                height: hasPhoto ? 170 : 72,
                width: double.infinity,
                child: hasPhoto
                    ? Image.network(
                  w['photo'],
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _photoPlaceholder(),
                )
                    : _photoPlaceholder(),
              ),

              // Bottom gradient
              if (hasPhoto)
                Positioned(
                  bottom: 0, left: 0, right: 0,
                  child: Container(
                    height: 80,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.transparent, _panel.withOpacity(0.95)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ),

              // Status badge (top-right)
              Positioned(
                top: 12, right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.55),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(
                        color: statusClr.withOpacity(0.55), width: 1.2),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(_statusIcon(status),
                        color: statusClr, size: 11),
                    const SizedBox(width: 5),
                    Text(
                      _statusLabel(status),
                      style: TextStyle(
                          color: statusClr,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800),
                    ),
                  ]),
                ),
              ),

              // Category chip (top-left) — glows cyan when matched
              Positioned(
                top: 12, left: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.55),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(
                      color: catMatches
                          ? _cyan.withOpacity(0.7)
                          : _amber.withOpacity(0.4),
                      width: catMatches ? 1.5 : 1,
                    ),
                    boxShadow: catMatches
                        ? [BoxShadow(color: _cyan.withOpacity(0.25), blurRadius: 8)]
                        : [],
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.work_outline_rounded,
                        color: catMatches ? _cyan : _amber, size: 11),
                    const SizedBox(width: 5),
                    _highlightText(
                      category, _searchQuery,
                      baseColor: _amber,
                      highlightColor: _cyan,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ]),
                ),
              ),
            ]),
          ),

          // ── Details ──────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Name with highlight
                _highlightText(
                  w['name'] ?? '', _searchQuery,
                  baseColor: _white,
                  highlightColor: _cyan,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
                const SizedBox(height: 12),

                // Info rows
                _infoRow(Icons.phone_rounded,       _cyan,  w['phone']   ?? ''),
                const SizedBox(height: 8),
                _infoRow(Icons.email_rounded,        _teal,  w['email']   ?? ''),
                const SizedBox(height: 8),
                _infoRow(Icons.location_on_rounded,  _muted, w['address'] ?? ''),

                const SizedBox(height: 16),

                // Divider
                Container(
                  height: 1,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [
                      Colors.transparent,
                      _cyan.withOpacity(0.2),
                      Colors.transparent,
                    ]),
                  ),
                ),
                const SizedBox(height: 14),

                // Action button
                if (_canRequest(status))
                  _buildRequestButton(w['worker_id'].toString(), status)
                else
                  _buildPendingChip(),
              ],
            ),
          ),
        ],
      ),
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
      Expanded(
        child: Text(
          value.isNotEmpty ? value : '—',
          style: TextStyle(
            fontSize: 12.5,
            color: value.isNotEmpty ? _white.withOpacity(0.85) : _muted,
            fontWeight: FontWeight.w500,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ),
    ]);
  }

  Widget _buildRequestButton(String workerId, String status) {
    final isReRequest = status == 'accepted' || status == 'rejected';
    return GestureDetector(
      onTap: () => sendRequest(workerId),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: LinearGradient(
            colors: isReRequest
                ? [_amber.withOpacity(0.8), const Color(0xFFCC8800)]
                : [_blue, _cyan],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          boxShadow: [
            BoxShadow(
              color: (isReRequest ? _amber : _cyan).withOpacity(0.3),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: 28, height: 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.18),
            ),
            child: Icon(
              isReRequest
                  ? Icons.refresh_rounded
                  : Icons.send_rounded,
              color: Colors.white,
              size: 14,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            isReRequest ? 'Send New Request' : 'Send Request',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildPendingChip() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 13),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: _amber.withOpacity(0.06),
        border: Border.all(color: _amber.withOpacity(0.3)),
      ),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.hourglass_top_rounded, color: _amber, size: 15),
        const SizedBox(width: 8),
        const Text(
          'Request Pending',
          style: TextStyle(
            color: _amber,
            fontSize: 13,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3,
          ),
        ),
      ]),
    );
  }

  // ── Empty state ───────────────────────────────────────────────────────────
  Widget _buildEmptyState() {
    final isSearchEmpty = _searchQuery.isNotEmpty;
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 80, height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: (isSearchEmpty ? _amber : _cyan).withOpacity(0.07),
            border: Border.all(
                color: (isSearchEmpty ? _amber : _cyan).withOpacity(0.2)),
          ),
          child: Icon(
              isSearchEmpty
                  ? Icons.search_off_rounded
                  : Icons.construction_rounded,
              color: isSearchEmpty ? _amber : _cyan, size: 36),
        ),
        const SizedBox(height: 18),
        Text(
          isSearchEmpty ? 'No Results Found' : 'No Workers Found',
          style: const TextStyle(
              fontSize: 17, fontWeight: FontWeight.w800, color: _white),
        ),
        const SizedBox(height: 8),
        Text(
          isSearchEmpty
              ? 'No workers match "$_searchQuery".\nTry a different category or name.'
              : 'There are no service workers available\nin your community right now.',
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 13, color: _muted.withOpacity(0.7), height: 1.5),
        ),
        if (isSearchEmpty) ...[
          const SizedBox(height: 16),
          GestureDetector(
            onTap: _clearSearch,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(100),
                color: _amber.withOpacity(0.08),
                border: Border.all(color: _amber.withOpacity(0.3)),
              ),
              child: const Text('Clear Search', style: TextStyle(
                color: _amber, fontSize: 12.5, fontWeight: FontWeight.w700,
              )),
            ),
          ),
        ],
      ]),
    );
  }

  Widget _photoPlaceholder() => Container(
    color: _deep,
    child: Center(
      child: Icon(Icons.person_rounded,
          color: _muted.withOpacity(0.25), size: 56),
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
  final Color color;
  const _GlowOrb({required this.size, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(
        colors: [color, Colors.transparent],
        stops: const [0.0, 0.65],
      ),
    ),
  );
}