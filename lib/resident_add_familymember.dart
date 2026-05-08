import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'resident_view_familymembers.dart';

class ResidentAddFamilyMember extends StatefulWidget {
  const ResidentAddFamilyMember({super.key});
  @override
  State<ResidentAddFamilyMember> createState() => _ResidentAddFamilyMemberState();
}

class _ResidentAddFamilyMemberState extends State<ResidentAddFamilyMember>
    with SingleTickerProviderStateMixin {

  final _nameCtrl     = TextEditingController();
  final _ageCtrl      = TextEditingController();
  final _relationCtrl = TextEditingController();
  final _phoneCtrl    = TextEditingController();

  String _gender = '';
  File? photo1, photo2, photo3;
  bool  _loading = false;

  final picker = ImagePicker();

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
    _animCtrl  = AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
    _fadeAnim  = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _nameCtrl.dispose(); _ageCtrl.dispose();
    _relationCtrl.dispose(); _phoneCtrl.dispose();
    super.dispose();
  }

  // ── Pick image ────────────────────────────────────────────────────────────
  Future<void> pickImage(int slot) async {
    final img = await picker.pickImage(source: ImageSource.gallery);
    if (img != null) {
      setState(() {
        if (slot == 1) photo1 = File(img.path);
        if (slot == 2) photo2 = File(img.path);
        if (slot == 3) photo3 = File(img.path);
      });
    }
  }

  // ── Validate ──────────────────────────────────────────────────────────────
  bool validate() {
    if (_nameCtrl.text.trim().isEmpty) {
      Fluttertoast.showToast(msg: 'Name required'); return false;
    }
    if (!RegExp(r'^[a-zA-Z ]+$').hasMatch(_nameCtrl.text.trim())) {
      Fluttertoast.showToast(msg: 'Name must contain alphabets only'); return false;
    }
    if (_phoneCtrl.text.trim().isEmpty) {
      Fluttertoast.showToast(msg: 'Phone required'); return false;
    }
    if (!RegExp(r'^\d{10}$').hasMatch(_phoneCtrl.text.trim())) {
      Fluttertoast.showToast(msg: 'Phone must be 10 digits'); return false;
    }
    if (_ageCtrl.text.trim().isEmpty) {
      Fluttertoast.showToast(msg: 'Age required'); return false;
    }
    if (!RegExp(r'^\d+$').hasMatch(_ageCtrl.text.trim())) {
      Fluttertoast.showToast(msg: 'Age must be a number'); return false;
    }
    if (_relationCtrl.text.trim().isEmpty) {
      Fluttertoast.showToast(msg: 'Relationship required'); return false;
    }
    if (_gender.isEmpty) {
      Fluttertoast.showToast(msg: 'Select gender'); return false;
    }
    if (photo1 == null) {
      Fluttertoast.showToast(msg: 'Main photo is required'); return false;
    }
    return true;
  }

  // ── Submit ────────────────────────────────────────────────────────────────
  Future<void> addMember() async {
    if (!validate()) return;
    setState(() => _loading = true);
    try {
      SharedPreferences sh = await SharedPreferences.getInstance();
      String url = sh.getString('url')!;
      String lid = sh.getString('lid')!;
      var req = http.MultipartRequest('POST', Uri.parse('$url/resident_add_familymember/'));
      req.fields['lid']          = lid;
      req.fields['name']         = _nameCtrl.text;
      req.fields['gender']       = _gender;
      req.fields['age']          = _ageCtrl.text;
      req.fields['relationship'] = _relationCtrl.text;
      req.fields['phone']        = _phoneCtrl.text;
      req.files.add(await http.MultipartFile.fromPath('photo1', photo1!.path));
      if (photo2 != null) req.files.add(await http.MultipartFile.fromPath('photo2', photo2!.path));
      if (photo3 != null) req.files.add(await http.MultipartFile.fromPath('photo3', photo3!.path));
      var res = await req.send();
      if (res.statusCode == 200) {
        Fluttertoast.showToast(msg: 'Family Member Added');
        Navigator.pushReplacement(context,
            MaterialPageRoute(builder: (_) => const ResidentViewFamilyMembers()));
      } else {
        Fluttertoast.showToast(msg: 'Failed to add member');
      }
    } catch (_) { Fluttertoast.showToast(msg: 'Network error'); }
    setState(() => _loading = false);
  }

  // ── BUILD ─────────────────────────────────────────────────────────────────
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
        Positioned(top: -50, right: -40,
            child: _GlowOrb(size: 260, color: _blue.withOpacity(0.13))),
        Positioned(bottom: 60, left: -50,
            child: _GlowOrb(size: 200, color: _teal.withOpacity(0.07))),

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

                    // ── Face Recognition Photos ────────────────────────────
                    _buildSectionHeader('Face Recognition Photos', Icons.face_retouching_natural_rounded, _cyan),
                    const SizedBox(height: 6),
                    Text(
                      'Photo 1 is required. Photos 2 & 3 improve AI recognition accuracy.',
                      style: TextStyle(fontSize: 11.5, color: _muted.withOpacity(0.7), height: 1.5),
                    ),
                    const SizedBox(height: 14),
                    _buildPhotoSlots(),
                    const SizedBox(height: 24),

                    // ── Personal Details ───────────────────────────────────
                    _buildSectionHeader('Member Details', Icons.person_outline_rounded, _teal),
                    const SizedBox(height: 12),
                    _buildCard(children: [
                      _buildField(ctrl: _nameCtrl,     label: 'Full Name',     icon: Icons.badge_rounded,         color: _cyan,  keyboardType: TextInputType.name),
                      _buildField(ctrl: _phoneCtrl,    label: 'Phone',         icon: Icons.phone_rounded,         color: _teal,  keyboardType: TextInputType.phone),
                      _buildField(ctrl: _ageCtrl,      label: 'Age',           icon: Icons.cake_rounded,          color: _amber, keyboardType: TextInputType.number),
                      _buildField(ctrl: _relationCtrl, label: 'Relationship',  icon: Icons.family_restroom_rounded, color: _cyan, isLast: true),
                    ]),
                    const SizedBox(height: 20),

                    // ── Gender ─────────────────────────────────────────────
                    _buildSectionHeader('Gender', Icons.wc_rounded, _amber),
                    const SizedBox(height: 12),
                    _buildGenderSelector(),
                    const SizedBox(height: 28),

                    // ── Buttons ────────────────────────────────────────────
                    _buildAddButton(),
                    const SizedBox(height: 12),
                    _buildViewButton(context),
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
          child: const Icon(Icons.group_add_rounded, size: 17, color: Colors.white),
        ),
        const SizedBox(width: 10),
        RichText(text: const TextSpan(children: [
          TextSpan(text: 'Add ', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: _white, letterSpacing: -0.5)),
          TextSpan(text: 'Family Member', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: _cyan, letterSpacing: -0.5)),
        ])),
      ]),
    );
  }

  // ── Photo Slots ───────────────────────────────────────────────────────────
  Widget _buildPhotoSlots() {
    return Row(children: [
      // Photo 1 — main (larger)
      Expanded(
        flex: 2,
        child: _PhotoSlot(
          file: photo1, slot: 1, label: 'Main Photo *',
          color: _cyan, isMain: true,
          onTap: () => pickImage(1),
        ),
      ),
      const SizedBox(width: 10),
      // Photo 2 & 3 — optional (stacked)
      Expanded(
        flex: 1,
        child: Column(children: [
          _PhotoSlot(file: photo2, slot: 2, label: 'Photo 2', color: _teal, onTap: () => pickImage(2)),
          const SizedBox(height: 10),
          _PhotoSlot(file: photo3, slot: 3, label: 'Photo 3', color: _muted, onTap: () => pickImage(3)),
        ]),
      ),
    ]);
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
          gradient: LinearGradient(colors: [color.withOpacity(0.2), Colors.transparent]),
        ),
      )),
    ]);
  }

  // ── Card wrapper ──────────────────────────────────────────────────────────
  Widget _buildCard({required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: _panel.withOpacity(0.85),
        border: Border.all(color: _cyan.withOpacity(0.1)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 16)],
      ),
      child: Column(children: children),
    );
  }

  // ── Text Field ────────────────────────────────────────────────────────────
  Widget _buildField({
    required TextEditingController ctrl,
    required String label,
    required IconData icon,
    required Color color,
    TextInputType keyboardType = TextInputType.text,
    bool isLast = false,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 34, height: 34,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(9),
              color: color.withOpacity(0.1),
              border: Border.all(color: color.withOpacity(0.22)),
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: ctrl,
              keyboardType: keyboardType,
              style: const TextStyle(color: _white, fontSize: 13.5, fontWeight: FontWeight.w600),
              decoration: InputDecoration(
                labelText: label,
                labelStyle: TextStyle(color: _muted.withOpacity(0.8), fontSize: 12),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 6),
              ),
            ),
          ),
        ]),
        if (!isLast) Divider(height: 16, color: _cyan.withOpacity(0.07)),
        if (isLast) const SizedBox(height: 8),
      ]),
    );
  }

  // ── Gender Selector ───────────────────────────────────────────────────────
  Widget _buildGenderSelector() {
    const options = ['Male', 'Female', 'Other'];
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: _panel.withOpacity(0.85),
        border: Border.all(color: _cyan.withOpacity(0.1)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 16)],
      ),
      child: Row(children: options.map((opt) {
        final selected = _gender == opt;
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _gender = opt),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: EdgeInsets.only(right: opt != 'Other' ? 8 : 0),
              padding: const EdgeInsets.symmetric(vertical: 11),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: selected ? _cyan.withOpacity(0.15) : Colors.transparent,
                border: Border.all(
                  color: selected ? _cyan.withOpacity(0.6) : _muted.withOpacity(0.2),
                  width: selected ? 1.5 : 1,
                ),
              ),
              child: Center(child: Text(opt, style: TextStyle(
                fontSize: 12.5, fontWeight: FontWeight.w700,
                color: selected ? _cyan : _muted,
              ))),
            ),
          ),
        );
      }).toList()),
    );
  }

  // ── Add Button ────────────────────────────────────────────────────────────
  Widget _buildAddButton() {
    return GestureDetector(
      onTap: _loading ? null : addMember,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 17),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            colors: _loading
                ? [_muted.withOpacity(0.3), _muted.withOpacity(0.2)]
                : [_blue, _cyan],
            begin: Alignment.centerLeft, end: Alignment.centerRight,
          ),
          boxShadow: _loading ? [] : [
            BoxShadow(color: _cyan.withOpacity(0.35), blurRadius: 24, offset: const Offset(0, 8)),
            BoxShadow(color: _blue.withOpacity(0.2), blurRadius: 40, spreadRadius: 2),
          ],
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          if (_loading)
            const SizedBox(width: 20, height: 20,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
          else ...[
            Container(
              width: 32, height: 32,
              decoration: BoxDecoration(
                  shape: BoxShape.circle, color: Colors.white.withOpacity(0.18)),
              child: const Icon(Icons.person_add_rounded, color: Colors.white, size: 16),
            ),
            const SizedBox(width: 12),
            const Text('Add Family Member', style: TextStyle(
              color: Colors.white, fontSize: 15,
              fontWeight: FontWeight.w800, letterSpacing: 0.3,
            )),
          ],
        ]),
      ),
    );
  }

  // ── View Button ───────────────────────────────────────────────────────────
  Widget _buildViewButton(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => const ResidentViewFamilyMembers())),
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
                shape: BoxShape.circle, color: _cyan.withOpacity(0.1)),
            child: const Icon(Icons.people_rounded, color: _cyan, size: 16),
          ),
          const SizedBox(width: 12),
          const Text('View Family Members', style: TextStyle(
            color: _cyan, fontSize: 15,
            fontWeight: FontWeight.w700, letterSpacing: 0.2,
          )),
        ]),
      ),
    );
  }
}

