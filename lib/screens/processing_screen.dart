import 'dart:io';
import 'package:flutter/material.dart';
import '../main.dart';
import '../services/api_service.dart';
import 'result_screen.dart';

class ProcessingScreen extends StatefulWidget {
  final File   image;
  final String gender;
  final String ageRange;
  final String bodyFocus;
  final String background;

  const ProcessingScreen({
    super.key,
    required this.image,
    required this.gender,
    required this.ageRange,
    required this.bodyFocus,
    required this.background,
  });

  @override
  State<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends State<ProcessingScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _bounceCtrl;
  late Animation<double>   _bounce;

  double  _progress = 0;
  String  _message  = 'Uploading your image...';
  bool    _error    = false;
  String  _errorMsg = '';

  final _messages = [
    'Teaching AI what fashion means...',
    'Convincing pixels to look good...',
    'Negotiating with the GPU...',
    'The mannequin is getting dressed...',
    'Almost runway ready...',
  ];
  int _msgIndex = 0;

  @override
  void initState() {
    super.initState();
    _bounceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..repeat(reverse: true);

    _bounce = Tween<double>(begin: 0, end: -12).animate(
      CurvedAnimation(parent: _bounceCtrl, curve: Curves.easeInOut),
    );

    _startGeneration();
    _rotatMessages();
  }

  void _rotatMessages() async {
    while (mounted && !_error) {
      await Future.delayed(const Duration(seconds: 4));
      if (!mounted) return;
      setState(() {
        _msgIndex = (_msgIndex + 1) % _messages.length;
        _message  = _messages[_msgIndex];
      });
    }
  }

  Future<void> _startGeneration() async {
    try {
      // Upload and get job ID
      final jobId = await ApiService.generate(
        image:      widget.image,
        ageRange:   widget.ageRange,
        gender:     widget.gender,
        bodyFocus:  widget.bodyFocus,
        background: widget.background,
      );

      setState(() => _message = _messages[0]);

      // Poll for completion
      await for (final progress in ApiService.pollProgress(jobId)) {
        if (!mounted) return;
        setState(() => _progress = progress);
      }

      // Fetch results
      final urls = await ApiService.getResults(jobId);
      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ResultScreen(imageUrls: urls, jobId: jobId),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error    = true;
        _errorMsg = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error    = true;
        _errorMsg = 'Unexpected error. Please try again.';
      });
    }
  }

  @override
  void dispose() {
    _bounceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: _error
            ? BackButton(onPressed: () => Navigator.of(context).pop())
            : const SizedBox.shrink(),
        automaticallyImplyLeading: _error,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: _error ? _errorView() : _processingView(),
        ),
      ),
    );
  }

  Widget _processingView() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Bouncing mannequin
        AnimatedBuilder(
          animation: _bounce,
          builder: (_, child) => Transform.translate(
            offset: Offset(0, _bounce.value),
            child: child,
          ),
          child: Container(
            width: 100, height: 100,
            decoration: BoxDecoration(
              color: AppTheme.accent.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.accessibility_new_rounded,
              size: 56,
              color: AppTheme.accent,
            ),
          ),
        ),

        const SizedBox(height: 40),

        const Text(
          'Generating your look',
          style: TextStyle(
            fontFamily: 'Georgia',
            fontSize: 22,
            color: AppTheme.text,
            letterSpacing: -0.3,
          ),
        ),

        const SizedBox(height: 8),

        AnimatedSwitcher(
          duration: const Duration(milliseconds: 500),
          child: Text(
            _message,
            key: ValueKey(_message),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              color: AppTheme.muted,
              height: 1.4,
            ),
          ),
        ),

        const SizedBox(height: 40),

        // Progress bar
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: _progress > 0 ? _progress : null,
            minHeight: 4,
            backgroundColor: AppTheme.border,
            valueColor:
                const AlwaysStoppedAnimation<Color>(AppTheme.accent),
          ),
        ),

        const SizedBox(height: 12),

        Text(
          _progress > 0
              ? '${(_progress * 100).toInt()}%'
              : 'Processing...',
          style: const TextStyle(fontSize: 12, color: AppTheme.muted),
        ),

        const SizedBox(height: 48),

        // Three bouncing dots
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(3, (i) {
            return AnimatedBuilder(
              animation: _bounceCtrl,
              builder: (_, __) {
                final phase = (_bounceCtrl.value + i * 0.3) % 1.0;
                final y     = -8 * (1 - (phase - 0.5).abs() * 2).clamp(0.0, 1.0);
                return Transform.translate(
                  offset: Offset(0, y),
                  child: Container(
                    width: 8, height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: i == 1 ? AppTheme.gold : AppTheme.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                );
              },
            );
          }),
        ),
      ],
    );
  }

  Widget _errorView() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 80, height: 80,
          decoration: BoxDecoration(
            color: AppTheme.error.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.error_outline,
            size: 40,
            color: AppTheme.error,
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Something went wrong',
          style: TextStyle(
            fontFamily: 'Georgia',
            fontSize: 22,
            color: AppTheme.text,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _errorMsg,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, color: AppTheme.muted),
        ),
        const SizedBox(height: 32),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('GO BACK'),
        ),
      ],
    );
  }
}
