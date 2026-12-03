import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../core/l10n.dart';
import '../core/services.dart';
import '../domain/game.dart';
import '../domain/tutorial_script.dart';
import 'tutorial_scene.dart';
import 'party_art.dart';

/// Video-style guide: finite, seekable, offline vector animation, captions and
/// optional installed-device narration. No media download or real round data.
class TutorialPlayer extends StatefulWidget {
  const TutorialPlayer({super.key, required this.game, this.autoplay = true});
  final GameDef game;
  final bool autoplay;
  @override
  State<TutorialPlayer> createState() => _TutorialPlayerState();
}

class _TutorialPlayerState extends State<TutorialPlayer>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController clip;
  FeedbackService? get feedback => Get.isRegistered<FeedbackService>()
      ? Get.find<FeedbackService>() : null;
  bool narrate = false, initialized = false;
  int spoken = -1, speechRequest = 0;
  bool get reduced => MediaQuery.disableAnimationsOf(context) ||
      (Get.isRegistered<AppSettings>() && Get.find<AppSettings>().reduced.value);
  List<String> get captions => tutorialScripts[widget.game.id]!.captions;
  TutorialTimeline get timeline => TutorialTimeline(clip.value);
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    clip = AnimationController(vsync: this, duration: TutorialTimeline.duration)
      ..addListener(_frame);
  }
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!initialized) {
      initialized = true;
      if (widget.autoplay && !reduced) clip.forward();
    } else if (reduced && clip.isAnimating) {
      clip.stop();
      stopSpeech();
    }
  }
  void _frame() {
    if (narrate && clip.isAnimating && spoken != timeline.chapter) {
      spoken = timeline.chapter;
      unawaited(speak());
    }
  }
  Future<void> speak() async {
    final request = ++speechRequest;
    final ok = await feedback?.speakTutorial(
      captions[timeline.chapter], tx('ko-KR','ja-JP','en-US'),
    ) ?? false;
    if (!ok && mounted && request == speechRequest && narrate) {
      setState(() => narrate = false);
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
        content: Text(tx('기기에 오프라인 음성 팩이 필요해요. 자막은 계속 표시됩니다.',
            '端末にオフライン音声が必要です。字幕は表示されます。',
            'An offline voice is unavailable. Captions remain available.')),
      ));
    }
  }
  void stopSpeech() {
    speechRequest++;
    spoken = -1;
    final service = feedback;
    if (service != null) unawaited(service.stopNarration());
  }
  void toggle() {
    if (reduced) {
      seek((timeline.chapter + 1) % 3 / 3 + .15);
    } else if (clip.isAnimating) {
      clip.stop();
      stopSpeech();
      setState(() {});
    } else {
      if (clip.isCompleted) clip.value = 0;
      clip.forward();
      setState(() {});
      _frame();
    }
  }
  void seek(double value) {
    clip.stop();
    stopSpeech();
    clip.value = value;
    if (narrate) {
      spoken = timeline.chapter;
      unawaited(speak());
    }
    setState(() {});
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      clip.stop();
      stopSpeech();
      if (mounted) setState(() {});
    }
  }
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    stopSpeech();
    clip.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    final accent = gameAccent(widget.game.id);
    final labels = [tx('준비','準備','Setup'),tx('진행','遊び方','Play'),tx('결과','結果','Result')];
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xff202139),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: accent.withValues(alpha: .25)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final content = AnimatedBuilder(
            animation: clip,
            builder: (context, _) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Icon(Icons.ondemand_video_rounded, color: accent),
              const SizedBox(width: 7),
              Expanded(child: Text(tx('15초 영상형 가이드','15秒アニメガイド','15s animated guide'),
                style: const TextStyle(fontWeight: FontWeight.w900))),
              IconButton(
                tooltip: tx('음성 설명','音声ガイド','Narration'),
                onPressed: () {
                  setState(() => narrate = !narrate);
                  if (narrate) { spoken = timeline.chapter; unawaited(speak()); }
                  else { stopSpeech(); }
                },
                icon: Icon(narrate ? Icons.volume_up : Icons.volume_off, color: narrate ? accent : Colors.white54),
              ),
            ]),
            Semantics(
              label: captions[timeline.chapter],
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: constraints.hasBoundedHeight
                      ? (constraints.maxHeight * .55 * 320 / 176).clamp(0.0, 480.0).toDouble()
                      : 480),
                  child: AspectRatio(
                    aspectRatio: 320 / 176,
                    child: CustomPaint(painter: TutorialScene(widget.game.id, timeline)),
                  ),
                ),
              ),
            ),
            Container(
              constraints: const BoxConstraints(minHeight: 58),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              child: Text(captions[timeline.chapter], textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
            Row(children: [
              IconButton(
                key: const ValueKey('tutorial-play'),
                tooltip: reduced ? tx('다음 장면','次の場面','Next scene') :
                    clip.isAnimating ? tx('일시 정지','一時停止','Pause') : tx('재생','再生','Play tutorial'),
                onPressed: toggle,
                icon: Icon(reduced ? Icons.skip_next : clip.isAnimating ? Icons.pause_circle_filled :
                  clip.isCompleted ? Icons.replay_circle_filled : Icons.play_circle_fill, color: accent, size: 31),
              ),
              Expanded(child: Slider(
                key: const ValueKey('tutorial-seek'),
                value: clip.value,
                activeColor: accent,
                onChanged: seek,
              )),
              Text('0:${(clip.value * 15).floor().toString().padLeft(2,"0")}'),
              IconButton(
                tooltip: tx('처음으로','最初から','Replay tutorial'),
                onPressed: () { seek(0); if (!reduced) { clip.forward(); setState(() {}); } },
                icon: const Icon(Icons.replay),
              ),
            ]),
            Row(children: [
              for (var i=0;i<3;i++) Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: ChoiceChip(
                    padding: EdgeInsets.zero,
                    label: Text(labels[i], maxLines: 1, overflow: TextOverflow.ellipsis),
                    selected: timeline.chapter == i,
                    onSelected: (_) => seek(i / 3 + (reduced ? .15 : 0)),
                  ),
                ),
              ),
            ]),
            Text(tx('기본 난이도 예시 · 실제 라운드와 무관','基本難易度の例・実際のラウンドとは別','Standard difficulty example · not live data'),
              style: const TextStyle(fontSize: 11, color: Colors.white54), textAlign: TextAlign.center),
          ],
            ),
          );
          return constraints.hasBoundedHeight
              ? SingleChildScrollView(child: content)
              : content;
        },
      ),
    );
  }
}
