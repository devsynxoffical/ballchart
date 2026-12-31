import 'package:fivecourt/core/constants/brand.dart';
import 'package:fivecourt/core/widgets/app_ui.dart';
import 'dart:io';
import 'package:fivecourt/core/utils/text_format.dart';
import 'package:fivecourt/core/constants/colors.dart';
import 'package:flutter/material.dart';
import 'package:fivecourt/core/utils/app_messenger.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import '../../../core/constants/basketball_strategy.dart';
import '../../../core/models/strategy_model.dart';
import '../../../core/tactical/tactical_entities.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/share_utils.dart';
import '../../../core/utils/strategy_pdf_generator.dart';
import '../../../core/utils/video_thumbnail.dart';
import '../../../core/models/tactical/tactical_voice_clip.dart';
import '../../../core/widgets/tactics/coach_voice_clips_panel.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../tactics/view/tactical_lab_screen.dart';

class StrategyDetailScreen extends StatelessWidget {
  final StrategyModel strategy;

  const StrategyDetailScreen({super.key, required this.strategy});

  static Color get primaryColor => AppColors.primary;
  static Color get bgColor => AppColors.bg;
  static Color get surfaceHigh => AppColors.surface;
  static Color get outlineColor => AppColors.textMuted;

  bool _strategyHasVideo(StrategyModel s) => s.videoUrl.trim().isNotEmpty;

  String _normalizedVideoUrl(String raw) {
    final resolved = ApiService.resolveMediaUrl(raw).trim();
    if (resolved.isEmpty) return '';
    final uri = Uri.tryParse(resolved);
    if (uri == null || !(uri.isScheme('http') || uri.isScheme('https'))) return '';
    return uri.toString();
  }

  bool _isLikelyUnsupportedPageUrl(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    final host = uri.host.toLowerCase();
    return host.contains('youtube.com') ||
        host.contains('youtu.be') ||
        host.contains('facebook.com') ||
        host.contains('instagram.com') ||
        host.contains('tiktok.com');
  }

  String? _extractYoutubeId(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return null;
    final host = uri.host.toLowerCase();
    if (host.contains('youtu.be')) {
      final segs = uri.pathSegments;
      if (segs.isNotEmpty && segs.first.trim().isNotEmpty) return segs.first.trim();
    }
    if (host.contains('youtube.com')) {
      final v = uri.queryParameters['v'];
      if (v != null && v.trim().isNotEmpty) return v.trim();
      final segs = uri.pathSegments;
      final idx = segs.indexOf('embed');
      if (idx != -1 && idx + 1 < segs.length && segs[idx + 1].trim().isNotEmpty) {
        return segs[idx + 1].trim();
      }
      final shortsIdx = segs.indexOf('shorts');
      if (shortsIdx != -1 && shortsIdx + 1 < segs.length && segs[shortsIdx + 1].trim().isNotEmpty) {
        return segs[shortsIdx + 1].trim();
      }
    }
    return null;
  }

  List<PlayStep> _parsePlaySteps(Map<String, dynamic> metadata) {
    final rawSteps = metadata['playSteps'];
    if (rawSteps is! List) return const <PlayStep>[];
    final steps = <PlayStep>[];
    for (final step in rawSteps) {
      if (step is Map) {
        try {
          steps.add(PlayStep.fromJson(Map<String, dynamic>.from(step)));
        } catch (_) {
          // Skip malformed step payloads to keep detail screen resilient.
        }
      }
    }
    return steps;
  }

  Future<void> _playVideo(BuildContext context, String videoUrl) async {
    final youtubeId = _extractYoutubeId(videoUrl);
    if (youtubeId != null) {
      final ytUri = Uri.parse('https://www.youtube.com/watch?v=$youtubeId');
      try {
        final opened = await launchUrl(ytUri, mode: LaunchMode.externalApplication);
        if (opened) return;
      } catch (_) {}
      if (context.mounted) {
        AppMessenger.showSnackBar(context, 
          SnackBar(
            content: const Text('Unable to open YouTube app. Link copied.'),
            backgroundColor: AppColors.danger,
          ),
        );
        await Clipboard.setData(ClipboardData(text: ytUri.toString()));
      }
      return;
    }

    if (_isLikelyUnsupportedPageUrl(videoUrl)) {
      final uri = Uri.parse(videoUrl);
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      return;
    }

    showDialog(context: context, builder: (_) => _VideoPlayerDialog(videoUrl: videoUrl));
  }

