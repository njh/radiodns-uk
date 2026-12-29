require 'spec_helper'

describe Genre do
  let(:genre) { Genre.create(:urn => 'urn:tva:metadata:cs:ContentCS:2011:3.6.4', :name => 'Pop') }

  describe '#services' do
    it 'returns the services in the genre, ordered by sort name' do
      # Ordering ignores the leading 'The'
      zebra = Service.create(:long_name => 'Zebra FM')
      beach = Service.create(:long_name => 'The Beach')
      Service.create(:long_name => 'Talk Radio')
      genre.add_service(zebra)
      genre.add_service(beach)

      expect(genre.reload.services).to eq([beach, zebra])
    end
  end

  it 'cannot be added to the same service twice' do
    service = Service.create(:long_name => 'Zebra FM')
    genre.add_service(service)
    expect { genre.add_service(service) }.to raise_error(Sequel::UniqueConstraintViolation)
  end
end
