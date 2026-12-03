import 'package:flutter/material.dart';
import '../core/l10n.dart';

/// Distinct, staged visual examples for all 20 social/conversation guides.
/// Icons convey public/example information only, never actual round secrets.
class FaceStoryboard extends StatelessWidget {
  const FaceStoryboard({super.key,required this.id,required this.frame,required this.reduced});
  final int id,frame;
  final bool reduced;
  List<(String,String,String,String)> get scenes=>switch(id){
    31=>[('🍎 · 🍎 · ❔','같은 단어·빈 카드','同じ単語・空カード','Same word · blank card'),('A 💬 B 💬 C','힌트만 말하기','ヒントだけ話す','Give indirect clues'),('A → C ← B','빈 카드 추리','空カードを推理','Suspect the blank card'),('🗳 → C ✓','투표로 라이어 공개','投票でライアー公開','Reveal liar by vote')],
    32=>[('🌙 · 🙈 · 🙈','밤: 눈 감기','夜：目を閉じる','Night: close eyes'),('M → B','마피아 비밀 지목','マフィアの秘密指名','Mafia selects B'),('☀ · A · C','낮: 생존자 토론','昼：生存者が議論','Day: survivors discuss'),('🗳 → M','마피아 투표','マフィアを投票','Vote for mafia')],
    33=>[('✉ A · ✉ B','비밀 미션 카드','秘密ミッション','Secret missions'),('A 🤫','나만 확인','自分だけ確認','Check privately'),('A 💬 B ♥','대화 중 미션 수행','会話中に実行','Complete during chat'),('✉ → ✓','공개 후 성공 확인','公開して確認','Reveal and confirm')],
    34=>[('A ❔ · B 👁','나만 모르는 단어','自分だけ知らない単語','Your word is hidden from you'),('B 💬 → A','대화로 유도','会話で誘導','Prompt in conversation'),('A 💬 !','금지어 발화','禁止語を発言','Forbidden word spoken'),('A ✕ · 🃏','카드 공개','カード公開','Reveal card')],
    35=>[('① ✓ ② ? ③ ✓','세 문장 준비','3つの文を準備','Prepare three claims'),('A 💬 B ❔','질문과 토론','質問と議論','Ask questions'),('B → ②','거짓 번호 선택','嘘の番号を選ぶ','Pick the lie'),('② ✕ · B ✓','거짓 공개','嘘を公開','Reveal the lie')],
    36=>[('❔ → A B C','긍정적인 질문','前向きな質問','Positive question'),('3 · 2 · 1','동시에 준비','同時に準備','Count down'),('A → B ← C','동시 지목','同時に指名','Point simultaneously'),('B ★ · 2','가장 많은 지목','最多の指名','Most votes')],
    37=>[('📍 · 📍 · ❔','장소 카드 나누기','場所カードを配る','Deal location cards'),('C ❔','장소 모르는 스파이','場所を知らないスパイ','Spy lacks location'),('A 💬 B 💬 C','장소 관련 간접 질문','場所の間接質問','Ask indirect questions'),('🗳 → C','스파이 투표','スパイに投票','Vote for spy')],
    38=>[('Q1 · Q1 · Q2','다른 질문 한 장','異なる質問が1枚','One different question'),('2 · 2 · 12','답만 공개','答えだけ公開','Reveal answers only'),('A 💬 B ❔ C','차이를 추리','違いを推理','Discuss the difference'),('🗳 → C','다른 질문 찾기','違う質問を探す','Find the odd question')],
    39=>[('A ↔ B','두 선택지','2つの選択肢','Two options'),('A 🔒 · B 🔒','예측·실제 답 숨기기','予想と回答を隠す','Hide prediction and answer'),('A = A','동시 공개','同時に公開','Reveal together'),('= ✓ · +1','일치 점수','一致で得点','Match earns a point')],
    40=>[('📦 🔒','상자 확인','箱の中を確認','Inspect box privately'),('A 💬 → B','사실 또는 거짓 설명','本当または嘘を説明','Truth or bluff'),('B ✓ / ✕','믿을지 결정','信じるか決める','Believe or reject'),('📦 → 🍎','내용물 공개','中身を公開','Reveal contents')],
    41=>[('✋ · ✋ · ✋','손가락 다섯 개','指を5本立てる','Five fingers each'),('☕ ?','조건 말하기','条件を言う','Call a condition'),('✋ 4 · ✋ 5','해당자 하나 접기','該当者は1本折る','Matching player folds one'),('0 ✕','먼저 0이면 종료','0本で終了','Zero fingers ends round')],
    42=>[('A / B','두 가지 선택','2択を提示','Present two options'),('3 · 2 · 1','동시에 결정','同時に決める','Choose together'),('A · B · A','선택 공개','回答を公開','Reveal choices'),('💬 · →','이야기 후 다음','話して次へ','Discuss and continue')],
    43=>[('❔ 🃏','질문 선택','質問を選ぶ','Pick a question'),('A 💬 → B','원하면 답변','任意で回答','Answer if comfortable'),('✓ / →','답변 또는 패스','回答またはパス','Answer or pass')],
    44=>[('🚇 → A','노선·주제 정하기','路線・テーマを決める','Choose line or topic'),('A → B → C','중복 없이 이름 말하기','重複せず名前を言う','Name unique examples'),('B ✕','중복·시간 초과','重複・時間切れ','Repeat or timeout')],
    45=>[('A → B','끝 글자로 이어 말하기','最後の文字でつなぐ','Chain by last character'),('B → C','사용한 단어 제외','使用済みの語は除外','No repeated words'),('C ✕','오답·시간 초과','不正解・時間切れ','Invalid word or timeout')],
    46=>[('A B │ C D','두 팀 구성','2チームを作る','Form two teams'),('🎭 → B','말 없이 몸짓','声を出さず身振り','Act without words'),('B 💬 ✓','팀원 정답','仲間が正解','Teammate guesses'),('3 : 2 ★','정답 수 비교','正解数を比較','Compare team scores')],
    47=>[('A / B','공통 질문','共通の質問','Same question'),('🔒 · 🔒','각자 비밀 선택','それぞれ秘密で選ぶ','Choose privately'),('A = A','동시 공개','同時公開','Reveal together'),('= ✓ · +1','일치 점수','一致点','Matching score')],
    48=>[('🍎 → ✏','비밀 단어로 그림','秘密の語を描く','Draw the secret word'),('🖼 → B','그림만 전달','絵だけ渡す','Pass drawing only'),('B → ❔','단어로 추측','言葉で推測','Write a guess'),('🍎 → 🖼 → 📝','전체 흐름 공개','全過程を公開','Reveal the whole relay')],
    49=>[('🃏 ↑ A','이마 카드 숨기기','額のカードを隠す','Card faces away from A'),('B 💬 → A','정답 아닌 단서','答え以外のヒント','Give clues, not answer'),('A → 🍎','카드 주인 추측','持ち主が推測','Card holder guesses'),('✓ / →','성공 또는 패스','成功またはパス','Correct or pass')],
    50=>[('5 s · 🍇','5초·주제 선택','5秒・テーマ選択','Five seconds and a topic'),('🍎 ①','첫 번째 답','1つ目の答え','First answer'),('🍇 ②','다른 두 번째 답','別の2つ目','Different second answer'),('🍓 ③ ✓','세 번째 답 성공','3つ目で成功','Third answer succeeds')],
    _=>[],
  };
  @override Widget build(BuildContext context){
    final values=scenes;
    if(values.isEmpty)return const SizedBox.shrink();
    final index=frame.clamp(0,values.length-1).toInt();
    final stage=values[index];
    final motion=reduced||MediaQuery.disableAnimationsOf(context);
    final color=Theme.of(context).colorScheme.primary;
    return Semantics(label:tx(stage.$2,stage.$3,stage.$4),child:Column(mainAxisSize:MainAxisSize.min,children:[
      AnimatedSwitcher(duration:motion?Duration.zero:const Duration(milliseconds:420),transitionBuilder:(child,a)=>FadeTransition(opacity:a,child:ScaleTransition(scale:Tween<double>(begin:.92,end:1).animate(a),child:child)),child:Container(key:ValueKey((id,index)),constraints:const BoxConstraints(minHeight:116),width:double.infinity,padding:const EdgeInsets.symmetric(horizontal:8,vertical:12),decoration:BoxDecoration(color:color.withValues(alpha:.09),borderRadius:BorderRadius.circular(16),border:Border.all(color:color.withValues(alpha:.4))),child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[FittedBox(fit:BoxFit.scaleDown,child:TweenAnimationBuilder<double>(key:ValueKey((id,index,'tokens')),tween:Tween(begin:0,end:1),duration:motion?Duration.zero:const Duration(milliseconds:620),builder:(_,progress,__)=>Row(mainAxisSize:MainAxisSize.min,children:[for(final (i,token) in stage.$1.split(' ').indexed) Opacity(opacity:(progress*2-i*.12).clamp(0.0,1.0).toDouble(),child:Transform.translate(offset:Offset(0,motion?0:10*(1-(progress*2-i*.12).clamp(0.0,1.0).toDouble())),child:Padding(padding:const EdgeInsets.symmetric(horizontal:3),child:Text(token,style:const TextStyle(fontSize:32,fontWeight:FontWeight.w800)))))]))),const SizedBox(height:8),Text(tx(stage.$2,stage.$3,stage.$4),textAlign:TextAlign.center)]))),
      const SizedBox(height:8),
      Row(children:[for(var i=0;i<values.length;i++)Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:2),child:Container(height:5,decoration:BoxDecoration(color:i<=index?color:Colors.white24,borderRadius:BorderRadius.circular(3)))))]),
    ]));
  }
}
