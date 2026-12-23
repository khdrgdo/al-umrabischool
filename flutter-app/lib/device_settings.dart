import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const portalDeviceChannel = MethodChannel('sd.alumrabi.parent/device-settings');

typedef DeviceProfile =
    ({
      bool ready,
      bool pin,
      bool biometric,
      bool biometricAvailable,
      bool badge,
      Set<String> read,
    });
const DeviceProfile unavailableDevice = (
  ready: false,
  pin: false,
  biometric: false,
  biometricAvailable: false,
  badge: true,
  read: <String>{},
);

class PortalDevice {
  const PortalDevice();
  Future<({String scope, String refresh})?> savedSession() async {
    final result = await portalDeviceChannel.invokeMapMethod<String, String>(
      'loadSession',
    );
    if (result == null) return null;
    final scope = result['scope'], refresh = result['refresh'];
    if (scope == null || refresh == null) throw const DeviceSettingIssue();
    return (scope: scope, refresh: refresh);
  }

  Future<void> saveSession(String scope, String refresh) async {
    if (await portalDeviceChannel.invokeMethod<bool>('saveSession', {
          'scope': scope,
          'refresh': refresh,
        }) !=
        true) {
      throw const DeviceSettingIssue();
    }
  }

  Future<void> clearSession() async {
    if (await portalDeviceChannel.invokeMethod<bool>('clearSession') != true) {
      throw const DeviceSettingIssue();
    }
  }

  Future<ThemeMode?> theme() async {
    try {
      final saved = await portalDeviceChannel.invokeMethod<String>('getTheme');
      return ThemeMode.values.where((m) => m.name == saved).firstOrNull;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<bool> themeSet(ThemeMode mode) async {
    try {
      return await portalDeviceChannel.invokeMethod<bool>('setTheme', {
            'mode': mode.name,
          }) ==
          true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<DeviceProfile> profile(String scope) async {
    try {
      final fields = await portalDeviceChannel.invokeMapMethod<String, dynamic>(
        'profile',
        {'scope': scope},
      );
      if (fields == null || fields['ready'] != true) {
        throw const DeviceSettingIssue();
      }
      return (
        ready: true,
        pin: fields['pin'] == true,
        biometric: fields['biometric'] == true,
        biometricAvailable: fields['biometricAvailable'] == true,
        badge: fields['badge'] != false,
        read: (fields['read'] as List? ?? const []).whereType<String>().toSet(),
      );
    } on MissingPluginException {
      throw const DeviceSettingIssue();
    } on PlatformException {
      throw const DeviceSettingIssue();
    }
  }

  Future<String> lockAction(
    String operation,
    String scope, {
    String? pin,
    String? current,
    bool? enabled,
  }) async {
    try {
      return await portalDeviceChannel.invokeMethod<String>(operation, {
            'scope': scope,
            if (pin != null) 'pin': pin,
            if (current != null) 'current': current,
            if (enabled != null) 'enabled': enabled,
          }) ??
          'error';
    } on MissingPluginException {
      return 'unsupported';
    } on PlatformException {
      return 'error';
    }
  }

  Future<bool> badgeSet(String scope, bool enabled) async {
    try {
      return await portalDeviceChannel.invokeMethod<bool>('setBadge', {
            'scope': scope,
            'enabled': enabled,
          }) ==
          true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> saveReads(String scope, List<String> ids) async {
    try {
      return await portalDeviceChannel.invokeMethod<bool>('addReads', {
            'scope': scope,
            'ids': ids,
          }) ==
          true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}

class DeviceSettingIssue implements Exception {
  const DeviceSettingIssue();
}

String localPinAscii(String source) {
  const arabic = '٠١٢٣٤٥٦٧٨٩', persian = '۰۱۲۳۴۵۶۷۸۹';
  return source.split('').map((c) {
    final a = arabic.indexOf(c), p = persian.indexOf(c);
    return a >= 0
        ? a.toString()
        : p >= 0
        ? p.toString()
        : c;
  }).join();
}

String lockFeedback(String status) => switch (status) {
  'paused' => 'محاولات كثيرة. انتظر دقيقة ثم حاول مجددًا.',
  'wrong' => 'الرمز غير صحيح.',
  'invalid' => 'أدخل رمزًا من أربعة أرقام.',
  'cancelled' => 'لم يتم التحقق. يمكنك استخدام الرمز.',
  'unsupported' => 'هذه الطريقة غير متاحة على هذا الجهاز.',
  _ => 'تعذّر التحقق من قفل التطبيق. حاول مرة أخرى.',
};