  @override
  Widget build(BuildContext context) {
    final resolved = _normalizedVideoUrl(strategy.videoUrl);
    final isSocial = _isLikelyUnsupportedPageUrl(resolved);
    final hasVideo = _strategyHasVideo(strategy);
    
    final meta = strategy.metadata ?? <String, dynamic>{};
    final voiceClips = TacticalVoiceClip.listFromMetadata(meta);
    final voiceTranscript = (meta['voiceTranscript'] ?? '').toString().trim();
    final parsedSteps = _parsePlaySteps(meta);
    final playSteps = parsedSteps.map((step) => step.kind.name.displayCase).toList();
    final referenceUrl = (meta['referenceUrl'] ?? '').toString().trim();
    final created = strategy.createdAt.toLocal();
    final createdLabel = formatGameTime(created).split(',').first;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        title: Text(
          'Play',
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.share_outlined, color: outlineColor),
            onPressed: () => shareStrategyAsPdf(context, strategy),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
        children: [
          // Header Section
          Text(
            strategy.title,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 28,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.6,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              StatusPill(BasketballStrategy.categoryLabel(strategy.category)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${strategy.createdByName.displayCase}, $createdLabel',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.textMuted, fontSize: 14),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            voiceTranscript.isNotEmpty ? voiceTranscript : strategy.sourceText,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 16, height: 1.55),
          ),
          
          const SizedBox(height: 24),

          // Action Row
          ElevatedButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => TacticalLabScreen(
                  initialPlayerMode: true,
                  initialSteps: parsedSteps.isNotEmpty ? parsedSteps : null,
                  initialVoiceClips: voiceClips.map((c) => c.toJson()).toList(),
                ),
              ),
            ),
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(parsedSteps.isNotEmpty ? 'Watch on the court' : 'Open tactical lab'),
          ),

          const SizedBox(height: 32),

          if (voiceClips.isNotEmpty) ...[
            CoachVoiceClipsPanel(
              clips: voiceClips,
              title: 'Coach voice',
              subtitle: 'Replay what the coach said while building this tactic.',
              accentColor: primaryColor,
              surfaceColor: surfaceHigh,
              outlineColor: outlineColor,
            ),
            const SizedBox(height: 32),
          ],

