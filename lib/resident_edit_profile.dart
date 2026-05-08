import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ResidentEditProfilePage extends StatefulWidget {
  const ResidentEditProfilePage({super.key});
  @override
  State<ResidentEditProfilePage> createState() => _ResidentEditProfilePageState();
}

class _ResidentEditProfilePageState extends State<ResidentEditProfilePage>
    with SingleTickerProviderStateMixin {

  final _nameCtrl  = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _houseCtrl = TextEditingController();
  final _dobCtrl   = TextEditingController();

  String? _gender;
  File?   _photo1;
  String  photoUrl = '';
  bool    _loading = false;
  bool    _loadingProfile = true;

  final picker = ImagePicker();
  final Map<String, String?> _err = {};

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
    loadProfile();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _nameCtrl.dispose(); _emailCtrl.dispose();
    _phoneCtrl.dispose(); _houseCtrl.dispose(); _dobCtrl.dispose();
    super.dispose();
  }

  // ── Load ──────────────────────────────────────────────────────────────────
  Future<void> loadProfile() async {
    SharedPreferences sh = await SharedPreferences.getInstance();
    String url = sh.getString('url')!;
    String lid = sh.getString('lid')!;
    try {
      final res = await http.post(Uri.parse('$url/resident_profile/'), body: {'lid': lid});
      var data = jsonDecode(res.body);
      if (data['status'] == 'ok') {
        setState(() {
          _nameCtrl.text  = data['name']         ?? '';
          _emailCtrl.text = data['email']        ?? '';
          _phoneCtrl.text = data['phone']        ?? '';
          _houseCtrl.text = data['house_number'] ?? '';
          _dobCtrl.text   = data['dob']          ?? '';
          _gender         = data['gender'];
          photoUrl        = data['photo1']       ?? '';
          if (photoUrl.isNotEmpty && !photoUrl.startsWith('http')) photoUrl = url + photoUrl;
          _loadingProfile = false;
        });
        _animCtrl.forward();
      }
    } catch (_) { setState(() => _loadingProfile = false); }
  }

  // ── Validate ──────────────────────────────────────────────────────────────
  bool _validate() {
    _err.clear();
    if (_nameCtrl.text.trim().isEmpty)  _err['name']   = 'Name required';
    if (_emailCtrl.text.trim().isEmpty) _err['email']  = 'Email required';
    final ph = _phoneCtrl.text.trim();
    if (ph.isEmpty) _err['phone'] = 'Phone required';
    else if (!RegExp(r'^\d{10}$').hasMatch(ph)) _err['phone'] = 'Must be 10 digits';
    if (_houseCtrl.text.trim().isEmpty) _err['house']  = 'House number required';
    if (_dobCtrl.text.trim().isEmpty)   _err['dob']    = 'DOB required';
    if (_gender == null)                _err['gender'] = 'Select gender';
    setState(() {});
    return _err.isEmpty;
  }

  // ── Pick photo ────────────────────────────────────────────────────────────
  Future<void> pickPhoto() async {
    final img = await picker.pickImage(source: ImageSource.gallery);
    if (img != null) setState(() => _photo1 = File(img.path));
  }

  // ── Pick DOB ──────────────────────────────────────────────────────────────
  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 20),
      firstDate: DateTime(1940),
      lastDate: DateTime(now.year - 5),
      builder: (ctx, child) => Theme(
        data: ThemeData.dark().copyWith(
          colorScheme: const ColorScheme.dark(
            primary: _cyan, onPrimary: _navy,
            surface: Color(0xFF0A1A34), onSurface: _white,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      _dobCtrl.text =
      '${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}';
    }
  }

  // ── Update ────────────────────────────────────────────────────────────────
  Future<void> updateProfile() async {
    if (!_validate()) { Fluttertoast.showToast(msg: 'Fix errors before saving'); return; }
    setState(() => _loading = true);
    try {
      SharedPreferences sh = await SharedPreferences.getInstance();
      String url = sh.getString('url')!;
      String lid = sh.getString('lid')!;
      var req = http.MultipartRequest('POST', Uri.parse('$url/resident_editprofile/'));
      req.fields['lid']          = lid;
      req.fields['name']         = _nameCtrl.text;
      req.fields['email']        = _emailCtrl.text;
      req.fields['phone']        = _phoneCtrl.text;
      req.fields['house_number'] = _houseCtrl.text;
      req.fields['dob']          = _dobCtrl.text;
      req.fields['gender']       = _gender!;
      if (_photo1 != null) {
        req.files.add(await http.MultipartFile.fromPath('photo1', _photo1!.path));
      }
      var res = await req.send();
      if (res.statusCode == 200) {
        Fluttertoast.showToast(msg: 'Profile updated');
        Navigator.pop(context);
      } else {
        Fluttertoast.showToast(msg: 'Update failed');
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
        Positioned.fill(
          child: const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF040D1C), Color(0xFF061428), Color(0xFF071830)],
                begin: Alignment.topCenter, end: Alignment.bottomCenter,
              ),
            ),
          ),
        ),
        Positioned.fill(child: CustomPaint(painter: _GridPainter())),
        Positioned(top: -50, right: -40,
            child: _GlowOrb(size: 260, color: _blue.withOpacity(0.13))),
        Positioned(bottom: 60, left: -50,
            child: _GlowOrb(size: 200, color: _teal.withOpacity(0.07))),

        SafeArea(
          child: Column(children: [
            _buildAppBar(context),
            Expanded(
              child: _loadingProfile
                  ? Center(child: CircularProgressIndicator(color: _cyan, strokeWidth: 2))
                  : FadeTransition(
                opacity: _fadeAnim,
                child: SlideTransition(
                  position: _slideAnim,
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      // Photo picker
                      _buildPhotoPicker(),
                      const SizedBox(height: 24),

                      // Personal info card
                      _buildSectionHeader('Personal Details', Icons.person_outline_rounded, _cyan),
                      const SizedBox(height: 12),
                      _buildCard(children: [
                        _buildField(ctrl: _nameCtrl,  label: 'Full Name',    icon: Icons.badge_rounded,   color: _cyan,  errKey: 'name'),
                        _buildField(ctrl: _emailCtrl, label: 'Email',        icon: Icons.email_rounded,   color: _teal,  errKey: 'email'),
                        _buildField(ctrl: _phoneCtrl, label: 'Phone',        icon: Icons.phone_rounded,   color: _cyan,  errKey: 'phone', keyboardType: TextInputType.phone),
                        _buildField(ctrl: _houseCtrl, label: 'House Number', icon: Icons.home_rounded,    color: _amber, errKey: 'house'),
                      ]),
                      const SizedBox(height: 20),

                      // DOB + Gender card
                      _buildSectionHeader('Additional Info', Icons.info_outline_rounded, _teal),
                      const SizedBox(height: 12),
                      _buildCard(children: [
                        _buildDateField(),
                        const SizedBox(height: 4),
                        _buildGenderSelector(),
                        if (_err['gender'] != null)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
                            child: Text(_err['gender']!, style: const TextStyle(fontSize: 11, color: _red)),
                          ),
                      ]),
                      const SizedBox(height: 28),

                      // Save button
                      _buildSaveButton(),
                    ]),
                  ),
                ),
              ),
            ),
          ]),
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
          child: const Icon(Icons.edit_rounded, size: 17, color: Colors.white),
        ),
        const SizedBox(width: 10),
        RichText(text: const TextSpan(children: [
          TextSpan(text: 'Edit ', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: _white, letterSpacing: -0.5)),
          TextSpan(text: 'Profile', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: _cyan, letterSpacing: -0.5)),
        ])),
      ]),
    );
  }

  // ── Photo Picker ──────────────────────────────────────────────────────────
  Widget _buildPhotoPicker() {
    final screenHeight = MediaQuery.of(context).size.height;
    ImageProvider? imgProvider;
    if (_photo1 != null) {
      imgProvider = FileImage(_photo1!);
    } else if (photoUrl.isNotEmpty) {
      imgProvider = NetworkImage(photoUrl);
    }

    return GestureDetector(
      onTap: pickPhoto,
      child: Stack(
        alignment: Alignment.bottomRight,
        children: [
          Container(
            width: double.infinity,
            height: screenHeight * 2 / 5,
            decoration: BoxDecoration(
              color: _panel,
              border: Border(bottom: BorderSide(color: _cyan.withOpacity(0.2), width: 1.5)),
              borderRadius: BorderRadius.circular(20),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: imgProvider != null
                  ? Image(image: imgProvider, fit: BoxFit.cover, width: double.infinity)
                  : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.add_photo_alternate_rounded,
                    color: _muted.withOpacity(0.4), size: 64),
                const SizedBox(height: 12),
                Text('Tap to add photo',
                    style: TextStyle(color: _muted.withOpacity(0.5), fontSize: 13)),
              ]),
            ),
          ),

          // Gradient overlay at bottom
          if (imgProvider != null)
            Positioned(
              bottom: 0, left: 0, right: 0,
              child: Container(
                height: 80,
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
                  gradient: LinearGradient(
                    colors: [Colors.transparent, _navy.withOpacity(0.7)],
                    begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),

          // Camera FAB
          Positioned(
            bottom: 14, right: 14,
            child: Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(colors: [_blue, _cyan]),
                boxShadow: [BoxShadow(color: _cyan.withOpacity(0.4), blurRadius: 14)],
              ),
              child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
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
    required String errKey,
    TextInputType keyboardType = TextInputType.text,
  }) {
    final hasErr = _err[errKey] != null;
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
                errorText: hasErr ? _err[errKey] : null,
                errorStyle: const TextStyle(color: _red, fontSize: 10.5),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 6),
              ),
              onChanged: (_) { if (hasErr) { _err.remove(errKey); setState(() {}); } },
            ),
          ),
        ]),
        Divider(height: 16, color: _cyan.withOpacity(0.07)),
      ]),
    );
  }

  // ── Date Field ────────────────────────────────────────────────────────────
  Widget _buildDateField() {
    final hasErr = _err['dob'] != null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        GestureDetector(
          onTap: _pickDate,
          child: Row(children: [
            Container(
              width: 34, height: 34,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(9),
                color: _amber.withOpacity(0.1),
                border: Border.all(color: _amber.withOpacity(0.22)),
              ),
              child: const Icon(Icons.cake_rounded, color: _amber, size: 16),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Date of Birth', style: TextStyle(
                color: _muted.withOpacity(0.8), fontSize: 12,
              )),
              const SizedBox(height: 4),
              Text(
                _dobCtrl.text.isNotEmpty ? _dobCtrl.text : 'Tap to select',
                style: TextStyle(
                  color: _dobCtrl.text.isNotEmpty ? _white : _muted.withOpacity(0.5),
                  fontSize: 13.5, fontWeight: FontWeight.w600,
                ),
              ),
              if (hasErr)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(_err['dob']!, style: const TextStyle(color: _red, fontSize: 10.5)),
                ),
            ])),
            Icon(Icons.chevron_right_rounded, color: _amber.withOpacity(0.4), size: 18),
          ]),
        ),
        Divider(height: 16, color: _cyan.withOpacity(0.07)),
      ]),
    );
  }

  // ── Gender Selector ───────────────────────────────────────────────────────
  Widget _buildGenderSelector() {
    const options = ['Male', 'Female', 'Other'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Gender', style: TextStyle(
          color: _muted.withOpacity(0.8), fontSize: 12,
          fontWeight: FontWeight.w600,
        )),
        const SizedBox(height: 10),
        Row(children: options.map((opt) {
          final selected = _gender == opt;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() { _gender = opt; _err.remove('gender'); }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: EdgeInsets.only(right: opt != 'Other' ? 8 : 0),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: selected ? _cyan.withOpacity(0.15) : Colors.transparent,
                  border: Border.all(
                    color: selected ? _cyan.withOpacity(0.6) : _muted.withOpacity(0.2),
                    width: selected ? 1.5 : 1,
                  ),
                ),
                child: Center(
                  child: Text(opt, style: TextStyle(
                    fontSize: 12.5, fontWeight: FontWeight.w700,
                    color: selected ? _cyan : _muted,
                  )),
                ),
              ),
            ),
          );
        }).toList()),
      ]),
    );
  }

  // ── Save Button ───────────────────────────────────────────────────────────
  Widget _buildSaveButton() {
    return GestureDetector(
      onTap: _loading ? null : updateProfile,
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
            const SizedBox(
              width: 20, height: 20,
              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
            )
          else ...[
            Container(
              width: 32, height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.18),
              ),
              child: const Icon(Icons.check_rounded, color: Colors.white, size: 17),
            ),
            const SizedBox(width: 12),
            const Text('Save Changes', style: TextStyle(
              color: Colors.white, fontSize: 15,
              fontWeight: FontWeight.w800, letterSpacing: 0.3,
            )),
          ],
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