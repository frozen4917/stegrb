# frozen_string_literal: true

require_relative 'lib/stegrb/version'

Gem::Specification.new do |spec|
  spec.name = 'stegrb'
  spec.version = Stegrb::VERSION
  spec.authors = ['frozen4917']
  spec.email = ['76933493+frozen4917@users.noreply.github.com']

  spec.summary = 'Hide encrypted files and messages inside PNG images'
  spec.description = 'StegRB hides encrypted text or files inside PNG images using LSB pixel manipulation' \
                     'and custom chunk injection, with password protection and plausible deniability.'
  spec.homepage = 'https://github.com/frozen4917/stegrb'
  spec.required_ruby_version = '>= 4.0.0'
  spec.license = 'MIT'
  # spec.metadata['homepage_uri'] = spec.homepage
  spec.metadata['source_code_uri'] = 'https://github.com/frozen4917/stegrb'
  spec.metadata['rubygems_mfa_required'] = 'true'

  # Specify which files should be added to the gem when it is released.
  # The `git ls-files -z` loads the files in the RubyGem that have been added into git.
  gemspec = File.basename(__FILE__)
  spec.files = IO.popen(%w[git ls-files -z], chdir: __dir__, err: IO::NULL) do |ls|
    ls.readlines("\x0", chomp: true).reject do |f|
      (f == gemspec) ||
        f.start_with?(*%w[bin/ Gemfile .gitignore .rspec spec/ .github/ .rubocop.yml])
    end
  end
  spec.bindir = 'exe'
  spec.executables = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ['lib']

  spec.add_dependency 'chunky_png', '~> 1.4'
  spec.add_dependency 'thor', '~> 1.5'

  # For more information and examples about making a new gem, check out our
  # guide at: https://bundler.io/guides/creating_gem.html
end
