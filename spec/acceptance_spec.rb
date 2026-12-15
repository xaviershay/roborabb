$LOAD_PATH.unshift(File.expand_path("../../lib", __FILE__))
require 'roborabb'

RSpec.describe 'outputting to lilypond' do
  it 'outputs a basic rock beat' do
    rabb = Roborabb.construct(
      subdivisions:   8,
      unit:           8,
      time_signature: "4/4",
      notes: {
        hihat: ->(env) { true },
        kick:  ->(env) { (env.subdivision + 0) % 4 == 0 },
        snare: ->(env) { (env.subdivision + 2) % 4 == 0 },
      }
    )
    ly = Roborabb::Lilypond.new(rabb, bars: 2)
    output = ly.to_lilypond.lines.map(&:chomp).join
    expect(output).to include('\\time 4/4')
    expect(output).to include('hh8 hh8 hh8 hh8 | hh8 hh8 hh8 hh8')
    expect(output).to include('bd4 sn4 | bd4 sn4')
  end
end
