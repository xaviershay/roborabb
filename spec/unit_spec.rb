$LOAD_PATH.unshift(File.expand_path("../../lib", __FILE__))
require 'roborabb'

RSpec.describe Roborabb do
  def notes(rabb)
    rabb.next.notes
  end

  def default_attributes
    {
      subdivisions:   2,
      unit:           8,
      time_signature: '1/4',
      notes:          {}
    }
  end

  def construct(attributes)
    Roborabb.construct(default_attributes.merge(attributes))
  end

  describe '#construct' do
    it 'raises Argument error when no :notes given' do
      expect {
        Roborabb.construct(default_attributes.delete_if {|k, _| k == :notes })
      }.to raise_error(ArgumentError)
    end
  end

  describe '#next' do
    it 'allows a value for notes' do
      rabb = construct(
        subdivisions: 2,
        notes:        { a: 'A' }
      )

      expect(notes(rabb)).to eq({ a: ['A', 'A'] })
    end

    it 'includes subdivision in env yielded to notes' do
      rabb = construct(
        subdivisions: 3,
        notes: {
          a: :subdivision.to_proc
        }
      )

      expect(notes(rabb)).to eq({ a: [0, 1, 2] })
    end

    it 'includes bar number in env yielded to config' do
      rabb = construct(
        subdivisions: ->(e) { e.index + 1 },
        notes:        { a: 1 }
      )

      expect(3.times.map { notes(rabb) }).to eq([
        { a: [1] },
        { a: [1, 1] },
        { a: [1, 1, 1] }
      ])
    end

    it 'includes bar number in env yielded to notes' do
      rabb = construct(
        subdivisions: 2,
        notes:        { a: ->(e) { e.bar.index } }
      )

      expect(3.times.map { notes(rabb) }).to eq([
        { a: [0, 0] },
        { a: [1, 1] },
        { a: [2, 2] }
      ])
    end

    it 'includes subdivisons in returned object' do
      rabb = construct(subdivisions: 2)
      expect(rabb.next.subdivisions).to eq(2)
    end

    it 'includes unit in returned object' do
      rabb = construct(unit: 8)
      expect(rabb.next.unit).to eq(8)
    end

    it 'includes generated unit in returned object' do
      rabb = construct(unit: ->(e) { 8 })
      expect(rabb.next.unit).to eq(8)
    end

    it 'includes time_signature in returned object' do
      rabb = construct(time_signature: "7/8")
      expect(rabb.next.time_signature).to eq("7/8")
    end

    it 'includes generated time_signature in returned object' do
      rabb = construct(time_signature: ->(e) { "7/8" })
      expect(rabb.next.time_signature).to eq("7/8")
    end

    it 'includes beat_structure in returned object' do
      rabb = construct(beat_structure: [3, 2, 2])
      expect(rabb.next.beat_structure).to eq([3, 2, 2])
    end

    it 'includes generated beat_structure in returned object' do
      rabb = construct(beat_structure: ->(e) { [3, 2, 2] })
      expect(rabb.next.beat_structure).to eq([3, 2, 2])
    end

    it 'includes title in returned object' do
      rabb = construct(title: "Hello")
      expect(rabb.next.title).to eq("Hello")
    end

    it 'includes generated title in returned object' do
      rabb = construct(title: ->(e) { "Hello" })
      expect(rabb.next.title).to eq("Hello")
    end
  end

end

