ENV['RACK_ENV'] = 'test'

$LOAD_PATH.unshift File.expand_path('../lib', __dir__)

require 'bundler'
require 'rspec'
require 'simplecov'

SimpleCov.start do
  add_filter '/spec/'
end

# The tables need to exist before the models are loaded
require_relative '../db'
Sequel.extension :migration
Sequel::Migrator.apply(DB, File.expand_path('../migrate', __dir__))

require_relative '../models'

RSpec.configure do |config|
  # Undo any database changes made by each example
  config.around(:each) do |example|
    DB.transaction(:rollback => :always, :auto_savepoint => true) { example.run }
  end
end
