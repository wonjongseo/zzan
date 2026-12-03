import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'core/ads.dart';
import 'core/ad_purchase.dart';
import 'ui/ad_purchase_screen.dart';
import 'core/l10n.dart';
import 'core/services.dart';
import 'core/audio_palette.dart';
import 'domain/catalog.dart';
import 'domain/game.dart';
import 'features/session.dart';
import 'multiplayer/party_screen.dart';
import 'ui/party_art.dart';
import 'ui/support_screen.dart';
import 'ui/face_guide_screen.dart';
import 'domain/face_guide.dart';
import 'domain/party_discovery.dart';
import 'domain/suggestion_cycle.dart';
import 'ui/game_guide_view.dart';
import 'ui/party_tools.dart';
import 'ui/privacy_screen.dart';
import 'dart:math' as math;
import 'ui/party_effects.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final settings = Get.put(AppSettings(prefs));
  final feedback = Get.put(FeedbackService(settings));
  final ads = Get.put(AdService(prefs));
  final purchases=Get.put(AdPurchaseService(prefs,ads));
  runApp(const ZzanApp());
  unawaited(purchases.initialize());
  unawaited(feedback.preload());
  unawaited(ads.initialize());
  try {
    await WakelockPlus.enable();
  } catch (_) {}
}

const acid = Color(0xffD6FF54),
    background = Color(0xff121321),
    surface = Color(0xff202139);