          // Video Section
          if (hasVideo) ...[
            _sectionHeader('Video'),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: surfaceHigh,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: isSocial ? AppColors.danger.withOpacity(0.2) : primaryColor.withOpacity(0.2)),
              ),
              child: Column(
                children: [
                  Builder(
                    builder: (_) {
                      final thumb = resolveStrategyThumbnailDisplay(strategy);
                      if (thumb.trim().isEmpty) return const SizedBox.shrink();
                      return Column(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: AspectRatio(
                              aspectRatio: 16 / 9,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.network(
                                    thumb,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Container(
                                      color: surfaceHigh,
                                      child: Icon(Icons.videocam_off, color: outlineColor, size: 40),
                                    ),
                                  ),
                                  Container(color: Colors.black.withValues(alpha: 0.25)),
                                  Center(
                                    child: Icon(Icons.play_circle_filled, color: primaryColor, size: 56),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                      );
                    },
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isSocial ? AppColors.danger : primaryColor,
                      foregroundColor: AppColors.onPrimary,
                      minimumSize: const Size(double.infinity, 56),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: () => _playVideo(context, resolved),
                    icon: Icon(isSocial ? Icons.open_in_new : Icons.play_arrow_rounded),
                    label: Text(
                      isSocial ? 'Open video' : 'Watch video',
                      style: const TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0),
                    ),
                  ),
                  if (isSocial)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'This link opens in another app.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: outlineColor.withOpacity(0.7), fontSize: 12),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 32),
          ],

          // Play Steps Section
          if (playSteps.isNotEmpty) ...[
            _sectionHeader('Steps'),
            const SizedBox(height: 12),
            ...List.generate(playSteps.length, (index) {
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${index + 1}',
                      style: TextStyle(color: primaryColor, fontWeight: FontWeight.w700, fontSize: 16),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        playSteps[index],
                        style: TextStyle(color: AppColors.textPrimary, fontSize: 14, height: 1.4),
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 32),
          ],

          // Tags Section
          if (strategy.tags.isNotEmpty) ...[
            _sectionHeader('Tags'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: strategy.tags.map((tag) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: outlineColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text('#$tag', style: TextStyle(color: outlineColor, fontSize: 12, fontWeight: FontWeight.w600)),
              )).toList(),
            ),
            const SizedBox(height: 32),
          ],

          // Reference Section
          if (referenceUrl.isNotEmpty) ...[
            _sectionHeader('Reference'),
            const SizedBox(height: 12),
            InkWell(
              onTap: () => launchUrl(Uri.parse(referenceUrl)),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.primary.withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.link, color: AppColors.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        referenceUrl,
                        style: TextStyle(color: AppColors.primary, fontSize: 13, decoration: TextDecoration.underline),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _sectionHeader(String title) => SectionHeader(title);
}

class _VideoPlayerDialog extends StatefulWidget {
  final String videoUrl;
  const _VideoPlayerDialog({required this.videoUrl});

  @override
  State<_VideoPlayerDialog> createState() => _VideoPlayerDialogState();
}

class _VideoPlayerDialogState extends State<_VideoPlayerDialog> {
  late VideoPlayerController _controller;
  bool _initialized = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl))
      ..initialize().then((_) {
        setState(() => _initialized = true);
        _controller.play();
        _controller.setLooping(true);
      }).catchError((e) {
        setState(() => _error = e.toString());
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.black,
      insetPadding: const EdgeInsets.all(10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              IconButton(onPressed: () => Navigator.pop(context), icon: Icon(Icons.close, color: AppColors.textPrimary)),
            ],
          ),
          if (_error != null)
             Padding(padding: const EdgeInsets.all(20), child: Text('Error: $_error', style: TextStyle(color: AppColors.danger)))
          else if (!_initialized)
            Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator(color: AppColors.primary))
          else
            AspectRatio(
              aspectRatio: _controller.value.aspectRatio,
              child: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  VideoPlayer(_controller),
                  VideoProgressIndicator(_controller, allowScrubbing: true, colors: VideoProgressColors(playedColor: AppColors.primary)),
                  Center(
                    child: IconButton(
                      icon: Icon(_controller.value.isPlaying ? Icons.pause : Icons.play_arrow, size: 50, color: AppColors.textPrimary.withOpacity(0.5)),
                      onPressed: () {
                        setState(() {
                          _controller.value.isPlaying ? _controller.pause() : _controller.play();
                        });
                      },
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Builds the strategy PDF and opens the system share sheet.
Future<void> shareStrategyAsPdf(BuildContext context, StrategyModel strategy) async {
  try {
    // Show loading indicator
    AppMessenger.showSnackBar(context, 
      SnackBar(
        content: Row(
          children: [
            SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textPrimary)),
            SizedBox(width: 16),
            Text('Preparing PDF'),
          ],
        ),
        duration: Duration(seconds: 2),
      ),
    );

    final pdfBytes = await StrategyPdfGenerator.generate(strategy);
    final tempDir = await getTemporaryDirectory();
    final safeName = strategy.title
        .replaceAll(RegExp(r'[^\w\s-]'), '')
        .trim()
        .replaceAll(RegExp(r'\s+'), '_');
    final fileName = '${Brand.name}_Strategy_${safeName.isEmpty ? 'Report' : safeName}.pdf';
    final file = File('${tempDir.path}/$fileName');
    await file.writeAsBytes(pdfBytes);

    if (!context.mounted) return;
    await shareFiles(
      context,
      files: [XFile(file.path)],
      text: '${Brand.name} Strategy: ${strategy.title}\nCategory: ${BasketballStrategy.categoryLabel(strategy.category)}',
      subject: '${Brand.name} Strategy: ${strategy.title}',
    );
  } catch (e) {
    if (context.mounted) {
      AppMessenger.showSnackBar(context, 
        SnackBar(content: Text('Failed to share PDF: $e'), backgroundColor: AppColors.danger),
      );
    }
  }
}
