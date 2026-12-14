import '../../../../core/result/result.dart';
import '../entities/ai_model.dart';
import '../repositories/model_repository.dart';

final class LoadFreeModels {
  const LoadFreeModels(this._repository);

  final ModelRepository _repository;

  Future<Result<List<AiModel>>> call() => _repository.getFreeModels();
}
