require 'spec_helper'
require 'tmpdir'

describe Authority do
  let (:authority) { Authority.new(:fqdn => 'rdns.example.com') }

  describe '#fqdn' do
    it 'returns the FQDN' do
      expect(authority.fqdn).to eql("rdns.example.com")
    end
  end

  describe '#path' do
     describe "an authority that has a FQDN defined" do
      let (:authority) { Authority.new(:fqdn => 'rdns.example.com') }
      it 'returns website path, including the FQDN' do
        expect(authority.path).to eq("/authorities/rdns.example.com")
      end
    end

    describe "an authority that has no FQDN defined" do
      let (:authority) { Authority.new(:fqdn => nil) }
      it 'returns nil' do
        expect(authority.path).to be_nil
      end
    end
  end

  describe '#uri' do
     describe "an authority that has a FQDN defined" do
      let (:authority) { Authority.new(:fqdn => 'rdns.example.com') }
      it 'returns website uri, including the FQDN' do
        expect(authority.uri).to eq("https://www.radiodns.uk/authorities/rdns.example.com")
      end
    end

    describe "an authority that has no FQDN defined" do
      let (:authority) { Authority.new(:fqdn => nil) }
      it 'returns nil' do
        expect(authority.uri).to be_nil
      end
    end
  end

  describe '#uri' do
    it 'returns website URI, including the FQDN' do
      expect(authority.uri).to eq("https://www.radiodns.uk/authorities/rdns.example.com")
    end
  end

  describe '.si_dir' do
    it 'returns the full path for local storage of SI files' do
      expect(Authority.si_dir).to match(%r|^/\w+/.+/si_files$|)
    end
  end

  describe '#si_filepath' do
    it 'returns local SI file path, including the FQDN' do
      expect(authority.si_filepath).to match(%r|^/\w+/.+/si_files/rdns.example.com.xml$|)
    end
  end

  describe '#construct_spi_uri' do
    describe "an authority with a radioepg server" do
      let (:authority) { Authority.new(:fqdn => 'rdns.example.com', :radioepg_server => "epg.example.com:80") }
      it 'should be true' do
        expect(authority.construct_spi_uri('foo/bar.xml')).to eq(URI('http://epg.example.com/radiodns/spi/3.1/foo/bar.xml'))
      end
    end

    describe "an authority that has no radioepg server" do
      let (:authority) { Authority.new(:fqdn => 'rdns.example.com') }
      it 'should be false' do
        expect(authority.construct_spi_uri('foo/bar.xml')).to be_nil
      end
    end
  end

  describe '#si_uri' do
    describe "an authority with a radioepg server" do
      let (:authority) { Authority.new(:fqdn => 'rdns.example.com', :radioepg_server => "epg.example.com:80") }
      it 'should be true' do
        expect(authority.si_uri).to eq(URI('http://epg.example.com/radiodns/spi/3.1/SI.xml'))
      end
    end

    describe "an authority that has no radioepg server" do
      let (:authority) { Authority.new(:fqdn => 'rdns.example.com') }
      it 'should be false' do
        expect(authority.si_uri).to be_nil
      end
    end
  end

  describe '#have_radioepg?' do
    describe "an authority with a radioepg server" do
      let (:authority) { Authority.new(:fqdn => 'rdns.example.com', :radioepg_server => "epg.example.com:80") }
      it 'should be true' do
        expect(authority.have_radioepg?).to be_truthy
      end
    end

    describe "an authority that has no radioepg server" do
      let (:authority) { Authority.new(:fqdn => 'rdns.example.com') }
      it 'should be false' do
        expect(authority.have_radioepg?).to be_falsy
      end
    end
  end

  describe '#have_radiovis?' do
    describe "an authority with a radiovis server" do
      let (:authority) { Authority.new(:fqdn => 'rdns.example.com', :radiovis_server => "vis.example.com:61613") }
      it 'should be true' do
        expect(authority.have_radiovis?).to be_truthy
      end
    end

    describe "an authority that has no radiovis server" do
      let (:authority) { Authority.new(:fqdn => 'rdns.example.com') }
      it 'should be false' do
        expect(authority.have_radiovis?).to be_falsy
      end
    end
  end

  describe '#have_radiotag?' do
    describe "an authority with a radiotag server" do
      let (:authority) { Authority.new(:fqdn => 'rdns.example.com', :radiotag_server => "tag.example.com:80") }
      it 'should be true' do
        expect(authority.have_radiotag?).to be_truthy
      end
    end

    describe "an authority that has no radiotag server" do
      let (:authority) { Authority.new(:fqdn => 'rdns.example.com') }
      it 'should be false' do
        expect(authority.have_radiotag?).to be_falsy
      end
    end
  end

  describe '#to_s' do
    describe "an authority that has a name" do
      let (:authority) { Authority.new(:fqdn => 'rdns.example.com', :name => "Example Broadcaster") }
      it 'returns the name' do
        expect(authority.to_s).to eq("Example Broadcaster")
      end
    end

    describe "an authority that has no name" do
      let (:authority) { Authority.new(:fqdn => 'rdns.example.com') }
      it 'returns the FQDN' do
        expect(authority.to_s).to eq("rdns.example.com")
      end
    end
  end

  describe '.valid' do
    it 'excludes authorities without a FQDN' do
      authority.save
      Authority.create(:fqdn => nil)
      expect(Authority.valid.all).to eq([authority])
    end
  end

  describe '#services' do
    it 'returns the services, ordered by sort name' do
      authority.save
      zebra = Service.create(:long_name => 'Zebra FM', :authority => authority)
      beach = Service.create(:long_name => 'The Beach', :authority => authority)
      expect(authority.reload.services).to eq([beach, zebra])
    end
  end

  describe 'validation' do
    it 'does not allow two authorities with the same FQDN' do
      authority.save
      expect(Authority.new(:fqdn => 'rdns.example.com')).not_to be_valid
    end
  end

  describe '#lookup_applications!' do
    let(:authority) { Authority.create(:fqdn => 'rdns.example.com', :radioepg_server => 'old.example.com:80') }
    let(:dns_service) { double('RadioDNS::Service', :application => nil) }

    # Never perform real DNS lookups
    before(:each) do
      allow(RadioDNS::Service).to receive(:new).with('rdns.example.com').and_return(dns_service)
      allow($stdout).to receive(:write)
    end

    def stub_radioepg(host, port)
      allow(dns_service).to receive(:application).with(:radioepg).
        and_return(double(:host => host, :port => port))
    end

    it 'stores the host and port of the applications that are found' do
      stub_radioepg('epg.example.com', 8080)
      authority.lookup_applications!
      authority.reload
      expect(authority.radioepg_server).to eql('epg.example.com:8080')
      expect(authority.radiovis_server).to be_nil
    end

    it 'clears the server if the application is no longer advertised' do
      authority.lookup_applications!
      expect(authority.reload.radioepg_server).to be_nil
    end

    it 'clears the server if the hostname is invalid' do
      stub_radioepg('my_host.example.com', 80)
      authority.lookup_applications!
      expect(authority.reload.radioepg_server).to be_nil
    end

    [0, 65536].each do |port|
      it "clears the server if the port is #{port}" do
        stub_radioepg('epg.example.com', port)
        authority.lookup_applications!
        expect(authority.reload.radioepg_server).to be_nil
      end
    end

    it 'clears the server if the DNS lookup fails' do
      allow(dns_service).to receive(:application).and_raise(Resolv::ResolvError)
      authority.lookup_applications!
      expect(authority.reload.radioepg_server).to be_nil
    end
  end

  describe 'downloading' do
    let(:authority) { Authority.create(:fqdn => 'rdns.example.com', :radioepg_server => 'epg.example.com:80') }
    let(:si_uri) { URI('http://epg.example.com/radiodns/spi/3.1/SI.xml') }
    let(:success) {
      Net::HTTPOK.new('1.1', '200', 'OK').tap do |res|
        allow(res).to receive(:body).and_return('<serviceInformation/>')
      end
    }
    let(:not_found) { Net::HTTPNotFound.new('1.1', '404', 'Not Found') }

    def redirect_to(location)
      Net::HTTPFound.new('1.1', '302', 'Found').tap {|res| res['Location'] = location }
    end

    describe '#get_recursive' do
      it 'follows redirects' do
        allow(Net::HTTP).to receive(:get_response).with(si_uri).
          and_return(redirect_to('https://cdn.example.com/SI.xml'))
        allow(Net::HTTP).to receive(:get_response).with(URI('https://cdn.example.com/SI.xml')).
          and_return(success)
        expect(authority.get_recursive(si_uri)).to be(success)
      end

      it 'gives up if there are too many redirects' do
        allow(Net::HTTP).to receive(:get_response).and_return(redirect_to(si_uri.to_s))
        expect { authority.get_recursive(si_uri) }.to raise_error('Too many redirects')
        expect(Net::HTTP).to have_received(:get_response).exactly(10).times
      end
    end

    describe '#download_si_file' do
      around(:each) do |example|
        Dir.mktmpdir do |dir|
          @filepath = File.join(dir, 'rdns.example.com.xml')
          example.run
        end
      end

      before(:each) do
        allow(authority).to receive(:si_filepath).and_return(@filepath)
        allow($stdout).to receive(:write)
      end

      it 'writes the response to the SI file' do
        allow(Net::HTTP).to receive(:get_response).with(si_uri).and_return(success)
        authority.download_si_file
        expect(File.read(@filepath)).to eql('<serviceInformation/>')
      end

      it 'does not download the file again if it already exists' do
        File.write(@filepath, 'existing')
        expect(Net::HTTP).not_to receive(:get_response)
        authority.download_si_file
        expect(File.read(@filepath)).to eql('existing')
      end

      it 'does not download anything if there is no RadioEPG server' do
        authority.update(:radioepg_server => nil)
        expect(Net::HTTP).not_to receive(:get_response)
        authority.download_si_file
        expect(File.exist?(@filepath)).to be(false)
      end

      it 'clears the RadioEPG server if the file is not found' do
        allow(Net::HTTP).to receive(:get_response).with(si_uri).and_return(not_found)
        authority.download_si_file
        expect(File.exist?(@filepath)).to be(false)
        expect(authority.reload.radioepg_server).to be_nil
      end
    end
  end
end
