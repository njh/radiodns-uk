require 'spec_helper'

describe County do
  let(:country) { Country.create(:name => 'England') }
  let(:county) { County.create(:name => 'Kent', :url_key => 'kent', :country => country) }

  describe '#to_s' do
    it 'returns the name of the county' do
      expect(county.to_s).to eq('Kent')
    end
  end

  describe '#country' do
    it 'returns the country that the county is in' do
      expect(county.reload.country).to eq(country)
    end
  end

  describe '#transmitters' do
    it 'returns only the transmitters in the county' do
      wrotham = Transmitter.create(:ngr => 'TQ595604', :county => county)
      Transmitter.create(:ngr => 'NO394407')
      expect(county.transmitters).to eq([wrotham])
    end
  end
end
