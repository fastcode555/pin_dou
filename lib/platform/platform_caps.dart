import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Where exported images are saved: the photo library on phones, files the user picks on desktop.
enum SaveTarget { gallery, files }

/// What the platform the app runs on can do; pages hide what it cannot.
class PlatformCaps {
  /// A system share sheet (phones and macOS).
  final bool canShare;

  /// The image_cropper screens, which exist on phones only.
  final bool canCrop;
  final bool hasCamera;
  final SaveTarget saveTarget;

  const PlatformCaps({
    required this.canShare,
    required this.canCrop,
    required this.hasCamera,
    required this.saveTarget,
  });

  static PlatformCaps of(TargetPlatform p) => switch (p) {
        TargetPlatform.android || TargetPlatform.iOS || TargetPlatform.fuchsia =>
          const PlatformCaps(canShare: true, canCrop: true, hasCamera: true, saveTarget: SaveTarget.gallery),
        TargetPlatform.macOS =>
          const PlatformCaps(canShare: true, canCrop: false, hasCamera: false, saveTarget: SaveTarget.files),
        TargetPlatform.windows || TargetPlatform.linux =>
          const PlatformCaps(canShare: false, canCrop: false, hasCamera: false, saveTarget: SaveTarget.files),
      };

  bool get isDesktop => saveTarget == SaveTarget.files;

  /// Database and projects go to the app support folder on desktop, where Documents is the user's
  /// own (and often synced) folder; phones keep the app's Documents, where existing data lives.
  bool get dataInAppSupport => isDesktop;
}

final platformCapsProvider = Provider<PlatformCaps>((_) => PlatformCaps.of(defaultTargetPlatform));
