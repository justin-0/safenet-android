import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'package:safenet_ai_app/worker_view_profile.dart';
import 'package:safenet_ai_app/worker_view_requests.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'login.dart';

class WorkerHomePage extends StatefulWidget {
  const WorkerHomePage({super.key});
  @override
  State<WorkerHomePage> createState() => _WorkerHomePageState();
}

class _WorkerHomePageState extends State<WorkerHomePage>
    with SingleTickerProviderStateMixin {

  String username_ = '';
  String photo_    = '';
  String _greeting = '';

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

  // Worker accent — orange/amber family to distinguish from resident (cyan)
  static const Color _accent = Color(0xFFFF8C00);

  late AnimationController _animCtrl;
  late Animation<double>   _fadeAnim;
  late Animation<Offset>   _slideAnim;

  @override
  void initState() {
    super.initState();
    final h = DateTime.now().hour;
    _greeting = h < 12 ? 'Good Morning' : h < 17 ? 'Good Afternoon' : 'Good Evening';

    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800));
    _fadeAnim  = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.05), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));

    viewprofile();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  void viewprofile() async {
    SharedPreferences sh = await SharedPreferences.getInstance();
    String url = sh.getString('url').toString();
    String lid = sh.getString('lid').toString();
    try {
      final response =
      await http.post(Uri.parse('$url/worker_profile/'), body: {'lid': lid});
      if (response.statusCode == 200) {
        var data = jsonDecode(response.body);
        if (data['status'] == 'ok') {
          setState(() {
            username_ = data['name'];
            String img = data['photo1'];
            photo_ = img.startsWith('http') ? img : url + img;
          });
          _animCtrl.forward();
        } else {
          Fluttertoast.showToast(msg: 'Profile not found');
        }
      }
    } catch (e) {
      Fluttertoast.showToast(msg: e.toString());
    }
  }

  // ── Photo popup ───────────────────────────────────────────────────────────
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
                  border: Border.all(color: _accent.withOpacity(0.3)),
                ),
                child: const Icon(Icons.close_rounded, color: _white, size: 18),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: _accent.withOpacity(0.55), width: 3),
              boxShadow: [
                BoxShadow(
                    color: _accent.withOpacity(0.3), blurRadius: 32, spreadRadius: 4),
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
              color: _accent.withOpacity(0.1),
              borderRadius: BorderRadius.circular(100),
              border: Border.all(color: _accent.withOpacity(0.3)),
            ),
            child: const Text('Worker', style: TextStyle(
              color: _accent, fontSize: 12, fontWeight: FontWeight.w700,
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

  // ══════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _navy,
      drawer: _buildDrawer(context),
      body: Stack(children: [
        // Background gradient
        Positioned.fill(child: const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF040D1C), Color(0xFF061428), Color(0xFF071830)],
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
            ),
          ),
        )),
        Positioned.fill(child: CustomPaint(painter: _GridPainter())),
        // Accent orbs — orange tint for worker module
        Positioned(top: -60, right: -50,
            child: _GlowOrb(size: 300, color: _accent.withOpacity(0.13))),
        Positioned(bottom: 80, left: -60,
            child: _GlowOrb(size: 240, color: _amber.withOpacity(0.08))),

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
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildGreetingBlock(),
                          const SizedBox(height: 22),
                          _buildStatusStrip(),
                          const SizedBox(height: 24),
                          _buildQuickActions(context),
                          const SizedBox(height: 24),
                          _buildAboutSection(),
                          const SizedBox(height: 22),
                          _buildFeatureCards(),
                          const SizedBox(height: 22),
                          _buildWorkerTips(),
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

  // ── App Bar ───────────────────────────────────────────────────────────────
  Widget _buildAppBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: _deep.withOpacity(0.7),
        border: Border(bottom: BorderSide(color: _accent.withOpacity(0.12))),
      ),
      child: Row(children: [
        Builder(builder: (ctx) => GestureDetector(
          onTap: () => Scaffold.of(ctx).openDrawer(),
          child: Container(
            width: 42, height: 42,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: _accent.withOpacity(0.07),
              border: Border.all(color: _accent.withOpacity(0.2)),
            ),
            child: Icon(Icons.menu_rounded, color: _accent, size: 20),
          ),
        )),
        const SizedBox(width: 13),
        Container(
          width: 34, height: 34,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            gradient: LinearGradient(
                colors: [_accent, _amber]),
            boxShadow: [
              BoxShadow(color: _accent.withOpacity(0.35), blurRadius: 10)
            ],
          ),
          child: const Icon(Icons.construction_rounded,
              size: 17, color: Colors.white),
        ),
        const SizedBox(width: 10),
        RichText(text: TextSpan(children: [
          const TextSpan(text: 'Safe', style: TextStyle(
            fontSize: 17, fontWeight: FontWeight.w900,
            color: _white, letterSpacing: -0.5,
          )),
          TextSpan(text: 'Net AI', style: TextStyle(
            fontSize: 17, fontWeight: FontWeight.w900,
            color: _accent, letterSpacing: -0.5,
          )),
        ])),
        const Spacer(),
        // Profile avatar
        GestureDetector(
          onTap: _showPhotoPopup,
          child: Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: _accent.withOpacity(0.5), width: 2),
              boxShadow: [
                BoxShadow(color: _accent.withOpacity(0.2), blurRadius: 10)
              ],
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

  // ── Greeting Block ────────────────────────────────────────────────────────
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
            color: _accent.withOpacity(0.08),
            borderRadius: BorderRadius.circular(100),
            border: Border.all(color: _accent.withOpacity(0.22)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 6, height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle, color: _accent,
                boxShadow: [
                  BoxShadow(color: _accent.withOpacity(0.6), blurRadius: 6)
                ],
              ),
            ),
            const SizedBox(width: 5),
            Text('On Duty', style: TextStyle(
              fontSize: 10.5, color: _accent, fontWeight: FontWeight.w700,
            )),
          ]),
        ),
      ]),
      const SizedBox(height: 4),
      Text(
        username_.isNotEmpty ? username_ : 'Worker',
        style: const TextStyle(
          fontSize: 26, fontWeight: FontWeight.w900,
          color: _white, letterSpacing: -0.8,
        ),
      ),
      const SizedBox(height: 4),
      const Text(
        'Manage your work requests and profile',
        style: TextStyle(fontSize: 12.5, color: _muted),
      ),
    ]);
  }

  // ── Status Strip ──────────────────────────────────────────────────────────
  Widget _buildStatusStrip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: _panel.withOpacity(0.8),
        border: Border.all(color: _accent.withOpacity(0.1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _StatusItem(icon: Icons.verified_rounded,         label: 'Verified',   color: _teal),
          _VertDivider(color: _accent),
          _StatusItem(icon: Icons.work_rounded,              label: 'Active',     color: _accent),

        ],
      ),
    );
  }

  // ── Quick Actions ─────────────────────────────────────────────────────────
  Widget _buildQuickActions(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _SectionHeader(
          label: 'Quick Actions', icon: Icons.bolt_rounded, color: _accent),
      const SizedBox(height: 14),
      Row(children: [
        // View Requests — primary CTA
        Expanded(
          flex: 3,
          child: GestureDetector(
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => WorkerViewRequests())),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  colors: [_accent, _amber],
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                      color: _accent.withOpacity(0.4),
                      blurRadius: 24, offset: const Offset(0, 8)),
                  BoxShadow(
                      color: _accent.withOpacity(0.15),
                      blurRadius: 40, spreadRadius: 2),
                ],
                border: Border.all(color: Colors.white.withOpacity(0.1)),
              ),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 42, height: 42,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.18),
                        border: Border.all(
                            color: Colors.white.withOpacity(0.25), width: 1.5),
                      ),
                      child: const Icon(Icons.assignment_rounded,
                          color: Colors.white, size: 20),
                    ),
                    const SizedBox(height: 14),
                    const Text('View Requests', style: TextStyle(
                      color: Colors.white, fontSize: 15,
                      fontWeight: FontWeight.w900, letterSpacing: -0.2,
                    )),
                    const SizedBox(height: 4),
                    Text('See pending & active jobs',
                        style: TextStyle(
                            color: Colors.white.withOpacity(0.7),
                            fontSize: 11.5)),
                  ]),
            ),
          ),
        ),
        const SizedBox(width: 12),
        // View Profile — secondary
        Expanded(
          flex: 2,
          child: GestureDetector(
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => WorkerViewProfilePage())),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: _panel.withOpacity(0.9),
                border: Border.all(color: _accent.withOpacity(0.2)),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.2), blurRadius: 16)
                ],
              ),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 42, height: 42,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: _accent.withOpacity(0.1),
                        border: Border.all(color: _accent.withOpacity(0.25)),
                      ),
                      child: Icon(Icons.person_rounded, color: _accent, size: 20),
                    ),
                    const SizedBox(height: 14),
                    const Text('My Profile', style: TextStyle(
                      color: _white, fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    )),
                    const SizedBox(height: 4),
                    Text('Edit your info',
                        style: TextStyle(
                            color: _muted.withOpacity(0.7), fontSize: 11)),
                  ]),
            ),
          ),
        ),
      ]),
    ]);
  }

  // ── About Section ─────────────────────────────────────────────────────────
  Widget _buildAboutSection() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [_panel.withOpacity(0.95), _deep.withOpacity(0.9)],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        border: Border.all(color: _accent.withOpacity(0.1)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 20)
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          height: 2, margin: const EdgeInsets.only(bottom: 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(2),
            gradient: LinearGradient(colors: [
              Colors.transparent,
              _accent.withOpacity(0.55),
              Colors.transparent,
            ]),
          ),
        ),
        Row(children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: _accent.withOpacity(0.1),
              border: Border.all(color: _accent.withOpacity(0.22)),
            ),
            child: Icon(Icons.info_outline_rounded, color: _accent, size: 18),
          ),
          const SizedBox(width: 12),
          const Text('Worker Portal', style: TextStyle(
            fontSize: 15, fontWeight: FontWeight.w800, color: _white,
          )),
        ]),
        const SizedBox(height: 14),
        const Text(
          'Welcome to the SafeNet AI Worker Portal. You can manage incoming service '
              'requests from residents, update your profile, and stay notified about '
              'new job opportunities in your community — all in one place.',
          style: TextStyle(fontSize: 12.5, color: _muted, height: 1.65),
        ),
        const SizedBox(height: 16),
        Wrap(spacing: 8, runSpacing: 8, children: [
          _TagChip(label: 'Request Management', color: _accent),
          _TagChip(label: 'AI Verified',        color: _teal),
          _TagChip(label: 'Real-time Alerts',   color: _amber),
          _TagChip(label: 'Community Jobs',     color: _cyan),
        ]),
      ]),
    );
  }

  // ── Feature Cards ─────────────────────────────────────────────────────────
  Widget _buildFeatureCards() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _SectionHeader(
          label: 'Your Tools', icon: Icons.apps_rounded, color: _accent),
      const SizedBox(height: 14),
      Column(children: [
        Row(children: [
          Expanded(child: _FeatureCard(
            icon: Icons.assignment_turned_in_rounded,
            title: 'Job Requests',
            subtitle: 'Accept or decline resident requests',
            color: _accent,
          )),
          const SizedBox(width: 12),
          Expanded(child: _FeatureCard(
            icon: Icons.face_retouching_natural_rounded,
            title: 'Face Verified',
            subtitle: 'AI-powered entry verification',
            color: _teal,
          )),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: _FeatureCard(
            icon: Icons.edit_rounded,
            title: 'Edit Profile',
            subtitle: 'Keep your info up to date',
            color: _cyan,
          )),
          const SizedBox(width: 12),
          Expanded(child: _FeatureCard(
            icon: Icons.notifications_active_rounded,
            title: 'Notifications',
            subtitle: 'Instant job alert updates',
            color: _amber,
          )),
        ]),
      ]),
    ]);
  }

  // ── Worker Tips ───────────────────────────────────────────────────────────
  Widget _buildWorkerTips() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _SectionHeader(
          label: 'Worker Tips',
          icon: Icons.lightbulb_outline_rounded,
          color: _amber),
      const SizedBox(height: 12),
      _TipItem(
        icon: Icons.assignment_rounded, color: _accent,
        text: 'Check the Requests section regularly for new job assignments.',
      ),
      const SizedBox(height: 10),
      _TipItem(
        icon: Icons.camera_front_rounded, color: _teal,
        text:
        'Your face is scanned at entry — keep your profile photo up to date.',
      ),
      const SizedBox(height: 10),
      _TipItem(
        icon: Icons.info_rounded, color: _cyan,
        text:
        'Accepting a request notifies the resident immediately in real time.',
      ),
    ]);
  }

  // ── Drawer ────────────────────────────────────────────────────────────────
  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      backgroundColor: _navy,
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF050F20), Color(0xFF071528)],
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
          ),
          border: Border(right: BorderSide(color: _accent.withOpacity(0.1))),
        ),
        child: Column(children: [
          _buildDrawerHeader(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                _DrawerItem(
                  icon: Icons.home_rounded,
                  label: 'Home',
                  color: _accent,
                  onTap: () => Navigator.pop(context),
                ),
                _DrawerItem(
                  icon: Icons.person_outline_rounded,
                  label: 'View Profile',
                  color: _cyan,
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(
                          builder: (_) => WorkerViewProfilePage())),
                ),
                _DrawerItem(
                  icon: Icons.assignment_rounded,
                  label: 'Requests',
                  color: _amber,
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => WorkerViewRequests())),
                ),
                const SizedBox(height: 8),
                Divider(color: _accent.withOpacity(0.1), height: 1),
                const SizedBox(height: 8),
                _DrawerItem(
                  icon: Icons.logout_rounded,
                  label: 'Log Out',
                  color: _muted,
                  onTap: () => Navigator.pushReplacement(context,
                      MaterialPageRoute(builder: (_) => const LoginPage())),
                ),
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
          colors: [
            _accent.withOpacity(0.22),
            _amber.withOpacity(0.07),
          ],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        border: Border(
            bottom: BorderSide(color: _accent.withOpacity(0.15))),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          GestureDetector(
            onTap: _showPhotoPopup,
            child: Container(
              width: 66, height: 66,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _accent.withOpacity(0.55), width: 2.5),
                boxShadow: [
                  BoxShadow(color: _accent.withOpacity(0.25), blurRadius: 16)
                ],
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
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                username_.isNotEmpty ? username_ : 'Worker',
                style: const TextStyle(
                  color: _white, fontSize: 16, fontWeight: FontWeight.w800,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: _accent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(color: _accent.withOpacity(0.3)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    width: 6, height: 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle, color: _accent,
                      boxShadow: [
                        BoxShadow(
                            color: _accent.withOpacity(0.7), blurRadius: 6)
                      ],
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text('Worker', style: TextStyle(
                    color: _accent, fontSize: 11, fontWeight: FontWeight.w700,
                  )),
                ]),
              ),
            ]),
          ),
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
//  SHARED LOCAL WIDGETS
// ═══════════════════════════════════════════════════════════════════════════════

