import 'dart:convert';

import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/l10n.dart';
import '../core/platform.dart';
import '../core/theme.dart';
import '../services/script_sync.dart';
import '../widgets/spanish_decor.dart';

/// 앱 소개 — 이 앱의 뼈대인 절벽구간과 다섯 단계(L0~L4)의 뜻을 설명한다(2026-12-03 확정 기준, 베트남어앱 18931a6 이식).
/// 글과 숫자는 `assets/data/cliff/levels_pt.json`(tools/build_cliff_app_pt.py) — 서버 원고(ScriptSync)로도 받아 새 빌드 없이 고친다.
/// 글은 tr() 로 감싸 표시 언어 사전에 있으면 옮긴 글을 보이고, 없으면(서버에서 바뀐 글) 한국어 그대로.
/// 공개 저장소 규칙: 말뭉치 제공처·작품 이름은 적지 않는다.
class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

const _levelColors = [AppColors.beni, AppColors.lusa, AppColors.mar, AppColors.oliva, AppColors.irregular];

class _AboutScreenState extends State<AboutScreen> {
  late final Future<Map<String, dynamic>> _doc = ScriptSync.instance.load('cliff/levels_pt.json').then((s) => jsonDecode(s) as Map<String, dynamic>);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(tr('앱 소개'), style: const TextStyle(color: AppColors.sumi, fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(tr('절벽구간 — 이 앱이 단어를 나누는 기준'), style: const TextStyle(color: AppColors.sumiLight, fontSize: 10, letterSpacing: 1)),
          ],
        ),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _doc,
        builder: (context, snap) {
          final d = snap.data;
          if (d == null) {
            return snap.hasError
                ? Center(child: Text(tr('소개 글을 불러오지 못했습니다.'), style: const TextStyle(color: AppColors.muted)))
                : const Center(child: CircularProgressIndicator(color: AppColors.beni));
          }
          final levels = (d['levels'] as List).cast<Map<String, dynamic>>();
          final br = d['br'] as Map<String, dynamic>?;
          return ListView(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + bottomInset(context)),
            children: [
              _Lead(tr(d['lead'] as String)),
              const SizedBox(height: 18),
              _H(tr('1. 다섯 단계')),
              for (var i = 0; i < levels.length; i++) _LevelCard(levels[i], _levelColors[i % _levelColors.length]),
              const SizedBox(height: 12),
              _H(tr('2. 절벽구간')),
              _CliffTable(levels, d['cap'] as int),
              if (br != null) ...[const SizedBox(height: 8), _P(tr(br['note'] as String))],
              const SizedBox(height: 18),
              _H(tr('3. 어떻게 나눴나')),
              for (final t in (d['method'] as List)) _P(tr(t as String)),
              const SizedBox(height: 18),
              _H(tr('4. 앱에서 쓰는 곳')),
              for (final t in (d['use'] as List)) _P(tr(t as String)),
              const SizedBox(height: 24),
              const BrushDivider(),
              const SizedBox(height: 10),
              Center(child: Text(tr('절벽구간 확정 · 2026-12-03'), style: const TextStyle(color: AppColors.sumiLight, fontSize: 11, letterSpacing: 2))),
            ],
          );
        },
      ),
    );
  }
}

class _Lead extends StatelessWidget {
  final String text;
  const _Lead(this.text);
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: AppColors.washiDeep, border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(8)),
        child: Text(text, style: const TextStyle(color: AppColors.sumi, fontSize: 14, height: 1.6)),
      );
}

class _H extends StatelessWidget {
  final String text;
  const _H(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: const TextStyle(color: AppColors.sumi, fontSize: 16, fontWeight: FontWeight.w800)),
      );
}

class _P extends StatelessWidget {
  final String text;
  const _P(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: const TextStyle(color: AppColors.sumiLight, fontSize: 13, height: 1.55)),
      );
}

String _n(int v) => v.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');

/// 단계 카드: 이름표 · 뜻 · 형식 · 어떤 낱말인가 · 보기.
class _LevelCard extends StatelessWidget {
  final Map<String, dynamic> lv;
  final Color color;
  const _LevelCard(this.lv, this.color);

  @override
  Widget build(BuildContext context) => Container(
        key: ValueKey('about-level-${lv['key']}'),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Color.alphaBlend(color.withValues(alpha: 0.05), AppColors.washi),
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
              child: Text(lv['key'] as String, style: const TextStyle(color: AppColors.washi, fontSize: 12, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(tr(lv['meaning'] as String), style: const TextStyle(color: AppColors.sumi, fontSize: 14.5, fontWeight: FontWeight.w800, height: 1.35)),
            ),
          ]),
          const SizedBox(height: 8),
          Text(tr(lv['form'] as String), style: TextStyle(color: color, fontSize: 12.5, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(tr(lv['feature'] as String), style: const TextStyle(color: AppColors.sumiLight, fontSize: 13, height: 1.5)),
          const SizedBox(height: 6),
          Text(lv['examples'] as String, style: const TextStyle(color: AppColors.muted, fontSize: 12.5, height: 1.4)),
        ]),
      );
}

/// 구간표: 막대(낱말 수 비례) + 단계 · 순위 범위 · 낱말 수 · 누적 %.
class _CliffTable extends StatelessWidget {
  final List<Map<String, dynamic>> levels;
  final int cap;
  const _CliffTable(this.levels, this.cap);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(8)),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: Row(
              children: [
                for (var i = 0; i < levels.length; i++)
                  Expanded(
                    flex: ((levels[i]['words'] as int) ~/ 10).clamp(4, 1000),
                    child: Container(
                      height: 10,
                      margin: EdgeInsets.only(right: i < levels.length - 1 ? 2 : 0),
                      decoration: BoxDecoration(color: _levelColors[i % _levelColors.length], borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
              ],
            ),
          ),
          for (var i = 0; i < levels.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(border: Border(top: BorderSide(color: AppColors.line, width: i == 0 ? 0 : 0.6))),
              child: Row(
                children: [
                  Container(
                    width: 30,
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: _levelColors[i % _levelColors.length], borderRadius: BorderRadius.circular(2)),
                    child: Text(levels[i]['key'] as String, style: const TextStyle(color: AppColors.washi, fontSize: 10, fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(trf('{0}-{1}위', [_n(levels[i]['from'] as int), _n(levels[i]['to'] as int)]),
                        style: const TextStyle(color: AppColors.sumi, fontSize: 13, fontWeight: FontWeight.w700)),
                  ),
                  SizedBox(
                    width: 64,
                    child: Text(trf('{0}개', [_n(levels[i]['words'] as int)]), textAlign: TextAlign.right, style: const TextStyle(color: AppColors.sumiLight, fontSize: 12)),
                  ),
                  SizedBox(
                    width: 84,
                    child: Text(trf('누적 {0}', ['${levels[i]['cum']}%']),
                        textAlign: TextAlign.right, style: const TextStyle(color: AppColors.sumi, fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
            child: Text(trf('누적은 그 단계까지 익히면 대사에서 아는 낱말의 비율입니다. 학습 범위는 {0}개까지입니다.', [_n(cap)]),
                style: const TextStyle(color: AppColors.sumiLight, fontSize: 11, height: 1.5)),
          ),
        ],
      ),
    );
  }
}
