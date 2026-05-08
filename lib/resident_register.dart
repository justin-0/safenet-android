import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:location/location.dart' as loc;
// ignore: depend_on_referenced_packages
import 'package:shared_preferences/shared_preferences.dart';

import 'login.dart';

class ResidentRegisterPage extends StatefulWidget {
  const ResidentRegisterPage({super.key});
  @override
  State<ResidentRegisterPage> createState() => _ResidentRegisterPageState();
}

class _ResidentRegisterPageState extends State<ResidentRegisterPage>
    with SingleTickerProviderStateMixin {

  final _nameCtrl    = TextEditingController();
  final _userCtrl    = TextEditingController();
  final _emailCtrl   = TextEditingController();
  final _phoneCtrl   = TextEditingController();
  final _passCtrl    = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _houseCtrl   = TextEditingController();
  final _dobCtrl     = TextEditingController();
  final _latCtrl     = TextEditingController();
  final _lngCtrl     = TextEditingController();

  String? _gender;
  bool _obscurePass    = true;
  bool _obscureConfirm = true;
  bool _loading        = false;
  bool _locLoading     = false;

  File? _photo1, _photo2, _photo3;
  final Map<String, String?> _err = {};

  final _picker   = ImagePicker();
  final _location = loc.Location();

  late AnimationController _anim;
  late Animation<double>   _fade;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _fade = CurvedAnimation(parent: _anim, curve: Curves.easeOut);
    _anim.forward();
  }

  @override
  void dispose() { _anim.dispose(); super.dispose(); }

  bool _validate() {
    _err.clear();
    final name    = _nameCtrl.text.trim();
    final user    = _userCtrl.text.trim();
    final email   = _emailCtrl.text.trim();
    final phone   = _phoneCtrl.text.trim();
    final pass    = _passCtrl.text.trim();
    final confirm = _confirmCtrl.text.trim();
    final house   = _houseCtrl.text.trim();
    final dob     = _dobCtrl.text.trim();

    if (name.isEmpty) { _err['name'] = 'Full name is required'; }
    else if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(name)) { _err['name'] = 'Alphabets only'; }
    if (user.isEmpty) _err['user'] = 'Username is required';
    if (email.isEmpty) { _err['email'] = 'Email is required'; }
    else if (!RegExp(r'^[\w.+\-]+@[a-zA-Z\d\-]+(\.[a-zA-Z\d\-]+)*\.[a-zA-Z]+$').hasMatch(email)) {
      _err['email'] = 'Enter a valid email';
    }
    if (phone.isEmpty) { _err['phone'] = 'Phone number is required'; }
    else if (!RegExp(r'^\d{10}$').hasMatch(phone)) { _err['phone'] = 'Must be 10 digits'; }
    if (pass.isEmpty) { _err['pass'] = 'Password is required'; }
    else if (pass.length < 6) { _err['pass'] = 'Minimum 6 characters'; }
    if (confirm.isEmpty) { _err['confirm'] = 'Please confirm password'; }
    else if (pass != confirm) { _err['confirm'] = 'Passwords do not match'; }
    if (house.isEmpty) _err['house'] = 'House number is required';
    if (dob.isEmpty)   _err['dob']   = 'Date of birth is required';
    if (_gender == null) _err['gender'] = 'Please select gender';
    if (_photo1 == null) _err['photo1'] = 'Profile photo is required';
    if (_latCtrl.text.isEmpty) _err['loc'] = 'Please fetch your location';

    setState(() {});
    return _err.isEmpty;
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _locLoading = true);
    try {
      bool enabled = await _location.serviceEnabled();
      if (!enabled) {
        enabled = await _location.requestService();
        if (!enabled) { setState(() => _locLoading = false); return; }
      }
      var perm = await _location.hasPermission();
      if (perm == loc.PermissionStatus.denied) {
        perm = await _location.requestPermission();
        if (perm != loc.PermissionStatus.granted) { setState(() => _locLoading = false); return; }
      }
      final pos = await _location.getLocation();
      _latCtrl.text = pos.latitude?.toStringAsFixed(6) ?? '';
      _lngCtrl.text = pos.longitude?.toStringAsFixed(6) ?? '';
      _err.remove('loc');
    } catch (_) {
      Fluttertoast.showToast(msg: 'Failed to get location');
    }
    setState(() => _locLoading = false);
  }

  Future<void> _pickPhoto(int slot) async {
    final picked = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked == null) return;
    setState(() {
      if (slot == 1) { _photo1 = File(picked.path); _err.remove('photo1'); }
      if (slot == 2)   _photo2 = File(picked.path);
      if (slot == 3)   _photo3 = File(picked.path);
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 20),
      firstDate: DateTime(1940),
      lastDate: DateTime(now.year - 10),
      builder: (ctx, child) => Theme(
        data: ThemeData.dark().copyWith(
          colorScheme: const ColorScheme.dark(
            primary: kCyan, onPrimary: kNavy, surface: kDeep, onSurface: kWhite,
          ),
          dialogBackgroundColor: kDeep,
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      _dobCtrl.text =
      '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      _err.remove('dob');
      setState(() {});
    }
  }

  Future<void> _register() async {
    if (!_validate()) {
      Fluttertoast.showToast(msg: 'Please fix the errors below');
      return;
    }
    setState(() => _loading = true);
    final sh  = await SharedPreferences.getInstance();
    final url = sh.getString('url') ?? '';
    try {
      final req = http.MultipartRequest('POST', Uri.parse('$url/resident_register/'));
      req.fields.addAll({
        'username':     _userCtrl.text.trim(),
        'password':     _passCtrl.text.trim(),
        'name':         _nameCtrl.text.trim(),
        'gender':       _gender!,
        'dob':          _dobCtrl.text.trim(),
        'phone':        _phoneCtrl.text.trim(),
        'email':        _emailCtrl.text.trim(),
        'house_number': _houseCtrl.text.trim(),
        'latitude':     _latCtrl.text,
        'longitude':    _lngCtrl.text,
      });
      req.files.add(await http.MultipartFile.fromPath('photo1', _photo1!.path));
      if (_photo2 != null) req.files.add(await http.MultipartFile.fromPath('photo2', _photo2!.path));
      if (_photo3 != null) req.files.add(await http.MultipartFile.fromPath('photo3', _photo3!.path));

      final streamed = await req.send();
      final res      = await http.Response.fromStream(streamed);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['status'] == 'ok') {
          Fluttertoast.showToast(msg: 'Registration successful! Awaiting approval.');
          if (mounted) Navigator.pop(context);
        } else {
          Fluttertoast.showToast(msg: data['message'] ?? 'Registration failed');
        }
      } else {
        Fluttertoast.showToast(msg: 'Server error');
      }
    } catch (_) {
      Fluttertoast.showToast(msg: 'Connection failed');
    }
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return SNPageShell(
      child: SafeArea(
        child: FadeTransition(
          opacity: _fade,
          child: Column(children: [
            SNTopBar(
              title: 'Resident Registration',
              subtitle: 'Create your resident account',
              badgeLabel: 'Resident',
              badgeIcon: Icons.home_rounded,
              badgeColor: kCyan,
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
                child: Column(children: [

                  // ── PERSONAL INFO ──────────────────────────────────────────
                  SNCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const SNSectionLabel(
                        label: 'Personal Information',
                        icon: Icons.person_outline_rounded,
                      ),
                      const SizedBox(height: 18),

                      SNTextField(
                        controller: _nameCtrl,
                        hint: 'Full Name',
                        icon: Icons.badge_outlined,
                        errorText: _err['name'],
                      ),
                      const SizedBox(height: 13),
                      SNTextField(
                        controller: _userCtrl,
                        hint: 'Username',
                        icon: Icons.alternate_email_rounded,
                        errorText: _err['user'],
                      ),
                      const SizedBox(height: 13),
                      SNTextField(
                        controller: _emailCtrl,
                        hint: 'Email Address',
                        icon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        errorText: _err['email'],
                      ),
                      const SizedBox(height: 13),
                      SNTextField(
                        controller: _phoneCtrl,
                        hint: 'Phone Number (10 digits)',
                        icon: Icons.phone_outlined,
                        keyboardType: TextInputType.phone,
                        errorText: _err['phone'],
                      ),
                      const SizedBox(height: 13),

                      // DOB tappable field
                      GestureDetector(
                        onTap: _pickDate,
                        child: AbsorbPointer(
                          child: SNTextField(
                            controller: _dobCtrl,
                            hint: 'Date of Birth',
                            icon: Icons.calendar_today_outlined,
                            errorText: _err['dob'],
                            suffixIcon: const Icon(Icons.expand_more_rounded, color: kMuted, size: 22),
                          ),
                        ),
                      ),
                      const SizedBox(height: 13),

                      // Gender selector
                      _GenderSelector(
                        selected: _gender,
                        error: _err['gender'],
                        onSelect: (v) => setState(() { _gender = v; _err.remove('gender'); }),
                      ),
                      const SizedBox(height: 13),

                      SNTextField(
                        controller: _houseCtrl,
                        hint: 'House / Flat Number',
                        icon: Icons.home_outlined,
                        errorText: _err['house'],
                      ),
                    ]),
                  ),

                  const SizedBox(height: 14),

                  // ── LOCATION ───────────────────────────────────────────────
                  SNCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const SNSectionLabel(label: 'Location', icon: Icons.location_on_outlined),
                      const SizedBox(height: 14),
                      const SNInfoChip(
                        text: 'Used for emergency SOS alerts and community verification.',
                      ),
                      const SizedBox(height: 14),

                      Row(children: [
                        Expanded(child: SNTextField(
                          controller: _latCtrl,
                          hint: 'Latitude',
                          icon: Icons.my_location_rounded,
                          readOnly: true,
                          keyboardType: TextInputType.number,
                          errorText: _err['loc'],
                        )),
                        const SizedBox(width: 10),
                        Expanded(child: SNTextField(
                          controller: _lngCtrl,
                          hint: 'Longitude',
                          icon: Icons.explore_outlined,
                          readOnly: true,
                          keyboardType: TextInputType.number,
                        )),
                      ]),
                      const SizedBox(height: 14),

                      // Location button
                      _LocationButton(
                        loading: _locLoading,
                        captured: _latCtrl.text.isNotEmpty,
                        onTap: _getCurrentLocation,
                      ),
                    ]),
                  ),

                  const SizedBox(height: 14),

                  // ── PHOTOS ─────────────────────────────────────────────────
                  SNCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const SNSectionLabel(label: 'Face Recognition Photos', icon: Icons.photo_camera_outlined),
                      const SizedBox(height: 10),
                      const SNInfoChip(
                        text: 'Photo 1 is your profile photo (required). Photos 2 & 3 improve AI recognition accuracy.',
                      ),
                      const SizedBox(height: 16),
                      Row(children: [
                        _PhotoSlot(
                          label: 'Profile *',
                          sublabel: 'Required',
                          file: _photo1,
                          accentColor: kCyan,
                          error: _err['photo1'],
                          onTap: () => _pickPhoto(1),
                        ),
                        const SizedBox(width: 10),
                        _PhotoSlot(
                          label: 'Training 2',
                          sublabel: 'Optional',
                          file: _photo2,
                          accentColor: kCyan,
                          onTap: () => _pickPhoto(2),
                        ),
                        const SizedBox(width: 10),
                        _PhotoSlot(
                          label: 'Training 3',
                          sublabel: 'Optional',
                          file: _photo3,
                          accentColor: kCyan,
                          onTap: () => _pickPhoto(3),
                        ),
                      ]),
                    ]),
                  ),

                  const SizedBox(height: 14),

                  // ── SECURITY ───────────────────────────────────────────────
                  SNCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const SNSectionLabel(label: 'Security', icon: Icons.lock_outline_rounded),
                      const SizedBox(height: 18),

                      SNTextField(
                        controller: _passCtrl,
                        hint: 'Password (min 6 characters)',
                        icon: Icons.lock_outline_rounded,
                        obscure: _obscurePass,
                        errorText: _err['pass'],
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePass ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                            color: kMuted, size: 19,
                          ),
                          onPressed: () => setState(() => _obscurePass = !_obscurePass),
                        ),
                      ),
                      const SizedBox(height: 13),
                      SNTextField(
                        controller: _confirmCtrl,
                        hint: 'Confirm Password',
                        icon: Icons.lock_reset_outlined,
                        obscure: _obscureConfirm,
                        errorText: _err['confirm'],
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                            color: kMuted, size: 19,
                          ),
                          onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                        ),
                      ),
                    ]),
                  ),

                  const SizedBox(height: 14),

                  // Approval notice
                  const SNInfoChip(
                    text: 'Your account will be reviewed by the community authority before you can log in.',
                  ),

                  const SizedBox(height: 20),

                  // Submit
                  _loading
                      ? const Center(
                    child: SizedBox(
                      width: 30, height: 30,
                      child: CircularProgressIndicator(color: kCyan, strokeWidth: 2.5),
                    ),
                  )
                      : SNGradientButton(
                    label: 'REGISTER AS RESIDENT',
                    icon: Icons.how_to_reg_rounded,
                    onPressed: _register,
                  ),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  PAGE-LOCAL WIDGETS
