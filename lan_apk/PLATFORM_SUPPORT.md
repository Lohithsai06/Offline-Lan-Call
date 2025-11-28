# Important: Platform Support Notice

## ⚠️ Web Platform Limitation

This LAN Calling App is **designed for MOBILE platforms** (Android & iOS), not web browsers.

### Why Web Doesn't Work:

1. **WebRTC Implementation**: The `flutter_webrtc` package has different implementations for mobile vs web
2. **JSArray Compatibility**: Web version requires different handling of JavaScript arrays
3. **Camera/Microphone Access**: Web browsers handle media permissions differently
4. **Performance**: P2P video calling works better on native mobile platforms

### Recommended Platforms:

✅ **Android** - Full functionality, best performance  
✅ **iOS** - Full functionality, requires additional permissions setup  
❌ **Web** - Limited support, compilation errors  
❌ **Desktop** - Limited WebRTC support

---

## How to Run the App Correctly:

### For Android Device:

```powershell
# Connect your Android device via USB (with USB debugging enabled)
flutter devices
flutter run
```

Or build an APK:
```powershell
flutter build apk --release
```

### For iOS Device:

```powershell
# Connect your iOS device
flutter run
```

Or build for iOS:
```powershell
flutter build ios --release
```

### For Android Emulator:

```powershell
# List available emulators
flutter emulators

# Launch an emulator
flutter emulators --launch <emulator_id>

# Run the app
flutter run
```

---

## Testing Without Physical Device:

If you don't have a physical device, you can:

1. **Use Android Emulator** (limited camera/network features)
2. **Build APK and share** to physical devices for testing
3. **Use iOS Simulator** (Mac only, limited WebRTC features)

---

## Error You Encountered:

The error about `JSArray<MediaStreamTrack>` is specific to **web compilation** and occurs because:
- The web version of flutter_webrtc uses JavaScript interop
- The Dart-to-JS compilation has breaking changes in newer Dart versions
- This is a known issue with running WebRTC apps on Flutter Web

---

## Solution:

**Don't run with `-d web-server` or `-d chrome`**

Instead:
```powershell
# Run on connected Android device
flutter run -d <device-id>

# Or let Flutter choose
flutter run
```

To see available devices:
```powershell
flutter devices
```

---

## For Development/Testing:

1. Use a physical Android phone (recommended)
2. Enable USB debugging on the phone
3. Connect via USB
4. Run: `flutter run`

---

**This is a mobile-first application and works best on Android/iOS devices!**
