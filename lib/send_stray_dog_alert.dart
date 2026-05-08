import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:location/location.dart';
import 'package:safenet_ai_app/view_stray_dog_alerts.dart';
import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';

class SendStrayDogAlert extends StatefulWidget {
  const SendStrayDogAlert({super.key});

  @override
  State<SendStrayDogAlert> createState() => _SendStrayDogAlertState();
}

class _SendStrayDogAlertState extends State<SendStrayDogAlert>
    with SingleTickerProviderStateMixin {

  File? image;
  final TextEditingController descriptionController = TextEditingController();
  Location location = Location();
  LocationData? currentPosition;
  bool _sending = false;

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
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  Future<void> pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.camera);
    if (picked != null) setState(() => image = File(picked.path));
  }

  Future<void> getLocation() async {
    bool svc = await location.serviceEnabled();
    if (!svc) { svc = await location.requestService(); if (!svc) return; }
    var perm = await location.hasPermission();
    if (perm == PermissionStatus.denied) {
      perm = await location.requestPermission();
      if (perm != PermissionStatus.granted) return;
    }
    currentPosition = await location.getLocation();
  }

  Future<void> sendAlert() async {
    await getLocation();
    if (image == null) { Fluttertoast.showToast(msg: "Please take a photo"); return; }
    setState(() => _sending = true);
    try {
      SharedPreferences sh = await SharedPreferences.getInstance();
      String url = sh.getString("url")!;
      String lid = sh.getString("lid")!;
      var request = http.MultipartRequest("POST", Uri.parse("$url/send_stray_dog_alert/"));
      request.fields['lid']         = lid;
      request.fields['latitude']    = currentPosition!.latitude.toString();
      request.fields['longitude']   = currentPosition!.longitude.toString();
      request.fields['description'] = descriptionController.text;
      request.files.add(await http.MultipartFile.fromPath('photo', image!.path));
      var response = await request.send();
      var res  = await http.Response.fromStream(response);
      var data = jsonDecode(res.body);
      if (data['status'] == "ok") {
        setState(() { image = null; descriptionController.clear(); });
        Fluttertoast.showToast(msg: data['message']);
        Navigator.push(context, MaterialPageRoute(builder: (_) => const ViewStrayDogAlerts()));
      } else {
        Fluttertoast.showToast(msg: data['message']);
      }
    } catch (_) { Fluttertoast.showToast(msg: 'Network error'); }
    setState(() => _sending = false);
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
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

                    // ── Alert Banner ──────────────────────────────────────
                    _buildAlertBanner(),
                    const SizedBox(height: 22),

                    // ── Photo section ─────────────────────────────────────
                    _buildSectionHeader('Photo Evidence', Icons.camera_alt_rounded, _amber),
                    const SizedBox(height: 12),
                    _buildPhotoSlot(),
                    const SizedBox(height: 22),

                    // ── Description section ───────────────────────────────
                    _buildSectionHeader('Description', Icons.edit_note_rounded, _cyan),
                    const SizedBox(height: 12),
                    _buildDescriptionField(),
                    const SizedBox(height: 28),

                    // ── Buttons ───────────────────────────────────────────
                    _buildSendButton(),
                    const SizedBox(height: 12),
                    _buildViewAlertsButton(context),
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
          TextSpan(text: 'Alert', style: TextStyle(
              fontSize: 17, fontWeight: FontWeight.w900, color: _amber, letterSpacing: -0.5)),
        ])),
      ]),
    );
  }

  // ── Alert Banner ──────────────────────────────────────────────────────────
  Widget _buildAlertBanner() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: _amber.withOpacity(0.06),
        border: Border.all(color: _amber.withOpacity(0.25)),
      ),
      child: Row(children: [
        Container(
          width: 46, height: 46,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _amber.withOpacity(0.1),
            border: Border.all(color: _amber.withOpacity(0.3)),
          ),
          child: const Icon(Icons.warning_amber_rounded, color: _amber, size: 24),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Community Safety Alert', style: TextStyle(
            fontSize: 13, fontWeight: FontWeight.w800, color: _amber,
          )),
          const SizedBox(height: 3),
          Text(
            'Take a photo and describe the stray dog location to alert your community.',
            style: TextStyle(fontSize: 11.5, color: _muted.withOpacity(0.8), height: 1.5),
          ),
        ])),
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
      Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color)),
      const SizedBox(width: 10),
      Expanded(child: Container(
        height: 1,
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [color.withOpacity(0.25), Colors.transparent]),
        ),
      )),
    ]);
  }

  // ── Photo Slot ────────────────────────────────────────────────────────────
  Widget _buildPhotoSlot() {
    return GestureDetector(
      onTap: pickImage,
      child: Container(
        width: double.infinity,
        height: 200,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: _panel.withOpacity(0.85),
          border: Border.all(
            color: image != null
                ? _amber.withOpacity(0.5)
                : _amber.withOpacity(0.18),
            width: image != null ? 1.5 : 1,
          ),
          boxShadow: image != null
              ? [BoxShadow(color: _amber.withOpacity(0.12), blurRadius: 20)]
              : [],
        ),
        child: image != null
            ? Stack(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(17),
            child: Image.file(image!,
                width: double.infinity, height: 200, fit: BoxFit.cover),
          ),
          // Retake overlay
          Positioned(
            bottom: 10, right: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.6),
                borderRadius: BorderRadius.circular(100),
                border: Border.all(color: _amber.withOpacity(0.4)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: const [
                Icon(Icons.refresh_rounded, color: _amber, size: 13),
                SizedBox(width: 5),
                Text('Retake', style: TextStyle(
                  color: _amber, fontSize: 11, fontWeight: FontWeight.w700,
                )),
              ]),
            ),
          ),
        ])
            : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: 56, height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _amber.withOpacity(0.1),
              border: Border.all(color: _amber.withOpacity(0.3)),
            ),
            child: const Icon(Icons.camera_alt_rounded, color: _amber, size: 26),
          ),
          const SizedBox(height: 12),
          const Text('Tap to take photo', style: TextStyle(
            color: _amber, fontSize: 13, fontWeight: FontWeight.w700,
          )),
          const SizedBox(height: 4),
          Text('Camera will open to capture evidence',
              style: TextStyle(
                  fontSize: 11.5, color: _muted.withOpacity(0.6))),
        ]),
      ),
    );
  }

  // ── Description Field ─────────────────────────────────────────────────────
  Widget _buildDescriptionField() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: _panel.withOpacity(0.85),
        border: Border.all(color: _cyan.withOpacity(0.1)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 16)],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Container(
              width: 34, height: 34,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(9),
                color: _cyan.withOpacity(0.1),
                border: Border.all(color: _cyan.withOpacity(0.22)),
              ),
              child: const Icon(Icons.notes_rounded, color: _cyan, size: 16),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: descriptionController,
              maxLines: 4,
              style: const TextStyle(
                  color: _white, fontSize: 13.5, fontWeight: FontWeight.w500),
              decoration: InputDecoration(
                labelText: 'Describe the situation',
                labelStyle: TextStyle(color: _muted.withOpacity(0.8), fontSize: 12),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                hintText: 'e.g. Aggressive dog near the main gate...',
                hintStyle: TextStyle(
                    color: _muted.withOpacity(0.35), fontSize: 12.5),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  // ── Send Button ───────────────────────────────────────────────────────────
  Widget _buildSendButton() {
    return GestureDetector(
      onTap: _sending ? null : sendAlert,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 17),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            colors: _sending
                ? [_muted.withOpacity(0.3), _muted.withOpacity(0.2)]
                : [const Color(0xFFFF8800), _amber],
            begin: Alignment.centerLeft, end: Alignment.centerRight,
          ),
          boxShadow: _sending ? [] : [
            BoxShadow(color: _amber.withOpacity(0.4), blurRadius: 24, offset: const Offset(0, 8)),
            BoxShadow(color: _amber.withOpacity(0.15), blurRadius: 40, spreadRadius: 2),
          ],
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          if (_sending)
            const SizedBox(width: 20, height: 20,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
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
            const Text('Send Alert', style: TextStyle(
              color: Colors.white, fontSize: 15,
              fontWeight: FontWeight.w800, letterSpacing: 0.3,
            )),
          ],
        ]),
      ),
    );
  }

  // ── View Alerts Button ────────────────────────────────────────────────────
  Widget _buildViewAlertsButton(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => const ViewStrayDogAlerts())),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: _panel.withOpacity(0.7),
          border: Border.all(color: _cyan.withOpacity(0.2)),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: 32, height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _cyan.withOpacity(0.1),
            ),
            child: const Icon(Icons.list_alt_rounded, color: _cyan, size: 15),
          ),
          const SizedBox(width: 12),
          const Text('View All Alerts', style: TextStyle(
            color: _cyan, fontSize: 15,
            fontWeight: FontWeight.w700, letterSpacing: 0.2,
          )),
        ]),
      ),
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