// 가족 공유 — 초대 코드로 한 아이의 「오늘 밥 줬어요 / 산책했어요」를 가족이 함께 봄 (대표님 11-29 1차)
// 저장: 소통방과 같은 dn_posts 를 빌려 씀 (규칙을 새로 올리지 않아도 되게)
//   가족 방 = 글 한 개 { cid: 'fam_<초대 코드>', cat: 'free', t: 아이 이름, b: 종류 }
//   기록 하나 = 그 글의 댓글 칸(cm) 한 줄 { b: '종류|날짜|시:분|덧붙임' }
// 한계 (본부 방과 풀 것):
//   - 읽기 규칙이 「로그인한 사람 누구나」라, 초대 코드(여섯 글자)를 아는 사람은 볼 수 있음 → 가족 전용 규칙을 따로 올리면 더 단단해짐
//   - 휴대폰으로 가는 밀어 넣기 알림(푸시)은 서버 설정이 없어, 앱이 켜져 있을 때 들어온 소식만 알림
import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart' as fs;
import 'package:flutter/foundation.dart';

import '../../core/data.dart';
import '../../core/fb.dart';
import 'kids.dart';

class FamLink {
  final String code, pid;
  const FamLink(this.code, this.pid);
}

class FamEvent {
  final String id, uid, name, type, day, time, extra;
  const FamEvent(this.id, this.uid, this.name, this.type, this.day, this.time, this.extra);
  bool get mine => me?.uid == uid;
}

Future<FamLink?> famOf(int kidId) async {
  try {
    final j = jsonDecode(await prefGet('pet.family') ?? '{}');
    final e = j is Map ? j['$kidId'] : null;
    if (e is List && e.length >= 2) return FamLink('${e[0]}', '${e[1]}');
  } catch (_) {}
  return null;
}

Future<void> _famSet(int kidId, FamLink? l) async {
  Map j = {};
  try {
    final x = jsonDecode(await prefGet('pet.family') ?? '{}');
    if (x is Map) j = x;
  } catch (_) {}
  if (l == null) {
    j.remove('$kidId');
  } else {
    j['$kidId'] = [l.code, l.pid];
  }
  await prefSet('pet.family', jsonEncode(j));
}

String famNick() {
  final n = myName.trim();
  return n.isEmpty ? '가족' : n;
}

String _newCode() {
  const ch = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // 헷갈리는 0·O·1·I 는 뺌
  final r = Random.secure();
  return [for (var i = 0; i < 6; i++) ch[r.nextInt(ch.length)]].join();
}

/// 이 아이의 가족 방을 만들고 초대 코드를 돌려줌. 안 되면 까닭.
Future<(FamLink?, String?)> famCreate(Kid k) async {
  final u = me;
  if (u == null) return (null, '로그인이 필요해요');
  if (!await fbReady()) return (null, '서버에 연결하지 못했어요');
  try {
    final code = _newCode();
    final name = k.name.trim();
    final ref = await db.collection('dn_posts').add({
      'cid': 'fam_$code',
      'area': '',
      'cat': 'free',
      't': name.length < 2 ? '$name ' : name,
      'b': k.kind,
      'uid': u.uid,
      'name': famNick(),
      'at': fs.FieldValue.serverTimestamp(),
      'n': 0,
      'done': false,
      'ph': <String>[],
      'th': <String>[],
    });
    final l = FamLink(code, ref.id);
    await _famSet(k.id, l);
    return (l, null);
  } catch (e) {
    debugPrint('가족 방 만들기 실패: $e');
    return (null, '만들지 못했어요. 잠시 뒤 다시 해 주세요');
  }
}

/// 초대 코드로 가족 방 찾기 → (연결, 아이 이름, 종류)
Future<(FamLink, String, String)?> famFind(String code) async {
  if (me == null || !await fbReady()) return null;
  try {
    final c = code.trim().toUpperCase();
    final q = await db.collection('dn_posts').where('cid', isEqualTo: 'fam_$c').limit(1).get();
    if (q.docs.isEmpty) return null;
    final d = q.docs.first.data();
    return (FamLink(c, q.docs.first.id), '${d['t'] ?? ''}'.trim(), '${d['b'] ?? '강아지'}');
  } catch (e) {
    debugPrint('가족 방 찾기 실패: $e');
    return null;
  }
}

/// 초대 코드로 들어가기: 내 수첩에 그 아이를 하나 만들고 가족 방과 이음. 안 되면 까닭.
Future<String?> famJoin(String code) async {
  if (me == null) return '로그인이 필요해요';
  final r = await famFind(code);
  if (r == null) return '그 초대 코드를 찾지 못했어요';
  await loadKids();
  final list = List.of(kids.value);
  for (final k in list) {
    final l = await famOf(k.id);
    if (l?.pid == r.$1.pid) return '이미 함께 보고 있는 아이예요';
  }
  final k = Kid(id: DateTime.now().millisecondsSinceEpoch, name: r.$2, kind: const ['강아지', '고양이', '그 밖'].contains(r.$3) ? r.$3 : '강아지');
  list.add(k);
  await saveKids(list);
  await _famSet(k.id, r.$1);
  return null;
}

Future<void> famLeave(int kidId) => _famSet(kidId, null);

/// 기록 하나를 가족에게 알림
Future<void> famPost(FamLink l, String type, String day, String time, String extra) async {
  final u = me;
  if (u == null || !await fbReady()) return;
  try {
    await db.collection('dn_posts').doc(l.pid).collection('cm').add({
      'b': [type, day, time, extra].join('|'),
      'uid': u.uid,
      'name': famNick(),
      'at': fs.FieldValue.serverTimestamp(),
    });
  } catch (e) {
    debugPrint('가족 기록 올리기 실패: $e');
  }
}

/// 가족 기록 지켜보기 (최근 80개)
Stream<List<FamEvent>> famWatch(FamLink l) =>
    db.collection('dn_posts').doc(l.pid).collection('cm').orderBy('at', descending: true).limit(80).snapshots().map((q) => [
          for (final d in q.docs)
            if ('${d.data()['b']}'.split('|').length >= 4)
              () {
                final p = '${d.data()['b']}'.split('|');
                return FamEvent(d.id, '${d.data()['uid']}', '${d.data()['name'] ?? ''}', p[0], p[1], p[2], p.sublist(3).join('|'));
              }()
        ]);
