Gem::Specification.new do |spec|
  spec.name = "ipto-network"
  spec.version = "0.1.0"
  spec.authors = ["IPTO"]
  spec.summary = "Ruby client for the IPTO Network CLI"
  spec.files = ["README.md", "lib/ipto_network.rb"]
  spec.required_ruby_version = ">= 3.1"
  spec.add_dependency "json", ">= 2.6"
  spec.add_dependency "open3", ">= 0.1"
end
