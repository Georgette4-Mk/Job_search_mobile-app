import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';

class VideoService {
  Future<String> uploadVideo(File videoFile, {required String folder}) async {
    final ref = FirebaseStorage.instance.ref().child('$folder/${DateTime.now().millisecondsSinceEpoch}.mp4');
    final uploadTask = await ref.putFile(videoFile);
    return await uploadTask.ref.getDownloadURL();
  }
}
