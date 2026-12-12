Pod::Spec.new do |s|
  s.name             = 'liquid_prism'
  s.version          = '2.0.0'
  s.summary          = 'Glass components with native UIKit popup menus.'
  s.description      = 'Liquid Prism includes the Liquid Menu UIKit bridge for real native popup presentation.'
  s.homepage         = 'https://github.com/rehmatsg/liquid_prism'
  s.license          = {
    :type => 'BSD-3-Clause AND MIT',
    :text => %w[LICENSE LICENSE-liquid-menu].map { |name| File.read(File.join(__dir__, '..', name)) }.join("\n")
  }
  s.author           = 'Rehmat Singh Gill'
  s.source           = { :path => '.' }
  s.source_files     = 'liquid_prism/Sources/liquid_prism/**/*.swift'
  s.dependency 'Flutter'
  s.platform         = :ios, '15.0'
  s.swift_version    = '6.0'
  s.resource_bundles = { 'liquid_prism_privacy' => ['liquid_prism/Sources/liquid_prism/PrivacyInfo.xcprivacy'] }
  private_api_opt_out = 'LIQUID_PRISM_DISABLE_PRIVATE_IOS_APIS'
  xcconfig = { 'DEFINES_MODULE' => 'YES' }
  unless ENV[private_api_opt_out].to_s.empty?
    xcconfig['SWIFT_ACTIVE_COMPILATION_CONDITIONS'] = "$(inherited) #{private_api_opt_out}"
  end
  s.pod_target_xcconfig = xcconfig
end