class _StatusItem extends StatelessWidget {
  final IconData icon;
  final String   label;
  final Color    color;
  const _StatusItem(
      {required this.icon, required this.label, required this.color});
  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 28, height: 28,
          decoration: BoxDecoration(
              shape: BoxShape.circle, color: color.withOpacity(0.1)),
          child: Icon(icon, color: color, size: 14),
        ),
        const SizedBox(width: 7),
        Text(label,
            style: TextStyle(
                fontSize: 11.5, color: color, fontWeight: FontWeight.w700)),
      ]);
}

class _VertDivider extends StatelessWidget {
  final Color color;
  const _VertDivider({required this.color});
  @override
  Widget build(BuildContext context) => Container(
    width: 1, height: 28, color: color.withOpacity(0.14),
  );
}

class _SectionHeader extends StatelessWidget {
  final String  label;
  final IconData icon;
  final Color   color;
  const _SectionHeader(
      {required this.label, required this.icon, required this.color});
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
    Text(label,
        style: TextStyle(
            fontSize: 13, fontWeight: FontWeight.w800, color: color)),
    const SizedBox(width: 10),
    Expanded(
        child: Container(
          height: 1,
          decoration: BoxDecoration(
            gradient: LinearGradient(
                colors: [color.withOpacity(0.2), Colors.transparent]),
          ),
        )),
  ]);
}

