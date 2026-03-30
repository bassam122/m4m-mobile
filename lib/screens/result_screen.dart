import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import '../main.dart';
import '../services/api_service.dart';

class ResultScreen extends StatefulWidget {
  final List<String> imageUrls;
  final String jobId;

  const ResultScreen({
    super.key,
    required this.imageUrls,
    required this.jobId,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  bool _saving = false;

  Future<void> _saveToGallery(String url) async {
    setState(() => _saving = true);
    try {
      final token = await ApiService.getToken();
      final r = await http.get(
        Uri.parse(url),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (r.statusCode != 200) throw Exception('Download failed');

      // Save to app documents (cross-platform safe)
      final dir  = await getApplicationDocumentsDirectory();
      final file = File(
        '${dir.path}/m4m_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
      await file.writeAsBytes(r.bodyBytes);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Saved to ${file.path}'),
          backgroundColor: AppTheme.accent,
          duration: const Duration(seconds: 3),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Save failed: $e'),
          backgroundColor: AppTheme.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _viewFullscreen(String url) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _FullscreenImage(url: url),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Look'),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.of(context).popUntil((r) => r.isFirst),
            child: const Text(
              'Done',
              style: TextStyle(color: AppTheme.accent),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppTheme.border),
        ),
      ),
      backgroundColor: AppTheme.bg,
      body: widget.imageUrls.isEmpty
          ? const Center(
              child: Text(
                'No images generated',
                style: TextStyle(color: AppTheme.muted),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: widget.imageUrls.length,
              itemBuilder: (_, i) {
                final url = widget.imageUrls[i];
                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.border),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.06),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      // Image
                      GestureDetector(
                        onTap: () => _viewFullscreen(url),
                        child: AspectRatio(
                          aspectRatio: 2 / 3,
                          child: CachedNetworkImage(
                            imageUrl: url,
                            httpHeaders: {
                              'Authorization':
                                  'Bearer ${ApiService.getToken()}',
                            },
                            fit: BoxFit.cover,
                            placeholder: (_, __) => Container(
                              color: AppTheme.border.withOpacity(0.3),
                              child: const Center(
                                child: CircularProgressIndicator(
                                  color: AppTheme.accent,
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                            errorWidget: (_, __, ___) => Container(
                              color: AppTheme.border.withOpacity(0.3),
                              child: const Icon(Icons.broken_image_outlined,
                                  color: AppTheme.muted),
                            ),
                          ),
                        ),
                      ),

                      // Footer
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Text(
                              'Look ${i + 1}',
                              style: const TextStyle(
                                color: AppTheme.muted,
                                fontSize: 13,
                              ),
                            ),
                            const Spacer(),
                            TextButton.icon(
                              onPressed: () => _viewFullscreen(url),
                              icon: const Icon(Icons.fullscreen, size: 16),
                              label: const Text('View'),
                              style: TextButton.styleFrom(
                                foregroundColor: AppTheme.muted,
                                textStyle:
                                    const TextStyle(fontSize: 13),
                              ),
                            ),
                            const SizedBox(width: 4),
                            ElevatedButton.icon(
                              onPressed:
                                  _saving ? null : () => _saveToGallery(url),
                              icon: _saving
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.download_outlined,
                                      size: 16),
                              label: const Text('Save'),
                              style: ElevatedButton.styleFrom(
                                minimumSize: Size.zero,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 8),
                                textStyle:
                                    const TextStyle(fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

class _FullscreenImage extends StatelessWidget {
  final String url;
  const _FullscreenImage({required this.url});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: InteractiveViewer(
          child: CachedNetworkImage(
            imageUrl: url,
            fit: BoxFit.contain,
            placeholder: (_, __) => const CircularProgressIndicator(
                color: AppTheme.accent),
          ),
        ),
      ),
    );
  }
}
