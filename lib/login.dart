import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'package:safenet_ai_app/resident_home.dart';
import 'package:safenet_ai_app/worker_home.dart';
import 'resident_register.dart';
import 'worker_register.dart';
import 'dart:convert';
import 'dart:math' as math;
import 'package:shared_preferences/shared_preferences.dart';

import 'main.dart';


// ═══════════════════════════════════════════════════════════════════════════════
//  BRAND TOKENS
// ═══════════════════════════════════════════════════════════════════════════════
const Color kNavy   = Color(0xFF020810);
const Color kDeep   = Color(0xFF040D1F);
const Color kPanel  = Color(0xFF061228);
const Color kCard   = Color(0xFF071630);
const Color kCyan   = Color(0xFF00D4FF);
const Color kTeal   = Color(0xFF00F0C8);
const Color kBlue   = Color(0xFF0057FF);
const Color kAmber  = Color(0xFFFFB800);
const Color kError  = Color(0xFFFF4D6A);
const Color kWhite  = Color(0xFFEEF4FF);
const Color kMuted  = Color(0xFF6B82A8);
const Color kBorder = Color(0x1700D4FF);

// ═══════════════════════════════════════════════════════════════════════════════
//  LOGIN PAGE
// ═══════════════════════════════════════════════════════════════════════════════
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage>
    with SingleTickerProviderStateMixin {
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;
  bool _loading = false;

  late AnimationController _anim;
  late Animation<double>   _fade;
  late Animation<Offset>   _slide;

  @override
  void initState() {
    super.initState();
    _anim  = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _fade  = CurvedAnimation(parent: _anim, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
        .animate(CurvedAnimation(parent: _anim, curve: Curves.easeOut));
    _anim.forward();
  }

  @override
  void dispose() { _anim.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        Navigator.pushReplacement(context,
            MaterialPageRoute(builder: (_) => const MyHomePage(title: '')));
        return true;
      },
      child: SNPageShell(
        child: SafeArea(
          child: FadeTransition(
            opacity: _fade,
            child: SlideTransition(
              position: _slide,
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
                  child: Column(children: [
                    const SizedBox(height: 20),

                    // ── Logo cluster ──
                    _SNLogoHero(),
                    const SizedBox(height: 20),

                    // ── Login card ──
                    SNCard(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const _SNCardHeader(
                          icon: Icons.login_rounded,
                          title: 'Welcome Back',
                          sub: 'Sign in to your account',
                        ),
                        const SizedBox(height: 16),
                        _AiBadge(),
                        const SizedBox(height: 20),

                        SNTextField(
                          controller: _userCtrl,
                          hint: 'Username',
                          icon: Icons.person_outline_rounded,
                        ),
                        const SizedBox(height: 13),
                        SNTextField(
                          controller: _passCtrl,
                          hint: 'Password',
                          icon: Icons.lock_outline_rounded,
                          obscure: _obscure,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                              color: kMuted, size: 20,
                            ),
                            onPressed: () => setState(() => _obscure = !_obscure),
                          ),
                        ),
                        const SizedBox(height: 22),
                        _loading
                            ? const Center(child: SizedBox(
                          width: 28, height: 28,
                          child: CircularProgressIndicator(color: kCyan, strokeWidth: 2.5),
                        ))
                            : SNGradientButton(
                          label: 'SIGN IN',
                          icon: Icons.arrow_forward_rounded,
                          onPressed: _login,
                        ),
                      ]),
                    ),

                    const SizedBox(height: 16),

                    // ── Register card ──
                    SNCard(
                      child: Column(children: [
                        Row(children: [
                          Container(
                            width: 34, height: 34,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              color: kCyan.withOpacity(0.1),
                              border: Border.all(color: kCyan.withOpacity(0.2)),
                            ),
                            child: const Icon(Icons.person_add_outlined, color: kCyan, size: 17),
                          ),
                          const SizedBox(width: 11),
                          const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text("New to SafeNet AI?",
                                style: TextStyle(color: kWhite, fontSize: 14, fontWeight: FontWeight.w700)),
                            Text("Choose your account type",
                                style: TextStyle(color: kMuted, fontSize: 11.5)),
                          ]),
                        ]),
                        const SizedBox(height: 16),
                        Row(children: [
                          Expanded(child: _RoleButton(
                            label: 'Resident',
                            sub: 'Home owner',
                            icon: Icons.home_rounded,
                            color: kCyan,
                            onTap: () => Navigator.push(context,
                                MaterialPageRoute(builder: (_) => const ResidentRegisterPage())),
                          )),
                          const SizedBox(width: 11),
                          Expanded(child: _RoleButton(
                            label: 'Worker',
                            sub: 'Service provider',
                            icon: Icons.construction_rounded,
                            color: kAmber,
                            onTap: () => Navigator.push(context,
                                MaterialPageRoute(builder: (_) => const WorkerRegisterPage())),
                          )),
                        ]),
                      ]),
                    ),

                    const SizedBox(height: 28),
                    Text(
                      'Your Residence. Smarter. Safer. Connected.',
                      style: TextStyle(color: kMuted.withOpacity(0.45), fontSize: 11.5, letterSpacing: 0.2),
                    ),
                    const SizedBox(height: 16),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _login() async {
    final user = _userCtrl.text.trim();
    final pass = _passCtrl.text.trim();

    if (user.isEmpty || pass.isEmpty) {
      Fluttertoast.showToast(msg: 'Enter username and password');
      return;
    }

    setState(() => _loading = true);

    final sh  = await SharedPreferences.getInstance();
    final url = sh.getString('url') ?? '';

    try {

      final res = await http.post(
        Uri.parse('$url/login_app/'),
        body: {
          'username': user,
          'password': pass
        },
      );

      if (res.statusCode == 200) {

        final d = jsonDecode(res.body);

        if (d['status'] == 'ok') {

          sh.setString('lid', d['lid'].toString());
          sh.setString('group', d['group']);

          if (d['group'] == 'resident') {

            Fluttertoast.showToast(msg: 'Welcome Resident');

            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => const ResidentHomePage(),
              ),
            );

          } else if (d['group'] == 'worker') {

            Fluttertoast.showToast(msg: 'Welcome Worker');

            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => const WorkerHomePage(),
              ),
            );

          }

        } else {
          Fluttertoast.showToast(msg: d['message']);
        }

      } else {
        Fluttertoast.showToast(msg: 'Server error');
      }

    } catch (e) {
      Fluttertoast.showToast(msg: 'Connection failed');
    }

    setState(() => _loading = false);
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  LOGIN PAGE PRIVATE WIDGETS
// ═══════════════════════════════════════════════════════════════════════════════

