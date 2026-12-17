import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

enum ApkDownloadFailure { status, length, checksum }

class ApkDownloadException implements Exception {
  final ApkDownloadFailure failure;
  final String message;

  const ApkDownloadException(this.failure, this.message);

  @override
  String toString() => 'ApkDownloadException(${failure.name}): $message';
}

class _DigestSink implements Sink<Digest> {
  Digest? digest;

  @override
  void add(Digest data) => digest = data;

  @override
  void close() {}
}

/// Streams [url] into [target] and verifies it before it replaces [target].
///
/// The body is written to `<target>.part` while it is hashed, so the whole file
/// is never held in memory. Nothing reaches [target] unless the status, the
/// length and the SHA-256 all match.
Future<void> downloadVerified({
  required http.Client client,
  required Uri url,
  required File target,
  Map<String, String>? headers,
  int? expectedSize,
  String? expectedSha256,
  void Function(int received, int total)? onProgress,
}) async {
  final request = http.Request('GET', url);
  if (headers != null) {
    request.headers.addAll(headers);
  }

  final response = await client.send(request);
  if (response.statusCode != 200) {
    throw ApkDownloadException(
      ApkDownloadFailure.status,
      'Download failed with status: ${response.statusCode}',
    );
  }

  final contentLength = response.contentLength;
  final total = contentLength ?? expectedSize ?? 0;
  final part = File('${target.path}.part');
  final digestSink = _DigestSink();
  final hasher = sha256.startChunkedConversion(digestSink);
  final sink = part.openWrite();
  var received = 0;
  onProgress?.call(0, total);

  try {
    // addStream, unlike add, pauses the download while the disk catches up.
    await sink.addStream(response.stream.map((chunk) {
      hasher.add(chunk);
      received += chunk.length;
      onProgress?.call(received, total);
      return chunk;
    }));
    hasher.close();
    await sink.close();

    final lengthMismatch = (contentLength != null && received != contentLength) ||
        (expectedSize != null && received != expectedSize);
    if (lengthMismatch) {
      throw const ApkDownloadException(
        ApkDownloadFailure.length,
        'The download is incomplete',
      );
    }

    if (expectedSha256 != null &&
        digestSink.digest!.toString() != expectedSha256.toLowerCase()) {
      throw const ApkDownloadException(
        ApkDownloadFailure.checksum,
        'The downloaded file does not match its checksum',
      );
    }

    if (await target.exists()) {
      await target.delete();
    }
    await part.rename(target.path);
  } catch (_) {
    // The original failure is rethrown; an error from closing the sink here must not replace it.
    await sink.close().catchError((Object _) {});
    if (await part.exists()) {
      await part.delete();
    }
    rethrow;
  }
}