RSpec.describe Roborabb::Lilypond do
  describe '#to_lilypond' do
    def bar(attributes = {})
      double("Bar", {
        title:          nil,
        unit:           8,
        notes:          {hihat: [true]},
        time_signature: "4/4",
        beat_structure: [4, 4]
      }.merge(attributes))
    end

    def output(generator, opts = {bars: 1})
      formatter = described_class.new(generator.each, opts)
      formatter.to_lilypond
    end

    it 'outputs rests' do
      generator = [bar(notes: {hihat: [false]})]
      expect(output(generator)).to include("r")
    end

    it 'outputs hihats' do
      generator = [bar(notes: {hihat: [true]})]
      expect(output(generator)).to include("hh")
    end

    it 'calculates durations correctly to a maximum of four units' do
      generator = [bar(unit: 32, notes: {hihat:
        [true] +
        [true] + [false] * 1 +
        [true] + [false] * 2 +
        [true] + [false] * 3 +
        [true] + [false] * 4
      })]

      expect(output(generator)).to include("hh32 hh16 hh16. hh8 hh8 r32")
    end

    it 'outputs kicks and snares' do
      generator = [bar(unit: 4, notes: {
        kick:  [true, false],
        snare: [false, true]
      })]
      expect(output(generator)).to include("bd4 sn4")
    end

    it 'can output two notes at the same time' do
      generator = [bar(unit: 4, notes: {kick: [true], snare: [true]})]
      expect(output(generator)).to include("<bd sn>4")
    end

    it 'can output a rest before a note' do
      generator = [bar(unit: 8, notes: {hihat: [false, true]})]
      expect(output(generator)).to include("r8 hh8")
    end

    it 'includes lilypond preamble' do
      lilypond = output([bar])
      expect(lilypond).to include("\\version")
      expect(lilypond).to include("\\new DrumStaff")
    end

    it 'places hihats and kick/snare in different voices' do
      generator = [bar(unit: 8, notes: {
        hihat: [true, true],
        kick:  [true, false],
        snare: [false, true]
      })]
      voices = output(generator).split("\\new DrumVoice")[1..-1]
      expect(voices[0]).to include("hh8 hh8")
      expect(voices[0]).to include("\\override Rest.direction = #UP")
      expect(voices[0]).to include("\\stemUp")
      expect(voices[1]).to include("bd8 sn8")
      expect(voices[1]).to include("\\stemDown")
    end

    it 'includes bar lines' do
      generator = [
        bar(notes: {hihat: [true] }),
        bar(notes: {hihat: [false] }),
      ]
      bars = output(generator, bars: 2).split('|')
      expect(bars[0]).to include('hh')
      expect(bars[1]).to include('r')
    end

    it 'includes time signature changes per bar' do
      generator = [
        bar(time_signature: "1/8"),
        bar(time_signature: "1/8"),
        bar(time_signature: "1/4"),
      ]
      bars = output(generator, bars: 3).split('|')
      expect(bars[0]).to include(%(\\time 1/8))
      expect(bars[1]).not_to include(%(\\time))
      expect(bars[2]).to include(%(\\time 1/4))
    end

    it 'includes beat structure changes per bar' do
      generator = [
        bar(beat_structure: [3, 2]),
        bar(beat_structure: [3, 2]),
        bar(beat_structure: [2, 3]),
      ]
      bars = output(generator, bars: 3).split('|')
      expect(bars[0]).to include(%(\\set Timing.beatStructure = 3,2))
      expect(bars[1]).not_to include(%(\\set Timing.beatStructure))
      expect(bars[2]).to include(%(\\set Timing.beatStructure = 2,3))
    end

    it 'does not include beat structure if none provided' do
      generator = [
        bar(beat_structure: [3, 2]),
        bar(beat_structure: nil)
      ]
      bars = output(generator, bars: 2).split('|')
      expect(bars[0]).to include(%(\\set Timing.beatStructure = 3,2))
      expect(bars[1]).not_to include(%(\\set Timing.beatStructure))
    end

    it 're-includes beat structure when only the time signature changes' do
      generator = [
        bar(time_signature: "7/8", beat_structure: [3, 2, 2]),
        bar(time_signature: "7/8", beat_structure: [3, 2, 2]),
        bar(time_signature: "4/4", beat_structure: [3, 2, 2]),
      ]
      bars = output(generator, bars: 3).split('|')
      expect(bars[1]).not_to include(%(\\set Timing.beatStructure))
      expect(bars[2]).to include(%(\\time 4/4))
      expect(bars[2]).to include(%(\\set Timing.beatStructure = 3,2,2))
    end

    it 'targets LilyPond 2.26' do
      expect(output([bar])).to include(%(\\version "2.26.0"))
    end

    it 'includes a final double bar line' do
      expect(output([bar])).to include(' \\bar "|."')
    end

    it "includes the final bar's title as the document title" do
      lilypond = output([
        bar(title: 'Wrong'),
        bar(title: 'Hello'),
      ], bars: 2)
      expect(lilypond).to include(%(title = "Hello"))
      expect(lilypond).not_to include("Wrong")
    end
  end
end
