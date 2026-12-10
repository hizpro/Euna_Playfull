/// Typed application exceptions. The API layer throws these so the UI can
/// distinguish "queued" (202), "not modified" (304), network failures, and
/// unexpected server errors without string-matching messages.
sealed class AppException implements Exception {
  const AppException(this.message, {this.cause, this.stackTrace});
  final String message;
  final Object? cause;
  final StackTrace? stackTrace;

  @override
  String toString() => '$runtimeType: $message';
}

/// Thrown when the device has no network or the request timed out.
class NetworkException extends AppException {
  const NetworkException(super.message, {super.cause, super.stackTrace});
}

/// Generic API error for non-2xx / non-304 responses.
class ApiException extends AppException {
  const ApiException(
    super.message, {
    required this.statusCode,
    super.cause,
    super.stackTrace,
  });
  final int statusCode;
}

/// HTTP 202 - download request accepted but queued server-side.
class QueuedException extends AppException {
  const QueuedException({required this.retryAfterSeconds})
      : super('Server queued the request; retry after ${retryAfterSeconds}s');
  final int retryAfterSeconds;
}

/// HTTP 304 - catalog not modified since the supplied ETag.
class NotModifiedException extends AppException {
  const NotModifiedException() : super('Catalog not modified since last sync');
}

/// A signed URL was missing / malformed / expired before the file finished.
class SignedUrlException extends AppException {
  const SignedUrlException(super.message, {super.cause, super.stackTrace});
}

/// Local disk is full or below the parent-set reserve.
class BlockedStorageException extends AppException {
  const BlockedStorageException(super.message, {this.freeBytes, this.requiredBytes});
  final int? freeBytes;
  final int? requiredBytes;
}

/// SHA-256 mismatch on a downloaded file.
class ChecksumMismatchException extends AppException {
  const ChecksumMismatchException({required this.expected, required this.actual})
      : super('Downloaded file checksum did not match');
  final String expected;
  final String actual;
}

/// The backend refused a download request (e.g. YouTube video).
class RefusedDownloadException extends AppException {
  const RefusedDownloadException(this.refusals)
      : super('Server refused one or more download requests');
  final List<Refusal> refusals;
}

class Refusal {
  const Refusal({required this.videoId, required this.reason});
  final String videoId;
  final String reason;
}

/// The parent PIN was incorrect.
class InvalidPinException extends AppException {
  const InvalidPinException() : super('PIN salah');
}

/// A required piece of state (device token, etc.) is missing.
class MissingStateException extends AppException {
  const MissingStateException(super.message);
}
