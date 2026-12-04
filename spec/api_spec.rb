# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Bob::API do
  let(:url) { 'https://api.hibob.com/v1/test' }
  let(:response) { double(body: '[{"test":"test"}]', code: 200) }

  let(:json_headers) do
    { Accept: 'application/json', Authorization: 'Basic Og==', 'Content-Type': 'application/json' }
  end
  let(:bodyless_headers) { { Accept: 'application/json', Authorization: 'Basic Og==' } }

  before do
    allow(Bob).to receive(:configuration).and_return({ access_token: 'access-token', api_version: 'v1' })
  end

  describe '.get' do
    it 'performs request without a Content-Type header' do
      allow(RestClient).to receive(:get).and_return(response)

      result = described_class.get('test')

      expect(result).to eq(['test' => 'test'])
      expect(RestClient).to have_received(:get).with(url, bodyless_headers).once
    end
  end

  describe '.delete' do
    it 'performs request without a Content-Type header' do
      allow(RestClient).to receive(:delete).and_return(response)

      described_class.delete('test')

      expect(RestClient).to have_received(:delete).with(url, bodyless_headers).once
    end
  end

  describe '.put' do
    it 'sends the JSON Content-Type header with the body' do
      allow(RestClient).to receive(:put).and_return(response)

      described_class.put('test', { a: 1 })

      expect(RestClient).to have_received(:put).with(url, '{"a":1}', json_headers).once
    end
  end

  describe '.post' do
    it 'sends the JSON Content-Type header with the body' do
      allow(RestClient).to receive(:post).and_return(response)

      described_class.post('test', { a: 1 })

      expect(RestClient).to have_received(:post).with(url, '{"a":1}', json_headers).once
    end
  end

  describe '.create_csv' do
    around do |example|
      FileUtils.mkdir_p('tmp')
      example.run
    ensure
      Dir.glob('tmp/*.csv').each { |path| File.delete(path) }
    end

    it 'keeps a quoted cell that spans lines as one row' do
      body = +"\ufeffEmployee ID,Justification\r\n1,\"first line\r\nsecond line\"\r\n2,plain\r\n"

      rows = CSV.read(described_class.create_csv(body), headers: true)

      expect(rows.map(&:to_h)).to eq([{ 'Employee ID' => '1', 'Justification' => "first line\nsecond line" },
                                      { 'Employee ID' => '2', 'Justification' => 'plain' }])
    end

    it 'writes a one-line-per-row body exactly as before: BOM and CR dropped, quoting kept, trailing blank lines skipped' do
      body = +"\ufeffEmployee ID,Name\r\n1,\"Doe, Jane\"\r\n2,Roe\r\n\r\n"

      expect(File.read(described_class.create_csv(body))).to eq("Employee ID,Name\n1,\"Doe, Jane\"\n2,Roe\n")
    end

    it 'skips a blank line between rows instead of writing an empty row' do
      body = +"Employee ID,Name\r\n1,Doe\r\n\r\n2,Roe\r\n"

      expect(File.read(described_class.create_csv(body))).to eq("Employee ID,Name\n1,Doe\n2,Roe\n")
    end
  end
end
