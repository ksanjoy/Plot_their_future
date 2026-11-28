import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

import '../core/theme/app_theme.dart';

Future<void> showInAppInvitationCard(BuildContext context, String url, {String title = 'Invitation Card'}) async {
  if (url.toLowerCase().endsWith('.pdf')) {
    await launchUrl(Uri.parse(url), mode: LaunchMode.inAppBrowserView);
    return;
  }

  await showDialog<void>(
    context: context,
    barrierColor: Colors.black87,
    builder: (ctx) => Dialog(
      insetPadding: const EdgeInsets.all(14),
      backgroundColor: AppTheme.deepBurgundy,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 8, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: GoogleFonts.cinzel(color: AppTheme.palePine, fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  icon: const Icon(Icons.close_rounded, color: AppTheme.palePine),
                ),
              ],
            ),
          ),
          Flexible(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 4.0,
                child: Image.network(
                  url,
                  fit: BoxFit.contain,
                  loadingBuilder: (_, child, progress) => progress == null
                      ? child
                      : const SizedBox(
                          height: 260,
                          child: Center(child: CircularProgressIndicator(color: AppTheme.palePine)),
                        ),
                  errorBuilder: (_, __, ___) => Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text('Could not load invitation card.', style: GoogleFonts.outfit(color: AppTheme.palePine)),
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

Future<void> showInAppVideoPlayer(BuildContext context, String url, {String title = 'Video Invitation'}) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black87,
    builder: (_) => _InAppVideoDialog(url: url, title: title),
  );
}

class _InAppVideoDialog extends StatefulWidget {
  final String url;
  final String title;
  const _InAppVideoDialog({required this.url, required this.title});

  @override
  State<_InAppVideoDialog> createState() => _InAppVideoDialogState();
}

class _InAppVideoDialogState extends State<_InAppVideoDialog> {
  late final VideoPlayerController _controller;
  bool _ready = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url))
      ..initialize().then((_) {
        if (!mounted) return;
        setState(() => _ready = true);
        _controller.play();
      }).catchError((Object e) {
        if (mounted) setState(() => _error = 'Could not play video.');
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
      insetPadding: const EdgeInsets.all(14),
      backgroundColor: AppTheme.deepBurgundy,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 8, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.title,
                    style: GoogleFonts.cinzel(color: AppTheme.palePine, fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded, color: AppTheme.palePine),
                ),
              ],
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(_error!, style: GoogleFonts.outfit(color: AppTheme.palePine)),
            )
          else if (!_ready)
            const SizedBox(
              height: 220,
              child: Center(child: CircularProgressIndicator(color: AppTheme.palePine)),
            )
          else ...[
            AspectRatio(
              aspectRatio: _controller.value.aspectRatio > 0 ? _controller.value.aspectRatio : 16 / 9,
              child: GestureDetector(
                onTap: () => setState(() {
                  _controller.value.isPlaying ? _controller.pause() : _controller.play();
                }),
                child: VideoPlayer(_controller),
              ),
            ),
            VideoProgressIndicator(
              _controller,
              allowScrubbing: true,
              colors: VideoProgressColors(
                playedColor: const Color(0xFFFEC40B),
                bufferedColor: AppTheme.palePine.withValues(alpha: 0.35),
                backgroundColor: AppTheme.palePine.withValues(alpha: 0.15),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: ValueListenableBuilder<VideoPlayerValue>(
                valueListenable: _controller,
                builder: (_, val, __) => Row(
                  children: [
                    IconButton(
                      onPressed: () => val.isPlaying ? _controller.pause() : _controller.play(),
                      icon: Icon(val.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded, color: AppTheme.palePine),
                    ),
                    Text(
                      '${_fmt(val.position)} / ${_fmt(val.duration)}',
                      style: GoogleFonts.outfit(color: AppTheme.palePine, fontSize: 12),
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

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}