class _SNLogoHero extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(children: [
    Stack(alignment: Alignment.center, children: [
      Container(
        width: 110, height: 110,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [kCyan.withOpacity(0.2), Colors.transparent],
          ),
        ),
      ),
      Container(
        width: 78, height: 78,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
            colors: [kBlue, kCyan],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(color: kCyan.withOpacity(0.45), blurRadius: 32, spreadRadius: 2),
            BoxShadow(color: kBlue.withOpacity(0.35), blurRadius: 16),
          ],
        ),
        child: const Icon(Icons.shield_rounded, size: 40, color: Colors.white),
      ),
    ]),
    const SizedBox(height: 14),
    RichText(text: const TextSpan(children: [
      TextSpan(text: 'Safe', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: kWhite, letterSpacing: -1)),
      TextSpan(text: 'Net ', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: kWhite, letterSpacing: -1)),
      TextSpan(text: 'AI',   style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: kCyan,  letterSpacing: -1)),
    ])),
    const SizedBox(height: 6),
    Text(
      'Smart Home Residence Management',
      style: TextStyle(color: kMuted, fontSize: 12.5, letterSpacing: 0.15),
    ),
  ]);
}

class _AiBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: kTeal.withOpacity(0.07),
      borderRadius: BorderRadius.circular(100),
      border: Border.all(color: kTeal.withOpacity(0.2)),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: 7, height: 7,
        decoration: BoxDecoration(
          shape: BoxShape.circle, color: kTeal,
          boxShadow: [BoxShadow(color: kTeal.withOpacity(0.6), blurRadius: 8)],
        ),
      ),
      const SizedBox(width: 8),
      const Text(
        'AI Monitoring Active',
        style: TextStyle(fontSize: 11, color: kTeal, fontWeight: FontWeight.w700, letterSpacing: 0.05),
      ),
    ]),
  );
}

