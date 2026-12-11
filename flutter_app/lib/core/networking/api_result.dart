import 'package:fpdart/fpdart.dart';

import '../errors/failures.dart';
import '../errors/error_mapper.dart';

typedef ApiResult<T> = Either<Failure, T>;

abstract final class ApiExecutor {
  static Future<ApiResult<T>> execute<T>(Future<T> Function() action) async {
    try {
      final result = await action();

      return Right(result);
    } catch (error) {
      return Left(ErrorMapper.map(error));
    }
  }
}
