require "base64"
require "json"
require "net/http"
require "openssl"

def encode(value)
  Base64.urlsafe_encode64(value, padding: false)
end

def fetch(path, params, token)
  uri = URI("https://api.appstoreconnect.apple.com/v1/#{path}")
  uri.query = URI.encode_www_form(params)
  response = Net::HTTP.get_response(uri, "Authorization" => "Bearer #{token}")
  abort "App Store Connect status check returned HTTP #{response.code}" unless response.is_a?(Net::HTTPSuccess)
  JSON.parse(response.body)
end

key = OpenSSL::PKey.read(ENV.fetch("ASC_PRIVATE_KEY"))
header = encode(JSON.generate(alg: "ES256", kid: ENV.fetch("ASC_KEY_ID"), typ: "JWT"))
payload = encode(JSON.generate(iss: ENV.fetch("ASC_ISSUER_ID"), aud: "appstoreconnect-v1", exp: Time.now.to_i + 1100))
message = "#{header}.#{payload}"
signature = OpenSSL::ASN1.decode(key.sign("SHA256", message)).value.map { |n| n.value.to_s(2).rjust(32, "\0") }.join
token = "#{message}.#{encode(signature)}"
app = fetch("apps", {"filter[bundleId]" => ENV.fetch("BUNDLE_ID")}, token).fetch("data").first
abort "Could not identify the app" unless app
version = "#{ENV.fetch('GITHUB_RUN_NUMBER')}.#{ENV.fetch('GITHUB_RUN_ATTEMPT')}"
45.times do
  result = fetch("builds", {"filter[app]" => app.fetch("id"), "filter[version]" => version, "include" => "buildBetaDetail"}, token)
  state = result.dig("included", 0, "attributes", "internalBuildState")
  processing = result.dig("data", 0, "attributes", "processingState")
  puts "Build #{version}: #{processing || 'awaiting indexing'} #{state}"
  exit 0 if state == "IN_BETA_TESTING"
  abort "Build requires attention in App Store Connect" if %w[FAILED INVALID].include?(processing) || %w[EXPIRED MISSING_EXPORT_COMPLIANCE].include?(state)
  sleep 20
end
abort "Apple has not confirmed internal tester availability within 15 minutes"
