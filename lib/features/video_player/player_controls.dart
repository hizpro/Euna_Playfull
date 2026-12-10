import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/dimensions.dart';
import '../../core/utilities/time_format.dart';

/// Overlay controls for the video player. Big play/pause, replay, volume,
/// back. Fades after 3s of inactivity; reappears on tap.
class PlayerControls extends StatefulWidget {
  const PlayerControls({
    super.key,
    required this.controller,
    required this.onBack,
  });

  final VideoPlayerController controller;
  final VoidCallback onBack;

  @override
  State<PlayerControls> createState() => _PlayerControlsState();
}

class _PlayerControlsState extends State<PlayerControls> {
  bool _visible = true;
  Timer? _hideTimer;
  bool _muted = false;

  @override
  void initState() {
    super.initState();
    _scheduleHide();
    widget.controller.addListener(_onChanged);
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    widget.controller.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _visible = false);
    });
  }

  void _toggleVisibility() {
    setState(() => _visible = !_visible);
    if (_visible) _scheduleHide();
  }

  void _togglePlay() {
    if (widget.controller.value.isPlaying) {
      widget.controller.pause();
    } else {
      widget.controller.play();
    }
    _scheduleHide();
  }

  void _toggleMute() {
    setState(() => _muted = !_muted);
    widget.controller.setVolume(_muted ? 0 : 1);
    _scheduleHide();
  }

  void _replay() {
    widget.controller.seekTo(Duration.zero);
    widget.controller.play();
    _scheduleHide();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _toggleVisibility,
      child: AnimatedOpacity(
        opacity: _visible ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 250),
        child: Container(
          color: EunaColors.softNavyDeep.withValues(alpha: 0.45),
          child: SafeArea(
            child: Column(
              children: [
                _topBar(),
                const Spacer(),
                _centerRow(),
                const Spacer(),
                _bottomBar(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _topBar() {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Align(
        alignment: Alignment.topLeft,
        child: IconButton(
          iconSize: 36,
          icon: const Icon(Icons.arrow_back, color: EunaColors.warmCream),
          onPressed: widget.onBack,
        ),
      ),
    );
  }

  Widget _centerRow() {
    final value = widget.controller.value;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        IconButton(
          iconSize: 48,
          icon: Icon(
            _muted ? Icons.volume_off : Icons.volume_up,
            color: EunaColors.warmCream,
          ),
          onPressed: _toggleMute,
        ),
        IconButton(
          iconSize: 80,
          icon: Icon(
            value.isPlaying ? Icons.pause : Icons.play_arrow,
            color: EunaColors.warmCream,
          ),
          onPressed: _togglePlay,
        ),
        IconButton(
          iconSize: 48,
          icon: const Icon(Icons.replay, color: EunaColors.warmCream),
          onPressed: _replay,
        ),
      ],
    );
  }

  Widget _bottomBar() {
    final value = widget.controller.value;
    final pos = value.position;
    final dur = value.duration;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 6,
              thumbShape:
                  const RoundSliderThumbShape(enabledThumbRadius: 8),
            ),
            child: Slider(
              min: 0,
              max: dur.inMilliseconds.toDouble(),
              value: pos.inMilliseconds
                  .toDouble()
                  .clamp(0, dur.inMilliseconds.toDouble()),
              onChanged: (v) {
                widget.controller.seekTo(
                    Duration(milliseconds: v.toInt()));
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  TimeFormat.duration(pos.inSeconds),
                  style: const TextStyle(
                      color: EunaColors.warmCream, fontSize: 12),
                ),
                Text(
                  TimeFormat.duration(dur.inSeconds),
                  style: const TextStyle(
                      color: EunaColors.warmCream, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
