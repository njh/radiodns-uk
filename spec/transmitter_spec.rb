require 'spec_helper'

describe Transmitter do
  let (:transmitter) {
    Transmitter.new(
      :ngr => 'SE222281',
      :name => 'Emley Moor',
      :area => 'Yorkshire',
      :lat => 53.611359,
      :long => -1.665774,
      :site_height => 256
    )
  }

  describe '#name' do
    it 'returns the name of the transmitter' do
      expect(transmitter.name).to eq("Emley Moor")
    end
  end

  describe '#path' do
    it 'returns website path, including the NGR' do
      expect(transmitter.path).to eq("/transmitters/se222281")
    end
  end

  describe '#uri' do
    it 'returns website URI, including the NGR' do
      expect(transmitter.uri).to eq("https://www.radiodns.uk/transmitters/se222281")
    end
  end

  describe 'associations' do
    it 'belongs to a county and a country' do
      country = Country.create(:name => 'England')
      county = County.create(:name => 'West Yorkshire', :country => country)
      transmitter.update(:county => county, :country => country)
      transmitter.reload
      expect(transmitter.county).to eq(county)
      expect(transmitter.country).to eq(country)
    end

    it 'returns the multiplexes, ordered by name' do
      transmitter.save
      sdl = Multiplex.create(:eid => 'C1C1', :name => 'Sound Digital')
      bbc = Multiplex.create(:eid => 'CE15', :name => 'BBC National DAB')
      transmitter.add_multiplex(sdl)
      transmitter.add_multiplex(bbc)
      expect(transmitter.reload.multiplexes).to eq([bbc, sdl])
    end

    it 'returns the FM bearers' do
      transmitter.save
      bearer = Bearer.create(:type => Bearer::TYPE_FM, :sid => 'C202', :frequency => 88.9)
      transmitter.add_bearer(bearer)
      expect(transmitter.reload.bearers).to eq([bearer])
    end
  end

  describe 'validation' do
    it 'does not allow two transmitters with the same NGR' do
      transmitter.save
      expect(Transmitter.new(:ngr => 'SE222281')).not_to be_valid
    end
  end
end
