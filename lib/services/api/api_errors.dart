import '../../core/errors/app_exceptions.dart';

export '../../core/errors/app_exceptions.dart';

/// Maps any caught failure to a typed [AppException]. If it's already an
/// [AppException] (e.g. thrown deeper in the stack), it's returned as-is.
AppException mapDioError(Object error) {
  if (error is AppException) return error;
  return NetworkException(error.toString(), cause: error);
}
