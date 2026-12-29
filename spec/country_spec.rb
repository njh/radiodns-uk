require 'spec_helper'

describe Country do
  let(:country) { Country.create(:name => 'Scotland', :url_key => 'scotland') }

  describe '#to_s' do
    it 'returns the name of the country' do
      expect(country.to_s).to eq('Scotland')
    end
  end

  describe '#counties' do
    it 'returns only the counties in the country' do
      fife = County.create(:name => 'Fife', :country => country)
      County.create(:name => 'Kent')
      expect(country.counties).to eq([fife])
    end
  end

  describe '#transmitters' do
    it 'returns only the transmitters in the country' do
      angus = Transmitter.create(:ngr => 'NO394407', :country => country)
      Transmitter.create(:ngr => 'TQ595604')
      expect(country.transmitters).to eq([angus])
    end
  end
end
