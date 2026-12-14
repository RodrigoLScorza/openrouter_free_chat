import '../../../../core/result/result.dart';
import '../entities/ai_model.dart';

abstract interface class ModelRepository {
  /// Modelos de texto com preço zero de entrada e saída.
  Future<Result<List<AiModel>>> getFreeModels();
}
