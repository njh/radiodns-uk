require 'spec_helper'

describe Logo do
  let(:logo) {
    Logo.new(
      :size => '112x32',
      :url => 'http://logos.example.com/services/208/logo/32x32.png'
    )
  }

  describe '#width' do
    it 'returns the first part of the logo size' do
      expect(logo.width).to eql(112)
    end
  end

  describe '#height' do
    it 'returns the second part of the logo size' do
      expect(logo.height).to eql(32)
    end
  end

  describe '#pixels' do
    it 'returns the number of pixels in the logo' do
      logo.before_save
      expect(logo.pixels).to eql(3584)
    end
  end

  describe 'saving' do
    it 'stores the number of pixels in the database' do
      logo.save
      expect(Logo[logo.id].pixels).to eql(3584)
    end

    it 'updates the number of pixels when the size changes' do
      logo.save
      logo.update(:size => '600x600')
      expect(Logo[logo.id].pixels).to eql(360000)
    end

    it 'does not allow two logos of the same size for a service' do
      service = Service.create(:long_name => 'BBC Radio 6 Music')
      Logo.create(:service => service, :size => '32x32')
      expect {
        Logo.create(:service => service, :size => '32x32')
      }.to raise_error(Sequel::ValidationFailed)
    end
  end
end
