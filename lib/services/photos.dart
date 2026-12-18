import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../theme/app_theme.dart';

/// Photos without Cloud Storage (which needs the paid Blaze plan):
/// the picture is made small (≈100 KB) and kept in Firestore `photos/{id}`.
class Photos {
  Photos._();
  static final _cache = <String, Uint8List>{};
  static final _loading = <String, Future<Uint8List?>>{};
  static const maxBytes = 650000;

  /// Opens the gallery or camera. Returns the small JPEG, or null.
  static Future<Uint8List?> pick({bool camera = false, double maxSide = 1080}) async {
    final x = await ImagePicker().pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: maxSide,
      maxHeight: maxSide,
      imageQuality: 70,
    );
    if (x == null) return null;
    return x.readAsBytes();
  }

  /// Saves the picture and returns its id. Throws if it is too big.
  static Future<String> upload(Uint8List bytes) async {
    if (bytes.length > maxBytes) throw StateError('too big');
    final doc = await FirebaseFirestore.instance.collection('photos').add({
      'uid': FirebaseAuth.instance.currentUser!.uid,
      'data': base64Encode(bytes),
      'createdAt': FieldValue.serverTimestamp(),
    });
    _cache[doc.id] = bytes;
    return doc.id;
  }

  static Future<Uint8List?> load(String id) {
    final hit = _cache[id];
    if (hit != null) return Future.value(hit);
    return _loading[id] ??= () async {
      try {
        final d = await FirebaseFirestore.instance.collection('photos').doc(id).get();
        final s = d.data()?['data'] as String?;
        if (s == null) return null;
        return _cache[id] = base64Decode(s);
      } catch (_) {
        return null;
      } finally {
        _loading.remove(id);
      }
    }();
  }
}

/// Shows a photo saved with [Photos.upload].
class PhotoBox extends StatelessWidget {
  const PhotoBox(this.id, {super.key, this.radius = 0, this.size, this.circle = false});
  final String id;
  final double radius;
  final double? size;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    final shape = circle ? BorderRadius.circular(1000) : BorderRadius.circular(radius);
    return SizedBox(
      width: size,
      height: size,
      child: ClipRRect(
        borderRadius: shape,
        child: FutureBuilder<Uint8List?>(
          future: Photos.load(id),
          builder: (_, snap) {
            final b = snap.data;
            if (b == null) {
              return ColoredBox(
                color: AppTheme.grayLight,
                child: snap.connectionState == ConnectionState.done ? Center(child: Icon(Icons.image_not_supported_outlined, color: AppTheme.muted)) : null,
              );
            }
            return Image.memory(b, fit: BoxFit.cover, width: size, height: size, gaplessPlayback: true);
          },
        ),
      ),
    );
  }
}

/// Bottom sheet: phone gallery, camera, or (optionally) the app's pictures.
/// Returns 'gallery', 'camera' or 'app'.
Future<String?> askPhotoSource(BuildContext context, {bool withApp = false}) => showModalBottomSheet<String>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(height: 8),
          Text('Зураг нэмэх', style: Txt.h2),
          SizedBox(height: 8),
          ListTile(leading: Icon(Icons.photo_library_outlined), title: Text('Утаснаас сонгох'), onTap: () => Navigator.pop(sheet, 'gallery')),
          ListTile(leading: Icon(Icons.photo_camera_outlined), title: Text('Камераар авах'), onTap: () => Navigator.pop(sheet, 'camera')),
          if (withApp) ListTile(leading: Icon(Icons.fitness_center_rounded), title: Text('Дасгалын зургаас'), onTap: () => Navigator.pop(sheet, 'app')),
          SizedBox(height: 8),
        ]),
      ),
    );