class _TagChip extends StatelessWidget {
  final String label;
  final Color  color;
  const _TagChip({required this.label, required this.color});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: color.withOpacity(0.08),
      borderRadius: BorderRadius.circular(100),
      border: Border.all(color: color.withOpacity(0.25)),
    ),
    child: Text(label,
        style: TextStyle(
            fontSize: 11, color: color, fontWeight: FontWeight.w700)),
  );
}

class _FeatureCard extends StatelessWidget {
  final IconData icon;
  final String   title, subtitle;
  final Color    color;
  const _FeatureCard(
      {required this.icon,
        required this.title,
        required this.subtitle,
        required this.color});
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
        BoxShadow(
            color: Colors.black.withOpacity(0.2), blurRadius: 12),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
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
        Text(title,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: color,
                height: 1.3),
            maxLines: 2,
            overflow: TextOverflow.ellipsis),
        const SizedBox(height: 4),
        Text(subtitle,
            style: const TextStyle(
                fontSize: 10,
                color: Color(0xFF7A96BC),
                height: 1.4),
            maxLines: 2,
            overflow: TextOverflow.ellipsis),
      ],
    ),
  );
}

class _TipItem extends StatelessWidget {
  final IconData icon;
  final Color    color;
  final String   text;
  const _TipItem(
      {required this.icon, required this.color, required this.text});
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
      Expanded(
          child: Text(text,
              style: const TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF7A96BC),
                  height: 1.45))),
    ]),
  );
}

class _DrawerItem extends StatelessWidget {
  final IconData     icon;
  final String       label;
  final Color        color;
  final VoidCallback onTap;
  const _DrawerItem(
      {required this.icon,
        required this.label,
        required this.color,
        required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding:
      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
        Text(label,
            style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFFCDD8EE))),
        const Spacer(),
        Icon(Icons.chevron_right_rounded,
            color: color.withOpacity(0.35), size: 18),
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