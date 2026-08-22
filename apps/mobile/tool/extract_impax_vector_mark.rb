# frozen_string_literal: true

# Extracts only the original folded-ribbon paths from brand/source_logo.ai.
# Illustrator saved the .ai as a PDF with optional background/objects layers.
# The mark lives in the objects layer alongside template text and a reflection;
# this script keeps the mark drawing operations and removes those extras.
require 'zlib'

source_path = ARGV.fetch(0, '../../brand/source_logo.ai')
output_path = ARGV.fetch(1, '/tmp/impax24-mark-source.pdf')
pdf = File.binread(source_path)
stream_match = pdf.match(/11 0 obj.*?stream\r?\n(.*?)\r?\nendstream/m)
raise 'Illustrator PDF content stream not found' unless stream_match

content = Zlib::Inflate.inflate(stream_match[1])
mark_start = content.index("q\n438.356 656.396")
reflection_start = content.index("q\n0 g\n/GS3 gs\n0 Tc /Fm5 Do", mark_start)
raise 'Impax24 vector mark operations not found' unless mark_start && reflection_start

mark_content = "q\n#{content[mark_start...reflection_start]}Q\nQ\n"
compressed = Zlib::Deflate.deflate(mark_content, 9)
original_length = stream_match[1].bytesize
raise 'Extracted stream is unexpectedly large' if compressed.bytesize > original_length

patched = pdf.dup
patched[stream_match.begin(1), original_length] =
  compressed + ("\0" * (original_length - compressed.bytesize))
File.binwrite(output_path, patched)
puts output_path
