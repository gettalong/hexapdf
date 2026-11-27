# -*- encoding: utf-8; frozen_string_literal: true -*-
#
#--
# This file is part of HexaPDF.
#
# HexaPDF - A Versatile PDF Creation and Manipulation Library For Ruby
# Copyright (C) 2014-2026 Thomas Leitner
#
# HexaPDF is free software: you can redistribute it and/or modify it
# under the terms of the GNU Affero General Public License version 3 as
# published by the Free Software Foundation with the addition of the
# following permission added to Section 15 as permitted in Section 7(a):
# FOR ANY PART OF THE COVERED WORK IN WHICH THE COPYRIGHT IS OWNED BY
# THOMAS LEITNER, THOMAS LEITNER DISCLAIMS THE WARRANTY OF NON
# INFRINGEMENT OF THIRD PARTY RIGHTS.
#
# HexaPDF is distributed in the hope that it will be useful, but WITHOUT
# ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or
# FITNESS FOR A PARTICULAR PURPOSE. See the GNU Affero General Public
# License for more details.
#
# You should have received a copy of the GNU Affero General Public License
# along with HexaPDF. If not, see <http://www.gnu.org/licenses/>.
#
# The interactive user interfaces in modified source and object code
# versions of HexaPDF must display Appropriate Legal Notices, as required
# under Section 5 of the GNU Affero General Public License version 3.
#
# In accordance with Section 7(b) of the GNU Affero General Public
# License, a covered work must retain the producer line in every PDF that
# is created or manipulated using HexaPDF.
#
# If the GNU Affero General Public License doesn't fit your need,
# commercial licenses are available at <https://gettalong.at/hexapdf/>.
#++
require 'hexapdf/layout/box'
require 'hexapdf/layout/box_fitter'
require 'hexapdf/layout/frame'

