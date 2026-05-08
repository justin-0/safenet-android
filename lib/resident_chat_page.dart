import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ResidentChatPage extends StatefulWidget {
  final String authorityId;
  final String authorityName;

  const ResidentChatPage({
    super.key,
    required this.authorityId,
    required this.authorityName,
  });

  @override
  State<ResidentChatPage> createState() => _ResidentChatPageState();
}

class _ResidentChatPageState extends State<ResidentChatPage>
    with SingleTickerProviderStateMixin {

  List   chats    = [];
  String lid      = '';
  String baseUrl  = '';
  bool   _sending = false;

  // ── FIX: track the latest message id seen so we can return it on pop ──────
  int _latestSeenId = 0;

  final TextEditingController _msgCtrl     = TextEditingController();
  final ScrollController       _scrollCtrl = ScrollController();
  Timer? _pollTimer;

  // ── Palette ───────────────────────────────────────────────────────────────
  static const Color _navy  = Color(0xFF040D1C);
  static const Color _deep  = Color(0xFF071528);
  static const Color _panel = Color(0xFF0A1A34);
  static const Color _blue  = Color(0xFF1166FF);
  static const Color _cyan  = Color(0xFF18DAFF);
  static const Color _teal  = Color(0xFF00F0C8);
  static const Color _white = Color(0xFFEEF4FF);
  static const Color _muted = Color(0xFF7A96BC);
  static const Color _red   = Color(0xFFFF4D6A);

  static const Color _bubbleMe1  = Color(0xFF0D3680);
  static const Color _bubbleMe2  = Color(0xFF0A52CC);
  static const Color _bubbleThem = Color(0xFF0D1E3C);

  @override
  void initState() {
    super.initState();
    loadChat();
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) => loadChat());
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> loadChat() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      lid     = prefs.getString('lid')!;
      baseUrl = prefs.getString('url')!;

      var res = await http.post(
        Uri.parse('$baseUrl/resident_view_chat/'),
        body: {'from_id': lid, 'to_id': widget.authorityId},
      );
      var data = json.decode(res.body);

      if (data['status'] == 'ok') {
        List msgs = (data['data'] as List).reversed.toList();

        if (msgs.isNotEmpty) {
          // ── FIX: save last_seen immediately and store locally for pop ────
          final int latestId = msgs.first['id'];
          _latestSeenId = latestId;
          await prefs.setInt('last_seen_${widget.authorityId}', latestId);
        }

        setState(() => chats = msgs);
      }
    } catch (_) {}
  }

  Future<void> sendChat() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) return;

    setState(() => _sending = true);
    _msgCtrl.clear();

    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      lid     = prefs.getString('lid')!;
      baseUrl = prefs.getString('url')!;

      await http.post(
        Uri.parse('$baseUrl/resident_send_chat/'),
        body: {
          'from_id': lid,
          'to_id':   widget.authorityId,
          'message': text,
        },
      );
      await loadChat();
    } catch (_) {}

    setState(() => _sending = false);
  }

  // ── Back button: pop with latestSeenId so list clears badge instantly ─────
  Future<bool> _onWillPop() async {
    Navigator.pop(context, _latestSeenId);
    return false;
  }

  // ── Chat bubble ───────────────────────────────────────────────────────────
  Widget _buildBubble(dynamic chat, int index) {
    final bool   isMe  = chat['from'].toString() == lid;
    final bool   toxic = chat['toxic'] == true;
    final String msg   = chat['message'] ?? '';
    final String time  = chat['time']    ?? '';

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 200 + (index.clamp(0, 10) * 20)),
      curve: Curves.easeOut,
      builder: (_, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(
          offset: Offset(isMe ? 20 * (1 - v) : -20 * (1 - v), 0),
          child: child,
        ),
      ),
      child: Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.72,
          ),
          child: Container(
            margin: EdgeInsets.only(
              top: 3, bottom: 3,
              left:  isMe ? 60 : 14,
              right: isMe ? 14 : 60,
            ),
            child: Column(
              crossAxisAlignment:
              isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                  decoration: BoxDecoration(
                    gradient: isMe
                        ? const LinearGradient(
                      colors: [_bubbleMe1, _bubbleMe2],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                        : null,
                    color: isMe ? null : _bubbleThem,
                    borderRadius: BorderRadius.only(
                      topLeft:     const Radius.circular(18),
                      topRight:    const Radius.circular(18),
                      bottomLeft:  Radius.circular(isMe ? 18 : 4),
                      bottomRight: Radius.circular(isMe ? 4 : 18),
                    ),
                    border: Border.all(
                      color: isMe
                          ? _cyan.withOpacity(0.25)
                          : _cyan.withOpacity(0.1),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isMe
                            ? _blue.withOpacity(0.25)
                            : Colors.black.withOpacity(0.2),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (toxic) ...[
                        Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: _red.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: _red.withOpacity(0.35)),
                          ),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.warning_amber_rounded,
                                color: _red, size: 11),
                            const SizedBox(width: 4),
                            const Text('Toxic Content', style: TextStyle(
                              color: _red, fontSize: 10,
                              fontWeight: FontWeight.w700,
                            )),
                          ]),
                        ),
                      ],
                      Text(
                        msg,
                        style: TextStyle(
                          color: toxic
                              ? _red
                              : isMe
                              ? _white
                              : _white.withOpacity(0.9),
                          fontSize: 14,
                          fontWeight:
                          toxic ? FontWeight.w700 : FontWeight.w400,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                if (time.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(
                        top: 3, left: 4, right: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(time,
                            style: TextStyle(
                              fontSize: 10,
                              color: _muted.withOpacity(0.5),
                            )),
                        if (isMe) ...[
                          const SizedBox(width: 4),
                          Icon(Icons.done_all_rounded,
                              size: 12,
                              color: _cyan.withOpacity(0.6)),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // ── FIX: WillPopScope ensures we always pop with the latestSeenId ────────
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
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
              child: _GlowOrb(size: 260, color: _blue.withOpacity(0.10))),
          Positioned(bottom: 80, left: -50,
              child: _GlowOrb(size: 200, color: _teal.withOpacity(0.06))),

          SafeArea(child: Column(children: [

            // ── App Bar ─────────────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              decoration: BoxDecoration(
                color: _deep.withOpacity(0.85),
                border: Border(
                    bottom: BorderSide(color: _cyan.withOpacity(0.08))),
              ),
              child: Row(children: [
                // ── FIX: back arrow also pops with latestSeenId ─────────────
                GestureDetector(
                  onTap: () => Navigator.pop(context, _latestSeenId),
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
                const SizedBox(width: 12),
                Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: _cyan.withOpacity(0.35), width: 1.5),
                    boxShadow: [
                      BoxShadow(
                          color: _cyan.withOpacity(0.15), blurRadius: 8)
                    ],
                  ),
                  child: ClipOval(
                    child: Container(
                      color: _panel,
                      alignment: Alignment.center,
                      child: Text(
                        widget.authorityName.isNotEmpty
                            ? widget.authorityName
                            .trim()
                            .split(' ')
                            .map((e) => e[0])
                            .take(2)
                            .join()
                            .toUpperCase()
                            : '?',
                        style: const TextStyle(
                          color: _cyan,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.authorityName,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: _white,
                            letterSpacing: -0.3,
                          )),
                      Row(children: [
                        Container(
                          width: 6, height: 6,
                          margin: const EdgeInsets.only(right: 5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _teal,
                            boxShadow: [
                              BoxShadow(
                                  color: _teal.withOpacity(0.6),
                                  blurRadius: 6)
                            ],
                          ),
                        ),
                        const Text('Online',
                            style: TextStyle(
                              fontSize: 11,
                              color: _teal,
                              fontWeight: FontWeight.w600,
                            )),
                      ]),
                    ],
                  ),
                ),
              ]),
            ),

            // ── Messages ───────────────────────────────────────────────────
            Expanded(
              child: chats.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                reverse: true,
                controller: _scrollCtrl,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(vertical: 10),
                itemCount: chats.length,
                itemBuilder: (_, i) => _buildBubble(chats[i], i),
              ),
            ),

            // ── Input bar ──────────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              decoration: BoxDecoration(
                color: _deep.withOpacity(0.9),
                border: Border(
                    top: BorderSide(color: _cyan.withOpacity(0.08))),
              ),
              child: Row(children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 2),
                    decoration: BoxDecoration(
                      color: _panel.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(28),
                      border:
                      Border.all(color: _cyan.withOpacity(0.15)),
                    ),
                    child: TextField(
                      controller: _msgCtrl,
                      style: const TextStyle(
                          color: _white,
                          fontSize: 14,
                          fontWeight: FontWeight.w400),
                      maxLines: null,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => sendChat(),
                      decoration: InputDecoration(
                        hintText: 'Type a message…',
                        hintStyle: TextStyle(
                            color: _muted.withOpacity(0.45),
                            fontSize: 13.5),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding:
                        const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: _sending ? null : sendChat,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 48, height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: _sending
                          ? null
                          : const LinearGradient(
                        colors: [_blue, _cyan],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      color: _sending
                          ? _muted.withOpacity(0.3)
                          : null,
                      boxShadow: _sending
                          ? []
                          : [
                        BoxShadow(
                            color: _cyan.withOpacity(0.4),
                            blurRadius: 14,
                            offset: const Offset(0, 4)),
                      ],
                    ),
                    child: _sending
                        ? const Padding(
                      padding: EdgeInsets.all(14),
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                        : const Icon(Icons.send_rounded,
                        color: Colors.white, size: 20),
                  ),
                ),
              ]),
            ),
          ])),
        ]),
      ),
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
        const Text('No messages yet', style: TextStyle(
          fontSize: 16, fontWeight: FontWeight.w800, color: _white,
        )),
        const SizedBox(height: 6),
        Text(
          'Say hello to ${widget.authorityName}!',
          style: TextStyle(
              fontSize: 13, color: _muted.withOpacity(0.6)),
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
      ..color = const Color(0xFF18DAFF).withOpacity(0.022)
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