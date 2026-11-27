# -*- encoding: utf-8 -*-

require 'test_helper'
require 'hexapdf/document'
require 'hexapdf/layout/container_box'

describe HexaPDF::Layout::ContainerBox do
  before do
    @doc = HexaPDF::Document.new
    @frame = HexaPDF::Layout::Frame.new(0, 0, 100, 100)
  end

  def child_box(height: 0, width: 0, **style_properties)
    @doc.layout.box(height: height, width: width, style: style_properties)
  end

  def create_box(children, **kwargs)
    HexaPDF::Layout::ContainerBox.new(children: Array(children), **kwargs)
  end

  def check_box(box, width, height, fit_pos = nil)
    assert(box.fit(@frame.available_width, @frame.available_height, @frame).success?, "box didn't fit")
    assert_equal(width, box.width, "box width")
    assert_equal(height, box.height, "box height")
    if fit_pos
      fit_results = box.instance_variable_get(:@fit_results)
      assert_equal(fit_pos.size, fit_results.size)
      fit_pos.each_with_index do |(x, y), index|
        assert_equal(x, fit_results[index].x, "result[#{index}].x")
        assert_equal(y, fit_results[index].y, "result[#{index}].y")
      end
    end
  end

  describe "empty?" do
    it "is empty if nothing is fit yet" do
      assert(create_box([]).empty?)
    end

    it "is empty if no box fits" do
      box = create_box(@doc.layout.box(width: 110))
      box.fit(@frame.available_width, @frame.available_height, @frame)
      assert(box.empty?)
    end

    it "is not empty if at least one box fits" do
      box = create_box(@doc.layout.box(width: 50, height: 20))
      check_box(box, 50, 20)
      refute(box.empty?)
    end
  end

  describe "fit_content" do
    it "fits the children according to their mask_mode, valign, and align style properties" do
      box = create_box([child_box(height: 20),
                        child_box(height: 20, valign: :bottom, mask_mode: :fill_horizontal),
                        child_box(width: 20, align: :right, mask_mode: :fill_vertical)])
      check_box(box, 100, 100, [[0, 80], [0, 0], [80, 20]])
    end

    it "respects the initially set width/height as well as border/padding" do
      box = create_box(child_box(height: 20), height: 50, width: 40,
                       style: {padding: 2, border: {width: 3}})
      check_box(box, 40, 50, [[5, 75]])
    end

    it "uses the minimal width and height" do
      box = create_box([child_box(width: 40, height: 20), child_box(width: 60, height: 10),
                        child_box(width: 10, height: 30, mask_mode: :fill_vertical)],
                       style: {padding: [1, 2, 3, 4]})
      check_box(box, 66, 64, [[4, 79], [4, 69], [4, 39]])
    end

    it "only uses the minimal width/height if no width/height is set" do
      box = create_box([child_box(width: 40, height: 20)], width: 50, height: 30)
      check_box(box, 50, 30, [[0, 80]])
    end

    it "uses no width and height if there are no children" do
      box = create_box([])
      check_box(box, 0, 0)
      box = create_box([], style: {mask_mode: :box})
      check_box(box, 0, 0)
    end

    it "fails if splitting is not allowed and the content is too big" do
      box = create_box([child_box(height: 80), child_box(height: 30)])
      box.fit(@frame.available_width, @frame.available_height, @frame)
      assert(box.fit_result.failure?)
    end

    it "splits the box if splitting is allowed and the content is too big" do
      box = create_box([child_box(width: 30, height: 80), child_box(height: 30)], splitable: true)
      box.fit(@frame.available_width, @frame.available_height, @frame)
      assert(box.fit_result.overflow?)
      assert_equal(30, box.width)
      assert_equal(80, box.height)
    end
  end

  describe "direction" do
    it "fails for invalid values" do
      assert_raises(HexaPDF::Error) { create_box([], direction: :other) }
    end

    it "places the children in rows for the direction :row, using valign inside a row" do
      box = create_box([child_box(width: 20, height: 10, valign: :bottom),
                        child_box(width: 20, height: 20),
                        child_box(width: 30, height: 10, valign: :center),
                        child_box(width: 40, height: 30),
                        child_box(width: 20, height: 10, valign: :center)], direction: :row)
      check_box(box, 70, 50, [[0, 80], [20, 80], [40, 85],
                              [0, 50], [40, 60]])
    end

    it "places the children in columns for the direction :column, using align inside a column" do
      box = create_box([child_box(width: 20, height: 20, align: :right),
                        child_box(width: 40, height: 20),
                        child_box(width: 10, height: 20, align: :center),
                        child_box(width: 20, height: 20)],
                       direction: :column, height: 70)
      check_box(box, 60, 70, [[20, 80], [0, 60], [15, 40], [40, 80]])
    end

    it "uses the minimal width and height if they are not set" do
      children = [child_box(width: 20, height: 20), child_box(width: 40, height: 20)]
      check_box(create_box(children, direction: :column), 40, 40)
      check_box(create_box(children, direction: :row), 60, 20)
      check_box(create_box(children, direction: :row, width: 80, height: 30), 80, 30)
    end

    it "adds the margins between boxes and rows but ignores them at the container edges" do
      box = create_box(Array.new(4) { child_box(width: 30, height: 10, margin: 5) },
                       direction: :row)
      check_box(box, 70, 30, [[0, 90], [40, 90], [0, 70], [40, 70]])
      masks = box.instance_variable_get(:@fit_results).map(&:mask)
      assert_equal([0, 85, 35, 15], [masks[0].x, masks[0].y, masks[0].width, masks[0].height])
      assert_equal([35, 70, 35, 15], [masks[3].x, masks[3].y, masks[3].width, masks[3].height])
    end

    it "adds the margins between boxes and columns but ignores them at the container edges" do
      box = create_box(Array.new(4) { child_box(width: 10, height: 30, margin: 5) },
                       direction: :column)
      check_box(box, 30, 70, [[0, 70], [0, 30], [20, 70], [20, 30]])
    end

    it "respects the different margins of the sides of the boxes" do
      box = create_box(Array.new(3) { child_box(width: 25, height: 10, margin: [1, 2, 3, 4]) },
                       direction: :row)
      check_box(box, 87, 10, [[0, 90], [31, 90], [62, 90]])
      box = create_box(box.children, direction: :column)
      check_box(box, 25, 38, [[0, 90], [0, 76], [0, 62]])
    end

    it "ignores the margin at the end of a row when fitting" do
      box = create_box([child_box(width: 40, height: 10, margin: [0, 10, 0, 0]),
                        child_box(width: 50, height: 10, margin: [0, 10, 0, 0])],
                       direction: :row)
      check_box(box, 100, 10, [[0, 90], [50, 90]])
    end

    it "ignores the margins at the end of the container when aligning inside a row" do
      box = create_box([child_box(width: 50, height: 20),
                        child_box(width: 50, height: 10, margin: [0, 0, 5], valign: :bottom),
                        child_box(width: 50, height: 20),
                        child_box(width: 50, height: 10, margin: [0, 0, 5], valign: :bottom)],
                       direction: :row)
      check_box(box, 100, 40, [[0, 80], [50, 85], [0, 60], [50, 60]])
    end

    it "ignores the position and mask mode of the children" do
      box = create_box([child_box(width: 20, height: 10, position: [50, 50]),
                        child_box(width: 20, height: 10, position: :float),
                        child_box(width: 20, height: 10, mask_mode: :fill)], direction: :row)
      check_box(box, 60, 10, [[0, 90], [20, 90], [40, 90]])
    end

    it "splits the box if splitting is allowed and not all children fit" do
      box = create_box(Array.new(3) { child_box(width: 60, height: 40) }, direction: :row,
                       splitable: true)
      box.fit(@frame.available_width, @frame.available_height, @frame)
      assert(box.fit_result.overflow?)
      assert_equal(80, box.height)
      assert_equal(1, box.split[1].children.size)
    end

    it "fails if a child box doesn't fit into an empty row/column" do
      box = create_box([child_box(width: 120, height: 10)], direction: :row)
      box.fit(@frame.available_width, @frame.available_height, @frame)
      assert(box.fit_result.failure?)
    end
  end

  describe "justify_boxes" do
    def boxes(count, width)
      Array.new(count) { child_box(width: width, height: 10) }
    end

    it "fails for invalid values" do
      assert_raises(HexaPDF::Error) do
        check_box(create_box(boxes(2, 15), direction: :row, justify_boxes: :other), 15, 20)
      end
    end

    it "distributes the free space of a row" do
      box = create_box(boxes(4, 15), direction: :row, width: 100)
      check_box(box, 100, 10, [[0, 90], [15, 90], [30, 90], [45, 90]])
      gap_between = 40/3.0
      {end: [40, 55, 70, 85], center: [20, 35, 50, 65],
       space_between: [0, 15 + gap_between, 30 + 2 * gap_between, 85],
       space_around: [5, 30, 55, 80], space_evenly: [8, 31, 54, 77]}.each do |value, xs|
        box = create_box(boxes(4, 15), direction: :row, justify_boxes: value)
        check_box(box, 100, 10, xs.map {|x| [x, 90] })
      end
    end

    it "places a single box at the start with :space_between" do
      box = create_box(boxes(1, 20), direction: :row, justify_boxes: :space_between)
      check_box(box, 100, 10, [[0, 90]])
    end

    it "distributes the free space of a column" do
      box = create_box(boxes(2, 20), direction: :column, justify_boxes: :end, height: 50)
      check_box(box, 20, 50, [[0, 60], [0, 50]])
    end

    it "ignores the margins at the start and the end of a row" do
      box = create_box(Array.new(2) { child_box(width: 20, height: 10, margin: 5) },
                       direction: :row, justify_boxes: :end)
      check_box(box, 100, 10, [[50, 90], [80, 90]])
    end

    it "uses the set width" do
      box = create_box(boxes(1, 20), direction: :row, justify_boxes: :end, width: 50)
      check_box(box, 50, 10, [[30, 90]])
    end
  end

  describe "align_boxes" do
    it "fails for invalid values" do
      assert_raises(HexaPDF::Error) do
        check_box(create_box([child_box(width: 10, height: 10)], direction: :row,
                             align_boxes: :other), 10, 10)
      end
    end

    it "aligns the boxes inside a row" do
      {start: [80, 90], end: [80, 80], center: [80, 85]}.each do |value, y_positions|
        box = create_box([child_box(width: 20, height: 20), child_box(width: 20, height: 10)],
                         direction: :row, align_boxes: value)
        check_box(box, 40, 20, [[0, y_positions[0]], [20, y_positions[1]]])
      end
    end

    it "aligns the boxes inside a column" do
      {start: [0, 0], end: [0, 10], center: [0, 5]}.each do |value, x_positions|
        box = create_box([child_box(width: 20, height: 20), child_box(width: 10, height: 20)],
                         direction: :column, align_boxes: value)
        check_box(box, 20, 40, [[x_positions[0], 80], [x_positions[1], 60]])
      end
    end

    it "uses the explicitly set valign/align style property of a box instead" do
      box = create_box([child_box(width: 20, height: 20),
                        child_box(width: 20, height: 10, valign: :top)],
                       direction: :row, align_boxes: :end)
      check_box(box, 40, 20, [[0, 80], [20, 90]])

      box = create_box([child_box(width: 20, height: 20),
                        child_box(width: 10, height: 20, align: :center)],
                       direction: :column, align_boxes: :end)
      check_box(box, 20, 40, [[0, 80], [5, 60]])
    end

    it "stretches the boxes in a row unless their height is set" do
      text = @doc.layout.text_box("A")
      box = create_box([child_box(width: 20, height: 30), text],
                       direction: :row, align_boxes: :stretch)
      box.fit(100, 100, @frame)
      check_box(box, 20 + text.width, 30, [[0, 70], [20, 70]])
      assert_equal(30, text.height)
    end

    it "stretches the boxes in a column unless their width is set" do
      text = @doc.layout.text_box("A")
      box = create_box([child_box(width: 20, height: 30), text],
                       direction: :column, align_boxes: :stretch)
      box.fit(100, 100, @frame)
      check_box(box, 20, 30 + text.height, [[0, 70], [0, 70 - text.height]])
      assert_equal(20, text.width)
    end
  end

  describe "justify_lines" do
    def boxes(count)
      Array.new(count) { child_box(width: 60, height: 10) }
    end

    it "fails for invalid values" do
      assert_raises(HexaPDF::Error) do
        check_box(create_box(boxes(2), direction: :row, justify_lines: :other), 60, 20)
      end
    end

    it "distributes the free space between the rows" do
      {start: [90, 80, 70, 60], end: [30, 20, 10, 0], center: [60, 50, 40, 30],
       space_between: [90, 60, 30, 0], space_around: [82.5, 57.5, 32.5, 7.5],
       space_evenly: [78, 56, 34, 12]}.each do |value, y_positions|
        box = create_box(boxes(4), direction: :row, justify_lines: value, height: 100)
        check_box(box, 60, 100, y_positions.map {|y| [0, y] })
      end
    end

    it "stretches the rows but not the boxes themselves" do
      text = @doc.layout.text_box("A", valign: :bottom)
      box = create_box([child_box(width: 60, height: 10, valign: :bottom), text,
                        child_box(width: 60, height: 10)],
                       direction: :row, justify_lines: :stretch,
                       width: 100, height: 100)
      check_box(box, 100, 100, [[0, 50], [60, 50], [0, 40]])
      assert_equal(9, text.height)
    end

    it "distributes the free space between the columns" do
      box = create_box(Array.new(2) { child_box(width: 10, height: 60) },
                       direction: :column, justify_lines: :end, width: 50)
      check_box(box, 50, 60, [[30, 40], [40, 40]])
    end

    it "ignores the margins at the start and end of the container" do
      box = create_box(Array.new(2) { child_box(width: 60, height: 10, margin: [5, 0]) },
                       direction: :row, justify_lines: :space_between, height: 100)
      check_box(box, 60, 100, [[0, 90], [0, 0]])
    end

    it "uses the available height if no height is set and the value is not :start" do
      box = create_box(boxes(2), direction: :row, justify_lines: :end)
      check_box(box, 60, 100, [[0, 10], [0, 0]])
    end

    it "works if no row could be fit" do
      box = create_box([child_box(width: 120, height: 10)], direction: :row,
                       justify_lines: :stretch, height: 50)
      box.fit(@frame.available_width, @frame.available_height, @frame)
      assert(box.fit_result.failure?)
    end
  end

  describe "row_gap and column_gap" do
    it "uses the gaps between the boxes and rows for the direction :row" do
      box = create_box(Array.new(4) { child_box(width: 30, height: 10) }, direction: :row,
                       row_gap: 5, column_gap: 10)
      check_box(box, 70, 25, [[0, 90], [40, 90], [0, 75], [40, 75]])
    end

    it "uses the gaps between the boxes and columns for the direction :column" do
      box = create_box(Array.new(3) { child_box(width: 10, height: 40) }, direction: :column,
                       row_gap: 10, column_gap: 5)
      check_box(box, 25, 90, [[0, 60], [0, 10], [15, 60]])
    end

    it "takes the gaps into account when also using justify_boxes and justify_lines" do
      box = create_box(Array.new(4) { child_box(width: 30, height: 10) },
                       direction: :row, row_gap: 5, column_gap: 10,
                       justify_boxes: :space_evenly, justify_lines: :space_evenly)
      check_box(box, 100, 100, [[10, 65], [60, 65], [10, 25], [60, 25]])
    end
  end

  describe "split_content" do
    it "assigns the overflown boxes to the split box" do
      box = create_box([child_box(height: 80), child_box(height: 30)], splitable: true)
      box.fit(@frame.available_width, @frame.available_height, @frame)
      assert(box.fit_result.overflow?)
      box_a, box_b = box.split
      assert_same(box, box_a)
      assert(box_b.split_box?)
      assert_equal(1, box_b.children.size)
    end
  end

  describe "draw_content" do
    before do
      @canvas = @doc.pages.add.canvas
    end

    it "draws the result onto the canvas" do
      cbox = @doc.layout.box(height: 20) do |canvas, b|
        canvas.line(0, 0, b.content_width, b.content_height).end_path
      end
      box = create_box(cbox)
      box.fit(100, 100, @frame)
      box.draw(@canvas, 0, 50)
      assert_operators(@canvas.contents, [[:save_graphics_state],
                                          [:concatenate_matrix, [1, 0, 0, 1, 0, 50]],
                                          [:move_to, [0, 0]],
                                          [:line_to, [100, 20]],
                                          [:end_path],
                                          [:restore_graphics_state]])
    end
  end
end
