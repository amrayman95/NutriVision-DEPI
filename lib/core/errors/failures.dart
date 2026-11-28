import 'package:equatable/equatable.dart';

enum AiScannerErrorType {
  network,
  unclearImage,
  productNotFound,
  camera,
  server,
  unknown,
}

sealed class Failure extends Equatable {
  const Failure({
    required this.message,
    required this.errorType,
  });

  final String message;
  final AiScannerErrorType errorType;

  @override
  List<Object?> get props => [message, errorType];
}

class NetworkFailure extends Failure {
  const NetworkFailure(String message)
      : super(message: message, errorType: AiScannerErrorType.network);
}

class UnclearImageFailure extends Failure {
  const UnclearImageFailure(String message)
      : super(message: message, errorType: AiScannerErrorType.unclearImage);
}

class ProductNotFoundFailure extends Failure {
  const ProductNotFoundFailure(String message)
      : super(message: message, errorType: AiScannerErrorType.productNotFound);
}

class ServerFailure extends Failure {
  const ServerFailure(String message)
      : super(message: message, errorType: AiScannerErrorType.server);
}

class ImageProcessingFailure extends Failure {
  const ImageProcessingFailure(String message)
      : super(message: message, errorType: AiScannerErrorType.camera);
}

/// Functional Result wrapper without external dependencies.
sealed class Result<T> {
  const Result();

  R fold<R>({
    required R Function(Failure failure) onFailure,
    required R Function(T data) onSuccess,
  });
}

class Success<T> extends Result<T> {
  const Success(this.data);

  final T data;

  @override
  R fold<R>({
    required R Function(Failure failure) onFailure,
    required R Function(T data) onSuccess,
  }) =>
      onSuccess(data);
}

class ResultFailure<T> extends Result<T> {
  const ResultFailure(this.failure);

  final Failure failure;

  @override
  R fold<R>({
    required R Function(Failure failure) onFailure,
    required R Function(T data) onSuccess,
  }) =>
      onFailure(failure);
}
