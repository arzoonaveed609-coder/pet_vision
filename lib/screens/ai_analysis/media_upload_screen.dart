
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_compress/video_compress.dart';

import '../../cloudinary_service.dart';

import 'behavioral_quesstionaire_screen.dart';

class MediaUploadScreen extends StatefulWidget {
  final String petId;
  final String petName;
  final String species;

  const MediaUploadScreen({
    super.key,
    required this.petId,
    required this.petName,
    required this.species,
  });

  @override
  State<MediaUploadScreen> createState() =>
      _MediaUploadScreenState();
}

class _MediaUploadScreenState extends State<MediaUploadScreen> {
  final ImagePicker picker = ImagePicker();

  Uint8List? mediaBytes;
  String? fileName;
  String? mediaType;

  bool isUploading = false;
  bool isProcessingVideo = false;

  static const int maxImageSize = 7 * 1024 * 1024;
  static const int maxVideoSize = 10 * 1024 * 1024;

  // IMAGE PICKER
  Future<void> pickImage() async {
    try {
      final file = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
      );

      if (file == null) return;

      final bytes = await file.readAsBytes();

      if (bytes.length > maxImageSize) {
        showMessage('Image size must be under 7 MB.');
        return;
      }

      if (!mounted) return;

      setState(() {
        mediaBytes = bytes;
        fileName = file.name;
        mediaType = 'image';
      });
    } catch (e) {
      showMessage('Could not select image: $e');
    }
  }

  // VIDEO PICKER AND COMPRESSION
  Future<void> pickVideo() async {
    try {
      final file = await picker.pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(seconds: 15),
      );

      if (file == null) return;
      if (!mounted) return;

      setState(() {
        isProcessingVideo = true;
      });

      final originalFile = File(file.path);
      final originalSize = await originalFile.length();

      Uint8List finalBytes;
      String finalFileName;

      if (originalSize > maxVideoSize) {
        showMessage('Compressing video. Please wait...');

        final compressedInfo =
        await VideoCompress.compressVideo(
          file.path,
          quality: VideoQuality.Res640x480Quality,
          deleteOrigin: false,
          includeAudio: true,
        );

        if (compressedInfo == null ||
            compressedInfo.path == null) {
          throw Exception('Video compression failed.');
        }

        final compressedFile = File(compressedInfo.path!);

        if (!await compressedFile.exists()) {
          throw Exception('Compressed video not found.');
        }

        final compressedSize = await compressedFile.length();

        if (compressedSize > maxVideoSize) {
          showMessage(
            'Video is still above 10 MB. '
                'Please select a shorter video.',
          );
          return;
        }

        finalBytes = await compressedFile.readAsBytes();

        finalFileName =
        '${file.name.split('.').first}_compressed.mp4';
      } else {
        finalBytes = await originalFile.readAsBytes();
        finalFileName = file.name;
      }

      if (!mounted) return;

      setState(() {
        mediaBytes = finalBytes;
        fileName = finalFileName;
        mediaType = 'video';
      });

      showMessage(
        'Video ready: '
            '${(finalBytes.length / (1024 * 1024)).toStringAsFixed(2)} MB',
      );
    } catch (e) {
      showMessage('Could not select or compress video: $e');
    } finally {
      if (mounted) {
        setState(() {
          isProcessingVideo = false;
        });
      }
    }
  }

  // REMOVE SELECTED MEDIA
  void removeMedia() {
    setState(() {
      mediaBytes = null;
      fileName = null;
      mediaType = null;
    });
  }

  // UPLOAD TO CLOUDINARY AND SAVE IN FIRESTORE
  Future<void> uploadAndContinue() async {
    if (mediaBytes == null ||
        fileName == null ||
        mediaType == null) {
      showMessage('Please select an image or video first.');
      return;
    }

    if (mediaType == 'video' &&
        mediaBytes!.length > maxVideoSize) {
      showMessage('Video must be under 10 MB.');
      return;
    }

    if (mediaType == 'image' &&
        mediaBytes!.length > maxImageSize) {
      showMessage('Image must be under 7 MB.');
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      showMessage('Please login first.');
      return;
    }

    setState(() {
      isUploading = true;
    });

    try {
      final selectedBytes = mediaBytes!;
      final selectedName = fileName!;
      final selectedType = mediaType!;

      String mediaUrl;

      // CLOUDINARY IMAGE UPLOAD
      if (selectedType == 'image') {
        mediaUrl = await CloudinaryService.uploadImage(
          selectedBytes,
          selectedName,
        );
      } else {
        // CLOUDINARY VIDEO UPLOAD
        mediaUrl = await CloudinaryService.uploadVideo(
          selectedBytes,
          selectedName,
        );
      }

      // VALIDATE CLOUDINARY URL
      if (!mediaUrl.startsWith('https://')) {
        throw Exception('Cloudinary returned an invalid media URL.');
      }

      // FIRESTORE SAVE
      final doc = await FirebaseFirestore.instance
          .collection('aiMedia')
          .add({
        'ownerId': user.uid,
        'petId': widget.petId,
        'petName': widget.petName,
        'species': widget.species,
        'mediaType': selectedType,
        'mediaUrl': mediaUrl,
        'fileName': selectedName,
        'fileSizeBytes': selectedBytes.length,
        'analysisStatus': 'uploaded',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      // NAVIGATE TO QUESTIONNAIRE
      // mediaBytes is intentionally NOT passed here.
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => BehaviorQuestionnaireScreen(
            petId: widget.petId,
            petName: widget.petName,
            species: widget.species,
            mediaId: doc.id,
            mediaUrl: mediaUrl,
            fileName: selectedName,
            mediaType: selectedType,
          ),
        ),
      );
    } catch (e) {
      showMessage('Upload failed: $e');
    } finally {
      if (mounted) {
        setState(() {
          isUploading = false;
        });
      }
    }
  }

  // SNACKBAR
  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // MEDIA PREVIEW
  Widget buildMediaPreview() {
    if (mediaBytes == null) {
      return Container(
        height: 190,
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.cloud_upload_outlined,
              size: 55,
            ),
            SizedBox(height: 10),
            Text('Select a pet image or video'),
          ],
        ),
      );
    }

    if (mediaType == 'image') {
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Image.memory(
          mediaBytes!,
          height: 220,
          width: double.infinity,
          fit: BoxFit.cover,
        ),
      );
    }

    return Container(
      height: 190,
      decoration: BoxDecoration(
        color: Colors.blueGrey.shade50,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.video_file,
            size: 65,
          ),
          SizedBox(height: 10),
          Text('Video selected successfully'),
          Text('Ready to upload'),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isBusy = isUploading || isProcessingVideo;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pet Behaviour Analysis'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Pet: ${widget.petName}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 6),

              Text('Species: ${widget.species}'),

              const SizedBox(height: 24),

              buildMediaPreview(),

              const SizedBox(height: 12),

              if (fileName != null) ...[
                Text(
                  fileName!,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),

                Text(
                  '${(mediaBytes!.length / (1024 * 1024)).toStringAsFixed(2)} MB',
                  textAlign: TextAlign.center,
                ),

                TextButton.icon(
                  onPressed: isBusy ? null : removeMedia,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Remove selected media'),
                ),
              ],

              const SizedBox(height: 12),

              ElevatedButton.icon(
                onPressed: isBusy ? null : pickImage,
                icon: const Icon(Icons.image),
                label: const Text('Select Image'),
              ),

              const SizedBox(height: 8),

              ElevatedButton.icon(
                onPressed: isBusy ? null : pickVideo,
                icon: const Icon(Icons.video_library),
                label: Text(
                  isProcessingVideo
                      ? 'Compressing Video...'
                      : 'Select Video (15 seconds max)',
                ),
              ),

              if (isProcessingVideo) ...[
                const SizedBox(height: 12),
                const Center(
                  child: CircularProgressIndicator(),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Please wait while video is processing...',
                  textAlign: TextAlign.center,
                ),
              ],

              const Spacer(),

              ElevatedButton(
                onPressed: isBusy ? null : uploadAndContinue,
                child: isUploading
                    ? const SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                )
                    : const Text('Upload & Continue'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}