import 'package:flutter/foundation.dart';

// 실기기는 빌드 설정을 우선하며, 웹은 현재 페이지의 서버를 사용한다.
String get serverBase {
  const value = String.fromEnvironment('API_BASE');
  if (value.isNotEmpty) return value;
  if (kIsWeb) return Uri.base.origin;
  return defaultTargetPlatform == TargetPlatform.android
      ? 'http://10.0.2.2:4317'
      : 'http://127.0.0.1:4317';
}
