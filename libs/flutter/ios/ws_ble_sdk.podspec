Pod::Spec.new do |s|
  s.name             = 'ws_ble_sdk'
  s.version          = '1.1.5'
  s.summary          = 'Wo-Smart Multi-Platform Unified BLE SDK (Closed-Source Flutter Plugin)'
  s.description      = 'Closed-source Flutter plugin bridging binary WSBleSDK.xcframework on iOS.'
  s.homepage         = 'https://github.com/wo-smart/wo-smart-multi-platform-sdk-demo'
  s.license          = { :type => 'Proprietary' }
  s.author           = { 'Wo-Smart' => 'sdk@wo-smart.com' }
  s.source           = { :path => '.' }
  s.source_files     = 'Classes/**/*'
  s.dependency       'Flutter'
  s.platform         = :ios, '15.0'
  s.swift_version    = '5.0'
  s.vendored_frameworks = 'Frameworks/WSBleSDK.xcframework'
  s.frameworks       = 'CoreBluetooth', 'Foundation'
  s.libraries        = 'sqlite3'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
end
