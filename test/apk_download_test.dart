import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:releasehub_updater/src/apk_download.dart';

void main() {
  final body = List<int>.generate(300000, (i) => (i * 31) % 256);
  final bodySha = sha256.convert(body).toString();

  late Directory tempDir;
  late HttpServer server;
  late http.Client client;
  late Uri url;
  late File target;
  late File part;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('apk_download_test');
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    client = http.Client();
    url = Uri.parse('http://127.0.0.1:${server.port}/app.apk');
    target = File('${tempDir.path}/update.apk');
    part = File('${target.path}.part');
  });

  tearDown(() async {
    client.close();
    await server.close(force: true);
    await tempDir.delete(recursive: true);
  });

  void serveBytes(List<int> bytes, {int status = 200}) {
    server.listen((request) async {
      request.response.statusCode = status;
      request.response.contentLength = bytes.length;
      request.response.add(bytes);
      await request.response.close();
    });
  }

  Future<void> download({String? sha256Hex, int? size, void Function(int, int)? onProgress}) {
    return downloadVerified(
      client: client,
      url: url,
      target: target,
      expectedSize: size,
      expectedSha256: sha256Hex,
      onProgress: onProgress,
    );
  }

  test('writes the exact bytes, leaves no part file and reports progress to the total', () async {
    serveBytes(body);
    final progress = <(int, int)>[];

    await download(
      sha256Hex: bodySha,
      size: body.length,
      onProgress: (received, total) => progress.add((received, total)),
    );

    expect(await target.readAsBytes(), body);
    expect(part.existsSync(), isFalse);
    expect(progress.last, (body.length, body.length));
  });

  test('a checksum mismatch throws and writes neither target nor part file', () async {
    serveBytes(body);

    await expectLater(
      download(sha256Hex: '0' * 64),
      throwsA(isA<ApkDownloadException>()
          .having((e) => e.failure, 'failure', ApkDownloadFailure.checksum)),
    );
    expect(target.existsSync(), isFalse);
    expect(part.existsSync(), isFalse);
  });

  test('a size mismatch throws and writes neither target nor part file', () async {
    serveBytes(body);

    await expectLater(
      download(size: body.length + 1),
      throwsA(isA<ApkDownloadException>()
          .having((e) => e.failure, 'failure', ApkDownloadFailure.length)),
    );
    expect(target.existsSync(), isFalse);
    expect(part.existsSync(), isFalse);
  });

  test('a connection closed before Content-Length bytes throws and writes nothing', () async {
    server.listen((request) async {
      request.response.contentLength = body.length;
      final socket = await request.response.detachSocket();
      socket.add(body.sublist(0, 1000));
      await socket.flush();
      socket.destroy();
    });

    await expectLater(download(sha256Hex: bodySha), throwsA(anything));
    expect(target.existsSync(), isFalse);
    expect(part.existsSync(), isFalse);
  });

  test('a non-200 status throws a status failure and writes nothing', () async {
    serveBytes(body, status: 404);

    await expectLater(
      download(sha256Hex: bodySha),
      throwsA(isA<ApkDownloadException>()
          .having((e) => e.failure, 'failure', ApkDownloadFailure.status)
          .having((e) => e.message, 'message', 'Download failed with status: 404')),
    );
    expect(target.existsSync(), isFalse);
    expect(part.existsSync(), isFalse);
  });

  test('a failed download leaves an existing target file unchanged', () async {
    final previous = [1, 2, 3];
    await target.writeAsBytes(previous);
    serveBytes(body);

    await expectLater(
      download(sha256Hex: '0' * 64),
      throwsA(isA<ApkDownloadException>()),
    );
    expect(await target.readAsBytes(), previous);
    expect(part.existsSync(), isFalse);
  });

  test('an upper-case expected sha256 is accepted', () async {
    serveBytes(body);

    await download(sha256Hex: bodySha.toUpperCase());

    expect(await target.readAsBytes(), body);
  });
}
