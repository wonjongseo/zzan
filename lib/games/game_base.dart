import 'dart:async';
import 'dart:math';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../core/services.dart';
import '../core/l10n.dart';
import '../domain/game.dart';
import '../ui/party_effects.dart';
import '../ui/party_art.dart';
import '../ui/party_showpieces.dart';

class GameContext {
  GameContext(this.game, this.players, this.onFinish, {Random? random, this.challenge = false})
    : random = random ?? Random();
  final GameDef game;
  final List<Player> players;
  final ValueChanged<GameResult> onFinish;
  final Random random;
  final bool challenge;
}

abstract class GameState<T extends StatefulWidget> extends State<T>
    with WidgetsBindingObserver {
  GameContext get ctx;
  List<Player> get players => ctx.players;
  Random get rng => ctx.random;
  int turn = 0;
  Player get current => players[turn % players.length];
  final List<Timer> timers = [];
  final List<StreamSubscription<dynamic>> subscriptions = [];
  bool ended = false;
  bool paused = false;
  int seconds = 0;
  FeedbackService get feedback => Get.find<FeedbackService>();
  bool get reduced => Get.find<AppSettings>().reduced.value;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  void later(Duration duration, VoidCallback action) {
    timers.removeWhere((t)=>!t.isActive);
    timers.add(
      Timer(duration, () {
        if (mounted && !ended && !paused) action();
      }),
    );
  }

  void clock(int secs, VoidCallback onEnd, {VoidCallback? onTick}) {
    timers.removeWhere((t)=>!t.isActive);
    seconds = ctx.challenge && ctx.game.id == 1 && secs == 5 ? 3 : secs;
    final total=seconds;
    timers.add(
      Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted || ended) {
          t.cancel();
          return;
        }
        if (paused) return;
        setState(() => seconds=max(0,total-t.tick));
        if (onTick != null) {
          onTick();
        } else if (ctx.game.id != 11 &&
            ctx.game.id != 16 &&
            seconds > 0 &&
            seconds <= 3) {
          feedback.emit(FeedbackKind.countdown);
        }
        if (seconds <= 0 && !ended && !paused && t.isActive) {
          t.cancel();
          onEnd();
        }
      }),
    );
  }

  void refresh(VoidCallback action) {
    if (mounted && !ended && !paused) setState(action);
  }

  void clearTimers() {
    for (final t in timers) {
      t.cancel();
    }
    timers.clear();
  }

  void finish(GameResult result) {
    if (ended || !mounted) return;
    ended = true;
    clearTimers();
    for (final s in subscriptions) {
      unawaited(s.cancel());
    }
    subscriptions.clear();
    ctx.onFinish(result);
  }

  void tap() => feedback.emit(FeedbackKind.tap);
  void next() {
    tap();
    refresh(() => turn = (turn + 1) % players.length);
  }

  void fail([int? id]) => finish(GameResult.loser(id ?? current.id, players));
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && !ended && !paused && mounted) {
      clearTimers();
      for (final s in subscriptions) {
        unawaited(s.cancel());
      }
      subscriptions.clear();
      paused = true;
      feedback.stop();
      setState(() {});
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    clearTimers();
    for (final s in subscriptions) {
      unawaited(s.cancel());
    }
    super.dispose();
  }

  Widget guard(Widget body) => paused
      ? Center(
          child: SingleChildScrollView(padding:const EdgeInsets.all(12),child:Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.pause_circle_outline, size: 72),
              Text(tx('게임이 일시 중지됐어요', 'ゲームを中断しました', 'Round paused')),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => finish(
                  GameResult(
                    skipped: true,
                    note: tx('중단', '中断', 'Interrupted'),
                  ),
                ),
                child: Text(
                  tx('라운드 종료 후 재시작', 'ラウンドを終了', 'End round and retry'),
                ),
              ),
            ],
          )),
        )
      : body;
  Widget layout(List<Widget> children) => guard(
    Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:800),child:SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...children.expand((w) => [w, const SizedBox(height: 14)]),
        ],
      ),
    ))),
  );

  /// Gesture games use an expanded board, never a competing scroll view.
  Widget arena({
    required Widget header,
    required Widget board,
    Widget? footer,
  }) => guard(
    Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
      child: LayoutBuilder(builder:(context,bounds){
        if(bounds.maxWidth>bounds.maxHeight*1.35&&bounds.maxWidth>=560){
          return Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            SizedBox(width:(bounds.maxWidth*.32).clamp(160.0,300.0).toDouble(),child:SingleChildScrollView(child:Column(children:[header,if(footer!=null)...[const SizedBox(height:10),footer]]))),
            const SizedBox(width:12),Expanded(child:RepaintBoundary(child:board)),
          ]);
        }
        return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[ConstrainedBox(constraints:BoxConstraints(maxHeight:bounds.maxHeight*.32),child:SingleChildScrollView(child:header)),const SizedBox(height:6),Expanded(child:RepaintBoundary(child:board)),if(footer!=null)...[const SizedBox(height:6),ConstrainedBox(constraints:BoxConstraints(maxHeight:bounds.maxHeight*.23),child:SingleChildScrollView(child:footer))]]);
      }),
    ),
  );
  Widget gestureHint(String text) => Text(
    text,
    textAlign: TextAlign.center,
    style: const TextStyle(fontSize: 14, color: Colors.white70, height: 1.3),
  );
  Widget heading(String text, {String? detail}) => Column(
    children: [
      PartyEntrance(
        token: text,
        enabled: !reduced,
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900),
        ),
      ),
      if (detail != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            detail,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 15),
          ),
        ),
    ],
  );
  Widget card(Widget child, {Color? color}) => Material(
    color: color ?? const Color(0xff202139),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(24),
      side: const BorderSide(color: Colors.white12),
    ),
    clipBehavior: Clip.antiAlias,
    child: Padding(padding: const EdgeInsets.all(22), child: child),
  );
  Widget currentPlayer() => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      PlayerAvatar(player: current, size: 36),
      const SizedBox(width: 8),
      Flexible(child:Text(
        current.name,maxLines:2,overflow:TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
      )),
    ],
  );
  Widget action(String title, VoidCallback? onTap, {Color? color}) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight:58),
    child: FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: color ?? gameAccent(ctx.game.id),
        foregroundColor: color == null ? Colors.black : Colors.white,
      ),
      onPressed: onTap == null
          ? null
          : () {
              if(ended||paused)return;
              tap();
              onTap();
            },
      child: Text(
        title,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
      ),
    ),
  );
  Widget selectPlayers(
    ValueChanged<Player> f, {
    Iterable<Player>? candidates,
  }) {
    final selectingTurn = turn;
    return Wrap(
    spacing: 8,
    runSpacing: 8,
    alignment: WrapAlignment.center,
    children: [
      for (final p in candidates ?? players)
        ActionChip(
          backgroundColor: Color(p.color).withValues(alpha: .23),
          onPressed: () {
            if(ended||paused||turn!=selectingTurn)return;
            tap();
            f(p);
          },
          label: Text(
            p.name,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
    ],
  );
  }
  Widget handoff(String name, VoidCallback reveal) => card(
    Column(
      children: [
        const Icon(Icons.lock_outline, size: 48, color: Color(0xffD6FF54)),
        const SizedBox(height: 12),
        heading(
          name,
          detail: tx(
            '다른 사람이 보지 않게 휴대폰을 전달하세요.',
            '他の人に見えないように渡そう。',
            'Pass the phone privately.',
          ),
        ),
        const SizedBox(height: 16),
        action(tx('준비 완료', '準備完了', 'Ready'), () {
          feedback.emit(FeedbackKind.reveal);
          reveal();
        }),
      ],
    ),
  );
}