class ZzanApp extends StatelessWidget {
  const ZzanApp({super.key});
  @override
  Widget build(BuildContext context) => GetMaterialApp(
    title: 'ZZAN',
    debugShowCheckedModeBanner: false,
    locale: Locale(Get.find<AppSettings>().locale.value),
    supportedLocales: supportedLocales,
    // ignore: deprecated_member_use
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: acid,
        brightness: Brightness.dark,
        primary: acid,
        onPrimary: Colors.black,
        surface: surface,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        foregroundColor: Colors.white,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: acid,
          foregroundColor: Colors.black,
          minimumSize: const Size(64, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(17),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: Color(0xff414d2e),
      ),
    ),
    home: const HomeScreen(),
  );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int tab = 0, category = -1;
  String search = '';
  final searchController=TextEditingController();
  @override void dispose(){searchController.dispose();super.dispose();}
  bool favoritesOnly = false, faceOnly=false, recentOnly=false;
  int playerFilter=0, minuteFilter=0;
  PartyDifficulty difficulty=PartyDifficulty.any;
  PartyMood mood=PartyMood.any;
  PartyFilter get filter=>PartyFilter(players:playerFilter,minutes:minuteFilter,difficulty:difficulty,mood:mood,faceOnly:faceOnly);
  final suggestions = SuggestionCycle();
  void suggest() {
    final pool=games.where((g)=>faceGuides.containsKey(g.id)&&filter.matches(g)).toList();
    if(pool.isEmpty){ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(tx('조건에 맞는 게임이 없어요. 필터를 바꿔주세요.','条件に合うゲームがありません。','No matching games. Change filters.'))));return;}
    final id=suggestions.next(pool.map((g)=>g.id), settings.recentGames, math.Random());
    if(id!=null)openGuide(pool.firstWhere((g)=>g.id==id));
  }
  AppSettings get settings => Get.find<AppSettings>();
  List<String> get categories => [
    tx('한국 술게임', '韓国ゲーム', 'Korean classics'),
    tx('순발력', '反応・集中', 'Reflexes'),
    tx('운・랜덤', '運・抽選', 'Luck & random'),
    tx('심리・추리', '心理・推理', 'Social deduction'),
    tx('대화・협동', '会話・協力', 'Conversation'),
  ];
  void setup(PlayMode m, {GameDef? game}) {
    Get.find<FeedbackService>().stopMusicPreview();
    Get.to(() => SetupScreen(mode: m, game: game));
  }

  void openGuide(GameDef game) {
    Get.find<FeedbackService>().stopMusicPreview();
    if (!faceGuides.containsKey(game.id)) {
      Get.to(() => Scaffold(appBar:AppBar(title:Text(game.name)),body:SafeArea(child:ListView(padding:const EdgeInsets.all(18),children:[GameGuideView(game:game),FilledButton(onPressed:()=>setup(PlayMode.single,game:game),child:Text(tx('앱으로 플레이','スマホで遊ぶ','Play on phone')))]))));
      return;
    }
    Get.to(() => FaceGuideScreen(game: game, onDigital: () => setup(PlayMode.single, game: game)));
  }

  void selectTab(int index) {
    if (index != 3) Get.find<FeedbackService>().stopMusicPreview();
    setState(() => tab = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: RichText(
          text: TextSpan(
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              letterSpacing: -1.2,
            ),
            children: [
              const TextSpan(
                text: 'ZZAN',
                style: TextStyle(color: acid),
              ),
              TextSpan(
                text: '  ${tx('PARTY CLUB', 'PARTY CLUB', 'PARTY CLUB')}',
                style: const TextStyle(
                  fontSize: 11,
                  color: Colors.white54,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            onPressed: () => setState(() => tab = 3),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:1100),child:Column(
          children: [
            Expanded(
              child: IndexedStack(
                index: tab,
                children: [
                  TickerMode(enabled:tab==0,child:RepaintBoundary(child:home())),
                  TickerMode(enabled:tab==1,child:RepaintBoundary(child:catalog())),
                  TickerMode(enabled:tab==2,child:history()),
                  TickerMode(enabled:tab==3,child:FeedbackSurface(service:Get.find<FeedbackService>(),child:settingsPage())),
                ],
              ),
            ),
            if (tab <= 1)
              Obx(
                () => Get.find<AdService>().available.value
                    && MediaQuery.sizeOf(context).height>=500 ? const Center(child: SafeBanner())
                    : const SizedBox.shrink(),
              ),
          ],
        ))),
      ),
      bottomNavigationBar: NavigationBar(
        labelBehavior: MediaQuery.sizeOf(context).height<500?NavigationDestinationLabelBehavior.onlyShowSelected:NavigationDestinationLabelBehavior.alwaysShow,
        height:MediaQuery.sizeOf(context).height<500?55:80,
        selectedIndex: tab,
        onDestinationSelected: selectTab,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home_rounded),
            label: tx('홈', 'ホーム', 'Home'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.grid_view),
            label: tx('게임', 'ゲーム', 'Games'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.leaderboard_outlined),
            label: tx('기록', '記録', 'History'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.tune),
            label: tx('설정', '設定', 'Settings'),
          ),
        ],
      ),
    );
  }

  Widget heading(String text) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 10),
    child: Text(
      text,
      style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900),
    ),
  );
  Widget home() => ListView(
    padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
    children: [
      Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xff553A98), Color(0xff352449)],
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '50 GAMES · OFFLINE',
              style: TextStyle(
                color: acid,
                fontSize: 12,
                letterSpacing: 2,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    tx('오늘은\n뭐 하고 놀까?', '今日は\n何して遊ぶ？', 'What shall\nwe play?'),
                    style: const TextStyle(
                      fontSize: 30,
                      height: 1.1,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const PartyArt(id: 0, height: 108, width: 105),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              tx(
                '술게임을 빠르게 배우고 친구들과 얼굴을 보며 즐겨요',
                '韓国のゲームを覚えて、みんなで対面で遊ぼう',
                'Learn Korean party games, then play face to face.',
              ),
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: suggest,
                icon: const Icon(Icons.shuffle),
                label: Text(tx('랜덤 술게임 추천', 'おすすめゲーム', 'Suggest a party game')),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      filters(),
      Obx((){final saved=settings.checkpoint.value;return saved==null?const SizedBox.shrink():Card(child:ListTile(leading:const Icon(Icons.restore),title:Text(tx('이전 세션 계속하기','前のセッションを続ける','Resume saved session')),subtitle:Text(tx('완료된 라운드부터 복구 · 진행 중이던 게임은 처음부터','完了したラウンドから復元・途中のゲームは最初から','Restore completed rounds; restart interrupted round')),onTap:()=>Get.to(()=>SessionScreen(mode:PlayMode.values.firstWhere((m)=>m.name==saved.mode),players:saved.players,queue:saved.queue,checkpoint:saved)),trailing:IconButton(icon:const Icon(Icons.delete_outline),tooltip:tx('저장 삭제','保存を削除','Discard save'),onPressed:()async{final yes=await Get.dialog<bool>(AlertDialog(title:Text(tx('저장된 세션을 삭제할까요?','保存を削除しますか？','Discard saved session?')),actions:[TextButton(onPressed:()=>Get.back(result:false),child:Text(tx('취소','キャンセル','Cancel'))),FilledButton(onPressed:()=>Get.back(result:true),child:Text(tx('삭제','削除','Delete')))]));if(yes==true)settings.saveCheckpoint(null);})));}),
      Obx(()=>settings.recentGames.isEmpty?const SizedBox.shrink():Column(crossAxisAlignment:CrossAxisAlignment.start,children:[heading(tx('최근 플레이','最近のゲーム','Recently played')),Wrap(spacing:8,children:[for(final id in settings.recentGames.take(5)) ActionChip(label:Text(games.firstWhere((g)=>g.id==id).name),onPressed:()=>openGuide(games.firstWhere((g)=>g.id==id)))])])),
      Card(child: ListTile(leading:const Icon(Icons.music_note),title:Text(tx('박자·타이머','リズム・タイマー','Rhythm & timer')),onTap:()=>Get.to(()=>const PartyToolsScreen()))),
      const SizedBox(height: 8),
      Card(child: ListTile(leading: const Icon(Icons.menu_book, color: acid), title: Text(tx('술게임 규칙 바로 보기','ルールをすぐ見る','Browse real-world rules')), onTap: () => setState(() { tab=1; category=-1; faceOnly=true; favoritesOnly=false; recentOnly=false; search=''; searchController.clear(); }))),
      Card(child: ListTile(leading: const Icon(Icons.shuffle), title: Text(tx('앱으로 랜덤 플레이','スマホでランダムプレイ','Random phone game')), onTap: () => setup(PlayMode.random))),
      heading(tx('함께 즐기는 방법', '遊び方', 'Ways to play')),
      Card(child: ListTile(leading: const Icon(Icons.groups_rounded, color: acid, size: 34), title: Text(tx('각자 휴대폰으로 플레이', '各自のスマホでプレイ', 'Multiplayer on separate phones'), style: const TextStyle(fontWeight: FontWeight.w900)), subtitle: Text(tx('주변 · Wi-Fi · 온라인', '近く · Wi-Fi · オンライン', 'Nearby · Wi-Fi · Online')), trailing: const Icon(Icons.chevron_right), onTap: () { Get.find<FeedbackService>().stopMusicPreview(); Get.to(() => const PartyMultiplayerScreen()); })),
      const SizedBox(height: 10),
      GridView.count(
        crossAxisCount: MediaQuery.sizeOf(context).width>=720?3:2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 9,
        crossAxisSpacing: 9,
        childAspectRatio: 1.24,
        children: [
          for (final e in [
            (PlayMode.party, 0),
            (PlayMode.tournament, 13),
            (PlayMode.teams, 24),
            (PlayMode.couple, 47),
            (PlayMode.custom, 15),
            (PlayMode.single, 21),
          ])
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => e.$1 == PlayMode.single
                  ? setState(() => tab = 1)
                  : setup(e.$1),
              child: Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    PartyArt(
                      id: e.$2,
                      width: 58,
                      height: 48,
                      compact: true,
                      radius: 11,
                    ),
                    Text(
                      modeName(e.$1),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 20),
      heading(tx('게임 카테고리', 'カテゴリー', 'Categories')),
      for (int i = 0; i < 5; i++)
        Card(
          child: ListTile(
            leading: PartyArt(
              id: i * 10 + 1,
              width: 52,
              height: 52,
              compact: true,
            ),
            title: Text(
              categories[i],
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text('10 ${tx('종', '種類', 'games')}'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => setState(() {
              tab = 1;
              category = i;
              favoritesOnly = false;
              search = ''; searchController.clear(); faceOnly=false; recentOnly=false;
            }),
          ),
        ),
    ],
  );
  Widget filters({bool modal=false}) => modal ? Padding(padding:EdgeInsets.all(MediaQuery.sizeOf(context).height<500?2:12),child:FilledButton.tonalIcon(onPressed:()=>showModalBottomSheet<void>(context:context,isScrollControlled:true,useSafeArea:true,builder:(_)=>StatefulBuilder(builder:(context,refresh)=>SingleChildScrollView(child:Padding(padding:const EdgeInsets.all(12),child:Column(mainAxisSize:MainAxisSize.min,children:[filterFields(refresh),TextButton(onPressed:()=>Navigator.pop(context),child:Text(tx('닫기','閉じる','Close')))]))))),icon:const Icon(Icons.tune),label:Text(tx('추천 필터','おすすめフィルター','Game filters')))) : ExpansionTile(
    initiallyExpanded: false,
    title:Text(tx('인원·시간·분위기 필터','人数・時間・雰囲気','Players · time · mood')),
    children:[filterFields((fn)=>fn())],
  );
  Widget filterFields(StateSetter refresh) => Padding(padding:const EdgeInsets.all(8),child:Wrap(spacing:12,runSpacing:8,children:[
      DropdownButton<int>(value:playerFilter,onChanged:(v){setState(()=>playerFilter=v??0);refresh((){});},items:[DropdownMenuItem(value:0,child:Text(tx('모든 인원','全人数','Any players'))),for(var i=2;i<=10;i++) DropdownMenuItem(value:i,child:Text('$i ${tx('명','人','players')}'))]),
      DropdownButton<int>(value:minuteFilter,onChanged:(v){setState(()=>minuteFilter=v??0);refresh((){});},items:[DropdownMenuItem(value:0,child:Text(tx('모든 시간','全時間','Any duration'))),for(final n in [2,5,10]) DropdownMenuItem(value:n,child:Text('≤ $n ${tx('분','分','min')}'))]),
      DropdownButton<PartyDifficulty>(value:difficulty,onChanged:(v){setState(()=>difficulty=v??PartyDifficulty.any);refresh((){});},items:[for(final d in PartyDifficulty.values) DropdownMenuItem(value:d,child:Text(difficultyLabel(d)))]),
      DropdownButton<PartyMood>(value:mood,onChanged:(v){setState(()=>mood=v??PartyMood.any);refresh((){});},items:[for(final m in PartyMood.values) DropdownMenuItem(value:m,child:Text(moodLabel(m)))]),
      FilterChip(label:Text(tx('대면 게임','対面ゲーム','Face to face')),selected:faceOnly,onSelected:(v){setState(()=>faceOnly=v);refresh((){});}),
      TextButton(onPressed:(){setState((){playerFilter=0;minuteFilter=0;difficulty=PartyDifficulty.any;mood=PartyMood.any;faceOnly=false;recentOnly=false;});refresh((){});},child:Text(tx('초기화','リセット','Reset'))),
    ]));
  Widget catalog() => Obx(() {
    final favorites = settings.favorites.toSet();
    final recent = settings.recentGames.toList();
    final list = games
        .where(
          (g) =>
              filter.matches(g) && (!recentOnly || recent.contains(g.id)) &&
              (category < 0 || g.category == category) &&
              (!favoritesOnly || favorites.contains(g.id)) &&
              ('${g.ko} ${g.ja} ${g.en}'.toLowerCase().contains(
                search.toLowerCase(),
              )),
        )
        .toList();
    if(recentOnly) list.sort((a,b)=>recent.indexOf(a.id).compareTo(recent.indexOf(b.id)));
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 18, vertical: MediaQuery.sizeOf(context).height<500?2:8),
          child: TextField(
            controller:searchController,
            onChanged: (v) => setState(() => search = v),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: tx('게임 검색', 'ゲームを検索', 'Search games'),
              isDense:MediaQuery.sizeOf(context).height<500,
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Row(
            children: [
              ChoiceChip(
                label: Text(tx('전체', 'すべて', 'All')),
                selected: category < 0 && !favoritesOnly && !faceOnly && !recentOnly,
                onSelected: (_) => setState(() {
                  category = -1;
                  favoritesOnly = false;faceOnly=false;recentOnly=false;
                }),
              ),
              const SizedBox(width: 6),
              FilterChip(
                label: const Icon(Icons.favorite, size: 17),
                selected: favoritesOnly,
                onSelected: (v) => setState(() => favoritesOnly = v),
              ),
              const SizedBox(width:6),
              FilterChip(label:Text(tx('최근','最近','Recent')),selected:recentOnly,onSelected:(v)=>setState(()=>recentOnly=v)),
              for (int i = 0; i < 5; i++)
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: ChoiceChip(
                    label: Text(categories[i]),
                    selected: category == i,
                    onSelected: (_) => setState(() => category = i),
                  ),
                ),
            ],
          ),
        ),
        filters(modal:true),
        Expanded(
          child: list.isEmpty ? Center(child:Text(tx('일치하는 게임이 없어요','該当するゲームがありません','No matching games'))) : ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: list.length,
            itemBuilder: (context, i) {
              final g = list[i];
              return Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  leading: PartyArt(
                    id: g.id,
                    width: 60,
                    height: 60,
                    compact: true,
                    radius: 12,
                  ),
                  title: Text(
                    g.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${g.minPlayers}–10 ${tx('명','人','players')} · ~${estimatedMinutes(g.id)} ${tx('분','分','min')} · ${difficultyLabel(difficultyOf(g.id))}\n${faceGuides.containsKey(g.id)?tx('대면 게임 · 규칙과 시범','対面ゲーム・ルールと見本','Face-to-face · rules & example'):g.rules}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: IconButton(
                    icon: Icon(
                      favorites.contains(g.id)
                          ? Icons.favorite
                          : Icons.favorite_border,
                      color: favorites.contains(g.id)
                          ? Colors.pinkAccent
                          : Colors.white54,
                    ),
                    onPressed: () => settings.favorite(g.id),
                  ),
                  onTap: () => openGuide(g),
                ),
              );
            },
          ),
        ),
      ],
    );
  });
  Widget history() => Obx(
    () => ListView(
      padding: const EdgeInsets.all(18),
      children: [
        heading(tx('지난 파티', '過去のパーティー', 'Past sessions')),
        if (settings.history.isEmpty)
          Padding(
            padding: const EdgeInsets.all(28),
            child: Text(
              tx(
                '아직 기록이 없어요. 게임을 시작하세요!',
                'まだ記録がありません。',
                'No sessions yet. Let’s play!',
              ),
              textAlign: TextAlign.center,
            ),
          ),
        for (final r in settings.history)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${r['date']}'.split('T').first,
                    style: const TextStyle(color: Colors.white54),
                  ),
                  Text(
                    '${r['rounds']} ${tx('라운드', 'ラウンド', 'rounds')}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  for (final p in (r['players'] as List))
                    Text('${p['name']}  ·  ${p['score']}'),
                ],
              ),
            ),
          ),
        if (settings.history.isNotEmpty)
          TextButton(
            onPressed: () => Get.dialog(
              AlertDialog(
                title: Text(tx('기록 삭제?', '記録を削除？', 'Clear history?')),
                actions: [
                  TextButton(
                    onPressed: () => Get.back(),
                    child: Text(tx('취소', 'キャンセル', 'Cancel')),
                  ),
                  TextButton(
                    onPressed: () {
                      settings.clearHistory();
                      Get.back();
                    },
                    child: Text(tx('삭제', '削除', 'Delete')),
                  ),
                ],
              ),
            ),
            child: Text(tx('전체 기록 삭제', '全記録を削除', 'Clear all history')),
          ),
      ],
    ),
  );
  Widget settingsPage() => Obx(
    () => ListView(
      padding: const EdgeInsets.all(18),
      children: [
        heading(tx('언어', '言語', 'Language')),
        Wrap(
          spacing: 7,
          children: [
            for (final l in [
              ('system', tx('기기 언어', '端末の言語', 'Device language')),
              ('ko', '한국어'), ('ja', '日本語'), ('en', 'English'),
            ])
              ChoiceChip(
                label: Text(l.$2),
                selected: settings.localePreference.value == l.$1,
                onSelected: (_) {
                  settings.language(l.$1);
                  setState(() {});
                },
              ),
          ],
        ),
        heading(tx('게임 피드백', 'ゲーム演出', 'Game feedback')),
        SwitchListTile(
          title: Text(tx('햅틱', '触覚', 'Haptics')),
          value: settings.haptic.value,
          onChanged: (v) => settings.toggle('haptic', settings.haptic, v),
        ),
        if (settings.haptic.value)
          Slider(
            value: settings.strength.value,
            min: .1,
            max: 1,
            onChanged: (v) => settings.slider('strength', settings.strength, v),
          ),
        SwitchListTile(
          title: Text(tx('효과음', '効果音', 'Sound effects')),
          value: settings.sfx.value,
          onChanged: (v) => settings.toggle('sfx', settings.sfx, v),
        ),
        if (settings.sfx.value)
          Slider(
            value: settings.volume.value,
            onChanged: (v) => settings.slider('volume', settings.volume, v),
          ),
        SwitchListTile(
          title: Text(tx('배경 음악', 'BGM', 'Music')),
          value: settings.bgm.value,
          onChanged: (v) => settings.toggle('bgm', settings.bgm, v),
        ),
        if (settings.bgm.value)
          Slider(
            value: settings.musicVolume.value,
            onChanged: (v) =>
                settings.slider('musicVolume', settings.musicVolume, v),
          ),
        if (settings.bgm.value) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: DropdownButton<String>(
              isExpanded: true,
              value: settings.musicTheme.value,
              onChanged: (v) {
                if (v != null) settings.setMusicTheme(v);
              },
              items: [
                DropdownMenuItem(
                  value: 'auto',
                  child: Text(tx('자동 · 게임별 음악', '自動・ゲーム別', 'Auto · by game')),
                ),
                for (final theme in musicThemes)
                  DropdownMenuItem(
                    value: theme,
                    child: Text(switch (theme) {
                      'retro' => tx('레트로 펀', 'レトロ', 'Retro fun'),
                      'arcade' => tx('아케이드 러시', 'アーケード', 'Arcade rush'),
                      'groove' => tx('파티 그루브', 'パーティー', 'Party groove'),
                      'mystery' => tx('미스터리', 'ミステリー', 'Mystery'),
                      _ => tx('칠 라운지', 'チルラウンジ', 'Chill lounge'),
                    }),
                  ),
              ],
            ),
          ),
          OutlinedButton.icon(
            onPressed: () async {
              final ok = await Get.find<FeedbackService>().previewMusic();
              if (!ok && mounted)
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      tx('음악 재생을 확인하세요', '音楽再生を確認', 'Check music playback'),
                    ),
                  ),
                );
            },
            icon: const Icon(Icons.music_note),
            label: Text(
              tx('BGM 미리듣기 (6초)', 'BGM試聴 (6秒)', 'Preview music (6 sec)'),
            ),
          ),
        ],
        SwitchListTile(
          title: Text(tx('동작 감소', '動きを減らす', 'Reduce motion')),
          value: settings.reduced.value,
          onChanged: (v) => settings.toggle('reduced', settings.reduced, v),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  tx('기기 연출 테스트', '端末の演出テスト', 'Device feedback test'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  tx(
                    '기기 음량과 시스템 햅틱 설정도 확인하세요. iOS는 효과음을 켜면 무음 모드에서도 소리가 날 수 있어요.',
                    '端末の音量と触覚設定も確認してください。iOSでは効果音がオンなら消音中も鳴る場合があります。',
                    'Check device volume and system haptics. Enabled sound effects may play in iOS silent mode.',
                  ),
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 12),
                FilledButton.tonalIcon(
                  onPressed: settings.haptic.value
                      ? () async {
                          final ok = await Get.find<FeedbackService>()
                              .previewHaptic();
                          if (mounted)
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  ok
                                      ? tx(
                                          '햅틱 재생 요청 완료',
                                          '触覚の再生要求完了',
                                          'Haptic requested',
                                        )
                                      : tx(
                                          '햅틱 엔진을 확인하세요',
                                          '触覚エンジンを確認',
                                          'Check haptic engine',
                                        ),
                                ),
                              ),
                            );
                        }
                      : null,
                  icon: const Icon(Icons.vibration),
                  label: Text(tx('햅틱 테스트', '触覚テスト', 'Test haptics')),
                ),
                FilledButton.tonalIcon(
                  onPressed: settings.sfx.value
                      ? () async {
                          final ok = await Get.find<FeedbackService>()
                              .previewSound();
                          if (mounted)
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  ok
                                      ? tx(
                                          '효과음 재생 요청 완료',
                                          '効果音の再生要求完了',
                                          'Sound requested',
                                        )
                                      : tx(
                                          '효과음 엔진을 확인하세요',
                                          '効果音エンジンを確認',
                                          'Check sound engine',
                                        ),
                                ),
                              ),
                            );
                        }
                      : null,
                  icon: const Icon(Icons.volume_up),
                  label: Text(
                    tx('다양한 효과음 테스트', '効果音テスト', 'Test different sounds'),
                  ),
                ),
                FilledButton.tonal(
                  onPressed: () => Get.find<FeedbackService>().emit(
                    FeedbackKind.celebration,
                  ),
                  child: Text(tx('전체 연출 테스트', '演出テスト', 'Preview feedback')),
                ),
              ],
            ),
          ),
        ),
        if(AdPurchaseService.configured) ListTile(leading:const Icon(Icons.block),title:Text(tx('광고 제거','広告を削除','Remove ads')),subtitle:Text(tx('1회 구매 · 구매 복원','買い切り・購入の復元','One-time purchase · restore')),trailing:const Icon(Icons.chevron_right),onTap:()=>Get.to(()=>const AdPurchaseScreen())),
        heading(tx('내 콘텐츠','マイコンテンツ','My content')),
        ListTile(title:Text(tx('질문·제시어·미션 편집','質問・お題・ミッション','Edit questions, words & missions')),trailing:const Icon(Icons.chevron_right),onTap:()=>Get.to(()=>const CustomContentScreen())),
        heading(tx('고객 지원', 'サポート', 'Support')),
        ListTile(
          leading: const Icon(Icons.bug_report_outlined),
          title: Text(tx('버그 신고', '不具合報告', 'Report a bug')),
          subtitle: Text(tx('오류나 불편한 점을 알려주세요', '不具合や困った点をお知らせください', 'Tell us what went wrong')),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Get.to(() => const SupportScreen(bug: true)),
        ),
        ListTile(
          leading: const Icon(Icons.mail_outline),
          title: Text(tx('문의하기', 'お問い合わせ', 'Contact us')),
          subtitle: Text(tx('기능 제안 및 기타 문의', '機能のご提案・その他のお問い合わせ', 'Suggestions and other questions')),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Get.to(() => const SupportScreen(bug: false)),
        ),
        heading(tx('정보', '情報', 'About')),
        ListTile(
          title: Text(tx('광고 개인정보 설정', '広告プライバシー設定', 'Ad privacy options')),
          onTap: () => Get.find<AdService>().privacyOptions(),
        ),
        ListTile(
          onTap:()=>Get.to(()=>const PrivacyScreen()),
          trailing:const Icon(Icons.chevron_right),
          title: Text(tx('개인정보 안내', 'プライバシー', 'Privacy')),
          subtitle: Text(
            tx(
              '이름과 게임 기록은 기기에 저장됩니다. 광고 SDK는 동의 설정을 따릅니다.',
              '名前と記録は端末に保存され、広告SDKは同意設定に従います。',
              'Names and history are stored on device. Ads follow consent settings.',
            ),
          ),
        ),
        ListTile(
          title: const Text('ZZAN · 1.5.0'),
          subtitle: Text(tx('게임 50종 · 가입 불필요 · 오프라인 우선', '50ゲーム · 登録不要 · オフライン優先', '50 games · No account · Offline first')),
        ),
        ListTile(
          title: Text(tx('오픈소스 라이선스', 'ライセンス', 'Open-source licenses')),
          onTap: () => showLicensePage(
            context: context,
            applicationName: 'ZZAN',
            applicationVersion: '1.5.0',
          ),
        ),
      ],
    ),
  );
}
