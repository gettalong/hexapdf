# # PDF/A Conformance
#
# This example shows how to create a PDF file that is PDF/A compliant.
#
# In this case we are creating a simple invoice, with multiple line
# items that break across the page boundary.
#
# Usage:
# : `ruby pdfa.rb`
#

require 'hexapdf'

HexaPDF::Composer.create('pdfa.pdf') do |composer|
  composer.document.task(:pdfa)

  company = {
    name: 'Sample Corp Limited',
    address: ["Example Avenue 1", "12345 Runway"],
  }

  # Define all styles
  composer.styles(
    base: {font: 'Inter', font_size: 10, line_spacing: 1.3},
    top: {font_size: 8, fill_color: "hp-gray-dark"},
    top_box: {padding: [80, 0, 4], margin: [0, 0, 10],
              border: {width: [0, 0, 2], color: "hp-blue-dark"}},
    info_box: {padding: [6, 10], background_color: "hp-blue-light2", border: {radius: 8}},
    header: {font: 'Inter bold', font_size: 20, margin: [40, 0, 20], fill_color: "hp-blue-dark"},
    line_items: {margin: [20, 0]},
    line_item_cell: {font_size: 8},
    note: {padding: 10, margin: [0, 0, 10], background_color: "hp-gray-light2",
           border: {radius: 8}, text_align: :justify},
    footer: {border: {width: [1, 0, 0], color: "hp-gray"}, padding: [8, 0, 0],
             valign: :bottom},
    footer_heading: {font: 'Inter bold', font_size: 8, padding: [0, 0, 4],
                     fill_color: "hp-blue-dark"},
    footer_text: {font_size: 8, fill_color: "hp-gray-dark"},
  )

  # Top part
  composer.container(width: composer.frame.width, style: :top_box) do |container|
    container.formatted_text([{text: company[:name], font: 'Inter bold', fill_color: "hp-blue-dark"},
                              " - " + company[:address].join(' - ')], style: :top)
  end
  composer.container(direction: :row, justify_boxes: :space_between) do |row|
    row.text("Mega Client\nSmall Lane 5\n67890 Noonestown")
    row.container(style: :info_box) do |info|
      cells = [["Invoice number:", "2024/01"],
               ["Invoice date:", "2024-03-10"],
               ["Service date:", "2024-02-01"]]
      info.table(cells, column_widths: [90, 70]) do |args|
        args[] = {cell: {border: {width: 0}, padding: 2}, text_align: :right}
        args[0..-1, 0] = {font: 'Inter bold'}
      end
    end
  end

  # Middle part
  composer.text("Invoice - 2024/01", style: :header)
  composer.text("Thank you for your order. Following are the items you purchased:")

  cells = [["Description", "Price", "Amount", "Total"]]
  max = 40
  1.upto(max) do |index|
    cells << ["Sample Item E.g. #{index}", "€ 250,00", index, "€ #{250 * index},00"]
  end
  cells << ["Total", nil, nil, "€ #{250 * max * (max + 1) / 2},00"]
  composer.table(cells, column_widths: [250, 80], style: :line_items) do |args|
    args[] = {cell: {border: {width: 0}, padding: 8}, style: :line_item_cell}
    2.step(max, 2) {|row| args[row] = {cell: {background_color: "hp-gray-light2"}} }
    args[0] = {cell: {background_color: "hp-blue-light2"}, font: "Inter bold"}
    args[-1] = {cell: {background_color: "hp-blue-light2"}, font: "Inter bold"}
    args[0, 0] = {cell: {border: {width: 0, radius: [6, 0, 0, 0]}}}
    args[0, -1] = {cell: {border: {width: 0, radius: [0, 6, 0, 0]}}}
    args[-1, 0] = {cell: {border: {width: 0, radius: [0, 0, 0, 6]}}}
    args[-1, -1] = {cell: {border: {width: 0, radius: [0, 0, 6, 0]}}}
    args[0..-1, 1..-1] = {text_align: :right, shaping_engine: :harfbuzz,
                          font_features: {tnum: true}}
  end

  composer.text("Please transfer the total amount via SEPA transfer to the bank " \
                "account below immediately after receiving the invoice - thank you.",
                style: :note)

  # Bottom part
  footer_columns = {
    company[:name] => company[:address].join("\n"),
    'Contact' => "owner@samplecorp.com\nOwner: Me, Myself, And I",
    'Bank Account' => "Sample Corp Bank\nIBAN: SC01 2345 6789 0123 4567\nBIC: SACOZZB123",
  }
  composer.container(direction: :row, justify_boxes: :space_between, style: :footer) do |footer|
    footer_columns.each do |heading, text|
      footer.container do |column|
        column.text(heading, style: :footer_heading)
        column.text(text, style: :footer_text)
      end
    end
  end
end
