require 'spec_helper'

describe 'opennms::import_vendor_events' do
  context 'with default attributes' do
    cached(:chef_run) do
      ChefSpec::SoloRunner.new(platform: 'rocky', version: '9').converge(described_recipe)
    end

    it 'does not import any vendor eventconf files by default' do
      expect(chef_run.resource_collection.select { |r| r.resource_name == :opennms_eventconf }).to be_empty
    end
  end

  context 'when specific vendor event files are configured' do
    cached(:chef_run) do
      ChefSpec::SoloRunner.new(platform: 'rocky', version: '9') do |node|
        node.normal['opennms']['vendor_events']['files'] = ['Cisco.events.xml']
      end.converge(described_recipe)
    end

    it 'imports the specified vendor eventconf files' do
      expect(chef_run).to create_if_missing_opennms_eventconf('events/Cisco.events.xml').with(
        source: 'file:///opt/opennms/etc/examples/events/Cisco.events.xml',
        source_type: 'remote_file',
        position: 'bottom'
      )
    end
  end

  context 'when vendor_events files is set to :all and source_dir has shipped files' do
    cached(:chef_run) do
      allow(Dir).to receive(:glob).with('/opt/opennms/etc/examples/events/*.events.xml').and_return(
        ['/opt/opennms/etc/examples/events/CustomVendor.events.xml']
      )
      ChefSpec::SoloRunner.new(platform: 'rocky', version: '9') do |node|
        node.normal['opennms']['vendor_events']['files'] = :all
      end.converge(described_recipe)
    end

    it 'imports discovered vendor eventconf files from source_dir' do
      expect(chef_run).to create_if_missing_opennms_eventconf('events/CustomVendor.events.xml').with(
        source: 'file:///opt/opennms/etc/examples/events/CustomVendor.events.xml',
        source_type: 'remote_file',
        position: 'bottom'
      )
    end
  end
end
