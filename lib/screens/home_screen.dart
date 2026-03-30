import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../main.dart';
import '../services/api_service.dart';
import 'login_screen.dart';
import 'processing_screen.dart';
import '../widgets/option_pill.dart';
import '../widgets/credit_badge.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  File?   _image;
  int     _credits   = 0;
  bool    _loadingCredits = true;

  // Options
  String _gender     = 'male';
  String _ageRange   = '21-30';
  String _bodyFocus  = 'full';
  String _background = 'white_studio';

  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _fetchCredits();
  }

  Future<void> _fetchCredits() async {
    try {
      final c = await ApiService.getCredits();
      if (mounted) setState(() { _credits = c; _loadingCredits = false; });
    } catch (_) {
      if (mounted) setState(() => _loadingCredits = false);
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      imageQuality: 90,
      maxWidth: 1200,
    );
    if (picked != null && mounted) {
      setState(() => _image = File(picked.path));
    }
  }

  void _showImageSourceSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 36, height: 4,
              decoration: BoxDecoration(
                color: AppTheme.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined,
                  color: AppTheme.accent),
              title: const Text('Take a photo'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined,
                  color: AppTheme.accent),
              title: const Text('Choose from gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _generate() async {
    if (_image == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a clothing image first')),
      );
      return;
    }
    if (_credits < 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Not enough credits'),
          backgroundColor: AppTheme.error,
        ),
      );
      return;
    }

    final jobId = await Navigator.of(context).push<String?>(
      MaterialPageRoute(
        builder: (_) => ProcessingScreen(
          image:      _image!,
          gender:     _gender,
          ageRange:   _ageRange,
          bodyFocus:  _bodyFocus,
          background: _background,
        ),
      ),
    );

    if (jobId != null && mounted) {
      setState(() => _credits = (_credits - 1).clamp(0, 99999));
    }
  }

  Future<void> _logout() async {
    await ApiService.logout();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  bool get _isMannequin {
    final minAge = int.tryParse(_ageRange.split('-').first) ?? 99;
    return _gender == 'female' && minAge >= 16;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: RichText(
          text: const TextSpan(
            style: TextStyle(
              fontFamily: 'Georgia',
              fontSize: 22,
              color: AppTheme.text,
              letterSpacing: -0.5,
            ),
            children: [
              TextSpan(text: 'm4'),
              TextSpan(
                text: 'm',
                style: TextStyle(
                  color: AppTheme.accent,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
        actions: [
          CreditBadge(credits: _credits, loading: _loadingCredits),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.logout_outlined, size: 20),
            onPressed: _logout,
            tooltip: 'Sign out',
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppTheme.border),
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ── Image picker ──────────────────────────────────────────────
            GestureDetector(
              onTap: _showImageSourceSheet,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 260,
                decoration: BoxDecoration(
                  color: _image == null
                      ? AppTheme.surface
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _image == null
                        ? AppTheme.border
                        : AppTheme.accent,
                    width: _image == null ? 1.5 : 2,
                    style: _image == null
                        ? BorderStyle.solid
                        : BorderStyle.solid,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: _image == null
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_photo_alternate_outlined,
                              size: 48, color: AppTheme.accent.withOpacity(0.7)),
                          const SizedBox(height: 12),
                          const Text(
                            'Tap to add clothing image',
                            style: TextStyle(
                                color: AppTheme.muted, fontSize: 15),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Camera or gallery',
                            style: TextStyle(
                                color: AppTheme.border, fontSize: 12),
                          ),
                        ],
                      )
                    : Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.file(_image!, fit: BoxFit.cover),
                          Positioned(
                            top: 8, right: 8,
                            child: GestureDetector(
                              onTap: () => setState(() => _image = null),
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: Colors.black54,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.close,
                                    color: Colors.white, size: 18),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 8, right: 8,
                            child: GestureDetector(
                              onTap: _showImageSourceSheet,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Text(
                                  'Change',
                                  style: TextStyle(
                                      color: Colors.white, fontSize: 12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),

            const SizedBox(height: 24),

            // ── Options panel ─────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  // Gender
                  _sectionLabel('Gender'),
                  const SizedBox(height: 8),
                  Row(children: [
                    OptionPill(
                      label: 'Male',
                      selected: _gender == 'male',
                      onTap: () => setState(() {
                        _gender = 'male';
                        // Reset background if needed
                        if (['urban_street','outdoor_nature','luxury_interior']
                            .contains(_background) && _bodyFocus == 'full') {
                          _background = 'white_studio';
                        }
                      }),
                    ),
                    const SizedBox(width: 8),
                    OptionPill(
                      label: 'Female',
                      selected: _gender == 'female',
                      onTap: () => setState(() => _gender = 'female'),
                    ),
                  ]),

                  if (_isMannequin) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.accent.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                            color: AppTheme.accent.withOpacity(0.25)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline,
                              size: 14,
                              color: AppTheme.accent.withOpacity(0.8)),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Female 16+ will use a display mannequin',
                              style: TextStyle(
                                  fontSize: 12, color: AppTheme.muted),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 16),

                  // Age Range
                  _sectionLabel('Age Range'),
                  const SizedBox(height: 8),
                  _ageDropdown(),

                  const SizedBox(height: 16),

                  // Body Focus
                  _sectionLabel('Body Focus'),
                  const SizedBox(height: 8),
                  Row(children: [
                    OptionPill(
                      label: 'Full body',
                      selected: _bodyFocus == 'full',
                      onTap: () => setState(() {
                        _bodyFocus = 'full';
                        if (['urban_street','outdoor_nature','luxury_interior']
                            .contains(_background)) {
                          _background = 'white_studio';
                        }
                      }),
                    ),
                    const SizedBox(width: 8),
                    OptionPill(
                      label: 'Upper',
                      selected: _bodyFocus == 'upper',
                      onTap: () => setState(() => _bodyFocus = 'upper'),
                    ),
                    const SizedBox(width: 8),
                    OptionPill(
                      label: 'Lower',
                      selected: _bodyFocus == 'lower',
                      onTap: () => setState(() => _bodyFocus = 'lower'),
                    ),
                  ]),

                  const SizedBox(height: 16),

                  // Background
                  _sectionLabel('Background'),
                  const SizedBox(height: 8),
                  _backgroundDropdown(),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // ── Generate button ───────────────────────────────────────────
            ElevatedButton(
              onPressed: _image != null ? _generate : null,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.auto_awesome_outlined, size: 18),
                  const SizedBox(width: 8),
                  const Text('GENERATE LOOK'),
                  if (_credits > 0) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '1 credit',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.white.withOpacity(0.9),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) => Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 10,
          letterSpacing: 1.4,
          color: AppTheme.muted,
          fontWeight: FontWeight.w500,
        ),
      );

  Widget _ageDropdown() {
    const ages = {
      '10-13': '10 – 13 years',
      '14-15': '14 – 15 years',
      '16-20': '16 – 20 years',
      '21-30': '21 – 30 years',
      '31-45': '31 – 45 years',
    };
    return DropdownButtonFormField<String>(
      value: _ageRange,
      decoration: const InputDecoration(
        contentPadding:
            EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        isDense: true,
      ),
      items: ages.entries
          .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
          .toList(),
      onChanged: (v) => setState(() => _ageRange = v!),
      style: const TextStyle(color: AppTheme.text, fontSize: 14),
      dropdownColor: AppTheme.surface,
    );
  }

  Widget _backgroundDropdown() {
    final isFullBody = _bodyFocus == 'full';
    final backgrounds = {
      'white_studio':    'White studio',
      'gray_studio':     'Soft gray studio',
      'cream':           'Cream / warm neutral',
      if (!isFullBody) 'urban_street':    'Urban street',
      if (!isFullBody) 'outdoor_nature':  'Outdoor / nature',
      if (!isFullBody) 'luxury_interior': 'Luxury interior',
    };
    return DropdownButtonFormField<String>(
      value: backgrounds.containsKey(_background)
          ? _background
          : 'white_studio',
      decoration: const InputDecoration(
        contentPadding:
            EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        isDense: true,
      ),
      items: backgrounds.entries
          .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
          .toList(),
      onChanged: (v) => setState(() => _background = v!),
      style: const TextStyle(color: AppTheme.text, fontSize: 14),
      dropdownColor: AppTheme.surface,
    );
  }
}
