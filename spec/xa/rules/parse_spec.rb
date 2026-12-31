# Copyright (C) 2018 Don Kelly <karfai@gmail.com>
# Copyright (C) 2018 Hayk Pilosyan <hayk.pilos@gmail.com>

# This file is part of Interlibr, a functional component of an
# Internet of Rules (IoR).

# ACKNOWLEDGEMENTS
# Funds: Xalgorithms Foundation
# Collaborators: Don Kelly, Joseph Potvin and Bill Olders.

# This program is free software: you can redistribute it and/or
# modify it under the terms of the GNU Affero General Public License
# as published by the Free Software Foundation, either version 3 of
# the License, or (at your option) any later version.

# This program is distributed in the hope that it will be useful, but
# WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU
# Affero General Public License for more details.

# You should have received a copy of the GNU Affero General Public
# License along with this program. If not, see
# <http://www.gnu.org/licenses/>.
require 'multi_json'
require 'radish/expects'
require 'xa/rules/parse/content'

describe XA::Rules::Parse do
  include XA::Rules::Parse::Content
  include Radish::Expects

  it "reports the original line and column of a malformed rule" do
    input = "# header\nWHEN item:x == 1; # valid\n\nWHEN item: y == 2;\n"
    expect { parse_rule(input) }.to output(/\A[^\n]+line 4 char 11\b/).to_stdout
  end

  it "reports the original line and column with Windows line endings" do
    input = "# header\r\n\r\n  WHEN item: y == 2;\r\n"
    expect { parse_rule(input) }.to output(/\A[^\n]+line 3 char 13\b/).to_stdout
  end

  it "preserves valid input and ignores comment-only lines" do
    expect(parse_rule("# comment\n\n")).to eq({})
    expect(parse_table("# header\nDATA foo.json 1234; # tail\n")).to eq(
      parse_table("DATA foo.json 1234;")
    )
  end

  {
    rule: [
      'assemble',
      'require',
      'revise',
      'when',
      'whitespace',
      'effective',
      'meta',
      'refine',
      'arrange',
      'generate',
    ],
    table: [
      'effective',
      'meta',
      'data',
    ],
  }.each do |t, vals|
    vals.each do |n|
      it "should parse syntax (#{t}/#{n})" do
        load_expects(["spec/files/keywords/#{n}.json"], method("parse_#{t}")) do |ex, ac|
          expect(ac).to eql(ex)
        end
      end
    end
  end

  Dir.glob('spec/files/rules/*.rule').each do |ffn|
    (dn, fn) = File.split(ffn)
    it "should parse: #{fn}" do
      ex = MultiJson.decode(File.read(File.join(dn, "#{File.basename(ffn, '.rule')}.json")))
      ac = parse_rule(IO.read(ffn))
      expect(ac['whens']).to eql(ex['whens'])
      expect(ac['meta']).to eql(ex['meta']) if ex.key?('meta')
      expect(ac['effective']).to eql(ex['effective']) if ex.key?('effective')
      ac['steps'].each_with_index do |ac_step, i|
        expect(ac_step).to eql(ex['steps'][i])
      end
    end
  end

  Dir.glob('spec/files/tables/*.table').each do |ffn|
    (dn, fn) = File.split(ffn)
    it "should parse: #{fn}" do
      ex = MultiJson.decode(File.read(File.join(dn, "#{File.basename(ffn, '.table')}.json")))
      ac = parse_table(IO.read(ffn))
      expect(ac['data']).to eql(ex['data'])
      expect(ac['meta']).to eql(ex['meta'])
      expect(ac['effective']).to eql(ex['effective'])
    end
  end
end
