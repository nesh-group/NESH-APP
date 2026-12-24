import 'dart:convert';
import 'dart:io';

class Api {
  static const base = 'https://api.neshapp.in';

  static Future<Map<String, dynamic>> getJson(String path) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      return await () async {
        final req = await client.getUrl(Uri.parse('$base$path'));
        final res = await req.close();
        if (res.statusCode != 200) {
          throw HttpException('HTTP ${res.statusCode}');
        }
        final body = await res.transform(utf8.decoder).join();
        return jsonDecode(body) as Map<String, dynamic>;
      }()
          .timeout(const Duration(seconds: 30));
    } finally {
      client.close(force: true);
    }
  }
}
