/// O que o domínio pede ao repositório em cada requisição. Não cita nenhum
/// provedor: cada implementação de repositório traduz para a sua API.
sealed class ModelSelection {
  const ModelSelection({this.preferLowLatency = true});

  /// Pede ao provedor para priorizar o endpoint com menor latência.
  final bool preferLowLatency;
}

/// Modelos candidatos em ordem de prioridade (nunca vazio). Com mais de um,
/// o provedor usa os seguintes se o anterior falhar.
final class CandidateModels extends ModelSelection {
  const CandidateModels(this.modelIds, {super.preferLowLatency});

  final List<String> modelIds;
}

/// Deixa o próprio provedor escolher entre os seus modelos gratuitos.
final class ProviderFreeRouting extends ModelSelection {
  const ProviderFreeRouting({super.preferLowLatency});
}
