require 'spec_helper'

describe Service do
  let(:service) {
    Service.new(
      :sort_name => 'bbc radio 6 music',
      :short_name => 'BBC 6Mus',
      :medium_name => 'BBC 6 Music',
      :long_name => 'BBC Radio 6 Music',
      :short_description => 'Where extraordinary Music plays',
      :long_description => 'The place for the best Alternative Music.'
    )
  }

  describe "#name" do
    it 'returns the long name by default' do
      expect(service.name).to eql('BBC Radio 6 Music')
    end

    describe "a service that only has a short name" do
      let(:service) { Service.new(:short_name => 'BBC 6Mus') }
      it 'returns the short name' do
        expect(service.name).to eql('BBC 6Mus')
      end
    end

    describe "a service that only has a medium name" do
      let(:service) { Service.new(:long_name => 'BBC 6 Music') }
      it 'returns the medium name' do
        expect(service.name).to eql('BBC 6 Music')
      end
    end

    describe "a service that only has a long name" do
      let(:service) { Service.new(:long_name => 'BBC Radio 6 Music') }
      it 'returns the long name' do
        expect(service.name).to eql('BBC Radio 6 Music')
      end
    end
  end

  describe "#description" do
    it 'returns the long description by default' do
      expect(service.description).to eql('The place for the best Alternative Music.')
    end

    describe "a service that only has a short description" do
      let(:service) { Service.new(:short_description => 'Where extraordinary Music plays') }
      it 'returns the short description' do
        expect(service.description).to eql('Where extraordinary Music plays')
      end
    end

    describe "a service that only has a long description" do
      let(:service) { Service.new(:long_description => 'The place for the best Alternative Music.') }
      it 'returns the long description' do
        expect(service.description).to eql('The place for the best Alternative Music.')
      end
    end
  end

  describe "#to_s" do
    it 'returns the name of the service' do
      expect(service.to_s).to eql('BBC Radio 6 Music')
    end
  end

  describe "saving" do
    {
      'BBC Radio 6 Music' => 'bbc radio 6 music',
      'The Beach' => 'beach',
      '107.8 Radio Jackie' => 'radio jackie',
      '96.4FM The Wave' => 'wave',
      'Theatre Radio' => 'theatre radio'
    }.each do |name, sort_name|
      it "sets the sort name of '#{name}' to '#{sort_name}'" do
        expect(Service.create(:long_name => name).sort_name).to eql(sort_name)
      end
    end
  end

  describe "a service with bearers" do
    let(:authority) {
      Authority.create(
        :fqdn => 'rdns.example.com',
        :radioepg_server => 'epg.example.com:80',
        :updated_at => Time.at(1545000000)
      )
    }
    let(:service) { Service.create(:long_name => 'Example Radio', :authority => authority) }
    let!(:dab) {
      Bearer.create(:type => Bearer::TYPE_DAB, :eid => 'C19E', :sid => 'C0CB', :service => service)
    }
    let!(:fm_high) {
      Bearer.create(:type => Bearer::TYPE_FM, :sid => 'C6B1', :frequency => 102.8, :service => service)
    }
    let!(:fm_low) {
      Bearer.create(:type => Bearer::TYPE_FM, :sid => 'C6B1', :frequency => 88.9, :service => service)
    }

    before(:each) { service.update(:default_bearer => dab) }

    describe "#dab_bearers" do
      it 'returns only the DAB bearers' do
        expect(service.dab_bearers).to eq([dab])
      end
    end

    describe "#fm_bearers" do
      it 'returns only the FM bearers, ordered by frequency' do
        expect(service.fm_bearers).to eq([fm_low, fm_high])
      end
    end

    describe "#path" do
      it 'returns the path of the default bearer' do
        expect(service.path).to eql('/services/dab/ce1/c19e/c0cb/0')
      end
    end

    describe "#uri" do
      it 'returns the website URI for the default bearer' do
        expect(service.uri).to eql('https://www.radiodns.uk/services/dab/ce1/c19e/c0cb/0')
      end
    end

    describe "#authority_fqdn" do
      it 'returns the FQDN of the authority' do
        expect(service.authority_fqdn).to eql('rdns.example.com')
      end
    end

    describe "#updated_at" do
      it 'returns the time that the authority was updated' do
        expect(service.updated_at).to eq(Time.at(1545000000))
      end
    end

    describe "#pi_uri" do
      let(:date) { Date.new(2018, 12, 5) }

      it 'uses the default bearer when there is no service identifier' do
        expect(service.pi_uri(date)).to eq(
          URI('http://epg.example.com/radiodns/spi/3.1/dab/ce1/c19e/c0cb/0/20181205_PI.xml')
        )
      end

      it 'uses the FQDN and service identifier when there is one' do
        service.update(:fqdn => 'example.com', :service_identifier => 'radio1')
        expect(service.pi_uri(date)).to eq(
          URI('http://epg.example.com/radiodns/spi/3.1/id/example.com/radio1/20181205_PI.xml')
        )
      end

      it "defaults to today's date" do
        allow(Date).to receive(:today).and_return(date)
        expect(service.pi_uri.path).to end_with('/20181205_PI.xml')
      end

      it 'returns nil when the authority has no RadioEPG server' do
        authority.update(:radioepg_server => nil)
        expect(service.pi_uri(date)).to be_nil
      end
    end

    describe ".valid" do
      it 'excludes services without a default bearer' do
        Service.create(:long_name => 'No Bearer FM')
        expect(Service.valid.all).to eq([service])
      end
    end
  end

  describe "a service without a default bearer or authority" do
    it 'has no path, URI, authority FQDN or PI URI' do
      expect(service.path).to be_nil
      expect(service.uri).to be_nil
      expect(service.authority_fqdn).to be_nil
      expect(service.pi_uri).to be_nil
    end
  end

  describe "logos" do
    before(:each) do
      service.save
      ['600x600', '32x32', '112x32'].each do |size|
        Logo.create(:service => service, :size => size)
      end
    end

    it 'returns the logos in order of the number of pixels' do
      expect(service.logos.map(&:size)).to eq(['32x32', '112x32', '600x600'])
    end

    it 'returns the logo of each named size' do
      expect(service.logo_colour_square.size).to eql('32x32')
      expect(service.logo_colour_rectangle.size).to eql('112x32')
      expect(service.logo_600.size).to eql('600x600')
    end
  end

  describe "#genres" do
    it 'returns the genres, ordered by name' do
      service.save
      service.add_genre(Genre.create(:name => 'Rock'))
      service.add_genre(Genre.create(:name => 'Alternative'))
      expect(service.reload.genres.map(&:name)).to eq(['Alternative', 'Rock'])
    end
  end
end
