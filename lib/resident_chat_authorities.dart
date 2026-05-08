import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'resident_chat_page.dart';

class ResidentChatAuthorities extends StatefulWidget {
  const ResidentChatAuthorities({super.key});

  @override
  State<ResidentChatAuthorities> createState() => _ResidentChatAuthoritiesState();
}

class _ResidentChatAuthoritiesState extends State<ResidentChatAuthorities>
    with SingleTickerProviderStateMixin {

  List   authorities = [];
  Timer? _timer;

  // ── Palette ───────────────────────────────────────────────────────────────
  static const Color _navy  = Color(0xFF040D1C);
  static const Color _deep  = Color(0xFF071528);
  static const Color _panel = Color(0xFF0A1A34);
  static const Color _blue  = Color(0xFF1166FF);
  static const Color _cyan  = Color(0xFF18DAFF);
  static const Color _teal  = Color(0xFF00F0C8);
  static const Color _white = Color(0xFFEEF4FF);
  static const Color _muted = Color(0xFF7A96BC);

  late AnimationController _animCtrl;
  late Animation<double>   _fadeAnim;
  late Animation<Offset>   _slideAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl  = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
    _fadeAnim  = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));

    loadAuthorities();
    _timer = Timer.periodic(
        const Duration(seconds: 5), (_) => loadAuthorities());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _animCtrl.dispose();
    super.dispose();
  }

  Future<void> loadAuthorities() async {
    try {
      SharedPreferences sh = await SharedPreferences.getInstance();
      String url = sh.getString('url')!;
      String lid = sh.getString('lid')!;

      String query = '$url/resident_view_authorities/?lid=$lid';
      for (var a in authorities) {
        int lastSeen = sh.getInt('last_seen_${a['id']}') ?? 0;
        query += '&last_seen_${a['id']}=$lastSeen';
      }

      var response = await http.get(Uri.parse(query));
      var jsonData = json.decode(response.body);

      if (jsonData['status'] == 'ok') {
        setState(() {
          authorities = jsonData['data'];
          if (authorities.isNotEmpty && !_animCtrl.isCompleted) {
            _animCtrl.forward();
          }
        });
      }
    } catch (_) {}
  }

  // ── FIX: open chat and immediately zero the badge on return ───────────────
  Future<void> _openChat(dynamic item) async {
    final String authorityId = item['id'].toString();
    final String name        = item['name'] ?? '';

    // Navigate and wait for the latestSeenId returned by ResidentChatPage
    final int? latestSeenId = await Navigator.push<int>(
      context,
      MaterialPageRoute(
        builder: (_) => ResidentChatPage(
          authorityId:   authorityId,
          authorityName: name,
        ),
      ),
    );

    // ── FIX: if chat page returned a seen id, update SharedPreferences
    //         and zero the unread count in-place immediately — no waiting
    //         for the next 5-second poll ────────────────────────────────────
    if (latestSeenId != null && latestSeenId > 0) {
      final SharedPreferences sh = await SharedPreferences.getInstance();
      await sh.setInt('last_seen_$authorityId', latestSeenId);

      // Zero the unread count in the local list instantly
      setState(() {
        for (var a in authorities) {
          if (a['id'].toString() == authorityId) {
            a['unread'] = 0;
            break;
          }
        }
      });
    }

    // Then do a fresh server fetch in background to sync everything
    loadAuthorities();
  }

  // ── WhatsApp-style tile ───────────────────────────────────────────────────
  Widget _buildAuthorityTile(dynamic item, int index) {
    final String photo   = item['photo']       ?? '';
    final int    unread  = item['unread']       ?? 0;
    final String name    = item['name']         ?? '';
    final String preview = item['last_message'] ?? 'Tap to start a conversation';
    final String time    = item['last_time']    ?? '';
    final bool   hasMsg  = unread > 0;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 350 + (index * 60)),
      curve: Curves.easeOut,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
            offset: Offset(0, 18 * (1 - value)), child: child),
      ),
      child: GestureDetector(
        onTap: () => _openChat(item),   // ← uses _openChat instead of inline Navigator
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: hasMsg
                ? _cyan.withOpacity(0.05)
                : _panel.withOpacity(0.75),
            border: Border.all(
              color: hasMsg
                  ? _cyan.withOpacity(0.2)
                  : _cyan.withOpacity(0.07),
              width: hasMsg ? 1.2 : 1,
            ),
            boxShadow: hasMsg
                ? [BoxShadow(color: _cyan.withOpacity(0.07), blurRadius: 14)]
                : [],
          ),
          child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [

                // ── Avatar + online dot ────────────────────────────────────
                Stack(clipBehavior: Clip.none, children: [
                  Container(
                    width: 52, height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: hasMsg
                            ? _cyan.withOpacity(0.55)
                            : _cyan.withOpacity(0.18),
                        width: hasMsg ? 2 : 1.5,
                      ),
                      boxShadow: hasMsg
                          ? [BoxShadow(
                          color: _cyan.withOpacity(0.2), blurRadius: 12)]
                          : [],
                    ),
                    child: ClipOval(
                      child: photo.isNotEmpty
                          ? Image.network(photo, fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              _defaultAvatar(name))
                          : _defaultAvatar(name),
                    ),
                  ),
                  Positioned(
                    bottom: 1, right: 1,
                    child: Container(
                      width: 13, height: 13,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _teal,
                        border: Border.all(color: _navy, width: 2),
                        boxShadow: [
                          BoxShadow(
                              color: _teal.withOpacity(0.5),
                              blurRadius: 6)
                        ],
                      ),
                    ),
                  ),
                ]),

                const SizedBox(width: 13),

                // ── Name + preview ─────────────────────────────────────────
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(name,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight:
                            hasMsg ? FontWeight.w800 : FontWeight.w600,
                            color: _white,
                            letterSpacing: -0.2,
                          ),
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 3),
                      Text(preview,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: hasMsg
                                ? _cyan.withOpacity(0.8)
                                : _muted.withOpacity(0.65),
                            fontWeight: hasMsg
                                ? FontWeight.w500
                                : FontWeight.w400,
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1),
                    ],
                  ),
                ),

                const SizedBox(width: 10),

                // ── Time + badge ───────────────────────────────────────────
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (time.isNotEmpty)
                      Text(time,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: hasMsg
                                ? _cyan
                                : _muted.withOpacity(0.5),
                            fontWeight: hasMsg
                                ? FontWeight.w700
                                : FontWeight.w400,
                          )),
                    if (hasMsg) ...[
                      const SizedBox(height: 5),
                      Container(
                        constraints:
                        const BoxConstraints(minWidth: 22),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                              colors: [_blue, _cyan]),
                          borderRadius: BorderRadius.circular(100),
                          boxShadow: [
                            BoxShadow(
                                color: _cyan.withOpacity(0.4),
                                blurRadius: 8)
                          ],
                        ),
                        child: Center(
                          child: Text(
                            unread > 99 ? '99+' : '$unread',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ]),
        ),
      ),
    );
  }

  Widget _defaultAvatar(String name) {
    final initials = name.isNotEmpty
        ? name.trim().split(' ').map((e) => e[0]).take(2).join().toUpperCase()
        : '?';
    return Container(
      color: _panel,
      alignment: Alignment.center,
      child: Text(initials,
          style: const TextStyle(
            color: _cyan, fontSize: 16, fontWeight: FontWeight.w800,
          )),
    );
  }

  Widget _buildDivider() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 28),
    child: Divider(height: 1, color: _cyan.withOpacity(0.06)),
  );

  @override
  Widget build(BuildContext context) {
    final totalUnread = authorities.fold<int>(
        0, (sum, a) => sum + (a['unread'] as int? ?? 0));

    return Scaffold(
      backgroundColor: _navy,
      body: Stack(children: [
        Positioned.fill(child: const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0xFF040D1C),
                Color(0xFF061428),
                Color(0xFF071830)
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        )),
        Positioned.fill(child: CustomPaint(painter: _GridPainter())),
        Positioned(top: -60, right: -50,
            child: _GlowOrb(size: 280, color: _blue.withOpacity(0.12))),
        Positioned(bottom: 60, left: -50,
            child: _GlowOrb(size: 220, color: _teal.withOpacity(0.07))),

        SafeArea(child: Column(children: [

          // ── App Bar ───────────────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            decoration: BoxDecoration(
              color: _deep.withOpacity(0.7),
              border: Border(
                  bottom: BorderSide(color: _cyan.withOpacity(0.08))),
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
                  boxShadow: [
                    BoxShadow(
                        color: _cyan.withOpacity(0.3), blurRadius: 10)
                  ],
                ),
                child: const Icon(Icons.chat_bubble_rounded,
                    size: 17, color: Colors.white),
              ),
              const SizedBox(width: 10),
              RichText(text: const TextSpan(children: [
                TextSpan(
                    text: 'Chat ',
                    style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: _white,
                        letterSpacing: -0.5)),
                TextSpan(
                    text: 'Authorities',
                    style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: _cyan,
                        letterSpacing: -0.5)),
              ])),
              const Spacer(),
              if (totalUnread > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 11, vertical: 5),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [_blue, _cyan]),
                    borderRadius: BorderRadius.circular(100),
                    boxShadow: [
                      BoxShadow(
                          color: _cyan.withOpacity(0.35),
                          blurRadius: 10)
                    ],
                  ),
                  child: Text('$totalUnread',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      )),
                ),
            ]),
          ),

          // ── List ──────────────────────────────────────────────────────────
          Expanded(
            child: authorities.isEmpty
                ? _buildEmptyState()
                : FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  physics: const BouncingScrollPhysics(),
                  itemCount: authorities.length,
                  separatorBuilder: (_, __) => _buildDivider(),
                  itemBuilder: (_, i) =>
                      _buildAuthorityTile(authorities[i], i),
                ),
              ),
            ),
          ),
        ])),
      ]),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 72, height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _cyan.withOpacity(0.07),
            border: Border.all(color: _cyan.withOpacity(0.15)),
          ),
          child: const Icon(Icons.chat_bubble_outline_rounded,
              color: _cyan, size: 30),
        ),
        const SizedBox(height: 16),
        const Text('No Authorities Found', style: TextStyle(
          fontSize: 16, fontWeight: FontWeight.w800, color: _white,
        )),
        const SizedBox(height: 6),
        Text('Your chat contacts will appear here.',
            style: TextStyle(
                fontSize: 13, color: _muted.withOpacity(0.6))),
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