class _RoleButton extends StatelessWidget {
  final String label, sub;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _RoleButton({
    required this.label,
    required this.sub,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: color.withOpacity(0.07),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 34, height: 34,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: color.withOpacity(0.14),
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: Icon(icon, size: 17, color: color),
        ),
        const SizedBox(height: 10),
        Text(label, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: color)),
        const SizedBox(height: 2),
        Text(sub, style: const TextStyle(fontSize: 11, color: kMuted)),
        const SizedBox(height: 8),
        Row(children: [
          Text('Register', style: TextStyle(fontSize: 11.5, color: color, fontWeight: FontWeight.w700)),
          const SizedBox(width: 4),
          Icon(Icons.arrow_forward_rounded, size: 13, color: color),
        ]),
      ]),
    ),
  );
}

// ═══════════════════════════════════════════════════════════════════════════════
//  SHARED WIDGETS — used across all pages
// ═══════════════════════════════════════════════════════════════════════════════

// ── SNPageShell — animated deep-space background ─────────────────────────────
class SNPageShell extends StatefulWidget {
  final Widget child;
  final Color orbAccent;
  const SNPageShell({super.key, required this.child, this.orbAccent = kBlue});

  @override
  State<SNPageShell> createState() => _SNPageShellState();
}

class _SNPageShellState extends State<SNPageShell>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(seconds: 6))
      ..repeat(reverse: true);
  }

  @override
  void dispose() { _pulse.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kNavy,
      body: Stack(children: [

        // 1 — Deep gradient base
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [kNavy, const Color(0xFF030D1E), const Color(0xFF040F22)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ),

        // 2 — Subtle grid texture
        Positioned.fill(child: CustomPaint(painter: _GridPainter())),

        // 3 — Animated pulsing orbs
        AnimatedBuilder(
          animation: _pulse,
          builder: (_, __) {
            final t = _pulse.value;
            return Stack(children: [
              Positioned(
                top: -80 - t * 20,
                right: -60 + t * 15,
                child: _GlowOrb(
                  size: 340 + t * 40,
                  color: widget.orbAccent.withOpacity(0.13 + t * 0.04),
                ),
              ),
              Positioned(
                bottom: 60 - t * 15,
                left: -70 + t * 10,
                child: _GlowOrb(
                  size: 260 + t * 30,
                  color: kTeal.withOpacity(0.08 + t * 0.03),
                ),
              ),
            ]);
          },
        ),

        // 4 — Page content  ← THE FIX: widget.child was missing before
        widget.child,

      ]),
    );
  }
}

// ── SNCard — elevated glass card ─────────────────────────────────────────────
class SNCard extends StatelessWidget {
  final Widget child;
  final Color? accentColor;
  const SNCard({super.key, required this.child, this.accentColor});

  @override
  Widget build(BuildContext context) {
    final accent = accentColor ?? kCyan;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [
            const Color(0xFF071630).withOpacity(0.95),
            const Color(0xFF040D1F).withOpacity(0.9),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: accent.withOpacity(0.12)),
        boxShadow: [
          BoxShadow(color: kBlue.withOpacity(0.08), blurRadius: 40, offset: const Offset(0, 8)),
          BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Glowing accent top line
          Container(
            height: 2,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              gradient: LinearGradient(
                colors: [Colors.transparent, accent.withOpacity(0.6), Colors.transparent],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            child: child,
          ),
        ],
      ),
    );
  }
}

