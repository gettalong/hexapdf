# # Container Box - Rows and Columns
#
# This example shows how [HexaPDF::Layout::ContainerBox] can place its child
# boxes in rows (direction `:row`) or columns (direction `:column`).
#
# A new row/column is started if a box doesn't fit anymore. The boxes of each
# row/column can be distributed using the `justify_boxes` argument and aligned
# using the `align_boxes` argument. The rows/columns themselves are distributed
# using the `justify_lines` argument. The gaps between them are set with the
# `row_gap` and `column_gap` arguments.
#
# Usage:
# : `ruby container_rows_columns.rb`
#

require 'hexapdf'

HexaPDF::Composer.create('container_rows_columns.pdf') do |composer|
  composer.styles(
    base: {font: 'Inter'},
    heading: {font: 'Inter bold', font_size: 14, fill_color: 'hp-blue-dark', margin: [20, 0, 8]},
    tag: {font_size: 9, padding: [3, 8], border: {radius: 10}, fill_color: 'white'},
    card: {padding: 10, background_color: 'hp-gray-light2', border: {radius: 8}},
    card_title: {font: 'Inter bold', fill_color: 'hp-blue-dark', margin: [0, 0, 4]},
    frame: {padding: 4, margin: [0, 0, 4], border: {width: 0.5, color: 'hp-gray', radius: 8}}
  )
  colors = %w[hp-blue hp-teal hp-orange hp-blue-dark hp-teal-dark]

  composer.text('Tags that wrap into multiple rows', style: :heading)
  tags = ['PDF', 'Ruby', 'Layout', 'Images', 'Forms', 'Fonts', 'Annotations', 'Encryption',
          'Digital Signatures', 'Outlines', 'Optional Content', 'Text Extraction', 'Tables',
          'Lists', 'Columns', 'Rounded Corners']
  composer.container(direction: :row, row_gap: 6, column_gap: 6) do |row|
    tags.each_with_index do |tag, index|
      row.text(tag, style: :tag, background_color: colors[index % colors.size])
    end
  end

  composer.text('Cards of equal height', style: :heading)
  features = {
    'Composer' => 'High-level interface for creating documents with automatic layout',
    'Layout' => 'Boxes for text, images, lists, tables and containers',
    'Fonts' => 'The standard PDF fonts as well as TrueType fonts',
    'Forms' => 'Creating and filling interactive forms',
    'Security' => 'Encryption and digital signatures',
    'Optimization' => 'Compact PDF files by removing unused objects and lossless compression',
  }
  composer.container(direction: :row, justify_boxes: :space_between, align_boxes: :stretch,
                     row_gap: 10) do |grid|
    features.each do |title, text|
      grid.container(width: 160, style: :card) do |card|
        card.text(title, style: :card_title)
        card.text(text)
      end
    end
  end

  composer.text('Distributing boxes in a row', style: :heading)
  [:start, :center, :end, :space_between, :space_around, :space_evenly].each do |value|
    composer.container(direction: :row, justify_boxes: value, column_gap: 4,
                       width: composer.frame.width, style: :frame) do |row|
      3.times {|index| row.text(value.to_s, style: :tag, background_color: colors[index]) }
    end
  end
end
