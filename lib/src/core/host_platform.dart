import 'package:flutter/foundation.dart';

/// Whether the app runs on iOS, not on the web.
@internal
bool get isIOSHost => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
