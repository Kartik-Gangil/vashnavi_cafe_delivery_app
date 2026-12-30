import 'dart:convert';

/// Error envelope defined by delivery-app-api.json:
/// {
///   "error": {
///     "code": "ERROR_CODE",
///     "message": "Human readable error message",
///     "fieldErrors": { "fieldName": ["Optional Zod validation error message"] }
///   }
/// }
class DeliveryApiException implements Exception {
  const DeliveryApiException({
    required this.statusCode,
    required this.code,
    required this.message,
    this.fieldErrors = const {},
  });

  final int statusCode;
  final String code;
  final String message;
  final Map<String, List<String>> fieldErrors;

  bool get isValidationError => statusCode == 400;
  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;
  bool get isConflict => statusCode == 409;

  String? get firstFieldError {
    for (final errors in fieldErrors.values) {
      if (errors.isNotEmpty) return errors.first;
    }
    return null;
  }

  String get displayMessage => firstFieldError ?? message;

  factory DeliveryApiException.fromResponse(int statusCode, String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final err = decoded['error'];
        if (err is Map<String, dynamic>) {
          final parsedFieldErrors = <String, List<String>>{};
          final rawFields = err['fieldErrors'];
          if (rawFields is Map) {
            for (final entry in rawFields.entries) {
              final key = entry.key.toString();
              final val = entry.value;
              if (val is List) {
                parsedFieldErrors[key] =
                    val.map((e) => e.toString()).toList(growable: false);
              }
            }
          }
          return DeliveryApiException(
            statusCode: statusCode,
            code: (err['code'] as String?) ?? 'HTTP_$statusCode',
            message: (err['message'] as String?) ??
                _defaultMessageForStatus(statusCode),
            fieldErrors: parsedFieldErrors,
          );
        }
        // Flat error envelope: { "code": "INVALID_OTP", "error": "Human message" }
        // or { "code": "INVALID_OTP", "message": "Human message" }
        final flatCode = decoded['code'];
        final flatMsg = (err is String && err.trim().isNotEmpty)
            ? err.trim()
            : (decoded['message'] is String &&
                    (decoded['message'] as String).trim().isNotEmpty
                ? (decoded['message'] as String).trim()
                : null);
        if (flatCode is String && flatCode.trim().isNotEmpty ||
            flatMsg != null) {
          return DeliveryApiException(
            statusCode: statusCode,
            code: (flatCode is String && flatCode.trim().isNotEmpty)
                ? flatCode.trim()
                : 'HTTP_$statusCode',
            message: flatMsg ?? _defaultMessageForStatus(statusCode),
          );
        }
      }
    } catch (_) {
      // Fall back to default message when response body is not valid JSON.
    }
    return DeliveryApiException(
      statusCode: statusCode,
      code: 'HTTP_$statusCode',
      message: _defaultMessageForStatus(statusCode),
    );
  }

  static String _defaultMessageForStatus(int statusCode) {
    switch (statusCode) {
      case 400:
        return 'Invalid request details.';
      case 401:
        return 'Session expired. Please sign in again.';
      case 403:
        return 'Your account is inactive or suspended. Contact the restaurant admin.';
      case 404:
        return 'Record not found.';
      case 409:
        return 'This action is not allowed in the current order state.';
      default:
        return 'Request failed (HTTP $statusCode).';
    }
  }

  @override
  String toString() =>
      'DeliveryApiException($statusCode, $code): $displayMessage';
}
