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

require 'hexapdf/dictionary'

module HexaPDF
  module Type

    # Represents a structure element.
    #
    # Structure elements are the nodes of the structure tree (see StructTreeRoot). Each structure
    # element has a structure type and may contain other structure elements as well as the following
    # content items as children:
    #
    # * Integers are marked-content identifier (MCID) representing marked-content sequences on the
    #   page specified by the /Pg entry.
    #
    # * Marked-content reference dictionaries (see MarkedContentReference).
    #
    # * Object reference dictionaries (see ObjectReference) for whole PDF objects like annotations.
    #
    # Note: When creating tagged PDFs, the methods of StructTreeRoot should be used for adding
    # marked content and object references since they also take care of maintaining the parent tree.
    #
    # See: PDF2.0 s14.7.2, StructTreeRoot
    class StructElem < Dictionary

      define_type :StructElem

      define_field :Type,             type: Symbol, default: type
      define_field :S,                type: Symbol, required: true
      define_field :P,                type: Dictionary, required: true, indirect: true
      define_field :ID,               type: PDFByteString
      define_field :Ref,              type: PDFArray, version: '2.0'
      define_field :Pg,               type: :Page, indirect: true
      define_field :K,                type: [Dictionary, PDFArray, Integer]
      define_field :A,                type: [Stream, Dictionary, PDFArray]
      define_field :C,                type: [Symbol, PDFArray]
      define_field :R,                type: Integer, default: 0
      define_field :T,                type: String
      define_field :Lang,             type: String
      define_field :Alt,              type: String
      define_field :E,                type: String
      define_field :ActualText,       type: String, version: '1.4'
      define_field :AF,               type: PDFArray, version: '2.0'
      define_field :NS,               type: Dictionary, version: '2.0'
      define_field :PhoneticAlphabet, type: Symbol, version: '2.0', default: :ipa
      define_field :Phoneme,          type: String, version: '2.0'

      # Returns +true+ since structure elements must always be indirect.
      def must_be_indirect?
        true
      end

      # Returns the structure type.
      def structure_type
        self[:S]
      end

      # Returns the parent of the structure element, either a StructElem or the StructTreeRoot
      # object (or +nil+ if not yet set).
      def parent
        parent = self[:P]
        if parent.kind_of?(StructElem) || parent.kind_of?(StructTreeRoot) || parent.nil?
          return parent
        end
        document.wrap(parent, type: parent[:Type] == :StructTreeRoot ? :StructTreeRoot : :StructElem)
      end

      # :call-seq:
      #   struct_elem.each_child {|child| block }    -> struct_elem
      #   struct_elem.each_child                     -> Enumerator
      #
      # Iterates over all children of the structure element.
      def each_child(&block) # :yield: child
        return to_enum(__method__) unless block_given?
        kids = self[:K]
        if kids.kind_of?(PDFArray)
          kids.each {|kid| yield(wrap_kid(kid)) }
        elsif kids
          yield(wrap_kid(kids))
        end
        self
      end

      # Creates a new structure element with the given structure +type+ and additional +fields+,
      # appends it to the children of this structure element and returns it.
      def add_structure_element(type, **fields)
        add_kid(document.add({Type: :StructElem, S: type, P: self, **fields}))
      end

      # Adds the marked-content sequence identitifed by +mcid+ in the content stream of the given
      # +context+ object (a Page or a Form XObject) to the children of the structure element and
      # returns +self+.
      #
      # If the +context+ is a page and /Pg is not yet set, +context+ is assigned to it. If +context+
      # and the value of /Pg reference the same page, the +mcid+ itself is added. Otherwise a
      # marked-content reference dictionary is added.
      #
      # If the +context+ is a Form XObject, the optional +page+ argument should be set to the page
      # on which it is drawn.
      #
      # Note that this method does *not* update the parent tree.
      def add_marked_content(mcid, context, page: nil)
        if context.type == :Page
          self[:Pg] ||= context
          add_kid(self[:Pg] == context ? mcid : {Type: :MCR, Pg: context, MCID: mcid})
        else
          mcr = {Type: :MCR, Stm: context, MCID: mcid}
          mcr[:Pg] = page if page && page != self[:Pg]
          add_kid(mcr)
        end
        self
      end

      # Adds an object reference to +obj+ (e.g. an annotation), optionally drawn on +page+, to the
      # children of the structure element and returns +self+.
      #
      # Note that this method does *not* update the parent tree.
      def add_object_reference(obj, page: nil)
        mcr = {Type: :OBJR, Obj: obj}
        mcr[:Pg] = page if page && page != self[:Pg]
        add_kid(mcr)
        self
      end

      private

      # Adds the given +kid+ as a child of this structure element and returns it.
      def add_kid(kid)
        kids = self[:K]
        if kids.nil?
          self[:K] = kid
        elsif kids.kind_of?(PDFArray)
          kids << kid
        else
          self[:K] = [kids, kid]
        end
        kid
      end

      # Returns the wrapped representation of the given child.
      def wrap_kid(kid)
        case kid
        when Integer, StructElem, MarkedContentReference, ObjectReference
          kid
        else
          type = kid[:Type]
          document.wrap(kid, type: (type == :MCR || type == :OBJR ? type : :StructElem))
        end
      end

    end

  end
end
