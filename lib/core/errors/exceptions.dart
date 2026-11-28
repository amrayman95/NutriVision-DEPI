/// Typed exceptions thrown by datasources and local services.
sealed class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

class NetworkException extends AppException {
  const NetworkException([
    super.message = 'تعذر الاتصال بالإنترنت. يرجى التحقق من الشبكة والمحاولة مرة أخرى.',
  ]);
}

class ServerException extends AppException {
  const ServerException([
    super.message = 'حدث خطأ في الخادم أثناء معالجة الطلب.',
    this.statusCode,
  ]);

  final int? statusCode;
}

class UnclearImageException extends AppException {
  const UnclearImageException([
    super.message =
        'لم نتمكن من التعرف على وجبة واضحة في الصورة. حاول التقاط صورة أوضح وفي إضاءة جيدة.',
  ]);
}

class ProductNotFoundException extends AppException {
  const ProductNotFoundException([
    super.message =
        'لم يتم العثور على هذا الباركود في قاعدة بيانات المنتجات. يمكنك إضافة الوجبة يدوياً.',
  ]);
}

class ImageProcessingException extends AppException {
  const ImageProcessingException([
    super.message = 'تعذر معالجة وضغط الصورة المحددة.',
  ]);
}

class InvalidApiKeyException extends AppException {
  const InvalidApiKeyException([
    super.message =
        'مفتاح Gemini API غير صالح أو مفقود. يرجى تمرير GEMINI_API_KEY.',
  ]);
}