// ── SNTextField — premium animated input ────────────────────────────────────
class SNTextField extends StatefulWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final TextInputType? keyboardType;
  final bool obscure;
  final Widget? suffixIcon;
  final bool readOnly;
  final String? errorText;
  final Color? accentColor;
  final int? maxLines;

  const SNTextField({
    super.key,
    required this.controller,
    required this.hint,
    required this.icon,
    this.keyboardType,
    this.obscure    = false,
    this.suffixIcon,
    this.readOnly   = false,
    this.errorText,
    this.accentColor,
    this.maxLines   = 1,
  });

  @override
  State<SNTextField> createState() => _SNTextFieldState();
}

class _SNTextFieldState extends State<SNTextField> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final accent   = widget.accentColor ?? (widget.readOnly ? kTeal : kCyan);
    final hasError = widget.errorText != null;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Focus(
        onFocusChange: (v) => setState(() => _focused = v),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            color: widget.readOnly
                ? kTeal.withOpacity(0.04)
                : (_focused ? kCard : kDeep.withOpacity(0.8)),
            border: Border.all(
              color: hasError
                  ? kError.withOpacity(0.6)
                  : _focused
                  ? accent.withOpacity(0.55)
                  : accent.withOpacity(0.14),
              width: _focused || hasError ? 1.5 : 1,
            ),
            boxShadow: _focused && !hasError
                ? [BoxShadow(color: accent.withOpacity(0.12), blurRadius: 14, spreadRadius: 1)]
                : [],
          ),
          child: TextField(
            controller: widget.controller,
            obscureText: widget.obscure,
            keyboardType: widget.keyboardType,
            readOnly: widget.readOnly,
            maxLines: widget.obscure ? 1 : widget.maxLines,
            style: const TextStyle(color: kWhite, fontSize: 13.5, fontWeight: FontWeight.w500),
            decoration: InputDecoration(
              hintText: widget.hint,
              hintStyle: TextStyle(color: kMuted.withOpacity(0.6), fontSize: 13),
              prefixIcon: Padding(
                padding: const EdgeInsets.only(left: 2),
                child: Icon(
                  widget.icon,
                  color: hasError
                      ? kError.withOpacity(0.8)
                      : (_focused ? accent : kMuted),
                  size: 19,
                ),
              ),
              suffixIcon: widget.suffixIcon,
              filled: false,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
            ),
          ),
        ),
      ),
      if (hasError)
        Padding(
          padding: const EdgeInsets.only(top: 5, left: 4),
          child: Row(children: [
            Icon(Icons.error_outline_rounded, size: 12, color: kError.withOpacity(0.8)),
            const SizedBox(width: 4),
            Text(
              widget.errorText!,
              style: TextStyle(color: kError.withOpacity(0.9), fontSize: 11.5),
            ),
          ]),
        ),
    ]);
  }
}

// ── SNGradientButton — press-scale CTA ───────────────────────────────────────
class SNGradientButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final List<Color>? colors;

  const SNGradientButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.colors,
  });

  @override
  State<SNGradientButton> createState() => _SNGradientButtonState();
}

