control 'Cisco.events imported via import_vendor_events' do
  describe eventconf('Cisco.events.xml') do
    it { should exist }
  end
end

control 'uei.opennms.org/vendor/Cisco/traps/ciscoConfigManEvent updated after import' do
  describe event('uei.opennms.org/vendor/Cisco/traps/ciscoConfigManEvent', 'events/Cisco.events.xml') do
    it { should exist }
    its('severity') { should eq 'Warning' }
  end
end
