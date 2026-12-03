import 'dart:math';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../core/ads.dart';
import '../core/l10n.dart';
import '../core/services.dart';
import '../domain/catalog.dart';
import '../domain/game.dart';
import '../domain/session_checkpoint.dart';
import '../games/game_screen.dart';
import '../ui/party_art.dart';
import '../ui/party_showpieces.dart';
import '../ui/party_effects.dart';
import '../ui/game_guide_view.dart';

enum PlayMode { single, random, party, tournament, teams, couple, custom }

String modeName(PlayMode mode) => switch (mode) {
  PlayMode.single => tx('개별 플레이', '個別プレイ', 'Single game'),
  PlayMode.random => tx('랜덤 플레이', 'ランダム', 'Random play'),
  PlayMode.party => tx('파티 모드', 'パーティー', 'Party mode'),
  PlayMode.tournament => tx('토너먼트', 'トーナメント', 'Tournament'),
  PlayMode.teams => tx('팀 대항전', 'チーム対抗', 'Team battle'),
  PlayMode.couple => tx('커플 모드', 'カップル', 'Couple mode'),
  PlayMode.custom => tx('커스텀', 'カスタム', 'Custom mix'),
};
const playerColors = [
  0xffD6FF54,
  0xffFF8C75,
  0xffC5A7FF,
  0xff64D9FF,
  0xffFFC85B,
  0xffFF96D9,
  0xff9FE7B5,
  0xffA5B5FF,
  0xffFCA6A6,
  0xff9DE4DC,
];

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key, required this.mode, this.game});
  final PlayMode mode;
  final GameDef? game;
  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  int count = 4, rounds = 5;
  final selected = <int>[];
  final controllers = <TextEditingController>[];
  AppSettings get settings => Get.find<AppSettings>();
  @override
  void initState() {
    super.initState();
    count = widget.mode == PlayMode.couple
        ? 2
        : max(
            widget.mode == PlayMode.teams ? 4 : 2,
            max(
              widget.game?.minPlayers ?? 2,
              settings.savedNames.isEmpty
                  ? 4
                  : settings.savedNames.length.clamp(2, 10),
            ),
          );
    if (widget.mode == PlayMode.teams && count.isOdd) count++;
    for (int i = 0; i < 10; i++) {
      controllers.add(
        TextEditingController(
          text: i < settings.savedNames.length ? settings.savedNames[i] : '',
        ),
      );
    }
  }

  @override
  void dispose() {
    for (final c in controllers) {
      c.dispose();
    }
    super.dispose();
  }

  bool validPreset(List<String> names)=>names.length>= (widget.mode==PlayMode.teams?4:widget.game?.minPlayers??2)&&names.length<=10&&(widget.mode!=PlayMode.teams||names.length.isEven)&&(widget.mode!=PlayMode.couple||names.length==2);
  Future<void> savePreset() async{
    var label='';
    final confirmed=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:Text(tx('참가자 그룹 저장','参加者グループ保存','Save player group')),content:TextField(maxLength:24,onChanged:(v)=>label=v,decoration:InputDecoration(labelText:tx('그룹 이름','グループ名','Group name'))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(tx('취소','キャンセル','Cancel'))),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tx('저장','保存','Save')))]));
    if(confirmed!=true||!mounted||label.trim().isEmpty)return;
    if(settings.playerPresets.containsKey(label.trim())){
      final replace=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:Text(tx('기존 그룹을 덮어쓸까요?','既存のグループを上書きしますか？','Replace existing group?')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(tx('취소','キャンセル','Cancel'))),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tx('교체','置き換え','Replace')))]));if(replace!=true||!mounted)return;
    }
    await settings.savePlayerPreset(label,List.generate(count,(i)=>controllers[i].text.trim()));
  }
  Future<void> start() async {
    final players = List.generate(
      count,
      (i) => Player(
        i,
        controllers[i].text.trim().isEmpty
            ? '${tx('참가자', 'プレイヤー', 'Player')} ${i + 1}'
            : controllers[i].text.trim(),
        playerColors[i],
      ),
    );
    settings.names(players.map((p) => p.name).toList());
    final r = Random();
    final eligible = games.where((g) => g.supports(count)).toList();
    List<GameDef> queue = widget.game != null
        ? [widget.game!]
        : widget.mode == PlayMode.custom
        ? selected.map((id) => games.firstWhere((g) => g.id == id)).toList()
        : chooseGames(
            eligible,
            count,
            [PlayMode.single, PlayMode.random].contains(widget.mode)
                ? 1
                : rounds,
            r,
          );
    if (widget.mode == PlayMode.tournament) {
      queue = chooseGames(
        games.where((g) => g.category == 1).toList(),
        2,
        1,
        r,
      );
    }
    if (queue.isEmpty) return;
    if(settings.checkpoint.value!=null){
      final confirmed=await Get.dialog<bool>(AlertDialog(title:Text(tx('이전 세션을 교체할까요?','前のセッションを置き換えますか？','Replace saved session?')),content:Text(tx('새 게임을 시작하면 저장된 세션이 교체돼요.','新しいゲームで保存済みセッションが置き換わります。','Starting a new session replaces the saved one.')),actions:[TextButton(onPressed:()=>Get.back(result:false),child:Text(tx('취소','キャンセル','Cancel'))),FilledButton(onPressed:()=>Get.back(result:true),child:Text(tx('교체','置き換え','Replace')))]));
      if(confirmed!=true||!mounted)return;
    }
    Get.off(
      () => SessionScreen(mode: widget.mode, players: players, queue: queue),
    );
  }

  @override
  Widget build(BuildContext context) {
    final min = widget.mode == PlayMode.teams
        ? 4
        : widget.game?.minPlayers ?? 2;
    return Scaffold(
      appBar: AppBar(title: Text(widget.game?.name ?? modeName(widget.mode))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              tx('누구랑 놀까요?', '誰と遊ぶ？', 'Who’s playing?'),
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 10),
            if (widget.game != null) ...[
              PartyArt(id: widget.game!.id, height: 128),
              const SizedBox(height: 10),
              Text(
                widget.game!.rules,
                style: const TextStyle(color: Colors.white70),
              ),
              OutlinedButton.icon(
                onPressed: () => openGameGuide(context, widget.game!),
                icon: const Icon(Icons.menu_book),
                label: Text(tx('게임 설명', 'ゲーム説明', 'How to play')),
              ),
            ],
            if (widget.mode != PlayMode.couple)
              Row(
                children: [
                  Text(tx('참가 인원', '参加人数', 'Players')),
                  const Spacer(),
                  IconButton(
                    onPressed: count > min
                        ? () => setState(() {
                            count -= widget.mode == PlayMode.teams ? 2 : 1;
                            selected.removeWhere(
                              (id) => !games
                                  .firstWhere((g) => g.id == id)
                                  .supports(count),
                            );
                          })
                        : null,
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Text(
                    '$count',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    onPressed: count < 10
                        ? () => setState(
                            () =>
                                count += widget.mode == PlayMode.teams ? 2 : 1,
                          )
                        : null,
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              ),
            Obx(()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              for(final entry in settings.playerPresets.entries)Row(children:[Expanded(child:ActionChip(label:Text('${entry.key} · ${entry.value.length}',overflow:TextOverflow.ellipsis),onPressed:validPreset(entry.value)?()=>setState((){count=entry.value.length;for(var i=0;i<controllers.length;i++){controllers[i].text=i<count?entry.value[i]:'';}selected.removeWhere((id)=>!games.firstWhere((g)=>g.id==id).supports(count));}):null)),IconButton(tooltip:tx('그룹 삭제','グループ削除','Delete group'),onPressed:()=>settings.deletePlayerPreset(entry.key),icon:const Icon(Icons.delete_outline))]),
              OutlinedButton.icon(onPressed:settings.playerPresets.length<10?savePreset:null,icon:const Icon(Icons.group_add),label:Text(tx('참가자 그룹 저장 (최대 10개)','参加者グループ保存（最大10）','Save player group (up to 10)'))),
            ])),
            for (int i = 0; i < count; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TextField(
                  controller: controllers[i],
                  maxLength: 24,
                  decoration: InputDecoration(
                    counterText: '',
                    prefixIcon: Padding(
                      padding: const EdgeInsets.all(12),
                      child: CircleAvatar(
                        backgroundColor: Color(playerColors[i]),
                        radius: 14,
                        child: Text(
                          '${i + 1}',
                          style: const TextStyle(color: Colors.black),
                        ),
                      ),
                    ),
                    hintText: '${tx('참가자', 'プレイヤー', 'Player')} ${i + 1}',
                  ),
                ),
              ),
            if ([
              PlayMode.party,
              PlayMode.teams,
              PlayMode.couple,
            ].contains(widget.mode)) ...[
              const SizedBox(height: 15),
              Text('${tx('라운드', 'ラウンド', 'Rounds')}: $rounds'),
              Slider(
                min: 2,
                max: 15,
                divisions: 13,
                value: rounds.toDouble(),
                onChanged: (v) => setState(() => rounds = v.round()),
              ),
            ],
            if (widget.mode == PlayMode.custom) ...[
              Text(
                tx(
                  '게임 선택 (선택 순서대로 진행)',
                  'ゲームを順番に選択',
                  'Select games in play order',
                ),
              ),
              for (final g in games.where((g) => g.supports(count)))
                CheckboxListTile(
                  secondary: PartyArt(
                    id: g.id,
                    height: 46,
                    width: 46,
                    compact: true,
                  ),
                  title: Text(g.name),
                  value: selected.contains(g.id),
                  onChanged: (v) => setState(
                    () =>
                        v == true ? selected.add(g.id) : selected.remove(g.id),
                  ),
                ),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: widget.mode == PlayMode.custom && selected.isEmpty
                  ? null
                  : start,
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Text(tx('플레이 시작', 'プレイ開始', 'Let’s play')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SessionScreen extends StatefulWidget {
  const SessionScreen({
    super.key,
    required this.mode,
    required this.players,
    required this.queue,
    this.checkpoint,
  });
  final PlayMode mode;
  final List<Player> players;
  final List<GameDef> queue;
  final SessionCheckpoint? checkpoint;
  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  late final SessionScores ledger;
  late List<Player> bracket;
  int round = 0;
  bool busy = false, done = false, recorded = false;
  late final String sessionId;
  AppSettings get settings=>Get.find<AppSettings>();
  Future<void> persist() async {
    if(done){await settings.saveCheckpoint(null);return;}
    await settings.saveCheckpoint(SessionCheckpoint(id:sessionId,mode:widget.mode.name,players:widget.players,queue:widget.queue,round:round,scores:Map.of(ledger.scores),streaks:Map.of(ledger.streaks),bracket:List.of(bracket)));
  }
  @override
  void initState() {
    super.initState();
    ledger = SessionScores(widget.players);
    final saved=widget.checkpoint;
    sessionId=saved?.id??DateTime.now().microsecondsSinceEpoch.toString();
    bracket = saved==null?([...widget.players]..shuffle()):[...saved.bracket];
    if(saved!=null){round=saved.round;ledger.restore(saved.scores,saved.streaks,round);}
    WidgetsBinding.instance.addPostFrameCallback((_){if(mounted)persist();});
  }

  List<Player> get participants => widget.mode == PlayMode.tournament
      ? bracket.take(2).toList()
      : widget.players;
  GameDef get game => widget.mode == PlayMode.tournament
      ? widget.queue.first
      : widget.queue[round.clamp(0, widget.queue.length - 1)];
  Future<void> play() async {
    if (busy || done) return;
    setState(() => busy = true);
    final participating = participants;
    final gameId=game.id;
    await persist();
    if(!mounted)return;
    final result = await Get.to<GameResult>(
      () => GameScreen(game: game, players: participating),
    );
    if (!mounted) return;
    if (result == null || (result.skipped && result.note == tx('중단', '中断', 'Interrupted'))) {
      setState(() => busy = false);
      return;
    }
    if (widget.mode == PlayMode.tournament) {
      if (result.skipped || result.winners.length != 1) {
        setState(() => busy = false);
        return;
      }
      ledger.settle(round, result, participating);
      final winner = participating.firstWhere(
        (p) => result.winners.contains(p.id),
      );
      bracket.removeRange(0, 2);
      bracket.add(winner);
      round++;
      done = bracket.length == 1;
    } else {
      ledger.settle(round, result, participating);
      round++;
      done = round >= widget.queue.length;
    }
    if(!result.skipped)settings.played(gameId);
    if (done && !recorded) {
      recorded = true;
      await Get.find<AppSettings>().record(
        widget.players,
        ledger.scores,
        round,
        widget.mode.name, sessionId:sessionId,
      );
      Get.find<FeedbackService>().emit(FeedbackKind.celebration);
    }
    await persist();
    if(mounted)setState(() => busy = false);
  }

  Future<void> exitSession() async {
    if (busy) return;
    if (done) {
      setState(() => busy = true);
      await Get.find<AdService>().completedSession();
      if (mounted) {setState(()=>busy=false);Get.back();}
    } else {
      await persist();
      if(mounted)Get.back();
    }
  }

  @override
  Widget build(BuildContext context) {
    final standings = [...widget.players]
      ..sort(
        (a, b) =>
            (ledger.scores[b.id] ?? 0).compareTo(ledger.scores[a.id] ?? 0),
      );
    return PopScope(canPop:!busy,child:Scaffold(
      appBar: AppBar(title: Text(modeName(widget.mode))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              done
                  ? '🏆'
                  : widget.mode == PlayMode.tournament
                  ? '⚔️'
                  : '${round + 1} / ${widget.queue.length}',
              style: const TextStyle(fontSize: 50, fontWeight: FontWeight.w900),
            ),
            if (!done) ...[
              PartyArt(id: game.id, height: 144),
              Text(
                game.name,
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(game.rules, style: const TextStyle(color: Colors.white70)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 7,
                children: participants
                    .map(
                      (p) => Chip(
                        avatar: PlayerAvatar(player: p, size: 24),
                        label: Text(p.name),
                        backgroundColor: Color(p.color).withValues(alpha: .2),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: busy ? null : play,
                child: Padding(
                  padding: const EdgeInsets.all(13),
                  child: Text(tx('게임 진행', 'ゲーム開始', 'Play round')),
                ),
              ),
            ] else ...[
              Text(
                tx('최종 결과', '最終結果', 'Final results'),
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (widget.mode == PlayMode.tournament)
                Text(
                  '🏆 ${bracket.single.name}',
                  style: const TextStyle(fontSize: 26),
                ),
              if (widget.mode == PlayMode.teams)
                for (int team = 0; team < 2; team++)
                  Card(
                    child: ListTile(
                      title: Text('${tx('팀', 'チーム', 'Team')} ${team + 1}'),
                      subtitle: Text(
                        widget.players
                            .where((p) => p.id % 2 == team)
                            .map((p) => p.name)
                            .join(' · '),
                      ),
                      trailing: Text(
                        '${widget.players.where((p) => p.id % 2 == team).fold<int>(0, (a, p) => a + (ledger.scores[p.id] ?? 0))}',
                      ),
                    ),
                  ),
            ],
            if (widget.mode != PlayMode.tournament && (ledger.lastComeback != null || ledger.lastStreak.isNotEmpty))
              PartyEntrance(
                token: round,
                enabled: !Get.find<AppSettings>().reduced.value && !MediaQuery.disableAnimationsOf(context),
                child: Card(
                  color: const Color(0xff344039),
                  child: Padding(
                    padding: const EdgeInsets.all(13),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (ledger.lastComeback != null)
                          Text('⚡ ${widget.players.firstWhere((p)=>p.id==ledger.lastComeback).name} · ${tx('역전!','逆転！','New leader!')}',
                            style: const TextStyle(fontWeight: FontWeight.w900,fontSize: 19,color: Color(0xffd6ff54))),
                        for (final p in widget.players.where((p)=>ledger.lastStreak.contains(p.id)))
                          Text('🔥 ${p.name} · ${ledger.streaks[p.id]}${tx('연승','連勝','-win streak')}',
                            style: const TextStyle(fontWeight: FontWeight.bold,fontSize: 16)),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 18),
            Text(
              tx('스코어보드', 'スコアボード', 'Scoreboard'),
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
            ),
            for (final p in standings)
              Card(
                child: ListTile(
                  leading: PlayerAvatar(player: p, happy: done && ledger.uniqueLeader == p.id),
                  title: Text(p.name),
                  trailing: Text(
                    '${ledger.scores[p.id]}',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            if (done) ...[
              const SizedBox(height: 16),
              FilledButton(
                onPressed: exitSession,
                child: Text(tx('홈으로', 'ホームへ', 'Back to home')),
              ),
              OutlinedButton(
                onPressed: busy?null:() => Get.off(
                  () => SessionScreen(
                    mode: widget.mode,
                    players: widget.players,
                    queue: widget.queue,
                  ),
                ),
                child: Text(tx('다시 플레이', 'もう一度', 'Play again')),
              ),
            ] else
              TextButton(
                onPressed: exitSession,
                child: Text(tx('저장하고 나가기', '保存して戻る', 'Save & exit')),
              ),
          ],
        ),
      ),
    ));
  }
}