// ═══════════════════════════════════════════════════════════════════════════════

class _GenderSelector extends StatelessWidget {
  final String? selected;
  final String? error;
  final void Function(String) onSelect;
  const _GenderSelector({required this.selected, this.error, required this.onSelect});

  static const _options = [
    ('Male',   Icons.male_rounded),
    ('Female', Icons.female_rounded),
    ('Other',  Icons.transgender_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(
        'Gender',
        style: TextStyle(fontSize: 12, color: kMuted, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 9),
      Row(children: _options.map((opt) {
        final (label, icon) = opt;
        final sel = selected == label;
        final isLast = opt == _options.last;
        return Expanded(child: Padding(
          padding: EdgeInsets.only(right: isLast ? 0 : 8),
          child: GestureDetector(
            onTap: () => onSelect(label),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 46,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: sel ? kCyan.withOpacity(0.12) : kDeep.withOpacity(0.7),
                border: Border.all(
                  color: sel ? kCyan.withOpacity(0.5) : kCyan.withOpacity(0.1),
                  width: sel ? 1.5 : 1,
                ),
                boxShadow: sel
                    ? [BoxShadow(color: kCyan.withOpacity(0.1), blurRadius: 10)]
                    : [],
              ),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(icon, size: 15, color: sel ? kCyan : kMuted),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: sel ? FontWeight.w800 : FontWeight.w500,
                    color: sel ? kCyan : kMuted,
                  ),
                ),
              ]),
            ),
          ),
        ));
      }).toList()),
      if (error != null)
        Padding(
          padding: const EdgeInsets.only(top: 6, left: 4),
          child: Row(children: [
            Icon(Icons.error_outline_rounded, size: 12, color: kError.withOpacity(0.8)),
            const SizedBox(width: 4),
            Text(error!, style: TextStyle(color: kError.withOpacity(0.9), fontSize: 11.5)),
          ]),
        ),
    ]);
  }
}

