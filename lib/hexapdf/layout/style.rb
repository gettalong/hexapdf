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

require 'hexapdf/error'
require 'hexapdf/content/graphics_state'

module HexaPDF
  module Layout

    # A Style is a container for properties that describe the appearance of text or graphics.
    #
    # Each property except #font has a default value, so only the desired properties need to be
    # changed.
    #
    # Each property has three associated methods:
    #
    # property_name:: Getter method.
    # property_name(*args) and property_name=:: Setter method.
    # property_name?:: Tester method to see if a value has been set or if the default value has
    #                  already been used. The latter is only the case for default values that are
    #                  not simple values (symbols, integers, floats, +true+, +false+, +nil+).
    class Style

      # Defines how the distance between the baselines of two adjacent text lines is determined:
      #
      # :single::
      #     :proportional with value 1.
      #
      #       #>pdf-composer100
      #       composer.lorem_ipsum(sentences: 2, line_spacing: :single)
      #
      # :double::
      #     :proportional with value 2.
      #
      #       #>pdf-composer100
      #       composer.lorem_ipsum(sentences: 2, line_spacing: :double)
      #
      # :proportional::
      #     The y_min of the first line and the y_max of the second line are multiplied with the
      #     specified value, and the sum is used as baseline distance.
      #
      #       #>pdf-composer100
      #       composer.lorem_ipsum(sentences: 2, line_spacing: 1.5)
      #
      # :fixed::
      #     The distance between the baselines is set to the specified value.
      #
      #       #>pdf-composer100
      #       composer.lorem_ipsum(sentences: 2, line_spacing: {type: :fixed, value: 12.5})
      #
      # :leading::
      #     The distance between the baselines is set to the sum of the y_min of the first line, the
      #     y_max of the second line and the specified value.
      #
      #       #>pdf-composer100
      #       composer.lorem_ipsum(sentences: 2, line_spacing: {type: :leading, value: 2.5})
      class LineSpacing

        # The type of line spacing - see LineSpacing
        attr_reader :type

        # The value (needed for some types) - see LineSpacing
        attr_reader :value

        # Creates a new LineSpacing object for the given type which can be any valid line spacing
        # type or a LineSpacing object.
        def initialize(type:, value: 1)
          case type
          when :single
            @type = :proportional
            @value = 1
          when :double
            @type = :proportional
            @value = 2
          when :fixed, :proportional, :leading
            unless value.kind_of?(Numeric)
              raise ArgumentError, "Need a valid number for #{type} line spacing"
            end
            @type = type
            @value = value
          when LineSpacing
            @type = type.type
            @value = type.value
          when Integer, Float
            @type = :proportional
            @value = type
          else
            raise ArgumentError, "Invalid type #{type} for line spacing"
          end
        end

        # Returns the distance between the baselines of the two given Line objects.
        def baseline_distance(line1, line2)
          case type
          when :proportional then (line1.y_min.abs + line2.y_max) * value
          when :fixed then value
          when :leading then line1.y_min.abs + line2.y_max + value
          end
        end

        # Returns the gap between the two given Line objects, i.e. the distance between the y_min of
        # the first line and the y_max of the second line.
        def gap(line1, line2)
          case type
          when :proportional then (line1.y_min.abs + line2.y_max) * (value - 1)
          when :fixed then value - line1.y_min.abs - line2.y_max
          when :leading then value
          end
        end

      end

      # A Quad holds four values and allows them to be accessed by the names top, right, bottom and
      # left. Quads are normally used for holding values pertaining to boxes, like margins, paddings
      # or borders.
      class Quad

        # The value for top.
        attr_accessor :top

        # The value for bottom.
        attr_accessor :bottom

        # The value for left.
        attr_accessor :left

        # The value for right.
        attr_accessor :right

        # Creates a new Quad object. See #set for more information.
        def initialize(obj)
          set(obj)
        end

        # :call-seq:
        #   quad.set(value)     -> quad
        #   quad.set(array)     -> quad
        #   quad.set(hash)      -> quad
        #   quad.set(quad)      -> quad
        #
        # Sets all values of the quad and returns it.
        #
        # * If a single value is provided that is neither a Quad nor an array nor a hash, it is
        #   handled as if an array with one value was given.
        #
        # * If a Quad is provided, its values are used.
        #
        # * If an array is provided, it depends on the number of elements in it:
        #
        #   * One value: All attributes are set to the same value.
        #   * Two values: Top and bottom are set to the first value, left and right to the second
        #     value.
        #   * Three values: Top is set to the first, left and right to the second, and bottom to the
        #     third value.
        #   * Four or more values: Top is set to the first, right to the second, bottom to the third
        #     and left to the fourth value.
        #
        # * If a hash is provided, the keys +:top+, +:bottom+, +:left+ and +:right+ are used to set
        #   the respective value. All unspecified keys that have not been set before are set to 0.
        def set(obj)
          case obj
          when Quad
            @top = obj.top
            @bottom = obj.bottom
            @left = obj.left
            @right = obj.right
          when Array
            @top = obj[0]
            @bottom = obj[2] || obj[0]
            @left = obj[3] || obj[1] || obj[0]
            @right = obj[1] || obj[0]
          when Hash
            @top = obj[:top] || @top || 0
            @bottom = obj[:bottom] || @bottom || 0
            @left = obj[:left] || @left || 0
            @right = obj[:right] || @right || 0
          else
            @top = @bottom = @left = @right = obj
          end
          self
        end

        # Returns +true+ if the quad effectively contains only one value.
        def simple?
          @top == @bottom && @top == @left && @top == @right
        end

      end

      # A Corners object holds four values, one for each corner of a rectangular area: top_left,
      # top_right, bottom_right and bottom_left. It is used for specifying the radii of the corners
      # of a box, see Border#radius.
      #
      # Each value can either be a single number, specifying the same horizontal and vertical
      # radius, or an array with two numbers, specifying the horizontal and the vertical radius
      # (resulting in an elliptical corner).
      class Corners

        # The value for the top-left corner.
        attr_accessor :top_left

        # The value for the top-right corner.
        attr_accessor :top_right

        # The value for the bottom-right corner.
        attr_accessor :bottom_right

        # The value for the bottom-left corner.
        attr_accessor :bottom_left

        # Creates a new Corners object. See #set for more information.
        def initialize(obj)
          set(obj)
        end

        # :call-seq:
        #   corners.set(value)     -> corners
        #   corners.set(array)     -> corners
        #   corners.set(hash)      -> corners
        #   corners.set(corners)   -> corners
        #
        # Sets all values of the corners and returns +self+.
        #
        # * If a single value is provided that is neither a Corners object nor an array nor a hash,
        #   it is used for all corners.
        #
        # * If a Corners object is provided, its values are used.
        #
        # * If an array is provided, it depends on the number of elements in it:
        #
        #   * One value: All corners are set to the same value.
        #   * Two values: Top-left and bottom-right are set to the first value, top-right and
        #     bottom-left to the second value.
        #   * Three values: Top-left is set to the first, top-right/bottom-left to the second and
        #     bottom-right to the third value.
        #   * Four or more values: Top-left is set to the first, top-right to the second,
        #     bottom-right to the third and bottom-left to the fourth value.
        #
        # * If a hash is provided, the keys +:top_left+, +:top_right+, +:bottom_right+ and
        #   +:bottom_left+ are used to set the respective value. All unspecified keys that have not
        #   been set before are set to 0.
        def set(obj)
          case obj
          when Corners
            @top_left = obj.top_left
            @top_right = obj.top_right
            @bottom_right = obj.bottom_right
            @bottom_left = obj.bottom_left
          when Array
            @top_left = obj[0]
            @top_right = obj[1] || obj[0]
            @bottom_right = obj[2] || obj[0]
            @bottom_left = obj[3] || obj[1] || obj[0]
          when Hash
            @top_left = obj[:top_left] || @top_left || 0
            @top_right = obj[:top_right] || @top_right || 0
            @bottom_right = obj[:bottom_right] || @bottom_right || 0
            @bottom_left = obj[:bottom_left] || @bottom_left || 0
          else
            @top_left = @top_right = @bottom_right = @bottom_left = obj
          end
          self
        end

        # Returns +true+ if the corners effectively contain only one value.
        def simple?
          @top_left == @top_right && @top_left == @bottom_right && @top_left == @bottom_left
        end

      end

      # Represents the border of a rectangular area.
      #
      # A border consists of four edges (top, right, bottom and left) whose #width, #color and
      # #style can be set independently, and four corners whose #radius can be set independently.
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("Some text here", padding: 5, border: {
      #                   width: [6, 3], color: ["hp-blue", "hp-orange"],
      #                   style: [:solid, :dashed], radius: 10})
      class Border

        # The widths of each edge. See Quad.
        #
        # An edge with a width of zero is not drawn. If all edges have a width of zero, there is no
        # border at all (see #none?).
        #
        # Examples:
        #
        #   #>pdf-composer100
        #   [5, [10, 2], [1, 2, 6, 10], [0, 0, 5, 0]].each do |width|
        #     composer.box(:base, width: 30, height: 30,
        #                  style: {position: :float, margin: [0, 10, 10, 0], border: {width: width}})
        #   end
        attr_reader :width

        # The colors of each edge. See Quad.
        #
        # See: HexaPDF::Content::ColorSpace.device_color_from_specification
        #
        # Examples:
        #
        #   #>pdf-composer100
        #   ["hp-blue", ["hp-blue", "hp-orange"],
        #   ["hp-blue", "hp-orange", "hp-teal", "hp-gray"]].each do |color|
        #     composer.box(:base, width: 30, height: 30,
        #                  style: {position: :float, margin: [0, 10, 10, 0],
        #                          border: {width: 5, color: color}})
        #   end
        attr_reader :color

        # The styles of each edge. See Quad.
        #
        # The following styles are available:
        #
        # :solid::
        #     A continuous line (the default).
        #
        # :dashed::
        #     Dashes with square ends. The length of the gaps between the dashes is adjusted so that
        #     full dashes are drawn in the corners.
        #
        # :dashed_round::
        #     Like :dashed but the dashes have round ends.
        #
        # :dotted::
        #     Round dots. The length of the gaps between the dots is adjusted so that dots are drawn
        #     in the corners.
        #
        # If the border has rounded corners, the dashes and dots follow the rounded edges. In case
        # all edges have the same width, color and style, the dashes or dots are evenly distributed
        # around the whole border.
        #
        # Examples:
        #
        #   #>pdf-composer100
        #   [:solid, :dashed, :dashed_round, :dotted].each do |style|
        #     composer.box(:base, width: 30, height: 30,
        #                  style: {position: :float, margin: [0, 10, 10, 0],
        #                          border: {width: 4, style: style}})
        #   end
        #   composer.box(:base, width: 30, height: 30,
        #                style: {position: :float, border: {width: 4, radius: 10,
        #                        style: [:solid, :dashed, :dashed_round, :dotted]}})
        attr_reader :style

        # The radii of each corner. See Corners.
        #
        # The radius of a corner is either a single number for a circular corner or an array with
        # the horizontal and the vertical radius for an elliptical corner. A radius of zero results
        # in a square corner.
        #
        # The radii specify the shape of the outer edge of the border. The radii of the inner edge
        # are reduced by the widths of the adjacent edges. If the sum of the radii of two adjacent
        # corners is larger than the length of the edge between them, all radii are scaled down
        # proportionally.
        #
        # Examples:
        #
        #   #>pdf-composer100
        #   [10, [20, 0], [0, 15, 30], [[30, 10]], 1000].each do |radius|
        #     composer.box(:base, width: 30, height: 30,
        #                  style: {position: :float, margin: [0, 10, 10, 0],
        #                          border: {width: 3, radius: radius}})
        #   end
        attr_reader :radius

        # Specifies whether the border should be drawn inside the provided rectangle (+false+,
        # default) or on it (+true+).
        #
        # If the border is drawn on the rectangle, the middle of each edge lies on the respective
        # side of the rectangle.
        #
        # Examples:
        #
        #   #>pdf-composer100
        #   [false, true].each do |draw_on_bounds|
        #     composer.box(:base, width: 40, height: 40,
        #                  style: {position: :float, margin: [5, 20, 5, 5],
        #                          background_color: "hp-blue-light",
        #                          border: {width: 6, color: "hp-blue-dark",
        #                                   draw_on_bounds: draw_on_bounds}})
        #   end
        attr_accessor :draw_on_bounds

        # Creates a new border style.
        #
        # The arguments +width+, +color+ and +style+ can be set to any value that a Quad can
        # process. The +radius+ argument can be set to any value that Corners can process.
        def initialize(width: 0, color: 0, style: :solid, radius: 0, draw_on_bounds: false)
          @width = Quad.new(width)
          @color = Quad.new(color)
          @style = Quad.new(style)
          @radius = Corners.new(radius)
          @draw_on_bounds = draw_on_bounds
        end

        # Duplicates a Border object's properties.
        def initialize_copy(other)
          super
          @width = @width.dup
          @color = @color.dup
          @style = @style.dup
          @radius = @radius.dup
        end

        # Returns +true+ if there is no border.
        def none?
          width.simple? && width.top == 0
        end

        # Returns +true+ if at least one corner of the border is rounded.
        def rounded?
          !(radius.simple? && radius.top_left == 0)
        end

        # Appends the path for the background of the rectangle (x, y, w, h) to the canvas and
        # returns the canvas.
        #
        # If the border has rounded corners, the path follows the rounded outer edge of the border
        # (or its middle if the border is drawn on the bounds) so that the background doesn't extend
        # outside the border. Otherwise the path is just the rectangle.
        def background_path(canvas, x, y, w, h)
          return canvas.rectangle(x, y, w, h) unless rounded?
          top, right, bottom, left = outset
          radii = inset_radii(corner_radii(w + left + right, h + top + bottom),
                              top, right, bottom, left)
          canvas.rectangle(x, y, w, h, radius: radii)
        end

        # Draws the border onto the canvas.
        #
        # Depending on #draw_on_bounds the border is drawn inside the rectangle (x, y, w, h) or on
        # it.
        def draw(canvas, x, y, w, h)
          return if none?

          if draw_on_bounds
            top, right, bottom, left = outset
            x -= left
            y -= bottom
            w += left + right
            h += top + bottom
          end

          canvas.save_graphics_state do
            if rounded?
              draw_rounded_border(canvas, x, y, w, h)
            elsif uniform?
              draw_simple_border(canvas, x, y, w, h)
            else
              draw_complex_border(canvas, x, y, w, h)
            end
          end
        end

        private

        # Returns +true+ if all edges have the same width, color and style.
        def uniform?
          width.simple? && color.simple? && style.simple?
        end

        # Returns the distances [top, right, bottom, left] by which the outer edge of the border
        # lies outside the rectangle given to #draw: half the edge widths if the border is drawn on
        # the bounds, otherwise zero.
        def outset
          if draw_on_bounds
            [width.top / 2.0, width.right / 2.0, width.bottom / 2.0, width.left / 2.0]
          else
            [0, 0, 0, 0]
          end
        end

        # Draws the border assuming that only one width, style and color are used.
        def draw_simple_border(canvas, x, y, w, h)
          offset = width.top / 2.0
          canvas.stroke_color(color.top).
            line_width(width.top).
            line_join_style(:miter).
            miter_limit(10).
            line_cap_style(line_cap_style(:top))

          if width.top > w || width.top > h
            canvas.rectangle(x, y, w, h).clip_path.end_path
          end
          if style.top == :solid
            canvas.line_dash_pattern(0).
              rectangle(x + offset, y + offset, w - 2 * offset, h - 2 * offset).stroke
          else
            canvas.line_dash_pattern(line_dash_pattern(:top, w)).
              line(x, y + h - offset, x + w, y + h - offset).
              line(x + w, y + offset, x, y + offset).stroke
            canvas.line_dash_pattern(line_dash_pattern(:right, h)).
              line(x + w - offset, y + h, x + w - offset, y).
              line(x + offset, y, x + offset, y + h).stroke
          end
        end

        # Draws a complex border, i.e. one where every edge is potentially differently styled.
        def draw_complex_border(canvas, x, y, w, h)
          left = x
          bottom = y
          right = left + w
          top = bottom + h
          inner_left = left + width.left
          inner_bottom = bottom + width.bottom
          inner_right = right - width.right
          inner_top = top - width.top

          if width.top > 0
            canvas.save_graphics_state do
              canvas.polyline(left, top, right, top, inner_right, inner_top,
                              inner_left, inner_top).
                clip_path.end_path
              canvas.stroke_color(color.top).
                line_width(width.top).
                line_cap_style(line_cap_style(:top)).
                line_dash_pattern(line_dash_pattern(:top, w)).
                line(left, top - width.top / 2.0, right, top - width.top / 2.0).stroke
            end
          end

          if width.right > 0
            canvas.save_graphics_state do
              canvas.polyline(right, top, right, bottom, inner_right, inner_bottom,
                              inner_right, inner_top).
                clip_path.end_path
              canvas.stroke_color(color.right).
                line_width(width.right).
                line_cap_style(line_cap_style(:right)).
                line_dash_pattern(line_dash_pattern(:right, h)).
                line(right - width.right / 2.0, top, right - width.right / 2.0, bottom).stroke
            end
          end

          if width.bottom > 0
            canvas.save_graphics_state do
              canvas.polyline(right, bottom, left, bottom, inner_left, inner_bottom,
                              inner_right, inner_bottom).
                clip_path.end_path
              canvas.stroke_color(color.bottom).
                line_width(width.bottom).
                line_cap_style(line_cap_style(:bottom)).
                line_dash_pattern(line_dash_pattern(:bottom, w)).
                line(right, bottom + width.bottom / 2.0, left, bottom + width.bottom / 2.0).stroke
            end
          end

          if width.left > 0
            canvas.save_graphics_state do
              canvas.polyline(left, bottom, left, top, inner_left, inner_top,
                              inner_left, inner_bottom).
                clip_path.end_path
              canvas.stroke_color(color.left).
                line_width(width.left).
                line_cap_style(line_cap_style(:left)).
                line_dash_pattern(line_dash_pattern(:left, h)).
                line(left + width.left / 2.0, bottom, left + width.left / 2.0, top).stroke
            end
          end
        end

        EDGES = [:top, :right, :bottom, :left].freeze # :nodoc:

        # Draws a border with rounded corners.
        #
        # * If all edges are solid and have the same color, the area between the outer and the inner
        #   edge is filled.
        #
        # * Otherwise the drawing is clipped to the border area. If all edges have the same width,
        #   color and style, a single rounded rectangle is stroked (see #stroke_rounded_border).
        #
        # * Otherwise each edge is drawn separately, additionally clipped to the part of the border
        #   belonging to the edge (see #split_points).
        def draw_rounded_border(canvas, x, y, w, h)
          radii = corner_radii(w, h)
          inner_radii = inset_radii(radii, width.top, width.right, width.bottom, width.left)

          if color.simple? && style.simple? && style.top == :solid
            canvas.fill_color(color.top)
            border_area_path(canvas, x, y, w, h, radii, inner_radii)
            canvas.fill(:even_odd)
            return
          end

          # Restrict drawing to the whole border area
          border_area_path(canvas, x, y, w, h, radii, inner_radii)
          canvas.clip_path(:even_odd).end_path
          if uniform? && width.top * 2 <= [w, h].min
            stroke_rounded_border(canvas, x, y, w, h, radii)
            return
          end

          outer = [[x, y + h], [x + w, y + h], [x + w, y], [x, y]]
          split = split_points(outer, inner_radii)
          EDGES.each_with_index do |edge, i|
            next if width.send(edge) <= 0
            j = (i + 1) % 4
            canvas.save_graphics_state do
              canvas.polygon(*outer[i], *outer[j], *split[j], *split[i]).clip_path.end_path
              if style.send(edge) == :solid
                canvas.fill_color(color.send(edge)).rectangle(x, y, w, h).fill
              else
                stroke_rounded_edge(canvas, i, x, y, w, h, radii)
              end
            end
          end
        end

        # Appends the path of the border area, i.e. the area between the outer and the inner edge,
        # to the canvas, to be filled or used for clipping with the even-odd rule.
        #
        # The outer and the inner edge coincide along an edge with zero width. Since renderers may
        # show coinciding path segments as thin lines, the canvas is clipped in this case to
        # rectangles covering only the edges with a non-zero width and the corners up to where the
        # outer and the inner arcs meet.
        def border_area_path(canvas, x, y, w, h, radii, inner_radii)
          top, right, bottom, left = width.top, width.right, width.bottom, width.left
          if top.zero? || right.zero? || bottom.zero? || left.zero?
            canvas.rectangle(x, y + h - top, w, top) if top > 0
            canvas.rectangle(x + w - right, y, right, h) if right > 0
            canvas.rectangle(x, y, w, bottom) if bottom > 0
            canvas.rectangle(x, y, left, h) if left > 0
            radii.each_with_index do |(rx, ry), i|
              left_side = i == 0 || i == 3
              top_side = i < 2
              dx = (left_side ? left : right)
              dy = (top_side ? top : bottom)
              next if dx == 0 && dy == 0
              cw = [rx, dx].max
              ch = [ry, dy].max
              canvas.rectangle(left_side ? x : x + w - cw, top_side ? y + h - ch : y, cw, ch)
            end
            canvas.clip_path.end_path
          end
          canvas.rectangle(x, y, w, h, radius: radii).
            rectangle(x + width.left, y + width.bottom, [w - width.left - width.right, 0].max,
                      [h - width.top - width.bottom, 0].max, radius: inner_radii)
        end

        # Returns for each of the given outer corner points (clockwise, starting with the top-left
        # one) the point which, together with the outer corner point, defines the line separating
        # the parts of the border belonging to the two adjacent edges.
        #
        # Like with #draw_complex_border the line goes from the outer corner point through the inner
        # corner point, i.e. its direction depends on the widths of the adjacent edges. If the inner
        # corner is square, the inner corner point is returned. Otherwise the line is extended to
        # the chord between the end points of the arc of the inner corner, so that the parts of the
        # border between the inner corner point and the arc are covered.
        def split_points(outer, inner_radii)
          outer.each_with_index.map do |(px, py), i|
            left_side = i == 0 || i == 3
            top_side = i < 2
            # Direction from the outer to the inner corner point
            dx = (left_side ? width.left : -width.right)
            dy = (top_side ? -width.top : width.bottom)
            rx, ry = inner_radii[i]
            next [px + dx, py + dy] if rx == 0 || (dx == 0 && dy == 0)
            # Move from the inner corner point along the line to the chord which lies inside the
            # inner arc
            t = 1 + 1 / (dx.abs / rx + dy.abs / ry)
            [px + t * dx, py + t * dy]
          end
        end

        # Strokes the edge with the given index into EDGES of a border with rounded corners along
        # the middle of the edge.
        #
        # The stroked path contains the whole arcs of the corners at the start and the end of the
        # edge, the parts belonging to the adjacent edges are clipped away (see #split_points). The
        # dash pattern is therefore adjusted for the part of the path between the split lines of the
        # two corners. For this the corner arcs are assumed to be split in the ratio of the widths
        # of the adjacent edges.
        def stroke_rounded_edge(canvas, i, x, y, w, h, radii)
          edge = EDGES[i]
          edge_width = width.send(edge)
          offset = edge_width / 2.0
          radii = inset_radii(radii, offset, offset, offset, offset)
          left = x + offset
          bottom = y + offset
          right = x + w - offset
          top = y + h - offset

          # Corner arcs as [cx, cy, rx, ry, start_angle], drawn clockwise by 90 degrees
          arcs = [i, (i + 1) % 4].map do |k|
            rx, ry = radii[k]
            [(k == 0 || k == 3 ? left + rx : right - rx), (k < 2 ? top - ry : bottom + ry),
             rx, ry, 180 - 90 * k]
          end
          # Lengths of the parts of the corner arcs before and after the split lines
          widths = EDGES.map {|e| width.send(e) }
          start_length, end_length = arcs.map {|_, _, rx, ry| quarter_ellipse_length(rx, ry) }
          start_before = start_length * widths[i - 1] / (widths[i - 1] + edge_width)
          start_after = start_length - start_before
          end_before = end_length * edge_width / (edge_width + widths[(i + 1) % 4])
          straight_part = if i.even?
                            right - left - arcs[0][2] - arcs[1][2]
                          else
                            top - bottom - arcs[0][3] - arcs[1][3]
                          end
          # Dots are centered on the split lines of rounded corners, so that the halves drawn by the
          # adjacent edges form full dots regardless of the angle of the split line
          dot_insets = arcs.map {|arc| arc[2] == 0 ? offset : 0 }

          canvas.stroke_color(color.send(edge)).
            line_width(edge_width).
            line_cap_style(line_cap_style(edge)).
            line_dash_pattern(line_dash_pattern(edge, start_after + straight_part + end_before,
                                                start_before, dot_insets))
          arcs.each_with_index do |(cx, cy, rx, ry, start_angle), index|
            arc = if rx != 0
                    HexaPDF::Content::GraphicObject::Arc.configure(
                      cx: cx, cy: cy, a: rx, b: ry, start_angle: start_angle,
                      end_angle: start_angle - 90, clockwise: true
                    )
                  end
            point = (arc ? arc.start_point : [cx, cy])
            index == 0 ? canvas.move_to(*point) : canvas.line_to(*point)
            arc&.draw(canvas, move_to_start: false)
          end
          canvas.stroke
        end

        # Strokes a border with rounded corners whose edges all have the same width, color and style
        # as a single rounded rectangle along the middle of the border.
        #
        # The dash pattern is adjusted to the length of the whole path so that it repeats
        # seamlessly. A dash or dot is centered in the middle of the bottom-left corner where the
        # path starts and ends.
        def stroke_rounded_border(canvas, x, y, w, h, radii)
          border_width = width.top
          offset = border_width / 2.0
          radii = inset_radii(radii, offset, offset, offset, offset)
          middle_w = w - border_width
          middle_h = h - border_width
          length = radii.sum {|rx, ry| quarter_ellipse_length(rx, ry) - rx - ry } +
            2 * (middle_w + middle_h)
          # Length of the second half of the bottom-left arc which ends the path
          half_arc = quarter_ellipse_length(*radii[3]) / 2

          canvas.stroke_color(color.top).
            line_width(border_width).
            line_join_style(:miter).
            miter_limit(10).
            line_cap_style(line_cap_style(:top)).
            line_dash_pattern(closed_line_dash_pattern(length, half_arc)).
            rectangle(x + offset, y + offset, middle_w, middle_h, radius: radii).
            stroke
        end

        # Returns the line dash pattern for a closed path of the given +length+, for borders whose
        # edges all have the same width and style.
        #
        # The pattern repeats seamlessly along the path and a dash or dot is centered at the
        # distance +offset+ before the end of the path.
        def closed_line_dash_pattern(length, offset)
          w = width.top
          if style.top == :dotted
            gap = length / [(length / (w * 2)).ceil, 1].max
            HexaPDF::Content::LineDashPattern.new([0, gap], offset % gap)
          else
            period = length / [(length / (w * 3)).floor, 1].max
            HexaPDF::Content::LineDashPattern.new([w, period - w], (w * 0.5 + offset) % period)
          end
        end

        # Returns the approximate length of a quarter of the ellipse with the radii rx and ry, using
        # Ramanujan's approximation of the perimeter of an ellipse.
        def quarter_ellipse_length(rx, ry)
          Math::PI / 4 * (3 * (rx + ry) - Math.sqrt((3 * rx + ry) * (rx + 3 * ry)))
        end

        # Returns the radii of the corners as array [top_left, top_right, bottom_right, bottom_left]
        # where each entry is an array [horizontal_radius, vertical_radius].
        #
        # The radii are scaled down if they don't fit into a rectangle of the given width and
        # height.
        def corner_radii(w, h)
          corners = [radius.top_left, radius.top_right, radius.bottom_right, radius.bottom_left]
          radii = corners.map do |r|
            # Like Canvas#rectangle: a number or an array with one or two values
            rx, ry = Array(r).values_at(0, -1)
            [[rx.to_f, 0.0].max, [ry.to_f, 0.0].max]
          end
          tl, tr, br, bl = radii
          factor = [1, w.to_f / (tl[0] + tr[0]), w.to_f / (bl[0] + br[0]),
                    h.to_f / (tl[1] + bl[1]), h.to_f / (tr[1] + br[1])].select(&:finite?).min
          factor = 0 if factor < 0
          radii = radii.map {|rx, ry| [rx * factor, ry * factor] } if factor < 1
          square_degenerate_corners(radii)
        end

        # Returns the radii reduced by the given values for the edges.
        def inset_radii(radii, top, right, bottom, left)
          insets = [[left, top], [right, top], [right, bottom], [left, bottom]]
          square_degenerate_corners(radii.zip(insets).map do |(rx, ry), (dx, dy)|
            [[rx - dx, 0.0].max, [ry - dy, 0.0].max]
          end)
        end

        # Sets both radii of a corner to zero if one of them is zero since such a corner is square.
        def square_degenerate_corners(radii)
          radii.map {|rx, ry| rx == 0 || ry == 0 ? [0.0, 0.0] : [rx, ry] }
        end

        # Returns the line cap style for the given edge name.
        def line_cap_style(edge)
          case style.send(edge)
          when :solid then :butt
          when :dashed then :projecting_square
          when :dashed_round, :dotted then :round
          else
            raise ArgumentError, "Invalid border style specified: #{style.send(edge)}"
          end
        end

        # Returns the line dash pattern for the given edge name. The argument +length+ needs to
        # contain the length of the edge and +start+ the distance from the start of the stroked
        # path to the start of the edge.
        #
        # For dotted edges, +dot_insets+ specifies the distances of the first and last dot from the
        # start and end of the edge. By default the dots are inset by half the edge width so that
        # full dots appear in square corners.
        def line_dash_pattern(edge, length, start = 0, dot_insets = nil)
          case style.send(edge)
          when :solid
            0
          when :dashed, :dashed_round
            # Due to the used line cap styles, a dash of length w appears with a length of 2w. The
            # gap between dashes is nominally 3w but adjusted so that full dashes start and end in
            # the corners.
            w = width.send(edge)
            count = [(length.to_f / (w * 3)).floor, 1].max
            gap = [(length - w * (count + 2)).to_f, 0].max / count
            HexaPDF::Content::LineDashPattern.new([w, gap], (w * 0.5 + gap - start) % (w + gap))
          when :dotted
            # Adjust the gap so that the first and last dots are at the specified insets.
            w = width.send(edge)
            first, last = dot_insets || [w * 0.5, w * 0.5]
            gap = [(length - first - last).to_f / (length.to_f / (w * 2)).ceil, 1].max
            HexaPDF::Content::LineDashPattern.new([0, gap], (-first - start) % gap)
          end
        end

      end

      # Represents layers that can be drawn under or over a box.
      #
      # There are two ways to specify layers via #add:
      #
      # * Directly by providing a callable object.
      #
      # * By reference to a callable object or class in the 'style.layers_map' configuration option.
      #   The reference name is looked up in the configuration option using
      #   HexaPDF::Configuration#constantize. If the resulting object is a callable object, it is
      #   used; otherwise it is assumed that it is a class and an object is instantiated, passing in
      #   any options given on #add.
      #
      # The object resolved in this way needs to respond to #call(canvas, box) where +canvas+ is the
      # HexaPDF::Content::Canvas object on which it should be drawn and +box+ is a box-like object
      # (e.g. Box or TextFragment). The coordinate system is translated so that the origin is at the
      # bottom-left corner of the box during the drawing operations.
      class Layers

        # The array holding all raw layer definitions.
        attr_reader :layers

        # Creates a new Layers object populated with the given +layers+.
        def initialize(layers = nil)
          @layers = []
          layers&.each {|name, options| add(name, **(options || {})) }
        end

        # Duplicates the array holding the layers.
        def initialize_copy(other)
          super
          @layers = @layers.dup
        end

        # :call-seq:
        #   layers.add {|canvas, box| block}
        #   layers.add(name, **options)
        #
        # Adds a new layer object.
        #
        # The layer object can either be specified as a block or by reference to a configured layer
        # object in 'style.layers_map'. In this case +name+ is used as the reference and the options
        # are passed to the layer object if it needs initialization.
        def add(name = nil, **options, &block)
          if block_given? || name.kind_of?(Proc)
            @layers << (block || name)
          elsif name
            @layers << [name, options]
          else
            raise ArgumentError, "Layer object name or block missing"
          end
        end

        # Draws all layer objects onto the canvas at the position [x, y] for the given box.
        def draw(canvas, x, y, box)
          return if none?

          canvas.translate(x, y) do
            each(canvas.context.document.config) do |layer|
              canvas.save_graphics_state { layer.call(canvas, box) }
            end
          end
        end

        # Yields all layer objects. Objects that have been specified via a reference are first
        # resolved using the provided configuration object.
        def each(config) #:yield: layer
          @layers.each do |obj, options|
            obj = config.constantize('style.layers_map', obj) unless obj.respond_to?(:call)
            obj = obj.new(**options) unless obj.respond_to?(:call)
            yield(obj)
          end
        end

        # Returns +true+ if there are no layers defined.
        def none?
          @layers.empty?
        end

      end

      # The LinkLayer class provides support for linking to in-document or remote destinations for
      # Style objects using link annotations. Typical use cases would be linking to a (named)
      # destination on a different page or executing a URI action.
      #
      # See: PDF2.0 s12.5.6.5, Layers, HexaPDF::Type::Annotations::Link
      class LinkLayer

        # Creates a new LinkLayer object.
        #
        # The following arguments are allowed (note that only *one* of +dest+, +uri+, +file+ or
        # +action+ may be specified):
        #
        # +dest+::
        #   The destination array or a name of a named destination for in-document links. If neither
        #   +dest+, +uri+, +file+ nor +action+ is specified, it is assumed that the box has a custom
        #   property named 'link' which is used for the destination.
        #
        # +uri+::
        #   The URI to link to.
        #
        # +file+::
        #   The file that should be opened or, if it refers to an application, the application that
        #   should be launched. Can either be a string or a Filespec object. Also see:
        #   HexaPDF::Type::FileSpecification.
        #
        # +action+::
        #   The PDF action that should be executed.
        #
        # +border+::
        #   If set to +true+, a standard border is used. Also accepts an array that adheres to the
        #   rules for annotation borders.
        #
        # +border_color+::
        #   Defines the border color. Can be an array with 0 (transparent), 1 (grayscale), 3 (RGB)
        #   or 4 (CMYK) values.
        #
        # Examples:
        #   LinkLayer.new(dest: [page, :XYZ, nil, nil, nil], border: true)
        #   LinkLayer.new(uri: "https://my.example.com/path", border: [5 5 2])
        #   LinkLayer.new     # use 'link' custom box property for dest
        def initialize(dest: nil, uri: nil, file: nil, action: nil, border: false, border_color: nil)
          if dest && (uri || file || action) || uri && (file || action) || file && action
            raise ArgumentError, "Only one of dest, uri, file or action is allowed"
          end
          @dest = dest
          @action = if uri
                      {S: :URI, URI: uri}
                    elsif file
                      {S: :Launch, F: file, NewWindow: true}
                    elsif action
                      action
                    end
          @border = case border
                    when false then [0, 0, 0]
                    when true then nil
                    when Array then border
                    else raise ArgumentError, "Invalid value for border: #{border}"
                    end
          @border_color = border_color
        end

        # Creates the needed link annotation if possible, i.e. if the context of the canvas is a
        # page.
        def call(canvas, box)
          return unless canvas.context.type == :Page
          @dest = box.properties['link'] unless @dest || @action

          page = canvas.context
          matrix = canvas.graphics_state.ctm
          quad_points = [*matrix.evaluate(0, box.height), *matrix.evaluate(box.width, box.height),
                         *matrix.evaluate(0, 0), *matrix.evaluate(box.width, 0)]
          x_minmax = quad_points.values_at(0, 2, 4, 6).minmax
          y_minmax = quad_points.values_at(1, 3, 5, 7).minmax
          border_color = case @border_color
                         when [], nil
                           @border_color
                         else
                           canvas.color_from_specification(@border_color).components
                         end
          annot = {
            Subtype: :Link,
            Rect: [x_minmax[0], y_minmax[0], x_minmax[1], y_minmax[1]],
            QuadPoints: quad_points,
            Dest: @dest,
            A: @action,
            Border: @border,
            C: border_color,
          }
          (page[:Annots] ||= []) << page.document.add(annot)
        end

      end

      # :call-seq:
      #   Style.create(style)     -> style
      #   Style.create(properties_hash)   -> style
      #
      # Creates a Style object based on the +style+ argument and returns it:
      #
      # * If +style+ is already a Style object, it is just returned.
      #
      # * If +style+ is a hash, a new Style object with the style properties specified by the hash
      #   is created.
      #
      # * If +style+ is +nil+, a new Style object with only default values is created.
      def self.create(style)
        case style
        when self then style
        when Hash then new(**style)
        when nil then new
        else raise ArgumentError, "Invalid argument class #{style.class}"
        end
      end

      # Creates a new Style object.
      #
      # The +properties+ hash may be used to set the initial values of properties by using keys
      # equivalent to the property names.
      #
      # Example:
      #   Style.new(font_size: 15, text_align: :center, text_valign: center)
      def initialize(**properties)
        update(**properties)
        @scaled_item_widths = {}.compare_by_identity
      end

      # Duplicates the complex properties that can be modified, as well as the cache.
      def initialize_copy(other)
        super
        @scaled_item_widths = {}.compare_by_identity
        clear_cache

        @font_features = @font_features.dup if defined?(@font_features)
        @padding = @padding.dup if defined?(@padding)
        @margin = @margin.dup if defined?(@margin)
        @border = @border.dup if defined?(@border)
        @overlays = @overlays.dup if defined?(@overlays)
        @underlays = @underlays.dup if defined?(@underlays)
      end

      # :call-seq:
      #   style.update(**properties)    -> style
      #
      # Updates the style's properties using the key-value pairs specified by the +properties+ hash.
      #
      # Also see: #merge
      def update(**properties)
        properties.each {|key, value| send(key, value) }
        self
      end

      # Yields all set properties.
      def each_property # :yield: property, value
        return to_enum(__method__) unless block_given?
        instance_variables.each do |iv|
          (val = PROPERTIES[iv]) && yield(val, instance_variable_get(iv))
        end
      end

      # :call-seq:
      #   style.merge(other_style)   -> style
      #
      # Merges the set properties of the +other_style+ object into this one.
      #
      # Note that merging is done on a per-property basis. So if a complex property is set on
      # +other_style+ and also on +self+, the +other_style+ value completely overwrites the one from
      # +self+.
      #
      # Also see: #update
      def merge(other)
        other.each_property {|property, value| send(property, value) }
        self
      end

      ##
      # :method: font
      # :call-seq:
      #   font(name = nil)
      #
      # The font to be used, must be set to a valid font wrapper object before it can be used.
      #
      # HexaPDF::Document::Layout handles this property, together with #font_bold and #font_italic,
      # specially in that it resolves a set string or array to a font wrapper object before doing
      # anything else with the style object.
      #
      # This is the only style property without a default value!
      #
      # See: HexaPDF::Content::Canvas#font
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("Helvetica", font: composer.document.fonts.add("Helvetica"))
      #   composer.text("Courier", font: "Courier")
      #
      #   helvetica_bold = composer.document.fonts.add("Helvetica", variant: :bold)
      #   composer.text("Helvetica Bold", font: helvetica_bold)
      #   composer.text("Courier Bold", font: "Courier bold")
      #   composer.text("Courier Bold also", font: ["Courier", variant: :bold])

      ##
      # :method: font_bold
      # :call-seq:
      #   font_bold(bold = false)
      #
      # Specifies whether the bold variant of the font is used.
      #
      # Note that this property only has an effect if #font is not already set to a font wrapper
      # object and if it is set explicitly (i.e. #font_bold? returns +true+).
      #
      # See #font, #font_italic
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("Helvetica bold", font: "Helvetica", font_bold: true)
      #
      #   helvetica_bold = composer.document.fonts.add("Helvetica", variant: :bold)
      #   composer.text("Helvetica bold", font: helvetica_bold, font_bold: false)
      #   composer.text("Helvetica", font: ["Helvetica", {variant: :bold}], font_bold: false)

      ##
      # :method: font_italic
      # :call-seq:
      #   font_italic(bold = false)
      #
      # Specifies whether the italic variant of the font is used.
      #
      # Note that this property only has an effect if #font is not already set to a font wrapper
      # object and if it is set explicitly (i.e. #font_italic? returns +true+).
      #
      # See #font, #font_bold.
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("Helvetica italic", font: "Helvetica", font_italic: true)
      #
      #   helvetica_bold = composer.document.fonts.add("Helvetica", variant: :italic)
      #   composer.text("Helvetica italic", font: helvetica_bold, font_italic: false)
      #   composer.text("Helvetica", font: ["Helvetica", {variant: :italic}], font_italic: false)

      ##
      # :method: font_size
      # :call-seq:
      #   font_size(size = nil)
      #
      # The font size, defaults to 10.
      #
      # See: HexaPDF::Content::Canvas#font_size
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("Default size")
      #   composer.text("Larger size", font_size: 20)

      ##
      # :method: line_height
      # :call-seq:
      #   line_height(size = nil)
      #
      # The font size used for line height calculations, default is +nil+ meaning it defaults to
      # #font_size.
      #
      # This value should never be smaller than the font size since this would lead to overlapping
      # text.
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("Line 1")
      #   composer.text("Larger line height", line_height: 30)
      #   composer.text("Line 3")

      ##
      # :method: character_spacing
      # :call-seq:
      #   character_spacing(amount = nil)
      #
      # The character spacing, defaults to 0 (i.e. no additional character spacing).
      #
      # See: HexaPDF::Content::Canvas#character_spacing
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("More spacing between characters", character_spacing: 1)

      ##
      # :method: word_spacing
      # :call-seq:
      #   word_spacing(amount = nil)
      #
      # The word spacing, defaults to 0 (i.e. no additional word spacing).
      #
      # See: HexaPDF::Content::Canvas#word_spacing
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("More word spacing", word_spacing: 20)

      ##
      # :method: horizontal_scaling
      # :call-seq:
      #   horizontal_scaling(percent = nil)
      #
      # The horizontal scaling, defaults to 100 (in percent, i.e. normal scaling).
      #
      # See: HexaPDF::Content::Canvas#horizontal_scaling
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("Horizontal scaling", horizontal_scaling: 150)

      ##
      # :method: text_rise
      # :call-seq:
      #   text_rise(amount = nil)
      #
      # The text rise, i.e. the vertical offset from the baseline, defaults to 0.
      #
      # See: HexaPDF::Content::Canvas#text_rise
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.formatted_text(["Normal", {text: "Up in the air", text_rise: 5}])

      ##
      # :method: font_features
      # :call-seq:
      #   font_features(features = nil)
      #
      # The font features (e.g. kerning, ligatures, ...) that should be applied by the shaping
      # engine, defaults to the empty hash {} (i.e. no font features are applied).
      #
      # Each feature can either be activated using +true+ as value, deactivated using +false+ as
      # value or set to a specific mode using an integer. What is actually supported depends on the
      # used shaping engine.
      #
      # See: #shaping_engine
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.style(:base, font: ["Times", custom_encoding: true], font_size: 30)
      #   composer.text("Test flight")
      #   composer.text("Test flight", font_features: {kern: true, liga: false})

      ##
      # :method: font_script
      # :call-seq:
      #   font_script(script = nil)
      #
      # The script in which the text is written, defaults to +nil+.
      #
      # This is used by the shaping engine to select the correct shaping implementation. If not set,
      # the script is guessed from the text.
      #
      # See: #shaping_engine

      ##
      # :method: language
      # :call-seq:
      #   language(lang = nil)
      #
      # The language in which the text is written, defaults to +nil+.
      #
      # This is used, for example, by the shaping engine to correctly shape the text.
      #
      # See: #shaping_engine

      ##
      # :method: direction
      # :call-seq:
      #   direction(dir = nil)
      #
      # The direction of text, defaults to +:ltr+ (possible values are +:ltr+ and +:rtl+).
      #
      # This is used by the shaping engine to correctly shape the text.
      #
      # See: #shaping_engine

      ##
      # :method: shaping_engine
      # :call-seq:
      #   shaping_engine(engine = nil)
      #
      # The shaping engine that should be used, defaults to +:internal+. The other possible value is
      # +:harfbuzz+.
      #
      # When set to +:harfbuzz+, the Rubygem +harfbuzz-ruby+ needs to be installed. If it is not
      # available, HexaPDF will raise an error.
      #
      # See: HexaPDF::Layout::TextShaper for details.
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.style(:base, font: 'Inter')
      #   composer.text("Incoming WAVE!")
      #   composer.formatted_text(["Incoming WAVE!",
      #                            {text: " Take Cover!", font_features: {ss06: true}}],
      #                            shaping_engine: :harfbuzz)

      ##
      # :method: text_rendering_mode
      # :call-seq:
      #   text_rendering_mode(mode = nil)
      #
      # The text rendering mode, i.e. whether text should be filled, stroked, clipped, invisible or
      # a combination thereof, defaults to :fill. The returned value is always a normalized text
      # rendering mode value.
      #
      # See: HexaPDF::Content::Canvas#text_rendering_mode
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("Test flight", font_size: 40, text_rendering_mode: :stroke)

      ##
      # :method: subscript
      # :call-seq:
      #   subscript(enable = false)
      #
      # Render the text as subscript, i.e. lower and in a smaller font size; defaults to false.
      #
      # If superscript is set, it will be deactivated.
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.formatted_text(["Some ", {text: "subscript text", subscript: true}])

      ##
      # :method: superscript
      # :call-seq:
      #   superscript(enable = false)
      #
      # Render the text as superscript, i.e. higher and in a smaller font size; defaults to false.
      #
      # If subscript is set, it will be deactivated.
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.formatted_text(["Some ", {text: "superscript text", superscript: true}])

      ##
      # :method: underline
      # :call-seq:
      #   underline(enable = false)
      #
      # Renders a line underneath the text; defaults to false.
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("Underlined text", underline: true)

      ##
      # :method: strikeout
      # :call-seq:
      #   strikeout(enable = false)
      #
      # Renders a line through the text; defaults to false.
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("Strikeout text", strikeout: true)

      ##
      # :method: fill_color
      # :call-seq:
      #   fill_color(color = nil)
      #
      # The color used for filling (e.g. text), defaults to black.
      #
      # See: HexaPDF::Content::ColorSpace.device_color_from_specification
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("This is some red text", fill_color: "red")

      ##
      # :method: fill_alpha
      # :call-seq:
      #   fill_alpha(alpha = nil)
      #
      # The alpha value applied to filling operations (e.g. text), defaults to 1 (i.e. 100%
      # opaque).
      #
      # See: HexaPDF::Content::Canvas#opacity
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("This is some semi-transparent text", fill_alpha: 0.5)

      ##
      # :method: stroke_color
      # :call-seq:
      #   stroke_color(color = nil)
      #
      # The color used for stroking (e.g. text outlines), defaults to black.
      #
      # See: HexaPDF::Content::ColorSpace.device_color_from_specification
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("Stroked text", font_size: 40, stroke_color: "red",
      #                 text_rendering_mode: :stroke)

      ##
      # :method: stroke_alpha
      # :call-seq:
      #   stroke_alpha(alpha = nil)
      #
      # The alpha value applied to stroking operations (e.g. text outlines), defaults to 1 (i.e.
      # 100% opaque).
      #
      # See: HexaPDF::Content::Canvas#opacity
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("Stroked text", font_size: 40, stroke_alpha: 0.5,
      #                 text_rendering_mode: :stroke)

      ##
      # :method: stroke_width
      # :call-seq:
      #   stroke_width(width = nil)
      #
      # The line width used for stroking operations (e.g. text outlines), defaults to 1.
      #
      # See: HexaPDF::Content::Canvas#line_width
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("Stroked text", font_size: 40, stroke_width: 2,
      #                 text_rendering_mode: :stroke)

      ##
      # :method: stroke_cap_style
      # :call-seq:
      #   stroke_cap_style(style = nil)
      #
      # The line cap style used for stroking operations (e.g. text outlines), defaults to :butt. The
      # returned value is always a normalized line cap style value.
      #
      # See: HexaPDF::Content::Canvas#line_cap_style
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("Stroked text", font_size: 40, stroke_cap_style: :round,
      #                 text_rendering_mode: :stroke)

      ##
      # :method: stroke_join_style
      # :call-seq:
      #   stroke_join_style(style = nil)
      #
      # The line join style used for stroking operations (e.g. text outlines), defaults to :miter.
      # The returned value is always a normalized line join style value.
      #
      # See: HexaPDF::Content::Canvas#line_join_style
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("Stroked text", font_size: 40, stroke_join_style: :bevel,
      #                 text_rendering_mode: :stroke)

      ##
      # :method: stroke_miter_limit
      # :call-seq:
      #   stroke_miter_limit(limit = nil)
      #
      # The miter limit used for stroking operations (e.g. text outlines) when #stroke_join_style is
      # :miter, defaults to 10.0.
      #
      # See: HexaPDF::Content::Canvas#miter_limit
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("Stroked text", font_size: 40, stroke_join_style: :bevel,
      #                 stroke_miter_limit: 1, text_rendering_mode: :stroke)

      ##
      # :method: stroke_dash_pattern
      # :call-seq:
      #   stroke_dash_pattern(pattern = nil)
      #
      # The line dash pattern used for stroking operations (e.g. text outlines), defaults to a solid
      # line.
      #
      # See: HexaPDF::Content::Canvas#line_dash_pattern
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("Stroked text", font_size: 40, stroke_dash_pattern: [4, 2],
      #                 text_rendering_mode: :stroke)

      ##
      # :method: text_align
      # :call-seq:
      #   text_align(direction = nil)
      #
      # The horizontal alignment of text, defaults to :left.
      #
      # Possible values:
      #
      # :left::    Left-align the text, i.e. the right side is ragged.
      # :center::  Center the text horizontally.
      # :right::   Right-align the text, i.e. the left side is ragged.
      # :justify:: Justify the text, except for those lines that end in a hard line break.
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   text = "Lorem ipsum dolor sit amet. " * 2
      #   composer.style(:base, border: {width: 1})
      #   composer.text(text, text_align: :left)
      #   composer.text(text, text_align: :center)
      #   composer.text(text, text_align: :right)
      #   composer.text(text, text_align: :justify)

      ##
      # :method: text_valign
      # :call-seq:
      #   text_valign(direction = nil)
      #
      # The vertical alignment of items (normally text) inside a text box, defaults to :top.
      #
      # For :center and :bottom alignment the box will fill the whole available height. If this is
      # not wanted, an explicit height will need to be set for the box.
      #
      # This property is ignored when using position :flow for a text box.
      #
      # Possible values:
      #
      # :top::    Vertically align the items to the top of the box.
      # :center:: Vertically align the items in the center of the box.
      # :bottom:: Vertically align the items to the bottom of the box.
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.style(:base, border: {width: 1})
      #   composer.text("Top aligned", height: 20, text_valign: :top)
      #   composer.text("Center aligned", height: 20, text_valign: :center)
      #   composer.text("Bottom aligned", text_valign: :bottom)

      ##
      # :method: text_indent
      # :call-seq:
      #   text_indent(amount = nil)
      #
      # The indentation to be used for the first line of a sequence of text lines, defaults to 0.
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("This is some longer text that wraps around in two lines.",
      #                 text_indent: 10)

      ##
      # :method: line_spacing
      # :call-seq:
      #   line_spacing(type = nil, value = nil)
      #   line_spacing(type:, value: 1)
      #
      # The type of line spacing to be used for text lines, defaults to type :single.
      #
      # This method can set the line spacing in two ways:
      #
      # * Using the positional, mandatory argument +type+ and the optional +value+.
      # * Or a hash with the keys +type+ and +value+.
      #
      # Note that the last line has no additional spacing after it by default. Set #last_line_gap
      # for adding such a spacing.
      #
      # See Style::LineSpacing for supported types of line spacing.
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("This is some longer text that wraps around in two lines.",
      #                 line_spacing: 1.5)
      #   composer.text("This is some longer text that wraps around in two lines.",
      #                 line_spacing: :double)
      #   composer.text("This is some longer text that wraps around in two lines.",
      #                 line_spacing: {type: :proportional, value: 1.2})

      ##
      # :method: last_line_gap
      # :call-seq:
      #   last_line_gap(enable = false)
      #
      # Add an appropriately sized gap after the last line of text if enabled, defaults to false.
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("This is some longer text that wraps around in two lines.",
      #                 line_spacing: 1.5, last_line_gap: true)
      #   composer.text("There is spacing above this line due to last_line_gap.")

      ##
      # :method: fill_horizontal
      # :call-seq:
      #   fill_horizontal(factor = nil)
      #
      # If set to a positive number, it specifies that the content of the text item should be
      # repeated and appropriate spacing applied so that the remaining space of the line is
      # completely filled.
      #
      # If there are multiple text items with this property set for a single line, the remaining
      # space is split between those items using the set +factors+. For example, if item A has a
      # factor of 1 and item B a factor of 2, the remaining space will be split so that item
      # B will receive twice the space of A.
      #
      # Notes:
      #
      # * This property _must not_ be applied to inline boxes, it only works for text items.
      # * If the filling should be done with spaces, the non-breaking space character \u{00a0} has
      #   to be used.
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.formatted_text(["Left", {text: "\u{00a0}", fill_horizontal: 1},
      #                            "Right"])
      #   composer.formatted_text(["Typical table of contents entry",
      #                            {text: ".", fill_horizontal: 1}, "34"])
      #   composer.formatted_text(["Factor 1", {text: "\u{00a0}", fill_horizontal: 1},
      #                            "Factor 3", {text: "\u{00a0}", fill_horizontal: 3}, "End"])
      #   overlays = [proc {|c, b| c.line(0, b.height / 2.0, b.width, b.height / 2.0).stroke}]
      #   composer.formatted_text([{text: "\u{00a0}", fill_horizontal: 1, overlays: overlays},
      #                            'Centered',
      #                            {text: "\u{00a0}", fill_horizontal: 1, overlays: overlays}])

      ##
      # :method: background_color
      # :call-seq:
      #   background_color(color = nil)
      #
      # The color used for backgrounds, defaults to +nil+ (i.e. no background).
      #
      # See: HexaPDF::Content::ColorSpace.device_color_from_specification
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("Some text here", background_color: "lightgrey")

      ##
      # :method: background_alpha
      # :call-seq:
      #   background_alpha(alpha = nil)
      #
      # The alpha value applied to the background when it is colored, defaults to 1 (i.e. 100%
      # opaque).
      #
      # See: HexaPDF::Content::Canvas#opacity
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("Some text here", background_color: "red", background_alpha: 0.5)

      ##
      # :method: padding
      # :call-seq:
      #   padding(value = nil)
      #
      # The padding between the border and the contents, defaults to 0 for all four sides.
      #
      # See Style::Quad#set for information on how to set the values.
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("Some text here", padding: 10, border: {width: 1})

      ##
      # :method: margin
      # :call-seq:
      #   margin(value = nil)
      #
      # The margin around a box, defaults to 0 for all four sides.
      #
      # See Style::Quad#set for information on how to set the values.
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("Some text here", margin: [5, 10], position: :float,
      #                 border: {width: 1})
      #   composer.text("Text starts after floating box and continues below it, " \
      #                 "respecting the margin.", position: :flow)

      ##
      # :method: border
      # :call-seq:
      #   border(value = nil)
      #
      # The border around the contents, defaults to no border for all four sides.
      #
      # The value has to be a hash containing any of the keys :width, :color, :style and :radius.
      # The width, color and style of the border can be set independently for each side (see
      # Style::Quad#set). The radius can be set independently for each corner (see
      # Style::Corners#set). If the border has rounded corners, the background is also drawn with
      # the rounded corners.
      #
      # See Border for more details.
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("Some text here", padding: 5, margin: 5, border: {
      #                    width: [6, 3],
      #                    color: ["hp-teal", "hp-blue", "hp-orange"],
      #                    style: [:solid, :dashed],
      #                 })
      #
      #   #>pdf-composer100
      #   composer.text("Some text here", padding: 10, background_color: "hp-blue-light",
      #                 border: {width: [6, 3], color: "hp-blue-dark", radius: [20, [40, 10]]})

      ##
      # :method: overlays
      # :call-seq:
      #   overlays(layers = nil)
      #
      # A Style::Layers object containing all the layers that should be drawn over the box; defaults
      # to no layers being drawn.
      #
      # The +layers+ argument needs to be an array of layer objects. To define a layer either use a
      # callable object taking the canvas and the box as arguments; or use a pre-defined layer using
      # an array of the form [:layer_name, **options]. See Style::Layers for details.
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("Some text here", overlays: [
      #     lambda do |canvas, box|
      #       canvas.stroke_color("red").opacity(stroke_alpha: 0.5).
      #         line_width(5).line(0, 0, box.width, box.height).stroke
      #     end,
      #     [:link, uri: "https://hexapdf.gettalong.org"]
      #   ])

      ##
      # :method: underlays
      # :call-seq:
      #   underlays(layers = nil)
      #
      # A Style::Layers object containing all the layers that should be drawn under the box;
      # defaults to no layers being drawn.
      #
      # The +layers+ argument needs to be an array of layer objects. To define a layer either use a
      # callable object taking the canvas and the box as arguments; or use a pre-defined layer using
      # an array of the form [:layer_name, **options]. See Style::Layers for details.
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("Some text here", underlays: [
      #     lambda do |canvas, box|
      #       canvas.stroke_color("red").opacity(stroke_alpha: 0.5).
      #         line_width(5).line(0, 0, box.width, box.height).stroke
      #     end,
      #     [:link, uri: "https://hexapdf.gettalong.org"]
      #   ])

      ##
      # :method: position
      # :call-seq:
      #   position(value = nil)
      #
      # Specifies how a box should be positioned in a frame. Defaults to :default.
      #
      # The properties #align and #valign provide alignment information while #mask_mode defines how
      # the to-be-removed region should be constructed.
      #
      # Possible values:
      #
      # :default::
      #     Position the box at the current position. The exact horizontal and vertical position
      #     inside the current region is given via the #align and #valign style properties.
      #
      #     Examples:
      #
      #       #>pdf-composer100
      #       composer.box(:base, width: 40, height: 20,
      #                    style: {align: :right, border: {width: 1}})
      #       composer.box(:base, width: 40, height: 20,
      #                    style: {align: :center, valign: :center, border: {width: 1}})
      #
      # :float::
      #     This is the same as :default except that the used value for #mask_mode when it is set to
      #     :default is :box instead of :fill_frame_horizontal.
      #
      #     Examples:
      #
      #       #>pdf-composer100
      #       composer.box(:base, width: 40, height: 20,
      #                    style: {position: :float, border: {width: 1}})
      #       composer.box(:base, width: 40, height: 20,
      #                    style: {position: :float, border: {color: "hp-blue", width: 1}})
      #
      # :flow::
      #     Flows the content of the box inside the frame around objects.
      #
      #     A box needs to indicate whether it supports this value by implementing the
      #     #supports_position_flow? method and returning +true+ if it does or +false+ if it
      #     doesn't. If a box doesn't support this value, it is positioned as if the value :default
      #     was set.
      #
      #     Notes:
      #
      #     * The properties #align and #valign are not used with this value.
      #     * The rectangular area of the box is the rectangle containing all the flowed content.
      #       That rectangle is used for drawing the border, background and so on.
      #
      #     Examples:
      #
      #       #>pdf-composer100
      #       composer.box(:base, width: 40, height: 20,
      #                    style: {position: :float, border: {width: 1}})
      #       composer.lorem_ipsum(position: :flow)
      #
      # [x, y]::
      #     Position the box with the bottom-left corner at the given absolute position relative to
      #     the bottom-left corner of the frame.
      #
      #     Examples:
      #
      #       #>pdf-composer100
      #       composer.text('Absolute', position: [50, 50], border: {width: 1})
      #       draw_current_frame_shape("red")

      ##
      # :method: align
      # :call-seq:
      #   align(value = nil)
      #
      # Specifies the horizontal alignment of a box inside the current region. Defaults to :left.
      #
      # Possible values:
      #
      # :left:: Align the box to the left side of the current region.
      # :center:: Horizontally center the box in the current region.
      # :right:: Align the box to the right side of the current region.
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("Left", border: {width: 1})
      #   draw_current_frame_shape("hp-blue")
      #   composer.text("Center", align: :center, border: {width: 1})
      #   draw_current_frame_shape("hp-orange")
      #   composer.text("Right", align: :right, border: {width: 1})
      #   draw_current_frame_shape("hp-teal")

      ##
      # :method: valign
      # :call-seq:
      #   valign(value = nil)
      #
      # Specifies the vertical alignment of a box inside the current region. Defaults to :top.
      #
      # Possible values:
      #
      # :top:: Align the box to the top side of the current region.
      # :center:: Vertically center the box in the current region.
      # :bottom:: Align the box to the bottom side of the current region.
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("Top", mask_mode: :fill_vertical, border: {width: 1})
      #   composer.text("Center", valign: :center, mask_mode: :fill_vertical, border: {width: 1})
      #   composer.text("Bottom", valign: :bottom, border: {width: 1})

      ##
      # :method: mask_mode
      # :call-seq:
      #   mask_mode(value = nil)
      #
      # Specifies how the mask defining the to-be-removed region should be constructed. Defaults to
      # :default.
      #
      # Possible values:
      #
      # :default::
      #     The actually used value depends on the value of #position:
      #
      #     * For :default the used value is :fill_frame_horizontal.
      #     * For :float the used value is :box.
      #     * For :flow the used value is :fill_frame_horizontal.
      #     * For :absolute the used value is :box.
      #
      # :none::
      #     The mask covers nothing (useful for layering boxes over each other).
      #
      #     Examples:
      #
      #       #>pdf-composer100
      #       composer.text('Text on bottom', mask_mode: :none)
      #       composer.text('Text on top', fill_color: 'hp-blue')
      #
      # :box::
      #     The mask covers the box including the margin around the box.
      #
      #     Examples:
      #
      #       #>pdf-composer100
      #       composer.text('Box only mask', mask_mode: :box)
      #       draw_current_frame_shape('hp-blue')
      #       composer.text('Text to the right')
      #
      # :fill_horizontal::
      #     The mask covers the box including the margin around the box and the space to the left
      #     and right in the current region.
      #
      #     Examples:
      #
      #       #>pdf-composer100
      #       composer.text('Standard, whole horizontal space')
      #       draw_current_frame_shape('hp-blue')
      #       composer.text('Text underneath')
      #
      # :fill_frame_horizontal::
      #     The mask covers the box including the margin around the box, the space to the left and
      #     right in the frame and the space to the top of the current region.
      #
      #     Examples:
      #
      #       #>pdf-composer100
      #       composer.frame.remove_area(Geom2D::Rectangle(100, 50, 10, 50))
      #       composer.text('Mask covers frame horizontally', mask_mode: :fill_frame_horizontal)
      #       draw_current_frame_shape('hp-blue')
      #       composer.text('Text underneath')
      #
      # :fill_vertical::
      #     The mask covers the box including the margin around the box and the space to the top
      #     and bottom in the current region.
      #
      #     Examples:
      #
      #       #>pdf-composer100
      #       composer.text('Mask covers vertical space', mask_mode: :fill_vertical)
      #       draw_current_frame_shape('hp-blue')
      #       composer.text('Text to the right')
      #
      # :fill::
      #     The mask covers the current region completely.
      #
      #     Examples:
      #
      #       #>pdf-composer100
      #       composer.text('Mask covers everything', mask_mode: :fill)
      #       composer.text('On the next page')

      ##
      # :method: overflow
      # :call-seq:
      #   overflow(mode = nil)
      #
      # Specifies how overflowing boxes (e.g. the text of a box or the children of a container) with
      # a given initial height should be handled:
      #
      # Possible values:
      #
      # :error::    An error is raised (default).
      # :truncate:: Truncates the overflowing parts.
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.text("This is some longer text that does appear in two lines.")
      #   composer.text("This is some longer text that does not appear in two lines.",
      #                 height: 15, overflow: :truncate)

      ##
      # :method: box_options
      # :call-seq:
      #   box_options(**options)
      #
      # Contains initialization arguments for the box instance that is created with this
      # style. Together with the other style properties this allows the complete specification of a
      # box instance just via a Style instance.
      #
      # Note that this property is only used by the HexaPDF::Document::Layout methods when a box
      # instance is created. If a box instance is created directly, this property has no effect.
      #
      # Examples:
      #
      #   #>pdf-composer100
      #   composer.style(:my_list, box_options: {marker_type: :decimal, item_spacing: 15})
      #   composer.list(style: :my_list) do |list|
      #     list.text("This is some text.")
      #     list.text("This is some other text.")
      #   end

      # :nodoc:
      PROPERTIES = [
        [:font, "raise HexaPDF::Error, 'No font set'"],
        [:font_bold, false],
        [:font_italic, false],
        [:font_size, 10],
        [:line_height, nil],
        [:character_spacing, 0],
        [:word_spacing, 0],
        [:horizontal_scaling, 100],
        [:text_rise, 0],
        [:font_features, {}],
        [:font_script, nil],
        [:language, nil],
        [:direction, :ltr, {valid_values: [:ltr, :rtl]}],
        [:shaping_engine, :internal, {valid_values: [:internal, :harfbuzz]}],
        [:text_rendering_mode, "Content::TextRenderingMode::FILL",
         {setter: "Content::TextRenderingMode.normalize(value)"}],
        [:subscript, false,
         {setter: "value; superscript(false) if value && superscript? && superscript",
          valid_values: [true, false]}],
        [:superscript, false,
         {setter: "value; subscript(false) if value && subscript? && subscript",
          valid_values: [true, false]}],
        [:underline, false, {valid_values: [true, false]}],
        [:strikeout, false, {valid_values: [true, false]}],
        [:fill_color, "default_color"],
        [:fill_alpha, 1],
        [:stroke_color, "default_color"],
        [:stroke_alpha, 1],
        [:stroke_width, 1],
        [:stroke_cap_style, "Content::LineCapStyle::BUTT_CAP",
         {setter: "Content::LineCapStyle.normalize(value)"}],
        [:stroke_join_style, "Content::LineJoinStyle::MITER_JOIN",
         {setter: "Content::LineJoinStyle.normalize(value)"}],
        [:stroke_miter_limit, 10.0],
        [:stroke_dash_pattern, "Content::LineDashPattern.new",
         {setter: "Content::LineDashPattern.normalize(value, phase)", extra_args: ", phase = 0"}],
        [:text_align, :left, {valid_values: [:left, :center, :right, :justify]}],
        [:text_valign, :top, {valid_values: [:top, :center, :bottom]}],
        [:text_indent, 0],
        [:line_spacing, "LineSpacing.new(type: :single)",
         {setter: "LineSpacing.new(**(value.kind_of?(Symbol) || value.kind_of?(Numeric) || " \
           "value.kind_of?(LineSpacing) ? {type: value, value: extra_arg} : value))",
          extra_args: ", extra_arg = nil"}],
        [:last_line_gap, false, {valid_values: [true, false]}],
        [:fill_horizontal, nil],
        [:background_color, nil],
        [:background_alpha, 1],
        [:padding, "Quad.new(0)",
         {setter: "value.kind_of?(Hash) && @name ? @name.set(value) : Quad.new(value)"}],
        [:margin, "Quad.new(0)",
         {setter: "value.kind_of?(Hash) && @name ? @name.set(value) : Quad.new(value)"}],
        [:border, "Border.new", {setter: "Border.new(**value)"}],
        [:overlays, "Layers.new", {setter: "Layers.new(value)"}],
        [:underlays, "Layers.new", {setter: "Layers.new(value)"}],
        [:position, :default],
        [:align, :left, {valid_values: [:left, :center, :right]}],
        [:valign, :top, {valid_values: [:top, :center, :bottom]}],
        [:mask_mode, :default, {valid_values: [:default, :none, :box, :fill_horizontal,
                                               :fill_frame_horizontal, :fill_vertical, :fill]}],
        [:overflow, :error],
        [:box_options, {}],
      ].each do |name, default, options = {}|
        # Don't assign immutable default values in the getter so that it is possible to determine
        # whether they were explicitly set
        getter = case default
                 when String then "@#{name} ||= #{default}"
                 when Symbol, Numeric, true, false, nil then "@#{name} || #{default.inspect}"
                 else "@#{name} ||= #{default.inspect}"
                 end
        setter = options.delete(:setter) || "value"
        extra_args = options.delete(:extra_args) || ""
        valid_values = options.delete(:valid_values)
        raise ArgumentError, "Invalid keywords: #{options.keys.join(', ')}" unless options.empty?
        valid_values_const = "#{name}_valid_values".upcase
        const_set(valid_values_const, valid_values)
        module_eval(<<-EOF, __FILE__, __LINE__ + 1)
          def #{name}(value = (no_value_passed = true)#{extra_args})
            if no_value_passed
              #{getter}
            elsif #{valid_values_const} && !#{valid_values_const}.include?(value)
              raise ArgumentError, "\#{value.inspect} is not a valid #{name} value " \\
                "(\#{#{valid_values_const}.map(&:inspect).join(', ')})"
            else
              @#{name} = #{setter}
              self
            end
          end
          def #{name}?
            defined?(@#{name})
          end
        EOF
        alias_method("#{name}=", name)
      end.each_with_object({}) {|arr, hash| hash[:"@#{arr.first}"] = arr.first }

      ##
      # :method: text_segmentation_algorithm
      # :call-seq:
      #   text_segmentation_algorithm(algorithm = nil) {|items| block }
      #
      # The algorithm to use for text segmentation purposes, defaults to
      # TextLayouter::SimpleTextSegmentation.
      #
      # When setting the algorithm, either an object that responds to #call(items) or a block can be
      # used.

      ##
      # :method: text_line_wrapping_algorithm
      # :call-seq:
      #   text_line_wrapping_algorithm(algorithm = nil) {|items, width_block| block }
      #
      # The line wrapping algorithm that should be used, defaults to
      # TextLayouter::SimpleLineWrapping.
      #
      # When setting the algorithm, either an object that responds to #call or a block can be used.
      # See TextLayouter::SimpleLineWrapping#call for the needed method signature.

      [
        [:text_segmentation_algorithm, 'TextLayouter::SimpleTextSegmentation'],
        [:text_line_wrapping_algorithm, 'TextLayouter::SimpleLineWrapping'],
      ].each do |name, default|
        default = default.inspect unless default.kind_of?(String)
        module_eval(<<-EOF, __FILE__, __LINE__ + 1)
          def #{name}(value = (no_value_passed = true), &block)
            if no_value_passed && !block
              @#{name} ||= #{default}
            else
              @#{name} = (no_value_passed ? block : value)
              self
            end
          end
          def #{name}?
            defined?(@#{name})
          end
        EOF
        alias_method("#{name}=", name)
      end

      # The calculated text rise, taking superscript and subscript into account.
      def calculated_text_rise
        if superscript? && superscript
          text_rise + font_size * 0.33
        elsif subscript? && subscript
          text_rise - font_size * 0.20
        else
          text_rise
        end
      end

      # The calculated font size, taking superscript and subscript into account.
      def calculated_font_size
        ((superscript? && superscript) || (subscript? && subscript) ? 0.583 : 1) * font_size
      end

      # Returns the correct offset from the baseline for the underline.
      def calculated_underline_position
        calculated_text_rise +
          font.wrapped_font.underline_position * font.scaling_factor *
          font.pdf_object.glyph_scaling_factor * calculated_font_size -
          calculated_underline_thickness / 2.0
      end

      # Returns the correct thickness for the underline.
      def calculated_underline_thickness
        font.wrapped_font.underline_thickness * font.scaling_factor *
          font.pdf_object.glyph_scaling_factor * calculated_font_size
      end

      # Returns the correct offset from the baseline for the strikeout line.
      def calculated_strikeout_position
        calculated_text_rise +
          font.wrapped_font.strikeout_position * font.scaling_factor *
          font.pdf_object.glyph_scaling_factor * calculated_font_size -
          calculated_strikeout_thickness / 2.0
      end

      # Returns the correct thickness for the strikeout line.
      def calculated_strikeout_thickness
        font.wrapped_font.strikeout_thickness * font.scaling_factor *
          font.pdf_object.glyph_scaling_factor * calculated_font_size
      end

      # The font size scaled appropriately.
      def scaled_font_size
        @scaled_font_size ||= calculated_font_size * font.pdf_object.glyph_scaling_factor *
          scaled_horizontal_scaling
      end

      # The character spacing scaled appropriately.
      def scaled_character_spacing
        @scaled_character_spacing ||= character_spacing * scaled_horizontal_scaling
      end

      # The word spacing scaled appropriately.
      def scaled_word_spacing
        @scaled_word_spacing ||= word_spacing * scaled_horizontal_scaling
      end

      # The horizontal scaling scaled appropriately.
      def scaled_horizontal_scaling
        @scaled_horizontal_scaling ||= horizontal_scaling / 100.0
      end

      # The ascender of the font scaled appropriately.
      def scaled_font_ascender
        @scaled_font_ascender ||= font.wrapped_font.ascender * font.scaling_factor *
          font.pdf_object.glyph_scaling_factor * font_size
      end

      # The descender of the font scaled appropriately.
      def scaled_font_descender
        @scaled_font_descender ||= font.wrapped_font.descender * font.scaling_factor *
          font.pdf_object.glyph_scaling_factor * font_size
      end

      # The minimum y-coordinate, calculated using the scaled descender of the font and the line
      # height or font size.
      def scaled_y_min
        @scaled_y_min ||= scaled_font_descender * (line_height || font_size) / font_size.to_f +
          calculated_text_rise
      end

      # The maximum y-coordinate, calculated using the scaled ascender of the font and the line
      # height or font size.
      def scaled_y_max
        @scaled_y_max ||= scaled_font_ascender * (line_height || font_size) / font_size.to_f +
          calculated_text_rise
      end

      # Returns the width of the item scaled appropriately (by taking font size, character spacing,
      # word spacing and horizontal scaling into account).
      #
      # The item may be a (singleton) glyph object or an integer/float, i.e. items that can appear
      # inside a TextFragment.
      def scaled_item_width(item)
        @scaled_item_widths[item] ||=
          if item.kind_of?(Numeric)
            -item * scaled_font_size
          else
            item.width * scaled_font_size + scaled_character_spacing +
              (item.apply_word_spacing? ? scaled_word_spacing : 0)
          end
      end

      # Clears all cached values.
      #
      # This method needs to be called if the following style properties are changed and values were
      # already cached: font, font_size, character_spacing, word_spacing, horizontal_scaling,
      # ascender, descender.
      def clear_cache
        @scaled_font_size = @scaled_character_spacing = @scaled_word_spacing = nil
        @scaled_horizontal_scaling = @scaled_font_ascender = @scaled_font_descender = nil
        @scaled_y_min = @scaled_y_max = nil
        @scaled_item_widths.clear
      end

      private

      # Returns the default color for an empty PDF page, i.e. black.
      def default_color
        GlobalConfiguration.constantize('color_space.map', :DeviceGray).new.default_color
      end

    end

  end
end
