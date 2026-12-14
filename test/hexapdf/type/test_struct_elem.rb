# -*- encoding: utf-8 -*-

require 'test_helper'
require 'hexapdf/type/struct_elem'
require 'hexapdf/document'

describe HexaPDF::Type::StructElem do
  before do
    @doc = HexaPDF::Document.new
    @root = @doc.add({Type: :StructTreeRoot})
    @elem = @doc.add({Type: :StructElem, S: :Document, P: @root})
    @page = @doc.pages.add
  end

  it "must always be indirect" do
    assert(@elem.must_be_indirect?)
  end

  it "returns the structure type" do
    assert_equal(:Document, @elem.structure_type)
  end

  describe "parent" do
    it "returns the value of /P if it has the correct type" do
      assert_same(@root, @elem.parent)
    end

    it "returns nil if no parent is set" do
      @elem.delete(:P)
      assert_nil(@elem.parent)
    end

    it "wraps the parent entry if it is not yet correctly type-wrapped" do
      @elem[:P] = {Type: :StructTreeRoot}
      assert_kind_of(HexaPDF::Type::StructTreeRoot, @elem.parent)
      @elem[:P] = {S: :Div}
      assert_kind_of(HexaPDF::Type::StructElem, @elem.parent)
    end
  end

  describe "each_child" do
    it "returns an enumerator if no block is given" do
      assert_equal([], @elem.each_child.to_a)
    end

    it "handles a single child" do
      @elem[:K] = 5
      assert_equal([5], @elem.each_child.to_a)
    end

    it "returns already wrapped children as is" do
      span = @doc.wrap({Type: :StructElem, S: :Span})
      objr = @doc.wrap({Type: :OBJR, Obj: @page})
      @elem[:K] = [span, objr]
      arr = @elem.each_child.to_a
      assert_same(span, arr[0])
      assert_same(objr, arr[1])
    end

    it "wraps the children in the appropriate classes" do
      @elem[:K] = [1, {Type: :MCR, MCID: 2}, {Type: :OBJR, Obj: @page}, {S: :P},
                   @doc.add({S: :Span}), @doc.wrap({Type: :MCR, MCID: 3})]
      result = @elem.each_child.to_a
      assert_equal(1, result[0])
      assert_kind_of(HexaPDF::Type::MarkedContentReference, result[1])
      assert_kind_of(HexaPDF::Type::ObjectReference, result[2])
      assert_kind_of(HexaPDF::Type::StructElem, result[3])
      assert_kind_of(HexaPDF::Type::StructElem, result[4])
      assert_kind_of(HexaPDF::Type::MarkedContentReference, result[5])
    end
  end

  describe "add_structure_element" do
    it "creates a new child structure element" do
      child = @elem.add_structure_element(:P, Lang: 'de')
      assert(child.indirect?)
      assert_equal(:P, child.structure_type)
      assert_equal('de', child[:Lang])
      assert_same(@elem, child.parent)
      assert_same(child, @elem[:K])
    end

    it "works if children already exist" do
      child1 = @elem.add_structure_element(:P)
      child2 = @elem.add_structure_element(:P)
      child3 = @elem.add_structure_element(:P)
      assert_equal([child1, child2, child3], @elem[:K])
    end
  end

  describe "add_marked_content" do
    it "adds the MCID if the content is on the page referenced by /Pg" do
      @elem.add_marked_content(0, @page)
      @elem.add_marked_content(1, @page)
      assert_same(@page, @elem[:Pg])
      assert_equal([0, 1], @elem[:K].to_a)
    end

    it "adds a marked-content reference if the content is on another page" do
      @elem.add_marked_content(0, @page)
      page2 = @doc.pages.add
      @elem.add_marked_content(0, page2)
      mcr = @elem[:K][1]
      assert_equal(:MCR, mcr[:Type])
      assert_same(page2, mcr[:Pg])
      assert_equal(0, mcr[:MCID])
    end

    it "adds a marked-content reference for content in a Form XObject" do
      form = @doc.add({Type: :XObject, Subtype: :Form, BBox: [0, 0, 1, 1]})
      @elem.add_marked_content(0, form)
      @elem.add_marked_content(1, form, page: @page)
      @elem[:Pg] = @page
      @elem.add_marked_content(2, form, page: @page)
      mcr1, mcr2, mcr3 = *@elem[:K]
      assert_same(form, mcr1[:Stm])
      assert_nil(mcr1[:Pg])
      assert_same(@page, mcr2[:Pg])
      assert_equal(1, mcr2[:MCID])
      refute(mcr3.key?(:Pg))
    end
  end

  describe "add_object_reference" do
    it "adds an object reference" do
      annot = @doc.add({Type: :Annot, Subtype: :Link, Rect: [0, 0, 1, 1]})
      @elem.add_object_reference(annot)
      @elem.add_object_reference(annot, page: @page)
      @elem[:Pg] = @page
      @elem.add_object_reference(annot, page: @page)
      objr1, objr2, objr3 = *@elem[:K]
      assert_same(annot, objr1[:Obj])
      refute(objr1.key?(:Pg))
      assert_same(@page, objr2[:Pg])
      refute(objr3.key?(:Pg))
    end
  end
end