class _LocationButton extends StatelessWidget {
  final bool loading, captured;
  final VoidCallback onTap;
  const _LocationButton({required this.loading, required this.captured, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: loading ? null : onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: double.infinity,
      height: 50,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(13),
        color: captured ? kTeal.withOpacity(0.09) : kDeep.withOpacity(0.8),
        border: Border.all(
          color: captured ? kTeal.withOpacity(0.45) : kTeal.withOpacity(0.25),
          width: captured ? 1.5 : 1,
        ),
        boxShadow: captured
            ? [BoxShadow(color: kTeal.withOpacity(0.12), blurRadius: 14)]
            : [],
      ),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        if (loading)
          const SizedBox(
            width: 16, height: 16,
            child: CircularProgressIndicator(color: kTeal, strokeWidth: 2),
          )
        else
          Icon(
            captured ? Icons.gps_fixed_rounded : Icons.gps_not_fixed_rounded,
            color: kTeal, size: 18,
          ),
        const SizedBox(width: 10),
        Text(
          loading ? 'Fetching location...'
              : captured ? '✓  Location Captured'
              : 'Fetch Current Location',
          style: TextStyle(
            color: kTeal,
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
          ),
        ),
      ]),
    ),
  );
}

class _PhotoSlot extends StatelessWidget {
  final String label, sublabel;
  final File? file;
  final String? error;
  final Color accentColor;
  final VoidCallback onTap;

