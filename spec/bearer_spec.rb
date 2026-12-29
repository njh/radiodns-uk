require 'spec_helper'

describe Bearer do
  describe "FM radio station" do
    let(:bearer) {
      Bearer.new(
        :type => Bearer::TYPE_FM,
        :frequency => 102.8,
        :sid => 'C6B1'
      )
    }

    describe "parsing bearer URI" do
      let(:params) { Bearer.parse_uri("fm:ce1.c6b1.10280") }

      it 'returns the correct type, frequency and sid' do
        expect(params).to eql(
          :type => Bearer::TYPE_FM,
          :frequency => 102.8,
          :sid => 'C6B1'
        )
      end
    end

    describe '#uri' do
      it 'creates a FM bearer URI' do
        expect(bearer.uri).to eql("fm:ce1.c6b1.10280")
      end
    end

    describe '#fqdn' do
      it 'creates a FM bearer FQDN' do
        expect(bearer.fqdn).to eql("10280.c6b1.ce1.fm.radiodns.org")
      end
    end

    describe '#path' do
      it 'returns the website path' do
        expect(bearer.path).to eql("/services/fm/ce1/c6b1/10280")
      end
    end

    describe '#to_s' do
      it 'shoudl return the uri' do
        expect(bearer.to_s).to eql("fm:ce1.c6b1.10280")
      end
    end

    describe '#radiodns_test_url' do
      it 'should return a valid radiodns.org test URI' do
        expect(bearer.radiodns_test_url).to eql("https://radiodns.org/nwp/tools/?action=rdns&bearer=fm&country=ce1&pi=C6B1&freq=102.8")
      end
    end
  end

  describe "DAB radio station" do
    let(:bearer) {
      Bearer.new(
        :type => Bearer::TYPE_DAB,
        :eid => 'C19E',
        :sid => 'C0CB'
      )
    }

    describe "parsing bearer URI" do
      let(:params) { Bearer.parse_uri("dab:ce1.c19e.c0cb.0") }

      it 'returns the correct type, eid, sid and scids' do
        expect(params).to eql(
          :type => Bearer::TYPE_DAB,
          :eid => 'C19E',
          :sid => 'C0CB',
          :scids => '0'
        )
      end
    end

    describe '#uri' do
      it 'creates a DAB bearer URI' do
        expect(bearer.uri).to eql("dab:ce1.c19e.c0cb.0")
      end
    end

    describe '#fqdn' do
      it 'creates a DAB bearer FQDN' do
        expect(bearer.fqdn).to eql("0.c0cb.c19e.ce1.dab.radiodns.org")
      end
    end

    describe '#path' do
      it 'returns the website path' do
        expect(bearer.path).to eql("/services/dab/ce1/c19e/c0cb/0")
      end
    end

    describe '#to_s' do
      it 'should return the uri' do
        expect(bearer.to_s).to eql("dab:ce1.c19e.c0cb.0")
      end
    end

    describe '#radiodns_test_url' do
      it 'should return a valid radiodns.org test URI' do
        expect(bearer.radiodns_test_url).to eql("https://radiodns.org/nwp/tools/?action=rdns&bearer=dab&ecc=ce1&eid=C19E&sid=C0CB&scids=0")
      end
    end
  end

  describe '.parse_uri' do
    it 'returns nil for an unsupported type of bearer' do
      expect(Bearer.parse_uri('http://example.com/stream.mp3')).to be_nil
    end

    it 'returns nil for an incomplete DAB URI' do
      expect(Bearer.parse_uri('dab:ce1.c19e.c0cb')).to be_nil
    end

    it 'returns nil for an incomplete FM URI' do
      expect(Bearer.parse_uri('fm:ce1.c6b1')).to be_nil
    end

    ['dab:ce1.c19e.c0cb.0', 'fm:ce1.c6b1.10280', 'fm:ce1.c202.08890'].each do |uri|
      it "returns values that recreate the URI '#{uri}'" do
        expect(Bearer.new(Bearer.parse_uri(uri)).uri).to eql(uri)
      end
    end
  end

  describe '.new' do
    it 'keeps the SCIdS of a DAB bearer, if there is one' do
      bearer = Bearer.new(:type => Bearer::TYPE_DAB, :eid => 'C19E', :sid => 'C0CB', :scids => '1')
      expect(bearer.scids).to eql('1')
    end
  end

  describe '#uri' do
    it 'raises an exception if the bearer type is unknown' do
      expect { Bearer.new(:type => 99).uri }.to raise_error(RuntimeError, 'Unknown bearer type: 99')
    end
  end

  describe 'looking up the authority' do
    let(:bearer) { Bearer.create(:type => Bearer::TYPE_FM, :frequency => 102.8, :sid => 'C6B1') }

    # Never perform real DNS lookups
    def stub_cname(cname)
      allow(RadioDNS::Resolver).to receive(:resolve).
        with('10280.c6b1.ce1.fm.radiodns.org').
        and_return(double(:cname => cname))
    end

    describe '#resolve_fqdn' do
      it 'returns the CNAME as a UTF-8 string' do
        stub_cname('rdns.example.com'.dup.force_encoding('BINARY'))
        expect(bearer.resolve_fqdn).to eql('rdns.example.com')
        expect(bearer.resolve_fqdn.encoding).to eql(Encoding::UTF_8)
      end

      it 'returns nil if there is no result' do
        allow(RadioDNS::Resolver).to receive(:resolve).and_return(nil)
        expect(bearer.resolve_fqdn).to be_nil
      end

      it 'returns nil if the DNS lookup fails' do
        allow(RadioDNS::Resolver).to receive(:resolve).and_raise(Resolv::ResolvError)
        expect(bearer.resolve_fqdn).to be_nil
      end
    end

    describe '#resolve!' do
      it 'creates the authority and saves it to the bearer' do
        stub_cname('rdns.example.com'.dup)
        bearer.resolve!
        expect(Bearer[bearer.id].authority.fqdn).to eql('rdns.example.com')
      end

      it 're-uses an existing authority' do
        authority = Authority.create(:fqdn => 'rdns.example.com')
        stub_cname('rdns.example.com'.dup)
        bearer.resolve!
        expect(bearer.authority).to eq(authority)
        expect(Authority.count).to eql(1)
      end
    end

    describe '#authority' do
      it 'does not perform a DNS lookup if the authority is already known' do
        authority = Authority.create(:fqdn => 'rdns.example.com')
        bearer.update(:authority => authority)
        expect(RadioDNS::Resolver).not_to receive(:resolve)
        expect(Bearer[bearer.id].authority).to eq(authority)
      end

      it 'looks up an unknown authority, without saving the bearer' do
        stub_cname('rdns.example.com'.dup)
        expect(bearer.authority.fqdn).to eql('rdns.example.com')
        expect(Bearer[bearer.id].authority_id).to be_nil
      end
    end
  end

  describe '#transmitters' do
    it 'returns the transmitters for the bearer, ordered by name' do
      bearer = Bearer.create(:type => Bearer::TYPE_FM, :frequency => 88.9, :sid => 'C202')
      bearer.add_transmitter(Transmitter.create(:ngr => 'TQ595604', :name => 'Wrotham'))
      bearer.add_transmitter(Transmitter.create(:ngr => 'NO394407', :name => 'Angus'))
      expect(bearer.reload.transmitters.map(&:name)).to eq(['Angus', 'Wrotham'])
    end
  end

  describe 'validation' do
    it 'does not allow a SID longer than 4 characters' do
      expect(Bearer.new(:type => Bearer::TYPE_FM, :sid => 'C6B1F')).not_to be_valid
    end
  end
end
