enum AppErrorKind { offline, timeout, validation, server }

class ApiError {
  const ApiError({required this.code, required this.message});

  final String code;
  final String message;

  factory ApiError.fromJson(Map<String, dynamic> json) {
    final nested = json['error'];
    final source = nested is Map<String, dynamic> ? nested : json;
    final code = source['code'];
    final message = source['message'];
    if (code is! String || message is! String) {
      throw const FormatException('Invalid ApiError payload');
    }
    return ApiError(code: code, message: message);
  }

  Map<String, dynamic> toJson() => {
        'error': {'code': code, 'message': message},
      };
}

class AppException implements Exception {
  const AppException({
    required this.kind,
    required this.message,
    this.code,
  });

  final AppErrorKind kind;
  final String message;
  final String? code;

  factory AppException.offline([
    String message = 'Không có kết nối mạng. Vui lòng kiểm tra và thử lại.',
  ]) {
    return AppException(
      kind: AppErrorKind.offline,
      code: 'OFFLINE',
      message: message,
    );
  }

  factory AppException.timeout([
    String message = 'Yêu cầu hết thời gian chờ. Vui lòng thử lại.',
  ]) {
    return AppException(
      kind: AppErrorKind.timeout,
      code: 'TIMEOUT',
      message: message,
    );
  }

  factory AppException.validation(String message, {String code = 'INVALID'}) {
    return AppException(
      kind: AppErrorKind.validation,
      code: code,
      message: message,
    );
  }

  factory AppException.server(ApiError error) {
    return AppException(
      kind: AppErrorKind.server,
      code: error.code,
      message: error.message,
    );
  }

  @override
  String toString() => 'AppException(${kind.name}, $code): $message';
}
