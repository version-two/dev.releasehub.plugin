import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:releasehub_updater/src/config.dart';
import 'package:releasehub_updater/src/core_service.dart';

void main() {
  test('requireChecksum refuses a download without a checksum before sending a request', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    var requests = 0;
    server.listen((request) {
      requests++;
      request.response.close();
    });

    final core = AutoUpdaterCore(
      config: AutoUpdaterConfig(
        baseUrl: 'http://127.0.0.1:${server.port}',
        appId: 'app',
        requireChecksum: true,
        logger: (_) {},
      ),
    );

    final result = await core.downloadApk(
      'http://127.0.0.1:${server.port}/app.apk',
      '1.2.0',
    );

    expect(
      result,
      isA<DownloadError>().having(
        (r) => r.message,
        'message',
        'The server sent no checksum for this update',
      ),
    );
    expect(requests, 0);
  });
}
