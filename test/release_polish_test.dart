import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:zzan/domain/suggestion_cycle.dart';
import 'package:zzan/multiplayer/party_link.dart';
import 'package:zzan/domain/catalog.dart';
import 'package:zzan/ui/rule_share.dart';

void main(){
  test('recommendations visit every candidate before repeating, including dismissed guides',(){
    final cycle=SuggestionCycle(),random=Random(5);
    final ids=[1,2,3,4];
    final values=List.generate(4,(_)=>cycle.next(ids,[1,2],random));
    expect(values.toSet(),ids.toSet());
    expect(cycle.next(ids,[1,2],random),isNot(values.last));
    expect(cycle.next([],[],random),isNull);
  });
  test('QR accepts only valid LAN invitation capabilities',(){
    final token=randomToken(32);
    expect(LanInvite.accepts('ZZAN1:192.168.0.5:12345:$token'),isTrue);
    expect(LanInvite.accepts('https://example.com'),isFalse);
    expect(LanInvite.accepts('ZZAN1:8.8.8.8:12345:$token'),isFalse);
    expect(LanInvite.accepts('ZZAN1:192.168.0.5:0:$token'),isFalse);
    expect(LanInvite.accepts('ZZAN1:192.168.0.5:12345:bad'),isFalse);
    expect(LanInvite.accepts('ZZAN1:192.168.0.5:12345:$token='),isFalse);
  });
  test('share card includes three rule steps and house rule without user data',(){
    final text=ruleCardText(games.first,['a','b','c'],variant:'slow');
    expect(text,contains('ZZAN'));
    expect(text,contains(': a'));
    expect(text,contains(': b'));
    expect(text,contains(': c'));
    expect(text,contains('slow'));
  });
}
