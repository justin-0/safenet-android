import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'package:safenet_ai_app/resident_add_familymember.dart';
import 'package:safenet_ai_app/resident_chat_authorities.dart';
import 'package:safenet_ai_app/resident_complaint_page.dart';
import 'package:safenet_ai_app/resident_view_profile.dart';
import 'package:safenet_ai_app/send_stray_dog_alert.dart';
import 'package:safenet_ai_app/view_workers.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'dart:math';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:location/location.dart';
import 'package:flutter/services.dart';

import 'login.dart';

class ResidentHomePage extends StatefulWidget {
  const ResidentHomePage({super.key});
  @override
  State<ResidentHomePage> createState() => _ResidentHomePageState();
}

class _ResidentHomePageState extends State<ResidentHomePage>
    with SingleTickerProviderStateMixin {

  String username_ = '';
  String photo_    = '';
  String _greeting = '';

  StreamSubscription? accelerometerSubscription;
  StreamSubscription? volumeSubscription;

  bool fallDetected = false;
  bool cancelSend   = false;
  int  countdown    = 5;

  Location location = Location();
  LocationData? currentPosition;

  static const EventChannel volumeEventChannel =
  EventChannel('volume_button_events');

  late AnimationController _animCtrl;
  late Animation<double>   _fadeAnim;
  late Animation<Offset>   _slideAnim;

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

  @override
  void initState() {
    super.initState();
    final h = DateTime.now().hour;
    _greeting = h < 12 ? 'Good Morning' : h < 17 ? 'Good Afternoon' : 'Good Evening';

    _animCtrl  = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _fadeAnim  = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.05), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
    _animCtrl.forward();

    viewprofile();
    startFallDetection();
    listenVolumeLongPress();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    accelerometerSubscription?.cancel();
    volumeSubscription?.cancel();
    super.dispose();
  }

  void listenVolumeLongPress() {
    volumeSubscription =
        volumeEventChannel.receiveBroadcastStream().listen((event) {
          if (event == 'long_press' && !fallDetected) {
            fallDetected = true;
            cancelSend   = false;
            showEmergencyDialog('volume');
          }
        });
  }

  void viewprofile() async {
    SharedPreferences sh = await SharedPreferences.getInstance();
    String url = sh.getString('url').toString();
    String lid = sh.getString('lid').toString();
    try {
      final response =
      await http.post(Uri.parse('$url/resident_profile/'), body: {'lid': lid});
      if (response.statusCode == 200) {
        var data = jsonDecode(response.body);
        if (data['status'] == 'ok') {
          setState(() {
            username_ = data['name'];
            String img = data['photo1'];
            photo_ = img.startsWith('http') ? img : url + img;
          });
        }
      }
    } catch (e) {
      Fluttertoast.showToast(msg: e.toString());
    }
  }

  Future<void> getCurrentLocation() async {
    try {
      bool svc = await location.serviceEnabled();
      if (!svc) { svc = await location.requestService(); if (!svc) return; }
      var perm = await location.hasPermission();
      if (perm == PermissionStatus.denied) {
        perm = await location.requestPermission();
        if (perm != PermissionStatus.granted) return;
      }
      LocationData loc = await location.getLocation();
      setState(() => currentPosition = loc);
    } catch (_) { Fluttertoast.showToast(msg: 'Location error'); }
  }

  void startFallDetection() {
    accelerometerSubscription = accelerometerEvents.listen((event) {
      double a = sqrt(event.x * event.x + event.y * event.y + event.z * event.z);
      if (a > 25 && !fallDetected) {
        fallDetected = true;
        cancelSend   = false;
        showEmergencyDialog('shake');
      }
    });
  }

  void showEmergencyDialog(String type) {
    countdown    = 5;
    cancelSend   = false;   // ← reset for every trigger (panic, shake, volume)
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        Timer? timer;
        return StatefulBuilder(builder: (context, setStateDialog) {
          timer ??= Timer.periodic(const Duration(seconds: 1), (t) {
            if (countdown == 0) {
              t.cancel();
              if (!cancelSend) sendEmergencyAlert(type);
              fallDetected = false;
              if (Navigator.canPop(context)) Navigator.pop(context);
            } else {
              if (!cancelSend) setStateDialog(() => countdown--);
            }
          });
          return Dialog(
            backgroundColor: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                gradient: const LinearGradient(
                  colors: [Color(0xFF0E1E3C), Color(0xFF071528)],
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                ),
                border: Border.all(color: _red.withOpacity(0.45), width: 1.5),
                boxShadow: [
                  BoxShadow(color: _red.withOpacity(0.25), blurRadius: 50, spreadRadius: 2),
                ],
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 68, height: 68,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _red.withOpacity(0.1),
                    border: Border.all(color: _red.withOpacity(0.4), width: 2),
                  ),
                  child: const Icon(Icons.warning_rounded, color: _red, size: 34),
                ),
                const SizedBox(height: 16),
                const Text('Emergency Alert', style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w900,
                  color: _white, letterSpacing: -0.3,
                )),
                const SizedBox(height: 5),
                const Text('Alert will be sent in', style: TextStyle(
                  fontSize: 12.5, color: _muted,
                )),
                const SizedBox(height: 22),
                SizedBox(
                  width: 90, height: 90,
                  child: Stack(alignment: Alignment.center, children: [
                    CircularProgressIndicator(
                      value: countdown / 5.0,
                      strokeWidth: 6,
                      backgroundColor: _red.withOpacity(0.1),
                      color: _red,
                    ),
                    Text('$countdown', style: const TextStyle(
                      fontSize: 38, fontWeight: FontWeight.w900, color: _red,
                    )),
                  ]),
                ),
                const SizedBox(height: 26),
                GestureDetector(
                  onTap: () {
                    cancelSend    = true;
                    fallDetected  = false;   // ← FIX: allow next shake/volume trigger
                    timer?.cancel();
                    Navigator.pop(context);
                    Fluttertoast.showToast(msg: 'Alert Cancelled');
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _red.withOpacity(0.45)),
                      color: _red.withOpacity(0.08),
                    ),
                    child: const Center(child: Text('CANCEL', style: TextStyle(
                      color: _red, fontWeight: FontWeight.w900,
                      fontSize: 14, letterSpacing: 1.2,
                    ))),
                  ),
                ),
              ]),
            ),
          );
        });
      },
    );
  }

  Future<void> sendEmergencyAlert(String type) async {
    SharedPreferences sh = await SharedPreferences.getInstance();
    String url = sh.getString('url').toString();
    String lid = sh.getString('lid').toString();
    await getCurrentLocation();
    if (currentPosition == null) {
      Fluttertoast.showToast(msg: 'Location unavailable');
      return;
    }
    try {
      final response = await http.post(Uri.parse('$url/emergency_alert/'), body: {
        'lid':        lid,
        'alert_type': type,
        'latitude':   currentPosition!.latitude.toString(),
        'longitude':  currentPosition!.longitude.toString(),
      });
      var data = jsonDecode(response.body);
      Fluttertoast.showToast(msg: data['message']);
    } catch (_) { Fluttertoast.showToast(msg: 'Network Error'); }
  }

  void _showPhotoPopup() {
    if (photo_.isEmpty) return;
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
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
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: _cyan.withOpacity(0.55), width: 3),
              boxShadow: [
                BoxShadow(color: _cyan.withOpacity(0.3), blurRadius: 32, spreadRadius: 4),
              ],
            ),
            child: ClipOval(
              child: Image.network(
                photo_,
                width: 260, height: 260, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 260, height: 260, color: _panel,
                  child: const Icon(Icons.person_rounded, color: _muted, size: 80),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(username_, style: const TextStyle(
            color: _white, fontSize: 18,
            fontWeight: FontWeight.w800, letterSpacing: -0.3,
          )),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: _cyan.withOpacity(0.1),
              borderRadius: BorderRadius.circular(100),
              border: Border.all(color: _cyan.withOpacity(0.28)),
            ),
            child: const Text('Resident', style: TextStyle(
              color: _cyan, fontSize: 12, fontWeight: FontWeight.w700,
            )),
          ),
        ]),
      ),
    );
  }

  Widget _defaultAvatar() => Container(
    color: _panel,
    child: const Icon(Icons.person_rounded, color: _muted, size: 22),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _navy,
      drawer: _buildDrawer(context),
      body: Stack(children: [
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
        Positioned.fill(child: CustomPaint(painter: _GridPainter())),
        Positioned(top: -60, right: -50,
            child: _GlowOrb(size: 300, color: _blue.withOpacity(0.16))),
        Positioned(bottom: 80, left: -60,
            child: _GlowOrb(size: 240, color: _teal.withOpacity(0.09))),
        SafeArea(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: SlideTransition(
              position: _slideAnim,
              child: Column(children: [
                _buildAppBar(context),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      _buildGreetingBlock(),
                      const SizedBox(height: 22),
                      _buildStatusStrip(),
                      const SizedBox(height: 22),
                      _buildPanicButton(),
                      const SizedBox(height: 24),
                      _buildAboutSection(),
                      const SizedBox(height: 22),
                      _buildFeatureCards(),
                      const SizedBox(height: 22),
                      _buildSafetyTips(),
                    ]),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: _deep.withOpacity(0.7),
        border: Border(bottom: BorderSide(color: _cyan.withOpacity(0.08))),
      ),
      child: Row(children: [
        Builder(builder: (ctx) => GestureDetector(
          onTap: () => Scaffold.of(ctx).openDrawer(),
          child: Container(
            width: 42, height: 42,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: _cyan.withOpacity(0.07),
              border: Border.all(color: _cyan.withOpacity(0.18)),
            ),
            child: const Icon(Icons.menu_rounded, color: _cyan, size: 20),
          ),
        )),
        const SizedBox(width: 13),
        Container(
          width: 34, height: 34,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            gradient: const LinearGradient(colors: [_blue, _cyan]),
            boxShadow: [BoxShadow(color: _cyan.withOpacity(0.3), blurRadius: 10)],
          ),
          child: const Icon(Icons.shield_rounded, size: 18, color: Colors.white),
        ),
        const SizedBox(width: 10),
        RichText(text: const TextSpan(children: [
          TextSpan(text: 'Safe', style: TextStyle(
            fontSize: 17, fontWeight: FontWeight.w900, color: _white, letterSpacing: -0.5,
          )),
          TextSpan(text: 'Net AI', style: TextStyle(
            fontSize: 17, fontWeight: FontWeight.w900, color: _cyan, letterSpacing: -0.5,
          )),
        ])),
        const Spacer(),
        GestureDetector(
          onTap: _showPhotoPopup,
          child: Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: _cyan.withOpacity(0.45), width: 2),
              boxShadow: [BoxShadow(color: _cyan.withOpacity(0.2), blurRadius: 10)],
            ),
            child: ClipOval(
              child: photo_.isNotEmpty
                  ? Image.network(photo_, fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _defaultAvatar())
                  : _defaultAvatar(),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _buildGreetingBlock() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text('$_greeting,', style: const TextStyle(
          fontSize: 14, color: _muted, fontWeight: FontWeight.w500,
        )),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
          decoration: BoxDecoration(
            color: _teal.withOpacity(0.08),
            borderRadius: BorderRadius.circular(100),
            border: Border.all(color: _teal.withOpacity(0.2)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 6, height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle, color: _teal,
                boxShadow: [BoxShadow(color: _teal.withOpacity(0.6), blurRadius: 6)],
              ),
            ),
            const SizedBox(width: 5),
            const Text('Live', style: TextStyle(
              fontSize: 10.5, color: _teal, fontWeight: FontWeight.w700,
            )),
          ]),
        ),
      ]),
      const SizedBox(height: 4),
      Text(
        username_.isNotEmpty ? username_ : 'Resident',
        style: const TextStyle(
          fontSize: 26, fontWeight: FontWeight.w900,
          color: _white, letterSpacing: -0.8,
        ),
      ),
      const SizedBox(height: 4),
      const Text(
        'Your home is being monitored 24/7',
        style: TextStyle(fontSize: 12.5, color: _muted),
      ),
    ]);
  }

  Widget _buildStatusStrip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: _panel.withOpacity(0.8),
        border: Border.all(color: _cyan.withOpacity(0.1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _StatusItem(icon: Icons.memory_rounded,           label: 'AI Active',  color: _teal),
          _VertDivider(),
          _StatusItem(icon: Icons.security_rounded,          label: 'Protected',  color: _cyan),
          _VertDivider(),
          _StatusItem(icon: Icons.notifications_rounded,     label: 'Alerts On',  color: _amber),
        ],
      ),
    );
  }

  Widget _buildPanicButton() {
    return GestureDetector(
      onTap: () {
        cancelSend = false;   // ← FIX: reset from any previous cancel
        showEmergencyDialog('panic');
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            colors: [_red.withOpacity(0.88), const Color(0xFFCC0028)],
            begin: Alignment.topLeft, end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(color: _red.withOpacity(0.45), blurRadius: 30, offset: const Offset(0, 10)),
            BoxShadow(color: _red.withOpacity(0.18), blurRadius: 60, spreadRadius: 4),
          ],
          border: Border.all(color: Colors.white.withOpacity(0.12)),
        ),
        child: Column(children: [
          Container(
            width: 68, height: 68,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.15),
              border: Border.all(color: Colors.white.withOpacity(0.3), width: 2),
              boxShadow: [BoxShadow(color: Colors.white.withOpacity(0.12), blurRadius: 18)],
            ),
            child: const Icon(Icons.warning_rounded, color: Colors.white, size: 34),
          ),
          const SizedBox(height: 14),
          const Text('PANIC BUTTON', style: TextStyle(
            color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900,
            letterSpacing: 2.8,
          )),
          const SizedBox(height: 5),
          Text(
            'Tap to trigger emergency alert instantly',
            style: TextStyle(color: Colors.white.withOpacity(0.75), fontSize: 12),
          ),
        ]),
      ),
    );
  }

  Widget _buildAboutSection() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [_panel.withOpacity(0.95), _deep.withOpacity(0.9)],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        border: Border.all(color: _cyan.withOpacity(0.1)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 20)],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          height: 2, margin: const EdgeInsets.only(bottom: 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(2),
            gradient: LinearGradient(
              colors: [Colors.transparent, _cyan.withOpacity(0.55), Colors.transparent],
            ),
          ),
        ),
        Row(children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: _cyan.withOpacity(0.1),
              border: Border.all(color: _cyan.withOpacity(0.22)),
            ),
            child: const Icon(Icons.info_outline_rounded, color: _cyan, size: 18),
          ),
          const SizedBox(width: 12),
          const Text('About SafeNet AI', style: TextStyle(
            fontSize: 15, fontWeight: FontWeight.w800, color: _white,
          )),
        ]),
        const SizedBox(height: 14),
        const Text(
          'SafeNet AI is an intelligent residence management system designed to keep your home and '
              'community safe. Using advanced AI-powered face recognition, emergency detection, and '
              'real-time alerts, we ensure that your family and neighbors are always protected.',
          style: TextStyle(fontSize: 12.5, color: _muted, height: 1.65),
        ),
        const SizedBox(height: 16),
        Wrap(spacing: 8, runSpacing: 8, children: const [
          _TagChip(label: 'Face Recognition', color: _cyan),
          _TagChip(label: 'Fall Detection',   color: _amber),
          _TagChip(label: 'Emergency Alerts', color: _red),
          _TagChip(label: 'Community Safety', color: _teal),
        ]),
      ]),
    );
  }

  Widget _buildFeatureCards() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _SectionHeader(label: 'Key Features', icon: Icons.apps_rounded, color: _cyan),
      const SizedBox(height: 14),
      // ── FIX: use Column of Rows instead of GridView to avoid fixed height overflow ──
      Column(children: [
        Row(children: [
          Expanded(child: _FeatureCard(
            icon: Icons.face_retouching_natural_rounded,
            title: 'Face Recognition',
            subtitle: 'AI-powered identity verification',
            color: _cyan,
          )),
          const SizedBox(width: 12),
          Expanded(child: _FeatureCard(
            icon: Icons.crisis_alert_rounded,
            title: 'Fall Detection',
            subtitle: 'Auto-detects sudden falls',
            color: _amber,
          )),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: _FeatureCard(
            icon: Icons.groups_rounded,
            title: 'Worker Management',
            subtitle: 'Track service providers',
            color: _teal,
          )),
          const SizedBox(width: 12),
          Expanded(child: _FeatureCard(
            icon: Icons.pets_rounded,
            title: 'Stray Dog Alert',
            subtitle: 'Community safety alerts',
            color: _red,
          )),
        ]),
      ]),
    ]);
  }

  Widget _buildSafetyTips() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _SectionHeader(label: 'Safety Tips', icon: Icons.lightbulb_outline_rounded, color: _amber),
      const SizedBox(height: 12),
      _TipItem(
        icon: Icons.volume_up_rounded, color: _amber,
        text: 'Long-press the volume button for an instant emergency alert.',
      ),
      const SizedBox(height: 10),
      _TipItem(
        icon: Icons.phone_android_rounded, color: _cyan,
        text: 'Shake your phone strongly to auto-trigger a fall detection alert.',
      ),
      const SizedBox(height: 10),
      _TipItem(
        icon: Icons.verified_user_rounded, color: _teal,
        text: 'All visiting workers are verified via AI-powered face recognition.',
      ),
    ]);
  }

  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      backgroundColor: _navy,
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF050F20), Color(0xFF071528)],
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
          ),
          border: Border(right: BorderSide(color: _cyan.withOpacity(0.1))),
        ),
        child: Column(children: [
          _buildDrawerHeader(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                _DrawerItem(icon: Icons.person_outline_rounded,      label: 'View Profile',      color: _cyan,  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ResidentViewProfilePage()))),
                _DrawerItem(icon: Icons.group_add_outlined,          label: 'Add Family Member', color: _teal,  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ResidentAddFamilyMember()))),
                _DrawerItem(icon: Icons.construction_rounded,        label: 'Workers',           color: _amber, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ResidentWorkersPage()))),
                _DrawerItem(icon: Icons.chat_bubble_outline_rounded, label: 'Chat',              color: _cyan,  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ResidentChatAuthorities()))),
                _DrawerItem(icon: Icons.pets_rounded,                label: 'Stray Dog Alert',   color: _amber, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SendStrayDogAlert()))),
                _DrawerItem(icon: Icons.report_outlined,             label: 'Complaint',         color: _red,   onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ResidentComplaintPage()))),
                const SizedBox(height: 8),
                Divider(color: _cyan.withOpacity(0.1), height: 1),
                const SizedBox(height: 8),
                _DrawerItem(icon: Icons.logout_rounded,              label: 'Log Out',           color: _muted, onTap: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginPage()))),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text('SafeNet AI  •  v1.0.0',
              style: TextStyle(fontSize: 11, color: _muted.withOpacity(0.4)),
              textAlign: TextAlign.center,
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildDrawerHeader() {
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 20,
        left: 20, right: 20, bottom: 24,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_blue.withOpacity(0.24), _cyan.withOpacity(0.07)],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        border: Border(bottom: BorderSide(color: _cyan.withOpacity(0.12))),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          GestureDetector(
            onTap: _showPhotoPopup,
            child: Container(
              width: 66, height: 66,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _cyan.withOpacity(0.5), width: 2.5),
                boxShadow: [BoxShadow(color: _cyan.withOpacity(0.25), blurRadius: 16)],
              ),
              child: ClipOval(
                child: photo_.isNotEmpty
                    ? Image.network(photo_, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _defaultAvatar())
                    : _defaultAvatar(),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              username_.isNotEmpty ? username_ : 'Resident',
              style: const TextStyle(
                color: _white, fontSize: 16, fontWeight: FontWeight.w800,
              ),
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: _cyan.withOpacity(0.1),
                borderRadius: BorderRadius.circular(100),
                border: Border.all(color: _cyan.withOpacity(0.25)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 6, height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle, color: _teal,
                    boxShadow: [BoxShadow(color: _teal.withOpacity(0.7), blurRadius: 6)],
                  ),
                ),
                const SizedBox(width: 5),
                const Text('Resident', style: TextStyle(
                  color: _cyan, fontSize: 11, fontWeight: FontWeight.w700,
                )),
              ]),
            ),
          ])),
        ]),
        const SizedBox(height: 12),
        Text('Tap your photo to view full size',
          style: TextStyle(fontSize: 11, color: _muted.withOpacity(0.5)),
        ),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  PAGE-LOCAL WIDGETS
