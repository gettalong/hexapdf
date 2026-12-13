# -*- encoding: utf-8 -*-

require 'stringio'
require 'test_helper'
require 'hexapdf/document'

describe HexaPDF::Task::PDFA do
  before do
    @doc = HexaPDF::Document.new
  end

  it "fails if the given PDF/A level is invalid" do
    assert_raises(ArgumentError) { @doc.task(:pdfa, level: '1a') }
    assert_raises(ArgumentError) { @doc.task(:pdfa, level: '2a') }
    assert_raises(ArgumentError) { @doc.task(:pdfa, level: '3a') }
    assert_raises(ArgumentError) { @doc.task(:pdfa, level: '4a') }
    assert_raises(ArgumentError) { @doc.task(:pdfa, level: 'something') }
  end

  it "removes the standard 14 PDF font loader" do
    @doc.task(:pdfa)
    assert_raises(HexaPDF::Error) { @doc.fonts.add('Helvetia') }
  end

  it "adds the necessary XMP metadata entries before the document is written" do
    io = StringIO.new
    @doc.task(:pdfa, level: '3b')
    @doc.write(io)
    assert_equal('3', @doc.metadata.property('pdfaid', 'part'))
    assert_equal('B', @doc.metadata.property('pdfaid', 'conformance'))
    assert_match(/<pdfaid:part>3<\/pdfaid:part>/, io.string)
  end

  it "supports PDF/A-4" do
    @doc.trailer.info[:Title] = 'Title'
    @doc.task(:pdfa, level: '4')
    @doc.write(StringIO.new)
    assert_equal('2.0', @doc.version)
    assert_equal('4', @doc.metadata.property('pdfaid', 'part'))
    assert_equal(2020, @doc.metadata.property('pdfaid', 'rev'))
    assert_nil(@doc.metadata.property('pdfaid', 'conformance'))
    refute(@doc.trailer.key?(:Info))

    doc = HexaPDF::Document.new
    doc.task(:pdfa, level: '4f')
    doc.write(StringIO.new)
    assert_equal('F', doc.metadata.property('pdfaid', 'conformance'))
  end

  it "adds an RGB output intent before the document is written" do
    @doc.task(:pdfa)
    @doc.write(StringIO.new)
    oi = @doc.catalog[:OutputIntents].first
    assert_equal(:GTS_PDFA1, oi[:S])
    assert_equal('sRGB2014.icc', oi[:OutputConditionIdentifier])
    assert_equal('sRGB2014.icc', oi[:Info])
    assert_kind_of(HexaPDF::Stream, oi[:DestOutputProfile])
  end

  it "applies fixes based on the optional fixes argument" do
    file = File.join(TEST_DATA_DIR, 'pdfa', 'mismatching_glyph_widths_cidfont_type2.pdf')

    # Document loaded -> all fixes applied by default
    doc = HexaPDF::Document.open(file)
    doc.task(:pdfa, level: '3b')
    doc.dispatch_message(:complete_objects)
    font = HexaPDF::Font::TrueType::Font.new(StringIO.new(doc.object(10).stream))
    assert_equal(348, font[:hmtx][1].advance_width)

    # Not loaded -> fixes for loaded documents excluded
    doc = HexaPDF::Document.open(file)
    created = HexaPDF::Document.new
    created.pages << created.import(doc.pages[0])
    created.task(:pdfa, level: '3b')
    created.dispatch_message(:complete_objects)
    font_file = created.pages[0].resources.font(:F1).descendant_font[:FontDescriptor][:FontFile2]
    font = HexaPDF::Font::TrueType::Font.new(StringIO.new(font_file.stream))
    assert_equal(346, font[:hmtx][1].advance_width)

    # Explicitly specify to apply all fixes
    created.task(:pdfa, level: '3b', fixes: :all)
    created.dispatch_message(:complete_objects)
    font = HexaPDF::Font::TrueType::Font.new(StringIO.new(font_file.stream))
    assert_equal(348, font[:hmtx][1].advance_width)
  end

  describe "fix_glyph_widths" do
    before do
      @file = File.join(TEST_DATA_DIR, 'pdfa', 'mismatching_glyph_widths_cidfont_type2.pdf')
    end

    it "fixes glyph width inconsistencies between the font and the font dictionary" do
      doc = HexaPDF::Document.open(@file)
      doc.task(:pdfa, level: '3b', fixes: [:fix_glyph_widths])

      font = HexaPDF::Font::TrueType::Font.new(StringIO.new(doc.object(10).stream))
      assert_equal(346, font[:hmtx][1].advance_width)
      doc.dispatch_message(:complete_objects)
      font = HexaPDF::Font::TrueType::Font.new(StringIO.new(doc.object(10).stream))
      assert_equal(348, font[:hmtx][1].advance_width)
    end

    it "works if there is an explicit CIDToGIDMap stream" do
      doc = HexaPDF::Document.open(@file)
      doc.object(5)[:CIDToGIDMap] = doc.wrap({}, stream: [0, 1, 2, 3, 4].pack('n*'))
      doc.task(:pdfa, level: '3b', fixes: [:fix_glyph_widths])
      doc.dispatch_message(:complete_objects)
      font = HexaPDF::Font::TrueType::Font.new(StringIO.new(doc.object(10).stream))
      assert_equal(348, font[:hmtx][1].advance_width)
    end

    it "processes annotation appearances" do
      doc = HexaPDF::Document.new
      doc.pages.add
      doc.annotations.create_rectangle(doc.pages[0], 20, 20, 20, 60).
        regenerate_appearance
      form = doc.pages[0][:Annots][0].create_appearance
      form.canvas.
        font(File.join(HexaPDF.data_dir, 'fonts', 'Inter-Regular.ttf'), size: 10).
        text('Hola', at: [0, 0])

      doc = HexaPDF::Document.new(io: StringIO.new(doc.write_to_string))
      font = doc.pages[0][:Annots][0].appearance.resources.font(:F1).descendant_font
      font[:W][1][0] = 10
      doc.task(:pdfa, level: '3b', fixes: [:fix_glyph_widths])
      doc.dispatch_message(:complete_objects)
      font = HexaPDF::Font::TrueType::Font.new(StringIO.new(font[:FontDescriptor][:FontFile2].stream))
      assert_equal(10 * font[:head].units_per_em / 1000, font[:hmtx][1].advance_width)
    end
  end

  describe "fix_annotations" do
    it "adjusts the flags of annotations" do
      page = @doc.pages.add
      page[:Annots] = [{Type: :Annot, Subtype: :Line, Rect: [0, 0, 1, 1], L: [0, 0, 10, 10]},
                       {Type: :Annot, Subtype: :Text, Rect: [1, 2, 1, 2], F: 0},
                       {Type: :Annot, Subtype: :Link, Rect: [0, 0, 1, 1]},
                       {Type: :Annot, Subtype: :Popup, Rect: [0, 0, 1, 1]},
                       {Type: :Annot, Subtype: :Sound, Rect: [0, 0, 1, 1]},
                       {Type: :Annot, Subtype: :Screen, Rect: [0, 0, 1, 1]},
                       {Type: :Annot, Subtype: :Movie, Rect: [0, 0, 1, 1]},]
      @doc.task(:pdfa)
      @doc.write(StringIO.new)
      assert_equal(4, page[:Annots].size)
      page.each_annotation do |annot|
        next unless annot.key?(:F)
        assert(annot.flagged?(:print))
        refute(annot.flagged?(:hidden))
        refute(annot.flagged?(:invisible))
        refute(annot.flagged?(:toggle_no_view))
        refute(annot.flagged?(:no_view))
        if annot[:Subtype] == :Text
          assert(annot.flagged?(:no_zoom))
          assert(annot.flagged?(:no_rotate))
        end
      end
    end
  end
end