module HexaPDF
  module Layout

    # This is a simple container box for laying out a number of boxes together. It is registered
    # under the :container name.
    #
    # The box does not support the value :flow for the style property position, so the child boxes
    # are laid out in the current region only.
    #
    # If #splitable is +false+ (the default) and if any box doesn't fit, the whole container doesn't
    # fit.
    #
    # By default the child boxes are laid out from top to bottom. By appropriately setting the style
    # properties 'mask_mode', 'align' and 'valign', it is possible to lay out the children bottom to
    # top, left to right, or right to left (also see #direction for an other way to do this):
    #
    # * The standard top-to-bottom layout:
    #
    #     #>pdf-composer100
    #     composer.container do |container|
    #       container.box(height: 20, style: {background_color: "hp-blue-dark"})
    #       container.box(height: 20, style: {background_color: "hp-blue"})
    #       container.box(height: 20, style: {background_color: "hp-blue-light"})
    #     end
    #
    # * The bottom-to-top layout (using valign = :bottom to fill up from the bottom and mask_mode =
    #   :fill_horizontal to only remove the area to the left and right of the box):
    #
    #     #>pdf-composer100
    #     composer.container do |container|
    #       container.box(height: 20, style: {background_color: "hp-blue-dark",
    #                                         mask_mode: :fill_horizontal, valign: :bottom})
    #       container.box(height: 20, style: {background_color: "hp-blue",
    #                                         mask_mode: :fill_horizontal, valign: :bottom})
    #       container.box(height: 20, style: {background_color: "hp-blue-light",
    #                                         mask_mode: :fill_horizontal, valign: :bottom})
    #     end
    #
    # * The left-to-right layout (using mask_mode = :fill_vertical to fill the area to the top and
    #   bottom of the box):
    #
    #     #>pdf-composer100
    #     composer.container do |container|
    #       container.box(width: 20, style: {background_color: "hp-blue-dark",
    #                                        mask_mode: :fill_vertical})
    #       container.box(width: 20, style: {background_color: "hp-blue",
    #                                        mask_mode: :fill_vertical})
    #       container.box(width: 20, style: {background_color: "hp-blue-light",
    #                                        mask_mode: :fill_vertical})
    #     end
    #
    # * The right-to-left layout (using align = :right to fill up from the right and mask_mode =
    #   :fill_vertical to fill the area to the top and bottom of the box):
    #
    #     #>pdf-composer100
    #     composer.container do |container|
    #       container.box(width: 20, style: {background_color: "hp-blue-dark",
    #                                        mask_mode: :fill_vertical, align: :right})
    #       container.box(width: 20, style: {background_color: "hp-blue",
    #                                        mask_mode: :fill_vertical, align: :right})
    #       container.box(width: 20, style: {background_color: "hp-blue-light",
    #                                        mask_mode: :fill_vertical, align: :right})
    #     end
    class ContainerBox < Box

      # The child boxes of this ContainerBox. They need to be finalized before #fit is called.
      attr_reader :children

      # Specifies whether the container box allows splitting its content.
      #
      # If splitting is not allowed (the default), all child boxes must fit together into one
      # region.
      #
      # Examples:
      #
      #   # Fails with an error because the content of the container box is too big
      #   composer.column do |col|
      #     col.container do |container|
      #       container.lorem_ipsum
      #     end
      #   end
      #
      # ---
      #
      #   #>pdf-composer
      #   composer.column do |col|
      #     col.container(splitable: true) do |container|
      #       container.lorem_ipsum
      #     end
      #   end
      attr_reader :splitable

      # Specifies the direction in which the child boxes are placed in lines, i.e. rows or columns.
      #
      # +nil+::
      #     The child boxes are fit normally, the container just acts as a container (the default).
      #
      # :row::
      #     The child boxes are placed in rows from left to right, starting a new row if a box
      #     doesn't fit anymore into the current one. The style properties 'position' and
      #     'mask_mode' of the child boxes are ignored, #align_boxes is used for aligning a box
      #     inside its row.
      #
      # :column::
      #     The child boxes are placed in columns from top to bottom, starting a new column if a box
      #     doesn't fit anymore into the current one. The style properties 'position' and
      #     'mask_mode' of the child boxes are ignored, #align_boxes is used for aligning a box
      #     inside its column.
      #
      # The height of a row is the maximum height of its boxes and the width of a column the maximum
      # width of its boxes, both including the margins of the boxes. If no width or height is set,
      # the container only uses the width and height needed for its rows/columns (also see
      # #justify_boxes and #justify_lines).
      #
      # The margins of the child boxes are handled like when fitting boxes into a frame: The margins
      # between two boxes of a row/column and between the boxes of two adjacent rows/columns are
      # added. However, margins at the edges of the container are ignored.
      #
      # Note that while the style property 'position' is ignored by the container itself, child
      # boxes might change their behaviour based on it. So best leave it at the default value.
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   colors = ['hp-blue-dark', 'hp-blue', 'hp-blue-light']
      #   composer.container(direction: :row, style: {border: {width: 1}}) do |container|
      #     [20, 30, 15, 25, 20, 10, 30, 15].each_with_index do |height, index|
      #       container.box(width: 30, height: height,
      #                     style: {background_color: colors[index % 3], margin: 2,
      #                             valign: [:top, :center, :bottom][index % 3]})
      #     end
      #   end
      #
      # ---
      #
      #   #>pdf-composer100
      #   colors = ['hp-blue-dark', 'hp-blue', 'hp-blue-light']
      #   composer.container(direction: :column, style: {border: {width: 1}}) do |container|
      #     [20, 30, 15, 25, 20, 10, 40].each_with_index do |width, index|
      #       container.box(width: width, height: 15,
      #                     style: {background_color: colors[index % 3], margin: 2,
      #                             align: [:left, :center, :right][index % 3]})
      #     end
      #   end
      attr_reader :direction

      # Specifies how the boxes of a row (when #direction is :row) or a column (when #direction is
      # :column) are distributed inside the row/column.
      #
      # Each row/column is justified on its own inside the current region, using the set or
      # available width/height of the container.
      #
      # :start::
      #     The boxes are placed at the start of the row/column (the default).
      #
      # :end::
      #     The boxes are placed at the end of the row/column.
      #
      # :center::
      #     The boxes are centered in the row/column.
      #
      # :space_between::
      #     The boxes are evenly distributed in the row/column. The first and last box are placed at
      #     the edges.
      #
      # :space_around::
      #     The boxes are evenly distributed in the row/column, with each box having the same space
      #     on both sides. This means that visually there is only half a space at the beginning and
      #     the end of the row/column.
      #
      # :space_evenly::
      #     The boxes are distributed so that the space between them as well as the space before the
      #     first and after the last box are equal.
      #
      # Example:
      #
      #   #>pdf-composer
      #   [:start, :end, :center, :space_between, :space_around, :space_evenly].each do |value|
      #     composer.text("#{value}:")
      #     composer.container(direction: :row, justify_boxes: value,
      #                        style: {border: {width: 0.5}, margin: [0, 0, 5]}) do |container|
      #       ['hp-blue-dark', 'hp-blue', 'hp-blue-light'].each do |color|
      #         container.box(width: 30, height: 15, style: {background_color: color})
      #       end
      #     end
      #   end
      attr_reader :justify_boxes

      # Specifies how the boxes are aligned along the cross axis inside a row (when #direction is
      # :row) or a column (when #direction is :column).
      #
      # If a box has the style property 'valign' (for rows) or 'align' (for columns) explicitly set,
      # it is used instead.
      #
      # :start::
      #     The boxes are placed at the top of a row or the left side of a column (the default).
      #
      # :end::
      #     The boxes are placed at the bottom of a row or the right side of a column.
      #
      # :center::
      #     The boxes are centered in the row/column.
      #
      # :stretch::
      #     The boxes are stretched to the height of the row or the width of the column, unless that
      #     dimension is set on the box.
      #
      # Example:
      #
      #   #>pdf-composer
      #   [:start, :center, :end, :stretch].each do |value|
      #     composer.text("#{value}:")
      #     composer.container(direction: :row, align_boxes: value,
      #                        style: {border: {width: 0.5}, margin: [0, 0, 5]}) do |container|
      #       container.text("Text", width: 50, background_color: 'hp-blue-light')
      #       container.box(width: 30, height: 30, style: {background_color: 'hp-blue'})
      #       container.text("Overridden", background_color: 'hp-blue-light', valign: :center)
      #     end
      #   end
      attr_reader :align_boxes

      # Specifies how the rows (when #direction is :row) or columns (when #direction is :column) are
      # distributed inside the current region.
      #
      # The rows/columns are justified inside the current region using the set or available
      # height/width of the container.
      #
      # The values :start (the default), :end, :center, :space_between, :space_around and
      # :space_evenly work like for #justify_boxes but with rows/columns instead of
      # boxes. Additionally, the following value is supported:
      #
      # :stretch::
      #     The free space is distributed evenly to the rows/columns, making them larger. Combine
      #     this with an #align_boxes value of :stretch to actually stretch the boxes themselves.
      #
      # Example:
      #
      #   #>pdf-composer100
      #   colors = ['hp-blue-dark', 'hp-blue', 'hp-blue-light']
      #   composer.column(columns: 7, gaps: 2) do |column|
      #     [:start, :end, :center, :space_between, :space_around, :space_evenly,
      #      :stretch].each do |value|
      #       column.container(direction: :row, justify_lines: value, align_boxes: :stretch,
      #                        height: 80, style: {border: {width: 0.5}}) do |container|
      #         6.times {|i| container.text("H", margin: 1, fill_color: 'white',
      #                                     background_color: colors[i % 3]) }
      #       end
      #     end
      #   end
      attr_reader :justify_lines

      # The gap between two rows (also see #column_gap).
      #
      # When #direction is :row, this is the gap between the rows. When #direction is :column, it is
      # the gap between the boxes of a column.
      #
      # Example:
      #
      #   #>pdf-composer100
      #   colors = ['hp-blue-dark', 'hp-blue', 'hp-blue-light']
      #   composer.container(direction: :row, column_gap: 10) do |outer|
      #     outer.container(direction: :row, row_gap: 5, width: 70,
      #                     style: {border: {width: 0.5}}) do |container|
      #       9.times do |index|
      #         container.box(width: 20, height: 10 + 5 * (index % 3),
      #                       style: {background_color: colors[index % 3]})
      #       end
      #     end
      #     outer.container(direction: :column, row_gap: 5,
      #                     style: {border: {width: 0.5}}) do |container|
      #       9.times do |index|
      #         container.box(width: 10 + 5 * (index % 3), height: 20,
      #                       style: {background_color: colors[index % 3]})
      #       end
      #     end
      #   end
      attr_reader :row_gap

      # The gap between two columns (also see #row_gap).
      #
      # When #direction is :row, this is the gap between the boxes of a row. When #direction is
      # :column, it is the gap between the columns.
      #
      # Example:
      #
      #   #>pdf-composer100
      #   colors = ['hp-blue-dark', 'hp-blue', 'hp-blue-light']
      #   composer.container(direction: :row, column_gap: 10) do |outer|
      #     outer.container(direction: :row, column_gap: 5, width: 80,
      #                     style: {border: {width: 0.5}}) do |container|
      #       9.times do |index|
      #         container.box(width: 20, height: 10 + 5 * (index % 3),
      #                       style: {background_color: colors[index % 3]})
      #       end
      #     end
      #     outer.container(direction: :column, column_gap: 5,
      #                     style: {border: {width: 0.5}}) do |container|
      #       9.times do |index|
      #         container.box(width: 10 + 5 * (index % 3), height: 20,
      #                       style: {background_color: colors[index % 3]})
      #       end
      #     end
      #   end
      attr_reader :column_gap

      # Creates a new container box, optionally accepting an array of child boxes.
      #
      # Example:
      #
      #   #>pdf-composer100
      #   composer.text("A paragraph here")
      #   composer.container(height: 40, style: {border: {width: 1}, padding: 5,
      #                                          align: :center}) do |container|
      #     container.text("Some", mask_mode: :fill_vertical)
      #     container.text("text", mask_mode: :fill_vertical, valign: :center)
      #     container.text("here", mask_mode: :fill_vertical, valign: :bottom)
      #   end
      #   composer.text("Another paragraph")
      def initialize(children: [], splitable: false, direction: nil, justify_boxes: :start,
                     align_boxes: :start, justify_lines: :start, row_gap: 0, column_gap: 0,
                     **kwargs)
        super(**kwargs)
        if direction && direction != :row && direction != :column
          raise HexaPDF::Error, "Invalid container direction value '#{direction}'"
        end
        @children = children
        @splitable = splitable
        @direction = direction
        @justify_boxes = justify_boxes
        @justify_lines = justify_lines
        @align_boxes = align_boxes
        @row_gap = row_gap
        @column_gap = column_gap
      end

      # Returns +true+ if no box was fitted into the container.
      def empty?
        super && (!@fit_results || @fit_results.empty?)
      end

      private

      # Fits the children into the container.
      def fit_content(_available_width, _available_height, frame)
        my_frame = frame.child_frame(frame.x + reserved_width_left,
                                     frame.y - @height + reserved_height_bottom,
                                     content_width, content_height, box: self)
        width, height = (@direction ? fit_in_lines(my_frame) : fit_normal(my_frame))

        if @remaining_boxes.empty? || (!@fit_results.empty? && @splitable)
          update_content_width { width }
          update_content_height { height }
          @remaining_boxes.empty? ? fit_result.success! : fit_result.overflow!
        end
      end

      # Fits the children into the given frame using a BoxFitter.
      #
      # Returns the width and height needed by the fitted children.
      def fit_normal(frame)
        box_fitter = BoxFitter.new([frame])
        children.each {|box| box_fitter.fit(box) }
        @fit_results = box_fitter.fit_results
        @remaining_boxes = box_fitter.remaining_boxes

        if @fit_results.empty?
          [0, 0]
        else
          result = @fit_results.max_by {|r| r.x + r.box.width }
          [result.x + result.box.width - frame.left,
           frame.bottom + frame.height - @fit_results.map(&:y).min]
        end
      end

      # Fits the children into rows (for #direction :row) or columns (for #direction :column) inside
      # the given frame.
      #
      # The "main" axis is the one along which the boxes of a row/column are placed, the "cross"
      # axis is the one along which the rows/columns are placed.
      #
      # Returns the width and height needed by the fitted children.
      def fit_in_lines(frame)
        main_size, cross_size = axis(frame.width, frame.height)
        box_gap, line_gap = axis(@column_gap, @row_gap)
        cross_offset = 0
        lines = []
        index = 0
        while index < @children.size
          boxes = []
          main_offset = line_cross_size = 0
          while (box = @children[index])
            main_start, main_end, cross_start, cross_end = line_margins(box)
            # Like with Frame#fit, the margins at the start of the container are ignored
            main_start = 0 if boxes.empty?
            cross_start = 0 if lines.empty?

            available_width, available_height = axis(main_size - main_offset - main_start,
                                                     cross_size - cross_offset - cross_start)
            x_offset, = axis(main_offset + main_start, cross_offset + cross_start)
            box_frame = frame.child_frame(frame.left + x_offset, frame.bottom,
                                          available_width, available_height)
            break unless box.fit(available_width, available_height, box_frame).success?

            box_main_size, box_cross_size = axis(box.width, box.height)
            boxes << [box, main_offset + main_start, [main_start, main_end, cross_start, cross_end]]
            main_offset += main_start + box_main_size + main_end + box_gap
            line_cross_size = [line_cross_size, cross_start + box_cross_size + cross_end].max
            index += 1
          end
          break if boxes.empty?
          # The margin at the end of a line is ignored
          last_margins = boxes.last[2]
          lines << [boxes, main_offset - box_gap - last_margins[1], cross_offset, line_cross_size]
          last_margins[1] = 0
          cross_offset += line_cross_size + line_gap
        end
        @remaining_boxes = children[index..]

        # Return early to avoid unnecessary calculations when the fit would fail anyway
        if !@splitable && !@remaining_boxes.empty?
          @fit_results = []
          return [0, 0]
        end

        # Calculating the sizes:
        # * The available sizes are only used if they are needed for justifying.
        # * The margins at the end of the container are ignored.
        main_initial, cross_initial = axis(@initial_width, @initial_height)
        if main_initial == 0 && @justify_boxes == :start
          main_size = lines.map {|_, length| length }.max || 0
        end
        cross_used = 0
        if (last_line = lines.last)
          last_line[3] = last_line[0].map do |entry_box, _, margins|
            margins[3] = 0
            margins[2] + axis(entry_box.width, entry_box.height)[1]
          end.max
          cross_used = last_line[2] + last_line[3]
        end
        cross_size = cross_used if cross_initial == 0 && @justify_lines == :start

        cross_free = cross_size - cross_used
        if @justify_lines == :stretch
          cross_start = cross_gap = 0
          extra = cross_free / lines.size.to_f
        else
          cross_start, cross_gap = distribute_space(@justify_lines, cross_free, lines.size)
          extra = 0
        end

        @fit_results = []
        lines.each_with_index do |(boxes, length, line_cross_offset, line_cross_size), line_index|
          align_boxes_in_line(frame, main_size, boxes, length,
                              cross_start + line_cross_offset + (cross_gap + extra) * line_index,
                              line_cross_size + extra)
        end

        axis(main_size, cross_size)
      end

      # Returns the given values as [main, cross] values if they are [horizontal, vertical]
      # values, or vice versa, i.e. swaps them if #direction is :column.
      def axis(horizontal, vertical)
        @direction == :row ? [horizontal, vertical] : [vertical, horizontal]
      end

      # The margins used for boxes without margins.
      NO_MARGINS = [0, 0, 0, 0].freeze # :nodoc:

      # Returns the margins of the given box as array [main_start, main_end, cross_start,
      # cross_end], i.e. the margins before and after the box along the main and the cross axis.
      def line_margins(box)
        return NO_MARGINS unless box.style.margin?
        margin = box.style.margin
        if @direction == :row
          [margin.left, margin.right, margin.top, margin.bottom]
        else
          [margin.top, margin.bottom, margin.left, margin.right]
        end
      end

      # Returns the offset of the first item and the additional gap between the items for
      # distributing the given +space+ between +count+ items according to the +distribution_kind+.
      def distribute_space(distribution_kind, space, count)
        return [0, 0] if count == 0
        case distribution_kind
        when :start then [0, 0]
        when :end then [space, 0]
        when :center then [space / 2.0, 0]
        when :space_between then [0, count > 1 ? space / (count - 1.0) : 0]
        when :space_around then [space / count / 2.0, space / count.to_f]
        when :space_evenly then [space / (count + 1.0)] * 2
        else
          raise HexaPDF::Error, "Invalid container justification value #{distribution_kind}"
        end
      end

      # Mapping of 'align' and 'valign' values to the factor for distributing the free space.
      ALIGN_FACTOR = {left: 0, top: 0, start: 0, stretch: 0, center: 0.5, right: 1, bottom: 1,
                      end: 1}.freeze # :nodoc:

      # Aligns the boxes in a line using #justify_boxes along the main axis and #align_boxes or the
      # 'valign' (for rows) or 'align' (for columns) style property of the boxes along the cross
      # axis; stores the results in @fit_results.
      #
      # The +main_size+ is the size of the line along the main axis. The +boxes+ argument contains
      # arrays of the form [box, offset along the main axis, margins], +length+ is the size along
      # the main axis used by the boxes and +cross_offset+ and +cross_size+ are the offset and size
      # of the line along the cross axis.
      def align_boxes_in_line(frame, main_size, boxes, length, cross_offset, cross_size)
        start, gap = distribute_space(@justify_boxes, main_size - length, boxes.size)
        row = (@direction == :row)
        top = frame.bottom + frame.height
        boxes.each_with_index do |(box, main_offset, margins), index|
          main_start, main_end, cross_start, cross_end = margins
          align = if row
                    box.style.valign? ? box.style.valign : @align_boxes
                  else
                    box.style.align? ? box.style.align : @align_boxes
                  end
          if align == :stretch
            box_main_size, = axis(box.width, box.height)
            width, height = axis(box_main_size, cross_size - cross_start - cross_end)
            if (box.initial_width == 0 && !float_equal(box.width, width)) ||
               (box.initial_height == 0 && !float_equal(box.height, height))
              box.fit_with_size(width, height,
                                frame.child_frame(frame.left, frame.bottom, width, height))
            end
          end
          box_cross_size = row ? box.height : box.width
          factor = ALIGN_FACTOR.fetch(align) do
            raise HexaPDF::Error, "Invalid container align_boxes value #{@align_boxes}"
          end
          dx, dy = axis(start + main_offset + gap * index,
                        cross_offset + cross_start +
                        (cross_size - cross_start - box_cross_size - cross_end) * factor)
          if row
            ml, mr, mt, mb = main_start, main_end, cross_start, cross_end
          else
            ml, mr, mt, mb = cross_start, cross_end, main_start, main_end
          end
          result = box.fit_result
          result.x = frame.left + dx
          result.y = top - dy - box.height
          result.mask = Geom2D::Rectangle(result.x - ml, result.y - mb,
                                          box.width + ml + mr, box.height + mt + mb)
          @fit_results << result
        end
      end

      # Splits the content of the container box. This method is called from Box#split.
      def split_content
        box = create_split_box
        box.instance_variable_set(:@children, @remaining_boxes)
        [self, box]
      end

      # Draws the children onto the canvas at position [x, y].
      def draw_content(canvas, x, y)
        dx = x - @fit_x
        dy = y - @fit_y
        @fit_results.each {|result| result.draw(canvas, dx: dx, dy: dy) }
      end

    end

  end
end
