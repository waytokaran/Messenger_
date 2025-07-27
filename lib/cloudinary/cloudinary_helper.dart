import 'dart:async';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:mime/mime.dart';

class UploadTaskHandle {
  final Stream<double> progressStream;
  final void Function() cancel;

  UploadTaskHandle({
    required this.progressStream,
    required this.cancel,
  });
}

class CloudinaryHelper {
  static const String cloudName = 'dygiglwl1';
  static const String uploadPreset = 'Messenger';

  static Future<UploadTaskHandle> uploadImageWithProgress({
    required File file,
    required Function(String?) onComplete,
  }) async {
    return _uploadFile(
      file: file,
      resourceType: 'image',
      onComplete: onComplete,
    );
  }

  static Future<UploadTaskHandle> uploadVideoWithProgress({
    required File file,
    required Function(String?) onComplete,
  }) async {
    return _uploadFile(
      file: file,
      resourceType: 'video',
      onComplete: onComplete,
    );
  }

  static Future<void> uploadFile({
    required File file,
    required Function(String?) onComplete,
  }) async {
    // Simple upload (no progress or cancel)
    final mimeType = lookupMimeType(file.path) ?? 'application/octet-stream';
    final uri = Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/auto/upload');

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = uploadPreset
      ..files.add(await http.MultipartFile.fromPath(
        'file',
        file.path,
        contentType: MediaType.parse(mimeType),
      ));

    try {
      final response = await request.send();
      if (response.statusCode == 200) {
        final responseBody = await response.stream.bytesToString();
        final secureUrl = RegExp(r'"secure_url":"(.*?)"')
            .firstMatch(responseBody)
            ?.group(1)
            ?.replaceAll(r'\/', '/');
        onComplete(secureUrl);
      } else {
        onComplete(null);
      }
    } catch (_) {
      onComplete(null);
    }
  }

  static Future<UploadTaskHandle> _uploadFile({
    required File file,
    required String resourceType,
    required Function(String?) onComplete,
  }) async {
    final mimeType = lookupMimeType(file.path) ?? 'application/octet-stream';
    final uri = Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/$resourceType/upload');

    final client = http.Client();
    final streamController = StreamController<double>();
    bool isCancelled = false;

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = uploadPreset;

    final totalLength = await file.length();
    final fileStream = http.ByteStream(
      DelegatingStream(file.openRead(), streamController, totalLength),
    );

    final multipartFile = http.MultipartFile(
      'file',
      fileStream,
      totalLength,
      filename: file.path.split('/').last,
      contentType: MediaType.parse(mimeType),
    );

    request.files.add(multipartFile);

    Future<void> cancelUpload() async {
      isCancelled = true;
      client.close();
      if (!streamController.isClosed) {
        await streamController.close();
      }
    }

    try {
      final streamedResponse = await client.send(request);

      if (streamedResponse.statusCode == 200) {
        final responseBody = await streamedResponse.stream.bytesToString();
        final secureUrl = RegExp(r'"secure_url":"(.*?)"')
            .firstMatch(responseBody)
            ?.group(1)
            ?.replaceAll(r'\/', '/');

        await streamController.close();
        onComplete(isCancelled ? null : secureUrl);
      } else {
        await streamController.close();
        onComplete(null);
      }
    } catch (_) {
      if (!streamController.isClosed) {
        await streamController.close();
      }
      onComplete(null);
    }

    return UploadTaskHandle(
      progressStream: streamController.stream,
      cancel: cancelUpload,
    );
  }
}

class DelegatingStream extends Stream<List<int>> {
  final Stream<List<int>> _source;
  final StreamController<double> _progressController;
  final int _total;
  int _uploaded = 0;

  DelegatingStream(this._source, this._progressController, this._total);

  @override
  StreamSubscription<List<int>> listen(
      void Function(List<int> data)? onData, {
        Function? onError,
        void Function()? onDone,
        bool? cancelOnError,
      }) {
    return _source.listen(
          (data) {
        _uploaded += data.length;
        final percent = _uploaded / _total;
        _progressController.add(percent);
        if (onData != null) onData(data);
      },
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }
}
