Pod::Spec.new do |spec|
  spec.name = 'morphieBackend'
  spec.version = '0.1.0'
  spec.summary = 'Rust backend bindings for morphie'
  spec.homepage = 'https://morphie.com'
  spec.license = { :type => 'MIT', :file => 'LICENSE' }
  spec.author = { 'morphie' => 'noreply@morphie.local' }
  spec.source = { :path => '.' }
  spec.ios.deployment_target = '15.0'
  spec.swift_version = '5.0'
  spec.static_framework = true
  # build_rust_backend.sh stages this spec beside the generated iOS artifacts.
  spec.source_files = 'morphieBackend.swift'
  spec.vendored_frameworks = 'morphieBackendFFI.xcframework'
  spec.frameworks = 'Security', 'CoreFoundation'
end