  const _PhotoSlot({
    required this.label,
    required this.sublabel,
    this.file,
    this.error,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(children: [
      GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 96,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: kDeep.withOpacity(0.7),
            border: Border.all(
              color: error != null
                  ? kError.withOpacity(0.6)
                  : file != null
                  ? accentColor.withOpacity(0.5)
                  : accentColor.withOpacity(0.14),
              width: file != null ? 1.5 : 1,
            ),
            image: file != null
                ? DecorationImage(image: FileImage(file!), fit: BoxFit.cover)
                : null,
            boxShadow: file != null
                ? [BoxShadow(color: accentColor.withOpacity(0.14), blurRadius: 12)]
                : [],
          ),
          child: file == null
              ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(
              width: 34, height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accentColor.withOpacity(0.1),
                border: Border.all(color: accentColor.withOpacity(0.2)),
              ),
              child: Icon(Icons.add_a_photo_outlined, color: accentColor.withOpacity(0.6), size: 16),
            ),
            const SizedBox(height: 6),
            Text('Tap to add', style: TextStyle(fontSize: 9.5, color: accentColor.withOpacity(0.5))),
          ])
              : Align(
            alignment: Alignment.topRight,
            child: Container(
              margin: const EdgeInsets.all(6),
              width: 22, height: 22,
              decoration: const BoxDecoration(shape: BoxShape.circle, color: kTeal),
              child: const Icon(Icons.check_rounded, size: 14, color: kNavy),
            ),
          ),
        ),
      ),
      const SizedBox(height: 6),
      Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: error != null ? kError : (file != null ? accentColor : kMuted),
        ),
      ),
      Text(
        sublabel,
        style: TextStyle(fontSize: 9.5, color: kMuted.withOpacity(0.55)),
      ),
    ]),
  );
}