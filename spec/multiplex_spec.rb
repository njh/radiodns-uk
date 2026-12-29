require 'spec_helper'

describe Multiplex do
  let (:multiplex) { Multiplex.new(:eid => 'CE15') }

  describe '#path' do
    it 'returns website path, including the EID' do
      expect(multiplex.path).to eq("/multiplexes/ce15")
    end
  end

  describe '#uri' do
    it 'returns website URI, including the EID' do
      expect(multiplex.uri).to eq("https://www.radiodns.uk/multiplexes/ce15")
    end
  end

  describe '#twitter_url' do
    it 'returns the Twitter URL when there is a username' do
      multiplex.twitter_username = 'example'
      expect(multiplex.twitter_url).to eq("https://twitter.com/example")
    end

    it 'returns nil when there is no username' do
      expect(multiplex.twitter_url).to be_nil
    end
  end

  describe '#wikidata_url' do
    it 'returns the Wikidata URL when there is an identifier' do
      multiplex.wikidata_id = 'Q42'
      expect(multiplex.wikidata_url).to eq("https://www.wikidata.org/wiki/Q42")
    end

    it 'returns nil when there is no identifier' do
      expect(multiplex.wikidata_url).to be_nil
    end
  end

  describe '#bearers' do
    it 'returns the bearers on the multiplex, ordered by SID' do
      multiplex.save
      second = Bearer.create(:type => Bearer::TYPE_DAB, :eid => 'CE15', :sid => 'C224', :multiplex => multiplex)
      first = Bearer.create(:type => Bearer::TYPE_DAB, :eid => 'CE15', :sid => 'C0CB', :multiplex => multiplex)
      expect(multiplex.reload.bearers).to eq([first, second])
    end
  end

  describe '#transmitters' do
    it 'returns the transmitters for the multiplex, ordered by name' do
      multiplex.save
      wrotham = Transmitter.create(:ngr => 'TQ595604', :name => 'Wrotham')
      angus = Transmitter.create(:ngr => 'NO394407', :name => 'Angus')
      multiplex.add_transmitter(wrotham)
      multiplex.add_transmitter(angus)
      expect(multiplex.reload.transmitters).to eq([angus, wrotham])
    end
  end

  describe 'validation' do
    it 'does not allow two multiplexes with the same EID' do
      multiplex.save
      expect(Multiplex.new(:eid => 'CE15')).not_to be_valid
    end
  end
end