class _SNGradientButtonState extends State<SNGradientButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final grad = widget.colors ?? [kBlue, kCyan];
    return GestureDetector(
      onTapDown:   (_) => setState(() => _pressed = true),
      onTapUp:     (_) { setState(() => _pressed = false); widget.onPressed(); },
      onTapCancel: ()  => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Container(
          width: double.infinity, height: 52,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: LinearGradient(
              colors: grad,
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            boxShadow: [
              BoxShadow(
                color: grad.last.withOpacity(_pressed ? 0.15 : 0.3),
                blurRadius: 24, offset: const Offset(0, 8),
              ),
              BoxShadow(color: grad.first.withOpacity(0.2), blurRadius: 12),
            ],
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(widget.icon, color: Colors.white, size: 18),
            const SizedBox(width: 10),
            Text(
              widget.label,
              style: const TextStyle(
                fontSize: 13.5, fontWeight: FontWeight.w800,
                color: Colors.white, letterSpacing: 0.8,
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// ── SNTopBar — page header with back button ───────────────────────────────────
class SNTopBar extends StatelessWidget {
  final String title, subtitle, badgeLabel;
  final IconData badgeIcon;
  final Color badgeColor;

  const SNTopBar({
    super.key,
    required this.title,
    required this.subtitle,
    required this.badgeLabel,
    required this.badgeIcon,
    required this.badgeColor,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
    decoration: BoxDecoration(
      color: kDeep.withOpacity(0.6),
      border: Border(bottom: BorderSide(color: kCyan.withOpacity(0.07))),
    ),
    child: Row(children: [
      GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Container(
          width: 40, height: 40,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: kCyan.withOpacity(0.07),
            border: Border.all(color: kCyan.withOpacity(0.18)),
          ),
          child: const Icon(Icons.arrow_back_ios_new_rounded, color: kCyan, size: 16),
        ),
      ),
      const SizedBox(width: 13),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title,    style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: kWhite)),
        Text(subtitle, style: const TextStyle(fontSize: 11.5, color: kMuted)),
      ])),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: badgeColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: badgeColor.withOpacity(0.28)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(badgeIcon, size: 12, color: badgeColor),
          const SizedBox(width: 5),
          Text(
            badgeLabel,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: badgeColor),
          ),
        ]),
      ),
    ]),
  );
}

// ── SNSectionLabel — section divider ─────────────────────────────────────────
class SNSectionLabel extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color? color;

  const SNSectionLabel({
    super.key,
    required this.label,
    required this.icon,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? kCyan;
    return Row(children: [
      Container(
        width: 26, height: 26,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: c.withOpacity(0.1),
          border: Border.all(color: c.withOpacity(0.2)),
        ),
        child: Icon(icon, size: 13, color: c),
      ),
      const SizedBox(width: 9),
      Text(
        label,
        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: c, letterSpacing: 0.05),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Container(
          height: 1,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [c.withOpacity(0.2), Colors.transparent]),
          ),
        ),
      ),
    ]);
  }
}

// ── SNInfoChip — info / tip banner ───────────────────────────────────────────
class SNInfoChip extends StatelessWidget {
  final String text;
  final Color? color;

  const SNInfoChip({super.key, required this.text, this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ?? kCyan;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.withOpacity(0.14)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          margin: const EdgeInsets.only(top: 1),
          child: Icon(Icons.info_outline_rounded, color: c.withOpacity(0.65), size: 15),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text, style: const TextStyle(fontSize: 12, color: kMuted, height: 1.55)),
        ),
      ]),
    );
  }
}

// ── _SNCardHeader — card title block ─────────────────────────────────────────
class _SNCardHeader extends StatelessWidget {
  final IconData icon;
  final String title, sub;
  const _SNCardHeader({required this.icon, required this.title, required this.sub});

  @override
  Widget build(BuildContext context) => Row(children: [
    Container(
      width: 40, height: 40,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: const LinearGradient(colors: [kBlue, kCyan]),
        boxShadow: [BoxShadow(color: kCyan.withOpacity(0.3), blurRadius: 12)],
      ),
      child: Icon(icon, size: 19, color: Colors.white),
    ),
    const SizedBox(width: 12),
    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: kWhite)),
      Text(sub,   style: const TextStyle(fontSize: 11.5, color: kMuted)),
    ]),
  ]);
}

// ── SNStepIndicator — animated pill step bar ─────────────────────────────────
class SNStepIndicator extends StatelessWidget {
  final int total, current;
  final Color color;
  const SNStepIndicator({
    super.key,
    required this.total,
    required this.current,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: List.generate(total, (i) {
      final done   = i < current;
      final active = i == current;
      return Row(children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: active ? 28 : 8,
          height: 8,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            color: done || active ? color : color.withOpacity(0.18),
          ),
        ),
        if (i < total - 1) const SizedBox(width: 5),
      ]);
    }),
  );
}

// ═══════════════════════════════════════════════════════════════════════════════
//  BACKGROUND HELPERS
// ═══════════════════════════════════════════════════════════════════════════════

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFF00D4FF).withOpacity(0.028)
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