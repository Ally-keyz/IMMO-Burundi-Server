import 'package:dio/dio.dart';
import 'package:dio/io.dart';

import 'api_exception.dart';

/// A [Dio] that surfaces the [ApiException] hidden inside a [DioException].
///
/// Dio always throws a [DioException] on failure, so the envelope interceptor
/// can only stash the mapped [ApiException] in `DioException.error`. Every
/// screen and controller in the app catches `ApiException` — or checks
/// `error is ApiException` — so without this unwrapping the caught type never
/// matches and the UI falls back to a generic "Something went wrong."
/// message, which is exactly what sign-in and sign-up were showing.
///
/// Only the app-facing client uses this. The bare client must stay a plain
/// [Dio]: [RefreshInterceptor] catches `DioException` around its replay and
/// would miss an [ApiException].
class ApiDio with DioMixin implements Dio {
  ApiDio({BaseOptions? baseOptions}) {
    options = baseOptions ?? BaseOptions();
    httpClientAdapter = IOHttpClientAdapter();
  }

  @override
  Future<Response<T>> fetch<T>(RequestOptions requestOptions) async {
    try {
      return await super.fetch<T>(requestOptions);
    } on DioException catch (error) {
      final Object? inner = error.error;
      if (inner is ApiException) {
        throw inner;
      }
      rethrow;
    }
  }
}
