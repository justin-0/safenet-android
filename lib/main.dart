import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'login.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SafeNet AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Nunito',
      ),
      home: const MyHomePage(title: 'SafeNet AI'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});
  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> with SingleTickerProviderStateMixin {
  TextEditingController ipc = TextEditingController();
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  // ── Brand colors ──────────────────────────────────────────────────
  static const Color _navy      = Color(0xFF030B18);
  static const Color _deep      = Color(0xFF060F20);
  static const Color _mid       = Color(0xFF0A1830);
  static const Color _blue      = Color(0xFF0057FF);
  static const Color _cyan      = Color(0xFF00D4FF);
  static const Color _teal      = Color(0xFF00F0C8);
  static const Color _white     = Color(0xFFEEF4FF);
  static const Color _muted     = Color(0xFF6A84A8);
  static const Color _border    = Color(0x26000000); // rgba(0,212,255,0.14)

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _navy,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF020810), Color(0xFF030D1E), Color(0xFF041228), Color(0xFF061628)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: [0.0, 0.35, 0.6, 1.0],
          ),
        ),
        child: Stack(
          children: [
            // Grid overlay
            Positioned.fill(child: _GridOverlay()),

            // Orb 1 — top right
            Positioned(
              top: -80, right: -60,
              child: _GlowOrb(size: 380, color: _blue.withOpacity(0.18)),
            ),
            // Orb 2 — bottom left
            Positioned(
              bottom: 80, left: -80,
              child: _GlowOrb(size: 300, color: _teal.withOpacity(0.10)),
            ),

            // Main content
            SafeArea(
              child: FadeTransition(
                opacity: _fadeAnim,
                child: SlideTransition(
                  position: _slideAnim,
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        children: [
                          // ── Logo ────────────────────────────────
                          Container(
                            width: 88,
                            height: 88,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(22),
                              gradient: const LinearGradient(
                                colors: [_blue, _cyan],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              boxShadow: [
                                BoxShadow(color: _cyan.withOpacity(0.4), blurRadius: 28, spreadRadius: 2),
                                BoxShadow(color: _blue.withOpacity(0.4), blurRadius: 14),
                              ],
                            ),
                            child: const Icon(Icons.shield_rounded, size: 44, color: Colors.white),
                          ),

                          const SizedBox(height: 18),

                          // App name
                          RichText(
                            text: const TextSpan(
                              children: [
                                TextSpan(
                                  text: 'Safe',
                                  style: TextStyle(
                                    fontSize: 30, fontWeight: FontWeight.w800,
                                    color: _white, letterSpacing: -0.5,
                                  ),
                                ),
                                TextSpan(
                                  text: 'Net AI',
                                  style: TextStyle(
                                    fontSize: 30, fontWeight: FontWeight.w800,
                                    color: _cyan, letterSpacing: -0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 6),

                          const Text(
                            'Smart Home Residence Management',
                            style: TextStyle(color: _muted, fontSize: 13.5),
                          ),

                          const SizedBox(height: 36),

                          // ── Config card ─────────────────────────
                          _GlassCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Card header
                                Row(
                                  children: [
                                    Container(
                                      width: 36, height: 36,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(10),
                                        gradient: const LinearGradient(colors: [_blue, _cyan]),
                                      ),
                                      child: const Icon(Icons.wifi_rounded, size: 18, color: Colors.white),
                                    ),
                                    const SizedBox(width: 12),
                                    const Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('Server Configuration',
                                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _white)),
                                        Text('Enter server IP to connect',
                                            style: TextStyle(fontSize: 12, color: _muted)),
                                      ],
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 24),

                                // IP field
                                _CyanTextField(
                                  controller: ipc,
                                  hint: 'e.g. 192.168.1.10',
                                  icon: Icons.router_rounded,
                                  keyboardType: TextInputType.number,
                                ),

                                const SizedBox(height: 20),

                                // Continue button
                                _GradientButton(
                                  label: 'CONTINUE',
                                  icon: Icons.arrow_forward_rounded,
                                  onPressed: sendData,
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 28),

                          // Stats strip
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [

                              const SizedBox(width: 10),
                              _StatChip(label: 'AI Powered', icon: Icons.memory_rounded),
                              const SizedBox(width: 10),
                              _StatChip(label: '24/7 Safe', icon: Icons.security_rounded),
                            ],
                          ),

                          const SizedBox(height: 24),

                          Text(
                            'Your Residence. Smarter. Safer. Connected.',
                            style: TextStyle(color: _muted.withOpacity(0.7), fontSize: 12),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void sendData() async {
    String ipdata = ipc.text.trim();
    if (ipdata.isEmpty) return;

    SharedPreferences sh = await SharedPreferences.getInstance();
    sh.setString("ip", ipdata);
    sh.setString("url", "http://$ipdata:8000");
    sh.setString("img_url", "http://$ipdata:8000");

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginPage()),
    );
  }
}

// ─── Shared Widgets ──────────────────────────────────────────────────────────

class _GridOverlay extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _GridPainter());
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF00D4FF).withOpacity(0.04)
      ..strokeWidth = 1;
    const spacing = 60.0;
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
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
  Widget build(BuildContext context) {
    return Container(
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
}

class _GlassCard extends StatelessWidget {
  final Widget child;
  const _GlassCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: const Color(0xFF060F20).withOpacity(0.75),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFF00D4FF).withOpacity(0.14), width: 1),
        boxShadow: [
          BoxShadow(color: const Color(0xFF0057FF).withOpacity(0.12), blurRadius: 40, spreadRadius: 0),
        ],
      ),
      child: child,
    );
  }
}

class _CyanTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final TextInputType? keyboardType;
  final bool obscure;

  const _CyanTextField({
    required this.controller,
    required this.hint,
    required this.icon,
    this.keyboardType,
    this.obscure = false,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      style: const TextStyle(color: Color(0xFFEEF4FF), fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0x996A84A8)),
        prefixIcon: Icon(icon, color: const Color(0xFF00D4FF), size: 20),
        filled: true,
        fillColor: const Color(0xFF030B18).withOpacity(0.8),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: const Color(0xFF00D4FF).withOpacity(0.14)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: const Color(0xFF00D4FF).withOpacity(0.14)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: const Color(0xFF00D4FF).withOpacity(0.5), width: 1.5),
        ),
      ),
    );
  }
}

class _GradientButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  const _GradientButton({required this.label, required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0057FF), Color(0xFF00D4FF)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(13),
          boxShadow: [
            BoxShadow(color: const Color(0xFF00D4FF).withOpacity(0.28), blurRadius: 24, offset: const Offset(0, 8)),
            BoxShadow(color: const Color(0xFF0057FF).withOpacity(0.3), blurRadius: 14),
          ],
        ),
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
          ),
          onPressed: onPressed,
          icon: Icon(icon, color: Colors.white, size: 18),
          label: Text(label, style: const TextStyle(
            fontSize: 15, fontWeight: FontWeight.w800,
            color: Colors.white, letterSpacing: 0.6,
          )),
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final IconData icon;
  const _StatChip({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFF00D4FF).withOpacity(0.08),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: const Color(0xFF00D4FF).withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: const Color(0xFF00D4FF)),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(
            fontSize: 11.5, color: Color(0xFF00D4FF), fontWeight: FontWeight.w700,
          )),
        ],
      ),
    );
  }
}