// ── Photo Slot widget ─────────────────────────────────────────────────────────
class _PhotoSlot extends StatelessWidget {
  final File?      file;
  final int        slot;
  final String     label;
  final Color      color;
  final bool       isMain;
  final VoidCallback onTap;

  static const Color _panel = Color(0xFF0A1A34);
  static const Color _muted = Color(0xFF7A96BC);
  static const Color _navy  = Color(0xFF040D1C);

  const _PhotoSlot({
    required this.file, required this.slot,
    required this.label, required this.color,
    required this.onTap, this.isMain = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Container(
            height: isMain ? 200 : 95,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: _panel,
              border: Border.all(
                color: file != null ? color.withOpacity(0.5) : color.withOpacity(0.18),
                width: file != null ? 1.5 : 1,
              ),
              boxShadow: file != null
                  ? [BoxShadow(color: color.withOpacity(0.15), blurRadius: 16)]
                  : [],
            ),
            child: file != null
                ? ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: Image.file(file!, fit: BoxFit.cover, width: double.infinity),
            )
                : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                width: isMain ? 44 : 32, height: isMain ? 44 : 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withOpacity(0.1),
                  border: Border.all(color: color.withOpacity(0.25)),
                ),
                child: Icon(Icons.add_a_photo_rounded, color: color, size: isMain ? 20 : 15),
              ),
              if (isMain) ...[
                const SizedBox(height: 10),
                Text('Add Photo', style: TextStyle(
                  color: color, fontSize: 12, fontWeight: FontWeight.w700,
                )),
              ],
            ]),
          ),
          // Label badge at bottom
          Positioned(
            bottom: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: _navy.withOpacity(0.75),
                borderRadius: BorderRadius.circular(100),
                border: Border.all(color: color.withOpacity(0.3)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (file != null) ...[
                  Icon(Icons.check_circle_rounded, color: color, size: 10),
                  const SizedBox(width: 4),
                ],
                Text(label, style: TextStyle(
                  fontSize: 9.5, color: color, fontWeight: FontWeight.w700,
                )),
              ]),
            ),
          ),
        ],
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