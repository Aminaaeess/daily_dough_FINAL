import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../theme/app_theme.dart';
import 'glass.dart';

/// Shows the cover picture with a glass play button. Tapping it plays a
/// YouTube video (youtubeId) or an mp4 (videoUrl, e.g. Firebase Storage).
class VideoBox extends StatefulWidget {
  VideoBox({
    super.key,
    this.youtubeId = '',
    this.videoUrl = '',
    this.imageUrl = '',
    required this.height,
    this.radius = 0,
  });

  final String youtubeId;
  final String videoUrl;
  final String imageUrl;
  final double height;
  final double radius;

  @override
  State<VideoBox> createState() => _VideoBoxState();
}

class _VideoBoxState extends State<VideoBox> {
  YoutubePlayerController? _yt;
  VideoPlayerController? _vp;
  bool _loading = false;

  bool get _hasVideo => widget.youtubeId.isNotEmpty || widget.videoUrl.isNotEmpty;

  Future<void> _play() async {
    if (widget.youtubeId.isNotEmpty) {
      setState(() {
        _yt = YoutubePlayerController.fromVideoId(
          videoId: widget.youtubeId,
          autoPlay: true,
          params: YoutubePlayerParams(showFullscreenButton: true, strictRelatedVideos: true),
        );
      });
      return;
    }
    if (widget.videoUrl.isNotEmpty) {
      setState(() => _loading = true);
      final c = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl));
      try {
        await c.initialize();
        await c.setLooping(true);
        await c.play();
        if (!mounted) {
          await c.dispose();
          return;
        }
        setState(() {
          _vp = c;
          _loading = false;
        });
      } catch (_) {
        await c.dispose();
        if (!mounted) return;
        setState(() => _loading = false);
        toast(context, 'Видеог ачаалж чадсангүй');
      }
      return;
    }
    toast(context, 'Энэ дасгалд видео нэмэгдээгүй байна');
  }

  @override
  void dispose() {
    _yt?.close();
    _vp?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(widget.radius);
    if (_yt != null) {
      return ClipRRect(
        borderRadius: br,
        child: Container(
          height: widget.height,
          color: Colors.black,
          alignment: Alignment.center,
          child: YoutubePlayer(controller: _yt!, aspectRatio: 16 / 9),
        ),
      );
    }
    if (_vp != null) {
      final vp = _vp!;
      return ClipRRect(
        borderRadius: br,
        child: GestureDetector(
          onTap: () async {
            if (vp.value.isPlaying) {
              await vp.pause();
            } else {
              await vp.play();
            }
            if (mounted) setState(() {});
          },
          child: Container(
            height: widget.height,
            color: Colors.black,
            child: Stack(fit: StackFit.expand, children: [
              FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(width: vp.value.size.width, height: vp.value.size.height, child: VideoPlayer(vp)),
              ),
              Align(alignment: Alignment.bottomCenter, child: VideoProgressIndicator(vp, allowScrubbing: true, colors: VideoProgressColors(playedColor: AppTheme.yellow))),
            ]),
          ),
        ),
      );
    }
    return SizedBox(
      height: widget.height,
      child: Stack(fit: StackFit.expand, children: [
        MediaBox(url: widget.imageUrl, label: _hasVideo ? '' : 'Дасгалын видео', radius: widget.radius, icon: Icons.ondemand_video_outlined),
        Center(
          child: _loading
              ? CircularProgressIndicator(color: AppTheme.ink)
              : GlassIconButton(icon: Icons.play_arrow_rounded, label: 'Видео тоглуулах', size: 68, onTap: _play),
        ),
      ]),
    );
  }
}
