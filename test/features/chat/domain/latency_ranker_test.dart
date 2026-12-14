import 'package:flutter_test/flutter_test.dart';
import 'package:openrouter_free_chat/features/chat/domain/services/latency_ranker.dart';

import '../../../helpers/fakes.dart';

void main() {
  const ms = Duration(milliseconds: 1);

  test('calcula média móvel exponencial, melhor e última', () {
    final ranker = LatencyRanker(smoothing: 0.5)
      ..record(modelA.id, ms * 1000)
      ..record(modelA.id, ms * 2000);

    final stats = ranker.statsFor(modelA.id)!;
    expect(stats.average, ms * 1500);
    expect(stats.best, ms * 1000);
    expect(stats.last, ms * 2000);
    expect(stats.samples, 2);
  });

  test('ranking vai do mais rápido para o mais lento', () {
    final ranker = LatencyRanker()
      ..record(modelA.id, ms * 900)
      ..record(modelB.id, ms * 200)
      ..record(modelC.id, ms * 500);

    expect(ranker.ranking.map((s) => s.modelId), [
      modelB.id,
      modelC.id,
      modelA.id,
    ]);
  });

  test('candidatos: mais rápidos medidos e uma vaga de exploração', () {
    final ranker = LatencyRanker()
      ..record(modelA.id, ms * 900)
      ..record(modelB.id, ms * 200)
      ..record(modelC.id, ms * 500);

    final candidates = ranker.pickCandidates([
      modelA,
      modelB,
      modelC,
      modelD,
    ], count: 3);

    expect(candidates, [modelB.id, modelC.id, modelD.id]);
  });

  test('sem modelos não medidos, usa só os mais rápidos', () {
    final ranker = LatencyRanker()
      ..record(modelA.id, ms * 900)
      ..record(modelB.id, ms * 200)
      ..record(modelC.id, ms * 500);

    expect(ranker.pickCandidates([modelA, modelB, modelC], count: 2), [
      modelB.id,
      modelC.id,
    ]);
  });

  test('sem nenhuma medição, completa com os disponíveis', () {
    expect(LatencyRanker().pickCandidates([modelA, modelB, modelC], count: 2), [
      modelA.id,
      modelB.id,
    ]);
  });

  test('benchmark prioriza modelos sem medição', () {
    final ranker = LatencyRanker()..record(modelA.id, ms * 100);

    expect(ranker.benchmarkOrder([modelA, modelB]), [modelB, modelA]);
  });
}
