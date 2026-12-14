import '../../../../core/result/result.dart';
import '../../domain/entities/ai_model.dart';
import '../../domain/repositories/model_repository.dart';
import '../datasources/chat_remote_data_source.dart';
import '../errors/failure_mapper.dart';

final class ModelRepositoryImpl implements ModelRepository {
  ModelRepositoryImpl(this._remote);

  final ChatRemoteDataSource _remote;

  @override
  Future<Result<List<AiModel>>> getFreeModels() async {
    try {
      final models = await _remote.listModels();
      final free =
          models
              .where((m) => m.isFreeChatModel)
              .map((m) => m.toEntity())
              .toList()
            ..sort(
              (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
            );
      return Ok(free);
    } on Exception catch (error) {
      return Err(mapToFailure(error));
    }
  }
}
