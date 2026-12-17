import 'package:flutter_test/flutter_test.dart';
import 'package:releasehub_updater/src/config.dart';

Map<String, dynamic> _releaseHubResponse(Map<String, dynamic> download) => {
      'hasUpdate': true,
      'latestVersion': {
        'version': '1.2.0',
        'build': 12,
        'versionString': '1.2.0 (12)',
      },
      'download': {
        'url': '/api/download/app.apk',
        'filename': 'app.apk',
        ...download,
      },
    };

void main() {
  const baseUrl = 'https://releasehub.example';

  test('fromReleaseHub reads the size and sha256 of the download', () {
    final info = VersionInfo.fromReleaseHub(
      _releaseHubResponse({
        'size': 1234,
        'checksum': 'sha256:abc123',
        'sha256': 'abc123',
        'md5': null,
      }),
      baseUrl,
    );

    expect(info.apkUrl, '$baseUrl/api/download/app.apk');
    expect(info.sizeBytes, 1234);
    expect(info.sha256, 'abc123');
  });

  test('fromReleaseHub accepts a null size and sha256', () {
    final info = VersionInfo.fromReleaseHub(
      _releaseHubResponse({'size': null, 'sha256': null}),
      baseUrl,
    );

    expect(info.sizeBytes, isNull);
    expect(info.sha256, isNull);
  });
}