// ═══════════════════════════════════════════════════════════════════════════════

class _StatusItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _StatusItem({required this.icon, required this.label, required this.color});
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(
      width: 28, height: 28,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color.withOpacity(0.1)),
      child: Icon(icon, color: color, size: 14),
    ),
    const SizedBox(width: 7),
    Text(label, style: TextStyle(fontSize: 11.5, color: color, fontWeight: FontWeight.w700)),
  ]);
}

class _VertDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: 1, height: 28, color: const Color(0xFF18DAFF).withOpacity(0.12),
  );
}

class _SectionHeader extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  const _SectionHeader({required this.label, required this.icon, required this.color});
  @override
  Widget build(BuildContext context) => Row(children: [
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
        gradient: LinearGradient(colors: [color.withOpacity(0.2), Colors.transparent]),
      ),
    )),
  ]);
}

class _TagChip extends StatelessWidget {
  final String label;
  final Color color;
  const _TagChip({required this.label, required this.color});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: color.withOpacity(0.08),
      borderRadius: BorderRadius.circular(100),
      border: Border.all(color: color.withOpacity(0.25)),
    ),
    child: Text(label, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w700)),
  );
}

// ── FIX: no fixed height, uses IntrinsicHeight via natural Column sizing ──────
class _FeatureCard extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final Color color;
  const _FeatureCard({
    required this.icon, required this.title,
    required this.subtitle, required this.color,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      gradient: LinearGradient(
        colors: [
          const Color(0xFF0A1A34).withOpacity(0.95),
          const Color(0xFF071528).withOpacity(0.9),
        ],
        begin: Alignment.topLeft, end: Alignment.bottomRight,
      ),
      border: Border.all(color: color.withOpacity(0.18)),
      boxShadow: [
        BoxShadow(color: color.withOpacity(0.06), blurRadius: 20),
        BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 12),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,   // ← KEY FIX: don't expand vertically
      children: [
        Container(
          width: 34, height: 34,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: color.withOpacity(0.12),
            border: Border.all(color: color.withOpacity(0.25)),
          ),
          child: Icon(icon, color: color, size: 17),
        ),
        const SizedBox(height: 10),
        Text(
          title,
          style: TextStyle(
            fontSize: 12, fontWeight: FontWeight.w800, color: color, height: 1.3,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 10, color: Color(0xFF7A96BC), height: 1.4,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    ),
  );
}

class _TipItem extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  const _TipItem({required this.icon, required this.color, required this.text});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(14),
      color: const Color(0xFF0A1A34).withOpacity(0.7),
      border: Border.all(color: color.withOpacity(0.15)),
    ),
    child: Row(children: [
      Container(
        width: 36, height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withOpacity(0.1),
          border: Border.all(color: color.withOpacity(0.25)),
        ),
        child: Icon(icon, color: color, size: 17),
      ),
      const SizedBox(width: 12),
      Expanded(child: Text(text, style: const TextStyle(
        fontSize: 12.5, color: Color(0xFF7A96BC), height: 1.45,
      ))),
    ]),
  );
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _DrawerItem({
    required this.icon, required this.label,
    required this.color, required this.onTap,
  });
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: color.withOpacity(0.1),
            border: Border.all(color: color.withOpacity(0.2)),
          ),
          child: Icon(icon, color: color, size: 17),
        ),
        const SizedBox(width: 13),
        Text(label, style: const TextStyle(
          fontSize: 13.5, fontWeight: FontWeight.w600, color: Color(0xFFCDD8EE),
        )),
        const Spacer(),
        Icon(Icons.chevron_right_rounded, color: color.withOpacity(0.35), size: 18),
      ]),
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