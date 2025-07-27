import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:media_store_plus/media_store_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});
  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  final ImagePicker _picker = ImagePicker();
  final MediaStore _mediaStore = MediaStore();
  late Future<void> _initFuture;

  String? _lastPath;
  bool _isVideo = false;
  bool _showPreview = false;
  bool _hasPlayed = false;

  VideoPlayerController? _videoController;

  @override
  void initState() {
    super.initState();
    MediaStore.appFolder = "MyAppMedia";
    _initFuture = MediaStore.ensureInitialized();
  }

  @override
  void dispose() {
    _videoController?.removeListener(_videoListener);
    _videoController?.dispose();
    super.dispose();
  }

  void _videoListener() {
    final controller = _videoController;
    if (controller == null) return;

    final bool isFinished =
        controller.value.position >= controller.value.duration;

    if (isFinished && controller.value.isPlaying == false) {
      controller.seekTo(Duration.zero); // reset to beginning
      setState(() {
        _hasPlayed = false; // show center play again
      });
    } else {
      setState(() {}); // update position for slider
    }
  }

  Future<String?> _saveMedia(String tempPath, DirType dt, DirName dn) async {
    final SaveInfo? info = await _mediaStore.saveFile(
      tempFilePath: tempPath,
      dirType: dt,
      dirName: dn,
    );
    final uri = info?.uri;
    if (uri != null) {
      return await _mediaStore.getFilePathFromUri(uriString: uri.toString());
    }
    return null;
  }

  Future<void> _takePhotoAndSave() async {
    final XFile? photo = await _picker.pickImage(source: ImageSource.camera);
    if (photo == null) return;
    try {
      final saved =
      await _saveMedia(photo.path, DirType.download, DirName.download);
      if (saved != null) {
        _videoController?.removeListener(_videoListener);
        _videoController?.dispose();
        setState(() {
          _lastPath = saved;
          _isVideo = false;
          _showPreview = true;
          _hasPlayed = false;
        });
        _showMessage("✅ Photo saved!");
      }
    } catch (e) {
      _showMessage("❌ $e");
    }
  }

  Future<void> _recordVideoAndSave() async {
    final XFile? video = await _picker.pickVideo(source: ImageSource.camera);
    if (video == null) return;
    try {
      final saved =
      await _saveMedia(video.path, DirType.video, DirName.movies);
      if (saved != null) {
        _videoController?.removeListener(_videoListener);
        _videoController?.dispose();
        _videoController = VideoPlayerController.file(File(saved));
        await _videoController!.initialize();
        _videoController!.addListener(_videoListener);

        setState(() {
          _lastPath = saved;
          _isVideo = true;
          _showPreview = true;
          _hasPlayed = false;
        });

        _showMessage("✅ Video saved!");
      }
    } catch (e) {
      _showMessage("❌ $e");
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _share() async {
    if (_lastPath != null && File(_lastPath!).existsSync()) {
      await Share.shareXFiles([XFile(_lastPath!)]);
    } else {
      _showMessage("⚠️ File not found");
    }
  }

  void _cancelPreview() {
    _videoController?.pause();
    setState(() {
      _lastPath = null;
      _showPreview = false;
      _isVideo = false;
      _hasPlayed = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Camera, Preview & Share")),
      body: FutureBuilder(
        future: _initFuture,
        builder: (ctx, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          return SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: _showPreview &&
                      _lastPath != null &&
                      File(_lastPath!).existsSync()
                      ? Container(
                    width: double.infinity,
                    color: Colors.black,
                    child: _isVideo
                        ? Stack(
                      alignment: Alignment.center,
                      children: [
                        AspectRatio(
                          aspectRatio: _videoController!.value.aspectRatio,
                          child: VideoPlayer(_videoController!),
                        ),

                        // Center play before first play
                        if (!_hasPlayed)
                          Center(
                            child: IconButton(
                              iconSize: 64,
                              icon: const Icon(Icons.play_circle_fill,
                                  color: Colors.white),
                              onPressed: () {
                                _videoController!.seekTo(Duration.zero);
                                _videoController!.play();
                                setState(() {
                                  _hasPlayed = true;
                                });
                              },
                            ),
                          ),

                        // Bottom-left pause/resume
                        if (_hasPlayed)
                          Positioned(
                            bottom: 40,
                            left: 16,
                            child: IconButton(
                              iconSize: 40,
                              icon: Icon(
                                _videoController!.value.isPlaying
                                    ? Icons.pause_circle_filled
                                    : Icons.play_circle_fill,
                                color: Colors.white,
                              ),
                              onPressed: () {
                                setState(() {
                                  if (_videoController!.value.isPlaying) {
                                    _videoController!.pause();
                                  } else {
                                    _videoController!.play();
                                  }
                                });
                              },
                            ),
                          ),

                        // Small dot progress bar (slider)
                        if (_hasPlayed)
                          Positioned(
                            bottom: 8,
                            left: 16,
                            right: 16,
                            child: SliderTheme(
                              data: SliderTheme.of(context).copyWith(
                                thumbShape: const RoundSliderThumbShape(
                                    enabledThumbRadius: 6),
                                overlayShape:
                                SliderComponentShape.noOverlay,
                                trackHeight: 3,
                              ),
                              child: Slider(
                                value: _videoController!.value.position.inMilliseconds
                                    .toDouble(),
                                min: 0,
                                max: _videoController!.value.duration.inMilliseconds
                                    .toDouble(),
                                activeColor: Colors.blueAccent,
                                inactiveColor: Colors.white24,
                                onChanged: (value) {
                                  _videoController!.seekTo(
                                      Duration(milliseconds: value.toInt()));
                                },
                              ),
                            ),
                          ),
                      ],
                    )
                        : Image.file(File(_lastPath!), fit: BoxFit.contain),
                  )
                      : Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ElevatedButton.icon(
                          icon: const Icon(Icons.camera_alt),
                          label: const Text("Take Photo"),
                          onPressed: _takePhotoAndSave,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.videocam),
                          label: const Text("Record Video"),
                          onPressed: _recordVideoAndSave,
                        ),
                      ],
                    ),
                  ),
                ),

                if (_showPreview)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 24, 16, 40),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        ElevatedButton.icon(
                          icon: const Icon(Icons.cancel),
                          label: const Text("Cancel"),
                          onPressed: _cancelPreview,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey.shade800,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 24, vertical: 14),
                            textStyle: const TextStyle(fontSize: 16),
                          ),
                        ),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.share),
                          label: const Text("Share"),
                          onPressed: _share,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 24, vertical: 14),
                            textStyle: const TextStyle(fontSize: 16),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
