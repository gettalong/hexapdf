require_relative 'lib/hexapdf/version'

PKG_FILES = Dir.glob([
                       'bin/*',
                       'lib/**/*.rb',
                       'data/**/*',
                     ])
description = 'HexaPDF local development version only'

if ENV['REAL_GEM']
  PKG_FILES.concat(Dir.glob(['Rakefile', 'LICENSE', 'agpl-3.0.txt', 'README.md', 'CHANGELOG.md',
                             'VERSION', 'CONTRIBUTERS', 'man/man1/hexapdf.1',
                             'examples/*', 'test/**/*']))
  description = <<~DESC
    HexaPDF is a pure Ruby library with an accompanying application for working with PDF
    files.

    In short, it allows creating new PDF files, manipulating existing PDF files, merging multiple
    PDF files into one, extracting meta information, text, images and files from PDF files, securing
    PDF files by encrypting them and optimizing PDF files for smaller file size or other
    criteria.

    HexaPDF was designed with ease of use and performance in mind. It uses lazy loading and lazy
    computing when possible and tries to produce small PDF files by default.
  DESC
end

Gem::Specification.new do |s|
  s.name = 'hexapdf'
  s.version = HexaPDF::VERSION
  s.summary = "HexaPDF - A Versatile PDF Creation and Manipulation Library For Ruby"
  s.description = description
  s.licenses = ['AGPL-3.0-only', 'Nonstandard']

  s.files = PKG_FILES

  s.require_path = 'lib'
  s.executables = ['hexapdf']
  s.add_dependency('cmdparse', '~> 3.0', '>= 3.0.3')
  s.add_dependency('geom2d', '~> 0.4', '>= 0.4.1')
  s.add_dependency('openssl', '>= 2.2.1')
  s.add_dependency('strscan', '>= 3.1.2')
  s.add_dependency('stringio', '>= 3.0.8')
  s.add_development_dependency('harfbuzz-ruby', '~> 1.1')
  s.add_development_dependency('brotli', '~> 0.9', '>= 0.9.3')
  s.add_development_dependency('kramdown', '~> 2.3')
  s.add_development_dependency('minitest', '~> 6.0')
  s.add_development_dependency('minitest-mock', '~> 5.27')
  s.add_development_dependency('reline', '~> 0.1')
  s.add_development_dependency('rubocop', '~> 1.0')
  s.add_development_dependency('webrick')
  s.add_development_dependency('rake')
  s.add_development_dependency('simplecov', '~> 1.0')
  s.required_ruby_version = '>= 2.7'

  s.author = 'Thomas Leitner'
  s.email = 't_leitner@gmx.at'
  s.homepage = "https://hexapdf.gettalong.org"
end
