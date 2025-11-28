// Audio Debug Test - Add to your test code
// Place this in a test method to validate audio functionality

Future<void> testAudioFunctionality() async {
  final webrtcService = WebRTCService(signalingService);
  
  print('🧪 Testing Audio Functionality...');
  
  // Test 1: Check audio permissions
  try {
    await webrtcService.checkAudioPermissions();
    print('✅ Test 1 PASSED: Audio permissions granted');
  } catch (e) {
    print('❌ Test 1 FAILED: Audio permissions: $e');
    return;
  }
  
  // Test 2: Initialize audio-only call
  try {
    await webrtcService.initialize(false); // audio only
    print('✅ Test 2 PASSED: Audio-only initialization');
  } catch (e) {
    print('❌ Test 2 FAILED: Audio initialization: $e');
    return;
  }
  
  // Test 3: Check local audio tracks
  if (webrtcService.localStream != null) {
    final audioTracks = webrtcService.localStream!.getAudioTracks();
    if (audioTracks.isNotEmpty && audioTracks.first.enabled) {
      print('✅ Test 3 PASSED: Local audio track enabled');
    } else {
      print('❌ Test 3 FAILED: No local audio tracks or disabled');
    }
  }
  
  // Test 4: Debug audio info
  await webrtcService.debugAudioInfo();
  print('✅ Test 4 COMPLETED: Audio debug info logged');
  
  // Test 5: Speaker toggle
  try {
    await webrtcService.toggleSpeaker(true);
    print('✅ Test 5 PASSED: Speaker mode toggle');
  } catch (e) {
    print('⚠️ Test 5 WARNING: Speaker toggle: $e');
  }
  
  // Cleanup
  await webrtcService.dispose();
  print('🧪 Audio tests completed');
}

// Expected successful test output:
// 🧪 Testing Audio Functionality...
// ✅ Audio permission granted - tracks: 1
// ✅ Test 1 PASSED: Audio permissions granted
// 🎤 Local audio tracks: 1
// 🎤 Audio track enabled: track_id - audio - enabled: true
// ✅ Test 2 PASSED: Audio-only initialization
// ✅ Test 3 PASSED: Local audio track enabled
// 🎤 LOCAL AUDIO DEBUG: Tracks: 1, enabled=true, muted=false
// ✅ Test 4 COMPLETED: Audio debug info logged
// 🔊 Speaker enabled
// ✅ Test 5 PASSED: Speaker mode toggle
// 🧪 Audio tests completed