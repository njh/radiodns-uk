require 'sequel/core'

if ENV['RACK_ENV'] == 'test'
  # Use an empty in-memory database, so that tests never touch the real data
  DB = Sequel.sqlite
else
  DB = Sequel.connect('sqlite://database.sqlite')
end
