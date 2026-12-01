/// Status siklus hidup pemuatan data asinkron.
enum ApiStatus { initial, loading, success, error }

/// Pembungkus state generik untuk menyatukan pola loading, success, dan error
/// di seluruh Provider aplikasi UNHASPACE (konsep Advance Dart: Generics).
class ApiState<T> {
  const ApiState._({
    required this.status,
    this.data,
    this.errorMessage,
  });

  const ApiState.initial([T? data])
      : this._(status: ApiStatus.initial, data: data);

  const ApiState.loading([T? data])
      : this._(status: ApiStatus.loading, data: data);

  const ApiState.success(T data)
      : this._(status: ApiStatus.success, data: data);

  const ApiState.error(String message, [T? data])
      : this._(status: ApiStatus.error, data: data, errorMessage: message);

  final ApiStatus status;
  final T? data;
  final String? errorMessage;

  bool get isInitial => status == ApiStatus.initial;
  bool get isLoading => status == ApiStatus.loading;
  bool get isSuccess => status == ApiStatus.success;
  bool get hasData => data != null;
  bool get hasError => status == ApiStatus.error;

  ApiState<T> copyWith({
    ApiStatus? status,
    T? data,
    String? errorMessage,
  }) {
    return ApiState._(
      status: status ?? this.status,
      data: data ?? this.data,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ApiState<T> &&
        other.status == status &&
        other.data == data &&
        other.errorMessage == errorMessage;
  }

  @override
  int get hashCode => Object.hash(status, data, errorMessage);

  @override
  String toString() =>
      'ApiState<$T>(status: $status, data: $data, errorMessage: $errorMessage)';
}
