control 'packages' do
  %w(meridian-core meridian-webapp-jetty).each do |p|
    describe package(p) do
      it { should be_installed }
      its('version') { should eq '2026.0.3-1' }
    end
  end
  %w(rrdtool jrrd2).each do
    describe package('rrdtool') do
      it { should be_installed }
    end
  end
end

control 'rrdtool' do
  describe file('/opt/opennms/etc/opennms.properties.d/store_by_group.properties') do
    it { should exist }
    its('owner') { should eq 'opennms' }
    its('group') { should eq 'opennms' }
    its('mode') { should cmp '0600' }
    its('content') { should match(/^org\.opennms\.rrd\.storeByGroup=true$/) }
  end

  describe file('/opt/opennms/etc/rrd-configuration.properties') do
    it { should exist }
    its('owner') { should eq 'opennms' }
    its('group') { should eq 'opennms' }
    its('mode') { should cmp '0664' }
    its('content') { should match(/^#org\.opennms\.rrd\.strategyClass=org\.opennms\.netmgt\.rrd\.rrdtool\.MultithreadedJniRrdStrategy$/) }
    its('content') { should match(%r{^#org\.opennms\.rrd\.interfaceJar=/usr/share/java/jrrd2.jar$}) }
    its('content') { should match(%r{^#opennms\.library\.jrrd2=/usr/lib64/libjrrd2\.so$}) }
  end
end

control 'scv' do
  describe command('/opt/opennms/bin/scvcli --password=ulf list') do
    its('exit_status') { should_not eq 0 }
  end

  describe command('/opt/opennms/bin/scvcli --password=ulfulfulfulf list') do
    its('exit_status') { should eq 0 }
  end

  describe command('/opt/opennms/bin/scvcli --password=ulfulfulfulfulf list') do
    its('exit_status') { should_not eq 0 }
  end

  describe command('/opt/opennms/bin/scvcli list') do
    its('exit_status') { should eq 0 }
  end

  describe http('http://localhost:8980/opennms/rest/users/admin', 'auth': { 'user': 'admin', 'pass': 'admin' }) do
    its('status') { should eq 200 }
  end

  describe http('http://localhost:8980/opennms/rest/users/admin', 'auth': { 'user': 'admin', 'pass': 'foobar' }) do
    its('status') { should eq 401 }
  end
end

control 'user jimmy' do
  describe opennms_user('jimmy', 'jimmy:abc123') do
    it { should exist }
    its('full_name') { should eq 'Jimmy John' }
    its('user_comments') { should eq 'Sandwiches' }
    its('password_salt') { should eq true }
    its('duty_schedules') { should eq %w(Mo1-300 TuWe301-2359) }
    its('roles') { should eq %w(ROLE_ADMIN ROLE_ASSET_EDITOR ROLE_FILESYSTEM_EDITOR ROLE_DELEGATE ROLE_DEVICE_CONFIG_BACKUP ROLE_JMX ROLE_MINION ROLE_READONLY ROLE_USER ROLE_DASHBOARD ROLE_REST ROLE_RTC ROLE_MOBILE ROLE_FLOW_MANAGER ROLE_REPORT_DESIGNER ROLE_PROVISION) }
  end

  # retrieve data using account created
  describe http('http://127.0.0.1:8980/opennms/rest/users/jimmy', auth: { user: 'jimmy', pass: 'abc123' }, headers: { 'Accept' => 'application/json' }) do
    its('status') { should cmp 200 }
  end
end

control 'user johnny' do
  # minimal
  describe opennms_user('johnny', 'jimmy:abc123') do
    it { should exist }
  end
end

control 'foreign_source' do
  describe foreign_source('saucy-source') do
    it { should exist }
    its('scan_interval') { should eq '1w' }
  end
  describe foreign_source('dry-source') do
    it { should exist }
    its('scan_interval') { should eq '1d' }
  end
end

control 'import_node_interface_service' do
  describe import_node_interface_service('ICMP', '72.72.72.74', 'dry-source', 'svcNodeId') do
    it { should exist }
    its('categories') { should eq %w(Servers Test) }
    its('meta_data') { should eq([{ 'context' => 'foo', 'key' => 'bar', 'value' => 'baz' }, { 'context' => 'foofoo', 'key' => 'barbar', 'value' => 'bazbaz' }]) }
  end
end

control 'plugins' do
  %w(plugin-provisioning-snmp-hardware-inventory plugin-provisioning-snmp-asset).each do |p|
    describe package("meridian-#{p}") do
      it { should be_installed }
      its('version') { should eq '2026.0.3-1' }
    end
  end
end

control 'policy' do
  describe foreign_source('policy-source') do
    it { should exist }
  end

  describe policy('Production Category', 'policy-source') do
    it { should exist }
    its('class_name') { should eq 'org.opennms.netmgt.provision.persist.policies.NodeCategorySettingPolicy' }
    its('parameters') { should eq 'category' => 'Test', 'matchBehavior' => 'ALL_PARAMETERS' }
  end

  describe foreign_source('another-source') do
    it { should exist }
  end
end

control 'service_detector' do
  describe service_detector('Router', 'another-source') do
    it { should exist }
    its('class_name') { should eq 'org.opennms.netmgt.provision.detector.snmp.SnmpDetector' }
    its('parameters') { should eq 'vbname' => '.1.3.6.1.2.1.4.1.0', 'vbvalue' => '1', 'port' => '161', 'retries' => '3', 'timeout' => '5000' }
  end

  describe service_detector('ICMP', 'another-source') do
    it { should exist }
    its('class_name') { should eq 'org.opennms.netmgt.provision.detector.icmp.IcmpDetector' }
  end

  describe service_detector('ICMP', 'another-source') do
    it { should exist }
    its('parameters') { should eq 'ipMatch' => '127.0.0.1', 'timeout' => '12000' }
  end

  describe service_detector('I C M P', 'another-source') do
    it { should exist }
    its('parameters') { should eq 'ipMatch' => '127.0.0.1', 'timeout' => '12000' }
  end
end

control 'user' do
  describe opennms_user('jimmy', 'jimmy:abc123') do
    it { should exist }
    its('full_name') { should eq 'Jimmy John' }
    its('user_comments') { should eq 'Sandwiches' }
    its('password_salt') { should eq true }
    its('duty_schedules') { should eq %w(Mo1-300 TuWe301-2359) }
    its('roles') { should eq %w(ROLE_ADMIN ROLE_ASSET_EDITOR ROLE_FILESYSTEM_EDITOR ROLE_DELEGATE ROLE_DEVICE_CONFIG_BACKUP ROLE_JMX ROLE_MINION ROLE_READONLY ROLE_USER ROLE_DASHBOARD ROLE_REST ROLE_RTC ROLE_MOBILE ROLE_FLOW_MANAGER ROLE_REPORT_DESIGNER ROLE_PROVISION) }
  end

  # retrieve data using account created
  describe http('http://127.0.0.1:8980/opennms/rest/users/jimmy', auth: { user: 'jimmy', pass: 'abc123' }, headers: { 'Accept' => 'application/json' }) do
    its('status') { should cmp 200 }
  end

  # minimal
  describe opennms_user('johnny', 'jimmy:abc123') do
    it { should exist }
  end
end

describe 'eventconf positions' do
  it 'chef6 has higher priority than chef5' do
    chef6 = eventconf('chef6.events.xml').position
    chef5 = eventconf('chef5.events.xml').position
    expect(chef6).to be > chef5
  end
  it 'chef5 has higher priority than chef4' do
    chef5 = eventconf('chef5.events.xml').position
    chef4 = eventconf('chef4.events.xml').position
    expect(chef5).to be > chef4
  end
  it 'chef4 has higher priority than chef3' do
    chef4 = inspec.eventconf('chef4.events.xml').position
    chef3 = inspec.eventconf('chef3.events.xml').position
    expect(chef4).to be > chef3
  end
  it 'chef3 has higher priority than tripp-lite' do
    chef3 = inspec.eventconf('chef3.events.xml').position
    tl = inspec.eventconf('tripp-lite.events.xml').position
    expect(chef3).to be > tl
  end
  it 'tripp-lite has higher priority than bogus3' do
    tl = inspec.eventconf('tripp-lite.events.xml').position
    bogus3 = inspec.eventconf('bogus-events3.xml').position
    expect(tl).to be > bogus3
  end
  it 'bogus3 has higher priority than bogus' do
    bogus3 = inspec.eventconf('bogus-events3.xml').position
    bogus = inspec.eventconf('bogus-events.xml').position
    expect(bogus3).to be > bogus
  end
  it 'bogus has higher priority than bogus2' do
    bogus = inspec.eventconf('bogus-events.xml').position
    bogus2 = inspec.eventconf('bogus-events2.xml').position
    expect(bogus).to be > bogus2
  end
  it 'bogus2 has higher priority than apc' do
    bogus2 = inspec.eventconf('bogus-events2.xml').position
    apc = inspec.eventconf('apc.powernet.events.xml').position
    expect(bogus2).to be > apc
  end
  it 'apc has higher priority than notif' do
    apc = inspec.eventconf('apc.powernet.events.xml').position
    notif = inspec.eventconf('NOTIFICATION-TEST-MIB.events.xml').position
    expect(apc).to be > notif
  end
  it 'notif has higher priority than printer' do
    notif = inspec.eventconf('NOTIFICATION-TEST-MIB.events.xml').position
    printer = inspec.eventconf('printer.events.xml').position
    expect(notif).to be > printer
  end
  it 'printer has higher priority than apache' do
    printer = inspec.eventconf('printer.events.xml').position
    missing = inspec.eventconf('create-if-missing-event.xml').position
    expect(printer).to be > missing
  end
  it 'missing has higher priority than chef' do
    missing = inspec.eventconf('create-if-missing-event.xml').position
    chef = inspec.eventconf('chef.events.xml').position
    expect(missing).to be > chef
  end
  it 'chef has higher priority than chef2' do
    chef = inspec.eventconf('chef.events.xml').position
    chef2 = inspec.eventconf('chef2.events.xml').position
    expect(chef).to be > chef2
  end
  it 'chef2 has higher priority than thresh' do
    chef2 = inspec.eventconf('chef2.events.xml').position
    thresh = inspec.eventconf('chef-threshold.events.xml').position
    expect(chef2).to be > thresh
  end
end

describe service('opennms') do
  it { should be_enabled }
  it { should be_installed }
  it { should be_running }
end
