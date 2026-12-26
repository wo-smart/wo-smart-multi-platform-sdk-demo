Pod::Spec.new do |s|
  s.name             = 'ws_ble_sdk'
  s.version          = '1.1.5'
  s.summary          = 'Wo-Smart Multi-Platform Unified BLE SDK (macOS closed-source C FFI binary).'
  s.description      = 'Closed-source macOS CoreBluetooth C shared library bridged by Dart FFI.'
  s.homepage         = 'https://github.com/wo-smart/wo-smart-multi-platform-sdk-demo'
  s.license          = { :type => 'Proprietary' }
  s.author           = { 'WoSmart' => 'sdk@wo-smart.com' }
  s.source           = { :path => '.' }
  s.platform         = :osx, '12.0'
  s.dependency       'FlutterMacOS'
  s.vendored_libraries = 'Frameworks/libws_ble_sdk.dylib'
  s.preserve_paths   = 'Frameworks/libws_ble_sdk.dylib'
  s.frameworks       = 'CoreBluetooth', 'Foundation'
  s.pod_target_xcconfig = {
    'DEFINES_MODULE' => 'YES',
    'LD_RUNPATH_SEARCH_PATHS' => '$(inherited) @executable_path/../Frameworks @loader_path/Frameworks'
  }
end
