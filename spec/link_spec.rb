require 'spec_helper'

describe Link do
  let(:service) { Service.create(:long_name => 'BBC Radio 6 Music') }
  let(:link) {
    Link.create(
      :service => service,
      :uri => 'https://www.bbc.co.uk/6music',
      :description => 'Homepage'
    )
  }

  describe '#service' do
    it 'returns the service that the link belongs to' do
      expect(link.reload.service).to eq(service)
    end
  end

  it 'is listed in the links for the service' do
    link
    expect(service.links).to eq([link])
  end
end
