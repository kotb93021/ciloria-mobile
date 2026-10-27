import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/data/api_service.dart';

class _RecordingAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final path = options.path;
    Map<String, dynamic> data = {'ok': true, 'message': 'ok'};
    if (path.contains('/register')) {
      data = {
        'user_id': 1,
        'full_name': 'T',
        'email': 't@example.com',
        'birth_date': '2000-01-01',
        'city': '—',
        'country': 'EG',
        'language': options.data is Map
            ? (options.data as Map)['language']
            : 'ar',
        'email_verified': false,
      };
    }
    if (path.contains('/me/language')) {
      data = {
        'language': options.data is Map
            ? (options.data as Map)['language']
            : 'ar',
      };
    }
    return ResponseBody.fromString(
      // ignore: prefer_interpolation_to_compose_strings
      '{' +
          data.entries
              .map((e) => '"${e.key}":${e.value is String ? '"${e.value}"' : e.value}')
              .join(',') +
          '}',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

void main() {
  late Dio dio;
  late _RecordingAdapter adapter;
  late ApiService api;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: 'http://example.test'));
    adapter = _RecordingAdapter();
    dio.httpClientAdapter = adapter;
    api = ApiService(dio: dio);
  });

  test('register sends language', () async {
    await api.register(
      fullName: 'Test',
      email: 't@example.com',
      password: 'secret12',
      languageCode: 'en',
    );
    final req = adapter.requests.single;
    expect(req.path, contains('/register'));
    expect(req.data['language'], 'en');
  });

  test('forgot-password sends language', () async {
    await api.forgotPassword(email: 't@example.com', languageCode: 'en');
    expect(adapter.requests.single.data['language'], 'en');
  });

  test('resend-verification sends language', () async {
    await api.resendVerification(email: 't@example.com', languageCode: 'ar');
    expect(adapter.requests.single.data['language'], 'ar');
  });

  test('syncUserLanguage PUTs /api/v1/me/language', () async {
    await api.syncUserLanguage(
      token: 'tok',
      language: 'en',
      languageCode: 'en',
    );
    final req = adapter.requests.single;
    expect(req.method, 'PUT');
    expect(req.path, contains('/api/v1/me/language'));
    expect(req.data['language'], 'en');
  });
}
